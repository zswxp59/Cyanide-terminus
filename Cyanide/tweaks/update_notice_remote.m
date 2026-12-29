//
//  update_notice_remote.m
//  Cyanide
//

#import "update_notice_remote.h"
#import "update_blocker.h"
#import "remote_objc.h"
#import "../LogTextView.h"
#import <dlfcn.h>

static NSString *un_property(uint64_t object, const char *name)
{
    if (!r_is_objc_ptr(object) || !r_responds(object, name)) return nil;
    uint64_t value = r_msg2(object, name, 0, 0, 0, 0);
    if (!r_is_objc_ptr(value)) return nil;
    char buffer[512];
    if (!r_read_nsstring(value, buffer, sizeof(buffer))) return nil;
    return [NSString stringWithUTF8String:buffer];
}

static NSString *un_description(uint64_t object)
{
    uint64_t description = r_msg2(object, "description", 0, 0, 0, 0);
    if (!r_is_objc_ptr(description)) return nil;
    char buffer[512];
    if (!r_read_nsstring(description, buffer, sizeof(buffer))) return nil;
    return [NSString stringWithUTF8String:buffer];
}

static uint64_t un_controller_class(void)
{
    uint64_t cls = r_class("FLFollowUpController");
    if (r_is_objc_ptr(cls)) return cls;

    uint64_t path = r_alloc_str("/System/Library/PrivateFrameworks/CoreFollowUp.framework/CoreFollowUp");
    uint64_t handle = path ? r_dlsym_call(R_TIMEOUT, "dlopen", path, RTLD_NOW, 0, 0, 0, 0, 0, 0) : 0;
    if (path) r_free(path);
    cls = r_class("FLFollowUpController");
    log_user("[NOTICE] CoreFollowUp load: handle=%s class=%s\n",
             handle ? "yes" : "no", r_is_objc_ptr(cls) ? "yes" : "no");
    return r_is_objc_ptr(cls) ? cls : 0;
}

static uint64_t un_new_controller(uint64_t cls, uint64_t clientString)
{
    if (!r_is_objc_ptr(cls)) return 0;
    uint64_t allocated = r_msg2(cls, "alloc", 0, 0, 0, 0);
    if (!r_is_objc_ptr(allocated)) {
        log_user("[NOTICE] FLFollowUpController alloc returned nothing\n");
        return 0;
    }
    uint64_t controller = r_msg2(allocated, "initWithClientIdentifier:", clientString, 0, 0, 0);
    if (!r_last_call_ok() || !r_is_objc_ptr(controller)) {
        log_user("[NOTICE] FLFollowUpController init failed (client=%s)\n",
                 clientString ? "set" : "nil");
        return 0;
    }
    return controller;
}

static void un_collect_items(uint64_t items, NSString *source, BOOL logItems,
                             NSMutableArray *updateItems, NSMutableSet *seen,
                             int *totalOut, int *updateOut)
{
    if (!r_is_objc_ptr(items)) return;
    uint64_t count = r_msg2(items, "count", 0, 0, 0, 0);
    if (!r_last_call_ok()) {
        log_user("[NOTICE] %s: the item list didn't answer count\n", source.UTF8String);
        return;
    }
    if (count > 512) count = 512;
    for (uint64_t i = 0; i < count; i++) {
        uint64_t item = r_msg2(items, "objectAtIndex:", i, 0, 0, 0);
        if (!r_is_objc_ptr(item)) continue;
        (*totalOut)++;
        NSString *client = un_property(item, "clientIdentifier");
        NSString *unique = un_property(item, "uniqueIdentifier");
        NSString *title = un_property(item, "title");
        BOOL update = cy_update_notice_is_update_client(client);
        if (update) (*updateOut)++;
        if (logItems) {
            log_user("[NOTICE] %s pending %d/%d client=%s uid=%s title=%s%s\n",
                     source.UTF8String, (int)(i + 1), (int)count,
                     client.UTF8String ?: "(none)", unique.UTF8String ?: "(none)",
                     title.UTF8String ?: "(none)", update ? " [update]" : "");
            if (client.length == 0) {
                NSString *description = un_description(item);
                log_user("[NOTICE]   item description: %s\n",
                         description.UTF8String ?: "(none)");
            }
        }
        if (!update) continue;
        NSString *key = unique.length
            ? [client stringByAppendingFormat:@"|%@", unique]
            : [client stringByAppendingFormat:@"|%@", title ?: @""];
        if ([seen containsObject:key]) continue;
        [seen addObject:key];
        [updateItems addObject:@{ @"client": client ?: @"",
                                  @"uid": unique ?: @"",
                                  @"title": title ?: @"" }];
    }
}

