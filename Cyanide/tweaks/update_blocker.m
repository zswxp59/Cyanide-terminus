//
//  update_blocker.m
//  Cyanide
//

#import "update_blocker.h"
#import "file_protection.h"
#import "../LogTextView.h"
#import "../kexploit/terminus_sbx.h"
#import "../kexploit/vnode.h"
#import <CoreFoundation/CoreFoundation.h>
#import <sys/clonefile.h>
#import <sys/stat.h>
#include <unistd.h>

static NSString * const kUBInvalid = @"null";
static NSString * const kUBAudience = @"MobileAssetAssetAudience";
static NSString * const kUBBackupKey = @"UpdateBlockerBackup";
static NSString * const kUBFolderKey = @"UpdateBlockerPendingFolder";
static const int kUBClassD = 4;   // readable before the first unlock

static NSArray<NSString *> *ub_address_keys(void)
{
    return @[ @"MobileAssetServerURL-com.apple.MobileAsset.SoftwareUpdate",
              @"MobileAssetServerURL-com.apple.MobileAsset.MobileSoftwareUpdate.UpdateBrain",
              @"MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdate",
              @"MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdateBrain" ];
}

static NSArray<NSString *> *ub_all_keys(void)
{
    return [ub_address_keys() arrayByAddingObject:kUBAudience];
}

NSArray<NSString *> *cy_update_block_files(void)
{
    return @[ @"/private/var/mobile/Library/Preferences/com.apple.MobileAsset.plist",
              @"/private/var/Managed Preferences/mobile/com.apple.MobileAsset.plist" ];
}

NSDictionary *cy_update_block_plist(NSDictionary *plist, NSDictionary *originals, CYUpdateBlock level)
{
    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithDictionary:plist ?: @{}];
    for (NSString *key in ub_all_keys()) {
        // Only the block's own value is taken back: iOS or a profile may have
        // set another one since.
        if ([result[key] isEqual:kUBInvalid]) result[key] = originals[key];
    }
    if (level >= CYUpdateBlockAddresses)
        for (NSString *key in ub_address_keys()) result[key] = kUBInvalid;
    if (level >= CYUpdateBlockAudience) result[kUBAudience] = kUBInvalid;
    return result;
}

CYUpdateBlock cy_update_block_level_of(NSDictionary *plist)
{
    for (NSString *key in ub_address_keys())
        if (![plist[key] isEqual:kUBInvalid]) return CYUpdateBlockOff;
    return [plist[kUBAudience] isEqual:kUBInvalid] ? CYUpdateBlockAudience : CYUpdateBlockAddresses;
}

// The file's contents, @{} if there is no file, nil if it can't be read.
static NSDictionary *ub_read(NSString *path, BOOL *existed)
{
    if (existed) *existed = NO;
    struct stat st = {0};
    if (lstat(path.fileSystemRepresentation, &st) != 0) return errno == ENOENT ? @{} : nil;
    if (!S_ISREG(st.st_mode)) return nil;
    if (existed) *existed = YES;
    NSData *data = [NSData dataWithContentsOfFile:path];
    if (!data) return nil;
    id plist = [NSPropertyListSerialization propertyListWithData:data options:0 format:nil error:nil];
    return [plist isKindOfClass:NSDictionary.class] ? plist : nil;
}

CYUpdateBlock cy_update_block_read_file(NSString *path)
{
    NSDictionary *plist = ub_read(path, NULL);
    return plist ? cy_update_block_level_of(plist) : CYUpdateBlockUnreadable;
}

NSDictionary<NSString *, id> *cy_update_block_other_settings(NSString *path)
{
    NSMutableDictionary *others = [NSMutableDictionary dictionary];
    NSDictionary *plist = ub_read(path, NULL);
    // Without a backup of this file, Cyanide hasn't changed it.
    BOOL ours = [NSUserDefaults.standardUserDefaults dictionaryForKey:kUBBackupKey][path] != nil;
    for (NSString *key in plist) {
        if (![key hasPrefix:@"MobileAssetServerURL"] && ![key hasPrefix:kUBAudience] &&
            ![key hasPrefix:@"MobileAssetSUAllow"]) continue;
        if (ours && [plist[key] isEqual:kUBInvalid]) continue;
        others[key] = plist[key];
    }
    return others;
}

