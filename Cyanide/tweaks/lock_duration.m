//
//  lock_duration.m
//  Cyanide
//
//  cfprefsd keeps com.apple.springboard in memory and SpringBoard saves to it
//  often. Replacing the file would lose to that copy, or undo what SpringBoard
//  just saved. So the one key goes through cfprefsd, which checks this
//  process's sandbox access to the file, and the file shows whether it took.
//  iOS 27.2.1 refuses any change to that file. SpringBoard reads this key with a
//  plain -[NSUserDefaults objectForKey:] (checked in the 24B156 firmware), which
//  also searches the global settings, so there the value goes into those.
//

#import "lock_duration.h"
#import "update_blocker.h"
#import "../kexploit/terminus_sbx.h"
#import "../utils/file_access.h"
#include <dlfcn.h>
#include <errno.h>
#include <unistd.h>

extern void log_user(const char *fmt, ...);
// Not public: the same call with the home folder the domain belongs to.
extern void _CFPreferencesSetValueWithContainer(CFStringRef key, CFPropertyListRef value, CFStringRef domain,
                                                CFStringRef user, CFStringRef host, CFStringRef container) __attribute__((weak_import));
extern Boolean _CFPreferencesSynchronizeWithContainer(CFStringRef domain, CFStringRef user, CFStringRef host,
                                                      CFStringRef container) __attribute__((weak_import));

#ifndef CY_LSD_HOME
#define CY_LSD_HOME @"/private/var/mobile"
#endif
#ifndef CY_LSD_MANAGED
#define CY_LSD_MANAGED @"/private/var/Managed Preferences/mobile"
#endif
static NSString * const kLSDKey = @"SBMinimumLockscreenIdleTime";
static NSString * const kLSDDomain = @"com.apple.springboard";

static NSString *lsd_file(void)
{
    return [CY_LSD_HOME stringByAppendingFormat:@"/Library/Preferences/%@.plist", kLSDDomain];
}

static BOOL lsd_accessible(void)
{
    return access(lsd_file().fileSystemRepresentation, R_OK | W_OK) == 0;
}

// Values here win over the normal file.
static NSString *lsd_managed_file(void)
{
    return [CY_LSD_MANAGED stringByAppendingFormat:@"/%@.plist", kLSDDomain];
}

// Used by SpringBoard when its own file doesn't have the key.
static NSString *lsd_global_file(void)
{
    return [CY_LSD_HOME stringByAppendingString:@"/Library/Preferences/.GlobalPreferences.plist"];
}

BOOL cy_lock_duration_ready(void)
{
    if (lsd_accessible()) return YES;
    (void)file_access_ensure(nil);
    (void)file_access_ensure_path(lsd_file().stringByDeletingLastPathComponent);
    return lsd_accessible() || terminus_sbx_escape(nil);
}

// NO if the file can't be read. nil value: not set.
static BOOL lsd_read(NSString *path, NSNumber **value)
{
    NSError *error = nil;
    NSDictionary *plist = [NSDictionary dictionaryWithContentsOfURL:[NSURL fileURLWithPath:path] error:&error];
    if (!plist) {
        printf("[LSD] %s not readable: %s\n", path.UTF8String, error.localizedDescription.UTF8String ?: "unknown");
        return NO;
    }
    id found = plist[kLSDKey];
    if (found && ![found isKindOfClass:NSNumber.class]) return NO;
    *value = found;
    return YES;
}

BOOL cy_lock_duration_read(long long *seconds)
{
    NSNumber *value = nil;
    BOOL managed = lsd_read(lsd_managed_file(), &value);
    // iOS 27.2.1 dropped the managed value during a respring.
    printf("[LSD] managed settings: %s\n", !managed ? "no file" : value ? "value found" : "file without the value");
    if (!value && !lsd_read(lsd_file(), &value)) return NO;
    if (!value && lsd_read(lsd_global_file(), &value) && value) printf("[LSD] global settings: value found\n");
    *seconds = value.longLongValue;
    return YES;
}

// cfprefsd writes the file a moment after it accepts a value.
static BOOL lsd_wait(NSString *file, long long wanted, BOOL accepted)
{
    for (int i = 0; i < (accepted ? 20 : 4); i++) {
        NSNumber *now = nil;
        if (lsd_read(file, &now) && now.longLongValue == wanted) return YES;
        usleep(250000);
    }
    return NO;
}