static BOOL un_collect_controller(uint64_t cls, BOOL logItems,
                                  NSMutableArray *updateItems, NSMutableSet *seen,
                                  int *totalOut, int *updateOut, NSString **errorOut)
{
    uint64_t controller = un_new_controller(cls, 0);
    if (!controller) {
        if (errorOut) *errorOut = @"The follow-up controller couldn't be created.";
        return NO;
    }
    log_user("[NOTICE] asking SpringBoard's main thread for pending follow-ups\n");
    uint64_t items = r_msg2_main_retained(controller, "pendingFollowUpItems:");
    if (!r_is_objc_ptr(items)) {
        log_user("[NOTICE] pendingFollowUpItems returned no list (main_ok=%d)\n",
                 r_last_main_ok());
        if (errorOut) *errorOut = @"FLFollowUpController returned no list.";
        r_release(controller);
        return NO;
    }
    un_collect_items(items, @"followupd", logItems, updateItems, seen, totalOut, updateOut);
    r_release(items);
    r_release(controller);
    return YES;
}

// Settings shows the FLTopLevelViewModel's list, not necessarily everything
// FLFollowUpController returns for a nil client. Read both.
static BOOL un_collect_view_model(BOOL logItems,
                                  NSMutableArray *updateItems, NSMutableSet *seen,
                                  int *totalOut, int *updateOut, NSString **errorOut)
{
    uint64_t cls = r_class("FLTopLevelViewModel");
    if (!r_is_objc_ptr(cls)) {
        if (errorOut) *errorOut = @"FLTopLevelViewModel is unavailable.";
        return NO;
    }
    uint64_t allocated = r_msg2(cls, "alloc", 0, 0, 0, 0);
    if (!r_is_objc_ptr(allocated)) {
        if (errorOut) *errorOut = @"FLTopLevelViewModel couldn't be allocated.";
        return NO;
    }
    uint64_t identifier = r_nsstr_retained("com.apple.Preferences");
    uint64_t viewModel = r_responds(allocated, "initWithIdentifier:")
        ? r_msg2(allocated, "initWithIdentifier:", identifier, 0, 0, 0)
        : r_msg2(allocated, "init", 0, 0, 0, 0);
    if (identifier) r_release(identifier);
    if (!r_last_call_ok() || !r_is_objc_ptr(viewModel)) {
        if (errorOut) *errorOut = @"FLTopLevelViewModel couldn't be created.";
        return NO;
    }
    if (!r_responds(viewModel, "allPendingItems")) {
        if (errorOut) *errorOut = @"FLTopLevelViewModel doesn't list its items.";
        r_release(viewModel);
        return NO;
    }
    log_user("[NOTICE] asking the Settings top-level view model for pending items\n");
    uint64_t items = r_msg2_main_retained(viewModel, "allPendingItems");
    if (!r_is_objc_ptr(items)) {
        log_user("[NOTICE] allPendingItems returned no list (main_ok=%d)\n",
                 r_last_main_ok());
        if (errorOut) *errorOut = @"The Settings view model returned no list.";
        r_release(viewModel);
        return NO;
    }
    un_collect_items(items, @"Settings", logItems, updateItems, seen, totalOut, updateOut);
    r_release(items);
    r_release(viewModel);
    return YES;
}