#pragma mark - Folder access

// Puts back a folder's mode, also after a crash in between.
static BOOL ub_restore_folder(void)
{
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    NSDictionary *saved = [d dictionaryForKey:kUBFolderKey];
    if (!saved) return YES;
    const char *folder = [saved[@"path"] fileSystemRepresentation];
    mode_t mode = (mode_t)[saved[@"mode"] unsignedIntValue];
    struct stat st = {0};
    BOOL ok = lstat(folder, &st) == 0 && S_ISDIR(st.st_mode) && st.st_ino == [saved[@"inode"] unsignedLongLongValue];
    if (ok && st.st_mode != mode) {
        (void)vnode_apfs_chmod(folder, mode);
        ok = lstat(folder, &st) == 0 && st.st_mode == mode;
    }
    if (!ok) {
        log_user("[UPDATES] could not put back the permissions of %s; retried next time\n", folder);
        return NO;
    }
    [d removeObjectForKey:kUBFolderKey];
    [d synchronize];
    return YES;
}

static BOOL ub_open_folder(NSString *folder)
{
    const char *path = folder.fileSystemRepresentation;
    if (access(path, R_OK | W_OK | X_OK) == 0) return YES;
    struct stat st = {0};
    if (lstat(path, &st) != 0 || !S_ISDIR(st.st_mode)) return NO;
    NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
    [d setObject:@{ @"path": folder, @"mode": @((unsigned)st.st_mode), @"inode": @(st.st_ino) } forKey:kUBFolderKey];
    [d synchronize];
    (void)vnode_apfs_chmod(path, (st.st_mode | 0777) & ~S_ISVTX);
    return access(path, R_OK | W_OK | X_OK) == 0;
}

#pragma mark - Writing

// An empty file at `temp` that iOS can read before the first unlock. The kernel
// may give a new file of an app a stricter class; a clone keeps its source's.
static int ub_create_temp(NSString *temp, NSString *target, BOOL existed)
{
    const char *path = temp.fileSystemRepresentation;
    unlink(path);
    NSString *folder = target.stringByDeletingLastPathComponent;
    int wanted = existed ? cy_protection_class_of(target.fileSystemRepresentation) : kUBClassD;
    NSMutableArray<NSString *> *sources = [NSMutableArray array];
    if (existed) {
        [sources addObject:target];
    } else {
        int fd = open_dprotected_np(path, O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC, wanted, 0, 0644);
        if (fd >= 0 && fcntl(fd, F_GETPROTECTIONCLASS) == wanted) return fd;
        if (fd >= 0) { close(fd); unlink(path); }
    }
    // Also for an existing file whose own clone iOS won't let us write.
    for (NSString *name in [NSFileManager.defaultManager contentsOfDirectoryAtPath:folder error:nil])
        if ([name.pathExtension isEqualToString:@"plist"] && ![name isEqualToString:target.lastPathComponent])
            [sources addObject:[folder stringByAppendingPathComponent:name]];
    for (NSString *source in sources) {
        if (cy_protection_class_of(source.fileSystemRepresentation) != wanted) continue;
        if (clonefile(source.fileSystemRepresentation, path, CLONE_NOFOLLOW) != 0) {
            if ([source isEqualToString:target]) log_user("[UPDATES] could not clone %s (errno %d)\n", source.fileSystemRepresentation, errno);
            continue;
        }
        (void)chmod(path, 0600);
        int fd = open(path, O_RDWR | O_CLOEXEC | O_NOFOLLOW);
        if (fd >= 0 && ftruncate(fd, 0) == 0) return fd;
        if ([source isEqualToString:target]) log_user("[UPDATES] the clone of %s can't be written (errno %d)\n", source.fileSystemRepresentation, errno);
        if (fd >= 0) close(fd);
        unlink(path);
    }
    if (existed) return -1;   // never swap in a copy iOS could read less often
    int fd = open(path, O_RDWR | O_CREAT | O_EXCL | O_CLOEXEC, 0644);
    if (fd >= 0) log_user("[UPDATES] note: %s is only readable after the first unlock (class %d)\n",
                          target.fileSystemRepresentation, fcntl(fd, F_GETPROTECTIONCLASS));
    return fd;
}

