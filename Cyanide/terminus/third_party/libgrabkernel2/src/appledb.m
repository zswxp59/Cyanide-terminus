//
//  appledb.m
//  libgrabkernel2
//
//  Created by Dhinak G on 3/4/24.
//

#import <Foundation/Foundation.h>
#import <sys/utsname.h>
#if !TARGET_OS_OSX
#import <UIKit/UIKit.h>
#endif
#import <sys/sysctl.h>
#import "utils.h"

#define BASE_URL @"https://api.appledb.dev/ios/"
#define ALL_VERSIONS BASE_URL @"main.json.xz"

NSArray *hostsNeedingAuth = @[@"adcdownload.apple.com", @"download.developer.apple.com", @"developer.apple.com"];

static inline NSString *apiURLForBuild(NSString *osStr, NSString *build) {
    return [NSString stringWithFormat:@"https://api.appledb.dev/ios/%@;%@.json", osStr, build];
}

static NSData *makeSynchronousRequest(NSString *url, NSError **error) {
    dispatch_semaphore_t semaphore = dispatch_semaphore_create(0);
    __block NSData *data = nil;
    __block NSError *taskError = nil;
    NSURLSessionConfiguration *configuration =
        NSURLSessionConfiguration.ephemeralSessionConfiguration;
    configuration.timeoutIntervalForRequest = 30;
    configuration.timeoutIntervalForResource = 90;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:configuration];

    NSURLSessionDataTask *task = [session dataTaskWithURL:[NSURL URLWithString:url]
                                        completionHandler:^(NSData *taskData, NSURLResponse *response, NSError *error) {
                                            NSHTTPURLResponse *http =
                                                [response isKindOfClass:NSHTTPURLResponse.class] ?
                                                    (NSHTTPURLResponse *)response : nil;
                                            data = taskData;
                                            taskError = error;
                                            if (!taskError && (!http || http.statusCode < 200 || http.statusCode >= 300)) {
                                                taskError = [NSError errorWithDomain:NSURLErrorDomain
                                                    code:NSURLErrorBadServerResponse userInfo:nil];
                                                data = nil;
                                            }
                                            dispatch_semaphore_signal(semaphore);
                                        }];
    [task resume];

    if (dispatch_semaphore_wait(semaphore,
            dispatch_time(DISPATCH_TIME_NOW, 95 * NSEC_PER_SEC)) != 0) {
        [task cancel];
        taskError = [NSError errorWithDomain:NSURLErrorDomain
            code:NSURLErrorTimedOut userInfo:nil];
        data = nil;
    }
    [session finishTasksAndInvalidate];

    if (error) {
        *error = taskError;
    }

    return data;
}

static NSString *bestLinkFromSources(NSArray<NSDictionary<NSString *, id> *> *sources, NSString *modelIdentifier, bool *isOTA) {
    NSMutableArray<NSDictionary<NSString *, id> *> *candidates = [NSMutableArray array];
    for (NSDictionary<NSString *, id> *source in sources) {
        if (![source[@"deviceMap"] containsObject:modelIdentifier]) {
            DBGLOG("Skipping source that does not include device: %s\n", [source[@"deviceMap"] componentsJoinedByString:@", "].UTF8String);
            continue;
        }

        if (![@[@"ota", @"ipsw"] containsObject:source[@"type"]]) {
            DBGLOG("Skipping source type: %s\n", [source[@"type"] UTF8String]);
            continue;
        }

        if ([source[@"type"] isEqualToString:@"ota"] && source[@"prerequisiteBuild"]) {
            // ignore deltas
            DBGLOG("Skipping OTA source with prerequisite build: %s\n", [source[@"prerequisiteBuild"] UTF8String]);
            continue;
        }
        [candidates addObject:source];
    }

    // A restore IPSW is a zip whose CDN serves range requests, which is what
    // the partial reader needs. OTA packages can be asset-format files on
    // hosts without range support; use them only when no restore image exists.
    // The API order is not stable across builds, so choose by type.
    for (NSString *wantedType in @[@"ipsw", @"ota"]) {
        for (NSDictionary<NSString *, id> *source in candidates) {
            if (![source[@"type"] isEqualToString:wantedType]) continue;
            for (NSDictionary<NSString *, id> *link in source[@"links"]) {
                NSURL *url = [NSURL URLWithString:link[@"url"]];
                if ([hostsNeedingAuth containsObject:url.host]) {
                    DBGLOG("Skipping link that needs authentication: %s\n", url.absoluteString.UTF8String);
                    continue;
                }

                if (![link[@"active"] boolValue]) {
                    DBGLOG("Skipping inactive link: %s\n", url.absoluteString.UTF8String);
                    continue;
                }

                if (isOTA) {
                    *isOTA = [wantedType isEqualToString:@"ota"];
                }
                LOG("Found firmware URL: %s (OTA: %s)\n", url.absoluteString.UTF8String, *isOTA ? "yes" : "no");
                return link[@"url"];
            }

            DBGLOG("No suitable links found for source: %s\n", [source[@"name"] UTF8String]);
        }
    }

    return nil;
}

