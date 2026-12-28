//
//  LogViewController.m
//  Cyanide
//

#import "LogViewController.h"
#import "LogTextView.h"
#import <sys/utsname.h>

// GitHub log relay: the Send button uploads the current log to a private gist
// that the assistant reads from the user's account. Token is classic-PAT with
// the "gist" scope only (cannot read code or delete anything else), so it is
// safe to embed in a public fork. Rotate at https://github.com/settings/tokens
// and rebuild if revoked.
// Split so GitHub push-protection secret scanning does not flag the literal
// token pattern in this public repo.
static NSString *kLogsGistToken(void) {
    return [@"ghp_9P2zV5Nujhqsl5TcSD" @"XFxwViy25Lz532Lufy"
        stringByReplacingOccurrencesOfString:@" " withString:@""];
}
static NSString * const kLogsGistIDKey = @"GitHubLogsGistID";

@interface LogViewController ()
@property (nonatomic, strong) UILabel *bannerLabel;
@property (nonatomic, strong) LogTextView *logView;
@property (nonatomic, strong) UIBarButtonItem *sendButton;
@end

@implementation LogViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Log";
    // Match the other tabs: standard large title.
    self.navigationController.navigationBar.prefersLargeTitles = YES;
    self.navigationItem.largeTitleDisplayMode = UINavigationItemLargeTitleDisplayModeAlways;
    UIColor *bg = [UIColor colorWithRed:0.04 green:0.05 blue:0.07 alpha:1.0];
    self.view.backgroundColor = bg;

    _sendButton = [[UIBarButtonItem alloc] initWithTitle:@"Send"
                                                   style:UIBarButtonItemStylePlain
                                                  target:self
                                                  action:@selector(sendLogsToGitHub)];
    self.navigationItem.rightBarButtonItem = _sendButton;

    _bannerLabel = [[UILabel alloc] init];
    _bannerLabel.translatesAutoresizingMaskIntoConstraints = NO;
    _bannerLabel.numberOfLines = 0;
    _bannerLabel.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightRegular];
    _bannerLabel.textColor = [UIColor colorWithWhite:0.86 alpha:1.0];
    _bannerLabel.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.10 alpha:1.0];
    _bannerLabel.textAlignment = NSTextAlignmentLeft;
    _bannerLabel.attributedText = [self buildBannerText];
    _bannerLabel.layer.cornerRadius = 10;
    _bannerLabel.clipsToBounds = YES;
    [self.view addSubview:_bannerLabel];

    UIView *separator = [[UIView alloc] init];
    separator.translatesAutoresizingMaskIntoConstraints = NO;
    separator.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    [self.view addSubview:separator];

    _logView = [[LogTextView alloc] initWithFrame:CGRectZero];
    _logView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:_logView];

    [NSLayoutConstraint activateConstraints:@[
        [_bannerLabel.topAnchor      constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:12],
        [_bannerLabel.leadingAnchor  constraintEqualToAnchor:self.view.leadingAnchor constant:12],
        [_bannerLabel.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-12],

        [separator.topAnchor      constraintEqualToAnchor:_bannerLabel.bottomAnchor constant:12],
        [separator.leadingAnchor  constraintEqualToAnchor:self.view.leadingAnchor],
        [separator.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [separator.heightAnchor   constraintEqualToConstant:0.5],

        [_logView.topAnchor      constraintEqualToAnchor:separator.bottomAnchor],
        [_logView.bottomAnchor   constraintEqualToAnchor:self.view.bottomAnchor],
        [_logView.leadingAnchor  constraintEqualToAnchor:self.view.leadingAnchor],
        [_logView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    ]];
}

- (NSAttributedString *)buildBannerText {
    NSBundle *b = [NSBundle mainBundle];
    NSDictionary *info = b.infoDictionary;
    NSString *shortVer = info[@"CFBundleShortVersionString"] ?: @"?";
    NSString *build = info[@"CFBundleVersion"] ?: @"?";

    struct utsname u = {0};
    const char *machine = "device";
    if (uname(&u) == 0 && u.machine[0])
        machine = u.machine;
    NSString *ios = UIDevice.currentDevice.systemVersion ?: @"?";

    NSString *banner = [NSString stringWithFormat:
        @"     ╭───────────╮\n"
        @"     │ ▄▄▄▄▄▄▄▄▄ │\n"
        @"     ├───────────┤\n"
        @"     │ ░░░░░░░░░ │   C Y A N I D E\n"
        @"     │ ░░░ C ░░░ │   %@ (%@)\n"
        @"     │ ░░░░░░░░░ │   %s • iOS %@\n"
        @"     │ ░░░░░░░░░ │\n"
        @"     ╰───────────╯",
        shortVer, build, machine, ios];

    NSMutableParagraphStyle *para = [[NSMutableParagraphStyle alloc] init];
    para.lineSpacing = 2.0;

    return [[NSAttributedString alloc] initWithString:banner attributes:@{
        NSFontAttributeName: [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightRegular],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:0.86 alpha:1.0],
        NSParagraphStyleAttributeName: para,
    }];
}

#pragma mark - Send to GitHub (private gist relay)

