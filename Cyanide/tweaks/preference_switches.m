//
//  preference_switches.m
//  Cyanide
//
//  SpringBoard reads these like SBMinimumLockscreenIdleTime (lock_duration.m):
//  its own file first, then the global settings. iOS 27.2.1 refuses changes to
//  its own file, so they go into the global one on every version. sharingd reads
//  the AirDrop value from its own domain (checked in the 24B156 firmware).
//

#import "preference_switches.h"
#import "update_blocker.h"
#import "../kexploit/terminus_sbx.h"
#import "../utils/file_access.h"
#include <dlfcn.h>
#include <notify.h>
#include <unistd.h>

extern void log_user(const char *fmt, ...);

#ifndef CY_SWITCH_FOLDER
#define CY_SWITCH_FOLDER @"/private/var/mobile/Library/Preferences"
#endif

NSString * const kCYSwitchNoParallax        = @"SBDisableParallax";
NSString * const kCYSwitchNoAirDropLimit    = @"OverrideTimeLimitEveryoneMode";
NSString * const kCYSwitchNoDockHighlight   = @"SBDisableDockSpecular";
NSString * const kCYSwitchNoFolderHighlight = @"SBDisableFolderSpecular";
NSString * const kCYSwitchNoWidgetHighlight = @"SBDisableWidgetSpecular";
NSString * const kCYSwitchNoGlassShadows    = @"SBExcludeAllClearGlassShadows";
NSString * const kCYSwitchNoGlassDock       = @"SBDisableGlassDock";
NSString * const kCYSwitchNoGlassLockScreen = @"SBDisallowGlassLockScreen";

// { file name: { key: value before Cyanide's first change } }
static NSString * const kSWOriginals = @"PreferenceSwitchOriginals";

static NSString *sw_name(CYSwitchFile file)
{
    return file == CYSwitchFileSharing ? @"com.apple.sharingd.plist" : @".GlobalPreferences.plist";
}

static NSString *sw_path(NSString *name)
{
    return [CY_SWITCH_FOLDER stringByAppendingPathComponent:name];
}

static BOOL sw_accessible(void)
{
    return access(CY_SWITCH_FOLDER.fileSystemRepresentation, R_OK | W_OK | X_OK) == 0;
}

static void sw_get_access(void)
{
    if (sw_accessible()) return;
    (void)file_access_ensure(nil);
    (void)file_access_ensure_path(CY_SWITCH_FOLDER);
    if (!sw_accessible()) (void)terminus_sbx_escape(nil);
}

// @{} if there is no such file, nil if it can't be read.
static NSDictionary *sw_load(NSString *name)
{
    NSError *error = nil;
    NSData *data = [NSData dataWithContentsOfFile:sw_path(name) options:0 error:&error];
    if (!data) {
        BOOL missing = [error.domain isEqualToString:NSCocoaErrorDomain] && error.code == NSFileReadNoSuchFileError;
        return missing && sw_accessible() ? @{} : nil;
    }
    id plist = [NSPropertyListSerialization propertyListWithData:data options:0 format:nil error:nil];
    return [plist isKindOfClass:NSDictionary.class] ? plist : nil;
}

static BOOL sw_is_on(id value)
{
    return [value respondsToSelector:@selector(boolValue)] && [value boolValue];
}

// SpringBoard's own file wins over the global one. Cyanide never writes these
// there, but other tools may have.
static NSDictionary *sw_load_own(CYSwitchFile file)
{
    return file == CYSwitchFileGlobal ? sw_load(@"com.apple.springboard.plist") ?: @{} : @{};
}

NSDictionary<NSString *, NSNumber *> *cy_switches_read(CYSwitchFile file, NSArray<NSString *> *keys)
{
    sw_get_access();
    NSDictionary *plist = sw_load(sw_name(file)), *own = sw_load_own(file);
    if (!plist) return nil;
    NSMutableDictionary *result = [NSMutableDictionary dictionary];
    for (NSString *key in keys) result[key] = @(sw_is_on(own[key] ?: plist[key]));
    return result;
}