static BOOL un_clear_client(uint64_t cls, NSString *client, NSString **errorOut)
{
    if (client.length == 0) {
        if (errorOut) *errorOut = @"An update notice has no client identifier.";
        return NO;
    }
    uint64_t clientString = r_nsstr_retained(client.UTF8String);
    uint64_t controller = un_new_controller(cls, clientString);
    if (!controller) {
        if (errorOut) *errorOut = @"The update follow-up controller couldn't be created.";
        if (clientString) r_release(clientString);
        return NO;
    }
    const char *method = "clearPendingFollowUpItems:";
    if (!r_responds(controller, method)) {
        if (errorOut) *errorOut = @"This iOS version doesn't expose a way to clear a follow-up.";
        r_release(controller);
        if (clientString) r_release(clientString);
        return NO;
    }
    uint64_t returned = r_msg2_main(controller, method, 0, 0, 0, 0);
    BOOL callOk = r_last_main_ok();
    BOOL ok = callOk && (returned & 1);
    log_user("[NOTICE] clear client=%s via %s: %s\n",
             client.UTF8String, method, ok ? "ok" : "failed");
    if (!ok && errorOut && !*errorOut)
        *errorOut = [NSString stringWithFormat:@"Clearing %@ failed.", client];
    r_release(controller);
    if (clientString) r_release(clientString);
    return ok;
}

static void un_clear_icon_badge(CYUpdateNoticeClearResult *result)
{
    uint64_t controllerClass = r_class("SBApplicationController");
    uint64_t controller = r_is_objc_ptr(controllerClass)
        ? r_msg2_main_retained(controllerClass, "sharedInstance") : 0;
    if (!r_is_objc_ptr(controller)) {
        result->settingsAppUnavailable = YES;
        log_user("[NOTICE] SBApplicationController is unavailable\n");
        return;
    }
    uint64_t bundle = r_nsstr_retained("com.apple.Preferences");
    uint64_t app = r_is_objc_ptr(controller) && r_responds(controller, "applicationWithBundleIdentifier:")
        ? r_msg2_main(controller, "applicationWithBundleIdentifier:", bundle, 0, 0, 0) : 0;
    if (bundle) r_release(bundle);
    if (!r_is_objc_ptr(app)) {
        result->settingsAppUnavailable = YES;
        log_user("[NOTICE] Settings application wasn't found in SpringBoard\n");
        r_release(controller);
        return;
    }

    uint64_t before = r_msg2(app, "badgeValue", 0, 0, 0, 0);
    result->iconBadgeWasSet = r_is_objc_ptr(before);
    if (!result->iconBadgeWasSet) {
        result->iconBadgeCleared = YES;
        r_release(controller);
        return;
    }

    (void)r_msg2_main(app, "setBadgeValue:", 0, 0, 0, 0);
    BOOL mainOk = r_last_main_ok();
    uint64_t after = r_msg2(app, "badgeValue", 0, 0, 0, 0);
    result->iconBadgeCleared = mainOk && !r_is_objc_ptr(after);
    log_user("[NOTICE] Settings icon badge: was set, cleared %d\n", result->iconBadgeCleared);
    r_release(controller);
}

// The Settings icon's "update available" badge is driven by the
// badgedForSoftwareUpdate preference, not by the CoreFollowUp list. Ask
// SpringBoard's own defaults object to clear it, even if our file/CFPreferences
// view can't see the value. The temporary defaults object is deliberately not
// released: on the A13 Legacy path releasing it faulted after the setter had
// already run. One tiny leak per action is preferable to an unexplained fault.
static BOOL un_reset_update_badge_preference(void)
{
    uint64_t cls = r_class("SBExternalSettingsDefaults");
    if (!r_is_objc_ptr(cls)) {
        log_user("[NOTICE] SBExternalSettingsDefaults is unavailable\n");
        return NO;
    }
    uint64_t allocated = r_msg2(cls, "alloc", 0, 0, 0, 0);
    uint64_t defaults = r_is_objc_ptr(allocated)
        ? r_msg2(allocated, "init", 0, 0, 0, 0) : 0;
    if (!r_is_objc_ptr(defaults)) {
        log_user("[NOTICE] SBExternalSettingsDefaults couldn't be created\n");
        return NO;
    }
    (void)r_msg2_main(defaults, "setBadgedForSoftwareUpdate:", 0, 0, 0, 0);
    BOOL ok = r_last_main_ok();
    log_user("[NOTICE] SpringBoard update-badge preference reset: %s\n", ok ? "ok" : "failed");
    return ok;
}

static void un_finish(CYUpdateNoticeClearResult *result)
{
    un_clear_icon_badge(result);
    result->badgeSwitchReset = un_reset_update_badge_preference();
    log_user("[NOTICE] update follow-ups: found %d, cleared %d, remaining %d; icon badge was %d, cleared %d\n",
             result->updateFollowUpsSeen, result->updateFollowUpsCleared,
             result->updateFollowUpsRemaining, result->iconBadgeWasSet, result->iconBadgeCleared);
}