static NSString *getFirmwareURLFromAll(NSString *osStr, NSString *build, NSString *modelIdentifier, bool *isOTA) {
    NSError *error = nil;
    NSData *compressed = makeSynchronousRequest(ALL_VERSIONS, &error);
    if (error) {
        ERRLOG("Failed to fetch API data: %s\n", error.localizedDescription.UTF8String);
        return nil;
    }

    NSData *decompressed = [compressed decompressedDataUsingAlgorithm:NSDataCompressionAlgorithmLZMA error:&error];
    if (error) {
        ERRLOG("Failed to decompress API data: %s\n", error.localizedDescription.UTF8String);
        return nil;
    }

    NSArray *json = [NSJSONSerialization JSONObjectWithData:decompressed options:0 error:&error];
    if (error) {
        ERRLOG("Failed to parse API data: %s\n", error.localizedDescription.UTF8String);
        return nil;
    }

    for (NSDictionary<NSString *, id> *firmware in json) {
        if ([firmware[@"osStr"] isEqualToString:osStr] && [firmware[@"build"] isEqualToString:build]) {
            NSString *firmwareURL = bestLinkFromSources(firmware[@"sources"], modelIdentifier, isOTA);
            if (!firmwareURL) {
                DBGLOG("No suitable links found for firmware: %s\n", [firmware[@"key"] UTF8String]);
            } else {
                return firmwareURL;
            }
        }
    }

    return nil;
}

static NSString *getFirmwareURLFromDirect(NSString *osStr, NSString *build, NSString *modelIdentifier, bool *isOTA) {
    NSString *apiURL = apiURLForBuild(osStr, build);
    if (!apiURL) {
        ERRLOG("Failed to get API URL!\n");
        return nil;
    }

    NSError *error = nil;
    NSData *data = makeSynchronousRequest(apiURL, &error);
    if (error) {
        ERRLOG("Failed to fetch API data: %s\n", error.localizedDescription.UTF8String);
        return nil;
    }

    NSDictionary *json = [NSJSONSerialization JSONObjectWithData:data options:0 error:&error];
    if (error) {
        ERRLOG("Failed to parse API data: %s\n", error.localizedDescription.UTF8String);
        return nil;
    }

    NSString *firmwareURL = bestLinkFromSources(json[@"sources"], modelIdentifier, isOTA);
    if (!firmwareURL) {
        return nil;
    }

    return firmwareURL;
}

// Known restore-image URLs, used before the API so a lagging appledb entry or
// an all-versions fallback cannot select an OTA asset or time out. These are
// the exact Apple CDN restore images for the listed model/build pairs. New
// builds still go through the API and the restore-IPSW preference above.
static NSString *getFirmwareURLForPinnedBuild(NSString *osStr, NSString *build,
                                              NSString *modelIdentifier,
                                              bool *isOTA) {
    if (![osStr isEqualToString:@"iOS"] || !modelIdentifier.length) {
        return nil;
    }
    NSString *url = nil;
    if ([build isEqualToString:@"24A446"]) {
        if ([modelIdentifier isEqualToString:@"iPhone13,1"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/d1cd8e9c-7afc-42aa-99d4-dda92b9fe9db/iPhone13,1_27.0.1_24A446_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone13,2"] ||
                   [modelIdentifier isEqualToString:@"iPhone13,3"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/8cd410bb-bddb-4483-8638-ac75d2c5e944/iPhone13,2,iPhone13,3_27.0.1_24A446_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone17,1"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/59ffd938-75b6-41e5-af04-f4295ee8aeb3/iPhone17,1_27.0.1_24A446_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone17,2"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/3741bcd4-e0a6-43a7-bac1-74f363efb9ab/iPhone17,2_27.0.1_24A446_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone17,3"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/38dca0ee-bb5d-4132-ad13-62d57bcd6d32/iPhone17,3_27.0.1_24A446_Restore.ipsw";
        }
    } else if ([build isEqualToString:@"24B156"]) {
        if ([modelIdentifier isEqualToString:@"iPhone17,1"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/a75ca3b6-83d4-440d-99fc-99ecb7406750/iPhone17,1_27.2.1_24B156_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone17,2"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/174fcce0-6d12-4bae-a2c3-9fd2e13d6dff/iPhone17,2_27.2.1_24B156_Restore.ipsw";
        } else if ([modelIdentifier isEqualToString:@"iPhone17,3"]) {
            url = @"https://updates.cdn-apple.com/2026FallFCS/f1cb4dfc-33bd-4c76-a4b2-c97b22339085/iPhone17,3_27.2.1_24B156_Restore.ipsw";
        }
    } else if ([build isEqualToString:@"24A437"] &&
               [modelIdentifier isEqualToString:@"iPhone13,1"]) {
        url = @"https://updates.cdn-apple.com/2026FallFCS/fd5697d0-e809-40f4-85b7-31c2efab25c1/iPhone13,1_27.0_24A437_Restore.ipsw";
    }
    if (url && isOTA) *isOTA = false;
    return url;
}

NSString *getFirmwareURLFor(NSString *osStr, NSString *build, NSString *modelIdentifier, bool *isOTA) {
    NSString *firmwareURL = getFirmwareURLForPinnedBuild(osStr, build,
                                                          modelIdentifier,
                                                          isOTA);
    if (!firmwareURL) {
        firmwareURL = getFirmwareURLFromDirect(osStr, build, modelIdentifier, isOTA);
    }
    if (!firmwareURL) {
        DBGLOG("Failed to get firmware URL from direct API, checking all versions...\n");
        firmwareURL = getFirmwareURLFromAll(osStr, build, modelIdentifier, isOTA);
    }

    if (!firmwareURL) {
        ERRLOG("Failed to find a firmware URL!\n");
        return nil;
    }

    return firmwareURL;
}

NSString *getFirmwareURL(bool *isOTA) {
    NSString *osStr = getOsStr();
    NSString *build = getBuild();
    NSString *modelIdentifier = getModelIdentifier();

    if (!osStr || !build || !modelIdentifier) {
        return nil;
    }

    return getFirmwareURLFor(osStr, build, modelIdentifier, isOTA);
}