static BOOL lsd_send_path(NSString *file, NSNumber *value, long long wanted)
{
    NSString *domain = file.stringByDeletingPathExtension;   // kept: a bridged temporary may be freed at once
    CFPreferencesSetValue((__bridge CFStringRef)kLSDKey, (__bridge CFPropertyListRef)value, (__bridge CFStringRef)domain,   // NULL removes the key
                          kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    Boolean synced = CFPreferencesSynchronize((__bridge CFStringRef)domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    BOOL ok = lsd_wait(file, wanted, synced);
    log_user("[LSD] settings service, %s by path: accepted=%d saved=%d\n", file.lastPathComponent.UTF8String, synced, ok);
    return ok;
}

static BOOL lsd_send(NSNumber *value, long long wanted)
{
    CFStringRef key = (__bridge CFStringRef)kLSDKey, user = kCFPreferencesCurrentUser, host = kCFPreferencesAnyHost;
    CFPropertyListRef plist = (__bridge CFPropertyListRef)value;
    BOOL ok = lsd_send_path(lsd_file(), value, wanted);
    if (ok || !_CFPreferencesSetValueWithContainer || !_CFPreferencesSynchronizeWithContainer) return ok;

    CFStringRef domain = (__bridge CFStringRef)kLSDDomain, home = (__bridge CFStringRef)CY_LSD_HOME;
    _CFPreferencesSetValueWithContainer(key, plist, domain, user, host, home);
    Boolean synced = _CFPreferencesSynchronizeWithContainer(domain, user, host, home);
    ok = lsd_wait(lsd_file(), wanted, synced);
    log_user("[LSD] settings service, by home folder: accepted=%d saved=%d\n", synced, ok);
    return ok;
}

// In SpringBoard's own file, through the settings service.
static BOOL lsd_set_normal(NSNumber *value, long long wanted)
{
    // 27.2.1 lets Cyanide read this file but not write it. The settings service
    // writes it itself, so ask it anyway; reading the file shows the result.
    if (!lsd_accessible())
        log_user("[LSD] SpringBoard's settings file can't be written directly (errno %d).\n", errno);
    NSNumber *now = nil;
    if (!lsd_read(lsd_file(), &now)) {
        log_user("[LSD] SpringBoard's settings file can't be read either.\n");
        return NO;
    }
    if (now.longLongValue == wanted) return YES;
    if (lsd_send(value, wanted)) return YES;
    // File access alone may not convince the settings service; root access can.
    return !terminus_sbx_is_escaped() && terminus_sbx_escape(nil) && lsd_send(value, wanted);
}

// The settings service keeps the global settings in memory. Without this it may
// go on handing out, and later write back, the old ones.
static void lsd_reload_global(void)
{
#ifndef CY_LSD_TEST   // would touch the Mac's own global settings
    void (*flush)(CFStringRef, CFStringRef) = dlsym(RTLD_DEFAULT, "_CFPreferencesFlushCachesForIdentifier");
    if (flush) flush(kCFPreferencesAnyApplication, kCFPreferencesCurrentUser);
    else log_user("[LSD] The settings service can't be told to reload.\n");
#endif
}

static BOOL lsd_set_global(NSNumber *value, long long wanted)
{
    NSNumber *now = nil;
    if (!lsd_read(lsd_global_file(), &now)) return NO;
    if (now.longLongValue == wanted) return YES;
    lsd_reload_global();   // writes its unsaved changes first, so none are lost
    BOOL ok = lsd_send_path(lsd_global_file(), value, wanted) ||
              cy_preference_file_set(lsd_global_file(), kLSDKey, value);
    lsd_reload_global();
    usleep(1000000);       // still there once the service had time to write?
    now = nil;
    ok = ok && lsd_read(lsd_global_file(), &now) && now.longLongValue == wanted;
    log_user("[LSD] global settings: %s\n", ok ? "saved" : "refused");
    return ok;
}

BOOL cy_lock_duration_set(long long seconds)
{
    if (!cy_lock_duration_ready()) {
        log_user("[LSD] There is no file access. Nothing was changed.\n");
        return NO;
    }
    long long wanted = seconds < 1 ? 0 : seconds;
    // A real, as SpringBoard's own setDouble:forKey: stores it.
    NSNumber *value = wanted ? @((double)wanted) : nil;
    NSNumber *own = nil, *global = nil;
    BOOL ok = lsd_set_normal(value, wanted);
    // SpringBoard's own file wins, so a value stuck there can't be replaced.
    BOOL stuck = !ok && !(lsd_read(lsd_file(), &own) && !own);
    if (!ok && !stuck) ok = lsd_set_global(value, wanted);
    else if (ok && lsd_read(lsd_global_file(), &global) && global) ok = lsd_set_global(nil, 0);
    // Beta builds put the value here. It wins over the file while it is there,
    // but iOS 27.2.1 drops it at a respring.
    NSNumber *managed = nil;
    if (lsd_read(lsd_managed_file(), &managed) && managed) (void)cy_preference_file_set(lsd_managed_file(), kLSDKey, nil);
    if (!ok) log_user("[LSD] iOS did not let Cyanide save the value.\n");
    return ok;
}