// The settings service keeps files in memory. This makes it save what it has
// and read the file again.
static void sw_reload(CYSwitchFile file)
{
#ifndef CY_SWITCH_TEST   // would touch the Mac's own settings
    void (*flush)(CFStringRef, CFStringRef) = dlsym(RTLD_DEFAULT, "_CFPreferencesFlushCachesForIdentifier");
    if (flush) flush(file == CYSwitchFileSharing ? CFSTR("com.apple.sharingd") : kCFPreferencesAnyApplication,
                     kCFPreferencesCurrentUser);
    else log_user("[SWITCH] The settings service can't be told to reload.\n");
#endif
}

// Another tool's value in SpringBoard's own file that says the opposite.
static BOOL sw_clear_own(NSString *key, BOOL wanted)
{
    NSString *name = @"com.apple.springboard.plist";
    NSString *domain = sw_path(name).stringByDeletingPathExtension;   // kept: a bridged temporary may be freed at once
    CFPreferencesSetValue((__bridge CFStringRef)key, NULL, (__bridge CFStringRef)domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    BOOL synced = CFPreferencesSynchronize((__bridge CFStringRef)domain, kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    for (int i = 0; i < (synced ? 20 : 4); i++) {
        id now = sw_load(name)[key];
        if (!now || sw_is_on(now) == wanted) return YES;
        usleep(250000);
    }
    log_user("[SWITCH] SpringBoard's own settings have another value for %s, from another tool. iOS did not let Cyanide change it.\n",
             key.UTF8String);
    return NO;
}

static BOOL sw_write(CYSwitchFile file, NSDictionary<NSString *, NSNumber *> *changes)
{
    NSString *name = sw_name(file);
    sw_reload(file);
    NSDictionary *plist = sw_load(name);
    if (!plist) {
        log_user("[SWITCH] %s can't be read.\n", name.UTF8String);
        return NO;
    }
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSMutableDictionary *all = [[d dictionaryForKey:kSWOriginals] ?: @{} mutableCopy];
    NSMutableDictionary *originals = [all[name] ?: @{} mutableCopy];
    NSMutableDictionary *edits = [NSMutableDictionary dictionary];
    for (NSString *key in changes) {
        BOOL on = changes[key].boolValue;
        if (sw_is_on(plist[key]) == on) continue;   // also leaves an explicit "off" alone
        if (on && plist[key]) originals[key] = plist[key];
        edits[key] = on ? @YES : originals[key] ?: NSNull.null;
    }
    if (edits.count) {
        // Saved before the change: a crash in between must not lose them.
        all[name] = originals;
        [d setObject:all forKey:kSWOriginals];
        [d synchronize];
        if (!cy_preference_file_change(sw_path(name), edits)) return NO;
        sw_reload(file);
        usleep(1000000);   // still there once the service had time to write?
    }
    BOOL ok = YES;
    NSDictionary *now = sw_load(name);
    for (NSString *key in changes) ok = ok && now && sw_is_on(now[key]) == changes[key].boolValue;
    if (ok) {
        for (NSString *key in changes) if (!changes[key].boolValue) [originals removeObjectForKey:key];
        all[name] = originals.count ? originals : nil;
        [d setObject:all forKey:kSWOriginals];
        [d synchronize];
    } else {
        log_user("[SWITCH] iOS put the old settings back.\n");
    }
    return ok;
}

BOOL cy_switches_set(CYSwitchFile file, NSDictionary<NSString *, NSNumber *> *changes)
{
    sw_get_access();
    // File access is normally enough; root access is the fallback if there is any.
    BOOL ok = sw_write(file, changes) ||
              (!terminus_sbx_is_escaped() && terminus_sbx_escape(nil) && sw_write(file, changes));
    NSDictionary *own = sw_load_own(file);
    for (NSString *key in changes)
        if (ok && own[key] && sw_is_on(own[key]) != changes[key].boolValue) ok = sw_clear_own(key, changes[key].boolValue);
    if (ok && file == CYSwitchFileSharing) (void)notify_post("com.apple.Sharing.prefsChanged");
    log_user("[SWITCH] %s: %s\n", sw_name(file).UTF8String, ok ? "saved" : "not saved");
    return ok;
}