static BOOL ub_write(NSString *path, NSDictionary *plist, BOOL existed)
{
    NSData *data = [NSPropertyListSerialization dataWithPropertyList:plist format:NSPropertyListBinaryFormat_v1_0
                                                            options:0 error:nil];
    if (!data.length) return NO;
    struct stat old = {0};
    if (existed && lstat(path.fileSystemRepresentation, &old) != 0) return NO;
    // Not named after the file: iOS 27.2.1 refuses any new file whose name starts
    // with com.apple.springboard.plist, but allows others in the same folder.
    NSString *temp = [path.stringByDeletingLastPathComponent stringByAppendingPathComponent:@"cyanide-settings.tmp"];
    int fd = ub_create_temp(temp, path, existed);
    if (fd < 0) {
        log_user("[UPDATES] could not create a file next to %s (errno %d)\n", path.fileSystemRepresentation, errno);
        return NO;
    }
    const char *tmp = temp.fileSystemRepresentation;
    BOOL ok = write(fd, data.bytes, data.length) == (ssize_t)data.length &&
              fchmod(fd, existed ? (old.st_mode & 07777) : 0644) == 0 && fsync(fd) == 0;
    close(fd);
    struct stat now = {0};
    if (ok && existed && lstat(tmp, &now) == 0 && (now.st_uid != old.st_uid || now.st_gid != old.st_gid)) {
        (void)vnode_apfs_chown(tmp, old.st_uid, old.st_gid);
        ok = lstat(tmp, &now) == 0 && now.st_uid == old.st_uid && now.st_gid == old.st_gid;
    }
    if (ok && rename(tmp, path.fileSystemRepresentation) != 0) {
        log_user("[UPDATES] the edited copy is ready, but iOS refused to swap it in (errno %d)\n", errno);
        ok = NO;
    }
    if (!ok) {
        log_user("[UPDATES] writing %s failed (errno %d)\n", path.fileSystemRepresentation, errno);
        unlink(tmp);
        return NO;
    }
    return [ub_read(path, NULL) isEqualToDictionary:plist];
}

typedef NSDictionary *(^UBChange)(NSDictionary *plist, NSDictionary *originals);

// Changes one file with `change`. Unless `undo`, the values it has for `keys` are
// saved before the first change; those equal to `ours` are Cyanide's own.
static BOOL ub_change_file(NSString *path, BOOL undo, NSArray<NSString *> *keys, id ours, UBChange change)
{
    NSString *folder = path.stringByDeletingLastPathComponent;
    if (!ub_open_folder(folder)) {
        log_user("[UPDATES] no write access to %s (errno %d)\n", folder.fileSystemRepresentation, errno);
        (void)ub_restore_folder();
        return NO;
    }
    BOOL existed = NO, ok = NO;
    NSDictionary *plist = ub_read(path, &existed);
    if (!plist) {
        log_user("[UPDATES] %s can't be read; left alone\n", path.fileSystemRepresentation);
    } else {
        NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
        NSMutableDictionary *backups = [[d dictionaryForKey:kUBBackupKey] ?: @{} mutableCopy];
        if (!undo && !backups[path]) {
            // Saved before the first change, and kept until Off.
            NSMutableDictionary *values = [NSMutableDictionary dictionary];
            for (NSString *key in keys)
                if (plist[key] && ![plist[key] isEqual:ours]) values[key] = plist[key];
            backups[path] = @{ @"existed": @(existed), @"values": values };
            [d setObject:backups forKey:kUBBackupKey];
            [d synchronize];
        }
        NSDictionary *backup = backups[path];
        NSDictionary *result = change(plist, backup[@"values"]);
        if ([result isEqualToDictionary:plist]) ok = YES;
        else if (!result.count && backup && ![backup[@"existed"] boolValue])
            ok = unlink(path.fileSystemRepresentation) == 0;
        else ok = ub_write(path, result, existed);
        if (ok && undo && backup) {
            [backups removeObjectForKey:path];
            [d setObject:backups forKey:kUBBackupKey];
            [d synchronize];
        }
        log_user("[UPDATES] %s: %s, %s\n", path.fileSystemRepresentation, undo ? "undo" : "set", ok ? "ok" : "failed");
    }
    return ub_restore_folder() && ok;
}

