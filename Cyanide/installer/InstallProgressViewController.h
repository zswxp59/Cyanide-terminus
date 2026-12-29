//
//  InstallProgressViewController.h
//  Cyanide
//
//  Sileo-style install progress sheet: live log + spinner during apply, then
//  "Done" once settings_run_actions completes.
//

#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface InstallProgressViewController : UIViewController
@property (nonatomic, assign) BOOL promptsForHideHomeBarRespring;
// Done returns to the Queue page while something is still queued, instead of
// closing it too.
@property (nonatomic, assign) BOOL keepsQueueOpen;
@end

NS_ASSUME_NONNULL_END