BOOL cy_update_notice_clear_in_springboard(CYUpdateNoticeClearResult *result, NSString **error)
{
    CYUpdateNoticeClearResult local = {0};
    if (!result) result = &local;
    *result = local;

    uint64_t cls = un_controller_class();
    if (!r_is_objc_ptr(cls)) {
        result->queryFailed = YES;
        if (error) *error = @"CoreFollowUp isn't available in SpringBoard.";
        un_finish(result);
        return NO;
    }

    NSMutableArray *updateItems = [NSMutableArray array];
    NSMutableSet *seen = [NSMutableSet set];
    int total = 0, rawUpdates = 0;
    NSString *controllerError = nil, *viewModelError = nil;
    BOOL controllerOk = un_collect_controller(cls, YES, updateItems, seen, &total, &rawUpdates, &controllerError);
    BOOL viewModelOk = un_collect_view_model(YES, updateItems, seen, &total, &rawUpdates, &viewModelError);
    if (!controllerOk)
        log_user("[NOTICE] FLFollowUpController list failed: %s\n", controllerError.UTF8String ?: "unknown");
    if (!viewModelOk)
        log_user("[NOTICE] Settings view-model list failed: %s\n", viewModelError.UTF8String ?: "unknown");
    result->followUpsSeen = total;
    result->updateFollowUpsSeen = (int)updateItems.count;
    if (!controllerOk || !viewModelOk) {
        result->queryFailed = YES;
        result->updateFollowUpsRemaining = (int)updateItems.count;
        if (error) *error = !controllerOk
            ? (controllerError ?: @"The follow-up controller's list couldn't be read.")
            : (viewModelError ?: @"The Settings view model's list couldn't be read.");
        un_finish(result);
        return NO;
    }
    log_user("[NOTICE] update follow-ups found: %d (%d item(s) seen in both lists)\n",
             result->updateFollowUpsSeen, result->followUpsSeen);

    NSString *clearError = nil;
    int attempts = 0;
    NSArray *pendingItems = updateItems;
    while (pendingItems.count > 0 && attempts++ < 3) {
        NSMutableSet *clients = [NSMutableSet set];
        for (NSDictionary *item in pendingItems) {
            NSString *client = item[@"client"];
            if (client.length) [clients addObject:client];
            else log_user("[NOTICE] update item without a client: uid=%s title=%s\n",
                          [item[@"uid"] UTF8String] ?: "(none)",
                          [item[@"title"] UTF8String] ?: "(none)");
        }
        for (NSString *client in clients)
            (void)un_clear_client(cls, client, &clearError);

        updateItems = [NSMutableArray array];
        seen = [NSMutableSet set];
        total = 0; rawUpdates = 0;
        controllerError = nil; viewModelError = nil;
        controllerOk = un_collect_controller(cls, NO, updateItems, seen, &total, &rawUpdates, &controllerError);
        viewModelOk = un_collect_view_model(NO, updateItems, seen, &total, &rawUpdates, &viewModelError);
        if (!controllerOk || !viewModelOk) {
            result->queryFailed = YES;
            result->updateFollowUpsRemaining = (int)pendingItems.count;
            if (error) *error = !controllerOk
                ? (controllerError ?: @"The follow-up controller's list couldn't be read.")
                : (viewModelError ?: @"The Settings view model's list couldn't be read.");
            un_finish(result);
            return NO;
        }
        pendingItems = updateItems;
    }

    result->updateFollowUpsRemaining = (int)updateItems.count;
    result->updateFollowUpsCleared = result->updateFollowUpsSeen - result->updateFollowUpsRemaining;
    if (result->updateFollowUpsCleared < 0) result->updateFollowUpsCleared = 0;

    if (result->updateFollowUpsRemaining != 0) {
        if (error) *error = [NSString stringWithFormat:
            @"%d update notice%s couldn't be removed.",
            result->updateFollowUpsRemaining, result->updateFollowUpsRemaining == 1 ? "" : "s"];
        un_finish(result);
        return NO;
    }
    un_finish(result);
    return YES;
}