static BOOL ub_set_file(NSString *path, CYUpdateBlock level)
{
    return ub_change_file(path, level == CYUpdateBlockOff, ub_all_keys(), kUBInvalid,
                          ^NSDictionary *(NSDictionary *plist, NSDictionary *originals) {
        return cy_update_block_plist(plist, originals, level);
    });
}

BOOL cy_update_block_set(CYUpdateBlock level, NSString **error)
{
    NSString *reason = nil;
    if (!terminus_sbx_escape(&reason)) {
        if (error) *error = reason ?: @"Root file access isn't available.";
        return NO;
    }
    if (!ub_restore_folder()) {
        if (error) *error = @"An earlier change isn't cleaned up yet. Restart, then try again.";
        return NO;
    }
    BOOL ok = YES;
    for (NSString *path in cy_update_block_files()) {
        if (ub_set_file(path, level)) continue;
        ok = NO;
        if (level != CYUpdateBlockOff) break;   // Off still tries the other file
    }
    if (ok) return YES;
    if (level != CYUpdateBlockOff)
        for (NSString *path in cy_update_block_files()) (void)ub_set_file(path, CYUpdateBlockOff);
    if (error) *error = level == CYUpdateBlockOff ? @"Not everything could be put back. Check the log."
                                                  : @"The settings could not be written, so the change was undone. Check the log.";
    return NO;
}

BOOL cy_update_block_likely_active(void)
{
    NSDictionary *backups = [NSUserDefaults.standardUserDefaults dictionaryForKey:kUBBackupKey];
    if (![backups isKindOfClass:NSDictionary.class]) return NO;
    for (NSString *path in cy_update_block_files())
        if (![backups[path] isKindOfClass:NSDictionary.class]) return NO;
    return YES;
}

BOOL cy_update_block_effective_active(void)
{
    if (!terminus_sbx_escape(nil)) return NO;
    NSArray<NSString *> *files = cy_update_block_files();
    return cy_update_block_read_file(files[0]) == CYUpdateBlockAudience &&
           cy_update_block_read_file(files[1]) == CYUpdateBlockAudience;
}

#pragma mark - Update message and badge

static NSString * const kUBServicePlist = @"/private/var/mobile/Library/Preferences/com.apple.softwareupdateservicesd.plist";
static NSString * const kUBNoFollowUps = @"SUDisableFollowUps";
static NSString * const kUBPreferencesPlist = @"/private/var/mobile/Library/Preferences/com.apple.Preferences.plist";
static NSString * const kUBPreferencesDomain = @"com.apple.Preferences";
static NSString * const kUBBadgeKey = @"kBadgedForSoftwareUpdateKey";
static NSString * const kUBBadgeJumpOnceKey = @"kBadgedForSoftwareUpdateJumpOnceKey";

extern void _CFPreferencesSetValueWithContainer(CFStringRef key, CFPropertyListRef value, CFStringRef domain,
                                                CFStringRef user, CFStringRef host, CFStringRef container) __attribute__((weak_import));
extern Boolean _CFPreferencesSynchronizeWithContainer(CFStringRef domain, CFStringRef user, CFStringRef host,
                                                      CFStringRef container) __attribute__((weak_import));

BOOL cy_update_notices_hidden(void)
{
    return [ub_read(kUBServicePlist, NULL)[kUBNoFollowUps] isEqual:@YES];
}

BOOL cy_update_notices_set_hidden(BOOL hidden, NSString **error)
{
    if (!terminus_sbx_escape(error) || !ub_restore_folder()) return NO;
    BOOL ok = ub_change_file(kUBServicePlist, !hidden, @[ kUBNoFollowUps ], @YES,
                             ^NSDictionary *(NSDictionary *plist, NSDictionary *originals) {
        NSMutableDictionary *result = [plist mutableCopy];
        if (hidden) result[kUBNoFollowUps] = @YES;
        // Only take back what Cyanide set: `originals` is nil without a backup.
        else if (originals && [result[kUBNoFollowUps] isEqual:@YES]) result[kUBNoFollowUps] = originals[kUBNoFollowUps];
        return result;
    });
    if (!ok && error) *error = hidden ? @"New update messages could not be turned off. The block itself is not affected."
                                      : @"New update messages could not be allowed again.";
    return ok;
}