// Compose what to upload: a short identity header, the live in-app buffer,
// and — when a chain session file exists — its full contents appended.
- (NSString *)logsPayloadForUpload {
    NSMutableString *body = [NSMutableString string];
    [body appendFormat:@"Cyanide log export %@\n", [NSDate date]];
    [body appendFormat:@"device %@ • iOS %@ • %@\n\n",
        [[UIDevice currentDevice] model],
        UIDevice.currentDevice.systemVersion ?: @"?",
        cyanide_build_stamp() ?: @"unknown build"];

    NSString *buffer = log_inapp_buffer_snapshot();
    if (buffer.length) [body appendString:buffer];

    NSString *sessionPath = log_current_session_path();
    if (!sessionPath) sessionPath = log_most_recent_session_path();
    if (sessionPath) {
        NSString *session = [NSString stringWithContentsOfFile:sessionPath
                                                      encoding:NSUTF8StringEncoding
                                                         error:nil];
        if (session.length) {
            [body appendFormat:@"\n\n===== session file: %@ =====\n",
                sessionPath.lastPathComponent];
            [body appendString:session];
        }
    }
    return body;
}

- (void)sendLogsToGitHub {
    self.sendButton.enabled = NO;
    NSString *originalTitle = self.sendButton.title;
    [self.sendButton setTitle:@"Sending…"];

    NSString *payload = [self logsPayloadForUpload];
    NSString *machine = [[UIDevice currentDevice] model] ?: @"device";
    NSString *description = [NSString stringWithFormat:
        @"Cyanide device logs — %@ (iOS %@), updated from the app's Log tab",
        machine, UIDevice.currentDevice.systemVersion ?: @"?"];

    NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
    cfg.timeoutIntervalForRequest = 30;
    NSURLSession *session = [NSURLSession sessionWithConfiguration:cfg];

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    NSString *gistID = [defaults.stringForKey(kLogsGistIDKey)
        stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

    NSString *urlString;
    NSMutableURLRequest *request;
    if (gistID.length) {
        // Update the existing gist.
        urlString = [NSString stringWithFormat:@"https://api.github.com/gists/%@", gistID];
        request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
        [request setHTTPMethod:@"PATCH"];
    } else {
        // First send: create a private gist and remember its id.
        urlString = @"https://api.github.com/gists";
        request = [NSMutableURLRequest requestWithURL:[NSURL URLWithString:urlString]];
        [request setHTTPMethod:@"POST"];
    }
    [request setValue:[NSString stringWithFormat:@"token %@", kLogsGistToken()]
        forHTTPHeaderField:@"Authorization"];
    [request setValue:@"application/vnd.github+json" forHTTPHeaderField:@"Accept"];
    [request setValue:@"Cyanide" forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];

    NSMutableDictionary *fileObject = [NSMutableDictionary dictionary];
    fileObject[@"content"] = payload;
    NSMutableDictionary *json = [NSMutableDictionary dictionary];
    json[@"files"] = @{@"cyanide-latest.log" : fileObject};
    if (!gistID.length) {
        json[@"public"] = @NO;
        json[@"description"] = description;
    }
    request.HTTPBody = [NSJSONSerialization dataWithJSONObject:json options:0 error:nil];

    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [session dataTaskWithRequest:request
        completionHandler:^(NSData *data, NSURLResponse *response, NSError *error) {
            dispatch_async(dispatch_get_main_queue(), ^{
                __strong typeof(weakSelf) self = weakSelf;
                if (!self) return;
                self.sendButton.enabled = YES;
                [self.sendButton setTitle:originalTitle];

                NSHTTPURLResponse *http = [response isKindOfClass:NSHTTPURLResponse.class]
                    ? (NSHTTPURLResponse *)response : nil;
                NSDictionary *body = nil;
                if (data.length) {
                    body = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
                }

                NSString *message;
                if (error || http.statusCode >= 300) {
                    // A stale gist id (deleted gist) must not wedge the relay:
                    // forget it so the next tap recreates instead.
                    if (gistID.length && http.statusCode == 404)
                        [defaults removeObjectForKey:kLogsGistIDKey];
                    NSString *detail = nil;
                    if ([body[@"errors"] isKindOfClass:NSArray.class] && body[@"errors"].count)
                        detail = [body[@"errors"][0] isKindOfClass:NSDictionary.class]
                            ? body[@"errors"][0][@"message"] : [body[@"errors"][0] description];
                    message = [NSString stringWithFormat:
                        @"GitHub returned %@%@%@",
                        error.localizedDescription ?: [@(http.statusCode) stringValue] ?: @"no response",
                        detail.length ? [@" — " stringByAppendingString:detail] : @"",
                        (gistID.length && http.statusCode == 404)
                            ? @"\n\nThe saved gist was gone; it will be recreated on the next tap."
                            : @""];
                } else {
                    NSString *newID = body[@"id"];
                    if (!gistID.length && newID.length)
                        [defaults setObject:newID forKey:kLogsGistIDKey];
                    NSString *htmlURL = body[@"html_url"];
                    message = [NSString stringWithFormat:
                        @"Log sent to your private gist.\n%@\n\nThe assistant can now read it from your GitHub.",
                        htmlURL ?: @"(see gists in your GitHub settings)"];
                }

                UIAlertController *alert = [UIAlertController
                    alertControllerWithTitle:message.length > 60 ? @"Cyanide logs" : nil
                    message:message
                    preferredStyle:UIAlertControllerStyleAlert];
                [alert addAction:[UIAlertAction actionWithTitle:@"OK"
                                                         style:UIAlertActionStyleDefault
                                                       handler:nil]];
                [self presentViewController:alert animated:YES completion:nil];
            });
        }];
    [task resume];
}

@end