BOOL cy_preference_file_set(NSString *path, NSString *key, id value)
{
    if (!terminus_sbx_escape(nil) || !ub_restore_folder()) return NO;
    return ub_change_file(path, value == nil, @[ key ], nil, ^NSDictionary *(NSDictionary *plist, NSDictionary *originals) {
        NSMutableDictionary *result = [plist mutableCopy];
        // `originals` is nil when Cyanide hasn't changed this file.
        if (value || originals) result[key] = value ?: originals[key];
        return result;
    });
}

BOOL cy_preference_file_change(NSString *path, NSDictionary<NSString *, id> *changes)
{
    // Without root, only a folder that is writable as it is.
    BOOL root = terminus_sbx_is_escaped();
    NSString *folder = path.stringByDeletingLastPathComponent;
    if (!root && access(folder.fileSystemRepresentation, R_OK | W_OK | X_OK) != 0) return NO;
    if (root && (!ub_restore_folder() || !ub_open_folder(folder))) { (void)ub_restore_folder(); return NO; }
    BOOL existed = NO, ok = NO;
    NSDictionary *plist = ub_read(path, &existed);
    if (plist) {
        NSMutableDictionary *result = [plist mutableCopy];
        for (NSString *key in changes) result[key] = changes[key] == NSNull.null ? nil : changes[key];
        ok = [result isEqualToDictionary:plist] || ub_write(path, result, existed);
    }
    log_user("[UPDATES] %s: change %s\n", path.fileSystemRepresentation, ok ? "ok" : "failed");
    return (!root || ub_restore_folder()) && ok;
}

BOOL cy_update_notice_is_update_client(NSString *clientIdentifier)
{
    NSString *lower = clientIdentifier.lowercaseString;
    // SoftwareUpdateServices, SoftwareUpdateServicesUI and softwareupdated all
    // use this prefix for their follow-up clients. Other tools' follow-ups
    // don't, so they are left alone.
    return [lower hasPrefix:@"com.apple.softwareupdate"];
}

static BOOL ub_cf_bool(NSString *key, BOOL *found)
{
    if (found) *found = NO;
    CFPropertyListRef value = CFPreferencesCopyValue((__bridge CFStringRef)key,
        (__bridge CFStringRef)kUBPreferencesDomain,
        kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    if (!value) return NO;
    if (found) *found = YES;
    BOOL result = NO;
    if (CFGetTypeID(value) == CFBooleanGetTypeID()) {
        result = CFBooleanGetValue((CFBooleanRef)value);
    } else if (CFGetTypeID(value) == CFNumberGetTypeID()) {
        int number = 0;
        if (CFNumberGetValue((CFNumberRef)value, kCFNumberIntType, &number)) result = number != 0;
    }
    CFRelease(value);
    return result;
}

static BOOL ub_badge_file(NSDictionary **plistOut, BOOL *mainKey, BOOL *jumpKey)
{
    NSDictionary *plist = ub_read(kUBPreferencesPlist, NULL);
    if (plistOut) *plistOut = plist;
    if (mainKey) *mainKey = plist ? [plist[kUBBadgeKey] boolValue] : NO;
    if (jumpKey) *jumpKey = plist ? [plist[kUBBadgeJumpOnceKey] boolValue] : NO;
    return plist != nil;
}

static BOOL ub_badge_cache_clear(void)
{
    for (NSString *key in @[ kUBBadgeKey, kUBBadgeJumpOnceKey ])
        CFPreferencesSetValue((__bridge CFStringRef)key, kCFBooleanFalse,
                              (__bridge CFStringRef)kUBPreferencesDomain,
                              kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    Boolean synced = CFPreferencesSynchronize((__bridge CFStringRef)kUBPreferencesDomain,
                                              kCFPreferencesCurrentUser, kCFPreferencesAnyHost);
    if (ub_cf_bool(kUBBadgeKey, NULL) || ub_cf_bool(kUBBadgeJumpOnceKey, NULL)) {
        if (_CFPreferencesSetValueWithContainer && _CFPreferencesSynchronizeWithContainer) {
            for (NSString *key in @[ kUBBadgeKey, kUBBadgeJumpOnceKey ])
                _CFPreferencesSetValueWithContainer((__bridge CFStringRef)key, kCFBooleanFalse,
                                                    (__bridge CFStringRef)kUBPreferencesDomain,
                                                    kCFPreferencesCurrentUser, kCFPreferencesAnyHost,
                                                    CFSTR("/private/var/mobile"));
            synced = _CFPreferencesSynchronizeWithContainer((__bridge CFStringRef)kUBPreferencesDomain,
                                                            kCFPreferencesCurrentUser, kCFPreferencesAnyHost,
                                                            CFSTR("/private/var/mobile"));
        }
    }
    printf("[NOTICE] badge preference through cfprefsd: accepted=%d\n", synced ? 1 : 0);
    return !(ub_cf_bool(kUBBadgeKey, NULL) || ub_cf_bool(kUBBadgeJumpOnceKey, NULL));
}

BOOL cy_update_notice_badge_clear(BOOL *wasSet, BOOL *cleared, NSString **error)
{
    if (wasSet) *wasSet = NO;
    if (cleared) *cleared = NO;
    (void)terminus_sbx_escape(nil);

    BOOL fileMain = NO, fileJump = NO;
    BOOL fileReadable = ub_badge_file(NULL, &fileMain, &fileJump);
    BOOL cacheMainFound = NO, cacheJumpFound = NO;
    BOOL cacheMain = ub_cf_bool(kUBBadgeKey, &cacheMainFound);
    BOOL cacheJump = ub_cf_bool(kUBBadgeJumpOnceKey, &cacheJumpFound);
    BOOL set = fileMain || fileJump || cacheMain || cacheJump;
    if (wasSet) *wasSet = set;
    printf("[NOTICE] badge preference before: file %s main=%d jump=%d; "
           "cfprefsd main=%d%s jump=%d%s\n",
           fileReadable ? "readable" : "unreadable", fileMain, fileJump,
           cacheMain, cacheMainFound ? "" : "(absent)", cacheJump, cacheJumpFound ? "" : "(absent)");
    if (!set) {
        if (cleared) *cleared = YES;
        return YES;
    }

    BOOL cacheCleared = ub_badge_cache_clear();
    if (!cacheCleared) {
        if (error) *error = @"The settings service kept the Settings badge value.";
        return NO;
    }

    // cfprefsd writes the file a moment after accepting the value. Give it a
    // chance, then make sure the file agrees as well.
    BOOL fileMainNow = NO, fileJumpNow = NO;
    for (int i = 0; i < 8; i++) {
        if (ub_badge_file(NULL, &fileMainNow, &fileJumpNow) && !fileMainNow && !fileJumpNow) break;
        usleep(250000);
    }
    if (fileMainNow || fileJumpNow) {
        BOOL wrote = cy_preference_file_change(kUBPreferencesPlist,
            @{ kUBBadgeKey: @NO, kUBBadgeJumpOnceKey: @NO });
        BOOL afterMain = NO, afterJump = NO;
        ub_badge_file(NULL, &afterMain, &afterJump);
        printf("[NOTICE] badge preference file edit: %s, still main=%d jump=%d\n",
               wrote ? "ok" : "failed", afterMain, afterJump);
        if (afterMain || afterJump) {
            if (error) *error = @"The Settings badge file couldn't be cleared.";
            return NO;
        }
    }
    if (cleared) *cleared = YES;
    printf("[NOTICE] badge preference cleared\n");
    return YES;
}

BOOL cy_update_notice_badge_state(void)
{
    (void)terminus_sbx_escape(nil);
    BOOL fileMain = NO, fileJump = NO;
    BOOL fileReadable = ub_badge_file(NULL, &fileMain, &fileJump);
    BOOL cacheMainFound = NO, cacheJumpFound = NO;
    BOOL cacheMain = ub_cf_bool(kUBBadgeKey, &cacheMainFound);
    BOOL cacheJump = ub_cf_bool(kUBBadgeJumpOnceKey, &cacheJumpFound);
    BOOL set = fileMain || fileJump || cacheMain || cacheJump;
    printf("[NOTICE] badge preference before action: file %s main=%d jump=%d; "
           "cfprefsd main=%d%s jump=%d%s -> %s\n",
           fileReadable ? "readable" : "unreadable", fileMain, fileJump,
           cacheMain, cacheMainFound ? "" : "(absent)", cacheJump,
           cacheJumpFound ? "" : "(absent)", set ? "set" : "clear");
    return set;
}
