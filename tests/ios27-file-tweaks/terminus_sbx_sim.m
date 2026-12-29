//
//  terminus_sbx_sim.m
//  Host (macOS arm64) simulation test for Cyanide/kexploit/terminus_sbx.m.
//
//  Models kernel memory as a byte array at fake addresses in
//  [0xffffff8000000000, +4MB) and libsandbox's extension set, token issuing,
//  consuming, and releasing on top of that array. Compiles the real
//  terminus_sbx.m against these stubs; never touches real kernel memory and
//  keeps all preferences in an in-memory NSUserDefaults replacement.
//

#import <Foundation/Foundation.h>
#include <assert.h>
#include <fcntl.h>
#include <objc/runtime.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include "../../Cyanide/utils/sandbox.h"
#import "../../Cyanide/kexploit/terminus_sbx.h"

static const uint64_t KBASE = 0xffffff8000000000ULL;
static const size_t KSIZE = 4 * 1024 * 1024;
static uint8_t *gKMem = NULL;
static uint64_t KADDR(uint64_t off) { return KBASE + off; }

bool gIsPACSupported = false;
bool gKernelUsesMTE = false;

uint32_t off_proc_p_list_le_next = 0x0;
uint32_t off_proc_p_proc_ro = 0x18;
uint32_t off_proc_p_pid = 0x60;
uint32_t off_proc_ro_p_ucred = 0x30;
uint32_t off_ucred_cr_label = 0x78;
uint32_t off_label_l_perpolicy_sandbox = 0x10;
uint32_t off_proc_p_fd = 0xd0;
uint32_t off_filedesc_fd_ofiles = 0x28;
uint32_t off_fileproc_fp_glob = 0x10;
uint32_t off_fileglob_fg_data = 0x38;
uint32_t off_vnode_v_data = 0xe0;
uint32_t off_vnode_v_ncchildren_tqh_first = 0x30;
uint32_t off_namecache_nc_vp = 0x50;
uint32_t off_namecache_nc_child_tqe_next = 0x10;

static uint64_t gSelfProcAddr;
static BOOL gFakeKRWReady = YES;
static BOOL gSimForceWriteFail = NO;
static BOOL gSimDenySandboxCheck = NO;
static NSUInteger gKWriteCalls = 0;
static NSUInteger gKReadCalls = 0;
static uint64_t gLastWriteAddr = 0;
static size_t gLastWriteSize = 0;
static NSMutableArray<NSNumber *> *gReleasedRecords = nil;

void log_user(const char *fmt, ...)
{
    va_list ap;
    va_start(ap, fmt);
    vfprintf(stderr, fmt, ap);
    va_end(ap);
}

bool is_kaddr_valid(uint64_t addr)
{
    return addr >= KBASE && addr < KBASE + KSIZE;
}

static BOOL KRangeOK(uint64_t addr, size_t size)
{
    return addr >= KBASE && (uint64_t)(addr - KBASE) + size <= (uint64_t)KSIZE;
}

static void KPut64(uint64_t addr, uint64_t value)
{
    assert(KRangeOK(addr, 8));
    memcpy(gKMem + (addr - KBASE), &value, 8);
}

static uint64_t KGet64(uint64_t addr)
{
    assert(KRangeOK(addr, 8));
    uint64_t value = 0;
    memcpy(&value, gKMem + (addr - KBASE), 8);
    return value;
}

static void KPut32(uint64_t addr, uint32_t value)
{
    assert(KRangeOK(addr, 4));
    memcpy(gKMem + (addr - KBASE), &value, 4);
}

// --- Terminus backend stubs over the simulated kernel array ---

static uint64_t gAllprocSlot;

int terminus_backend_read(uint64_t address, void *output, size_t size)
{
    gKReadCalls++;
    if (!gFakeKRWReady || !output || !KRangeOK(address, size)) return -1;
    memcpy(output, gKMem + (address - KBASE), size);
    return 0;
}

int terminus_backend_write(uint64_t address, const void *input, size_t size)
{
    gKWriteCalls++;
    gLastWriteAddr = address;
    gLastWriteSize = size;
    if (gSimForceWriteFail || !gFakeKRWReady || !input || !KRangeOK(address, size)) return -1;
    memcpy(gKMem + (address - KBASE), input, size);
    return 0;
}

int terminus_backend_kwrite64_exact(uint64_t address, uint64_t value)
{
    gKWriteCalls++;
    gLastWriteAddr = address;
    gLastWriteSize = 8;
    if (gSimForceWriteFail || !gFakeKRWReady || !KRangeOK(address, 8)) return -1;
    KPut64(address, value);
    return 0;
}

bool terminus_backend_is_active(void) { return gFakeKRWReady; }
bool terminus_backend_is_ready(void) { return gFakeKRWReady; }
bool terminus_backend_resume_bulk_reads(void) { return true; }
uint64_t terminus_backend_allproc(void) { return gAllprocSlot; }
uint64_t proc_self(void) { return gSelfProcAddr; }

// --- Simulated sandbox kernel state + libsandbox ---

// Extension record layout matches sandbox_token.m / terminus_sbx.m:
// next +0x00, type +0x36, path ptr +0x40, length +0x48.
#define EXT_SIZE 0x100ULL
static uint64_t gNextExtOff = 0x10000;
static uint64_t gNextStrOff = 0x18000;
static uint64_t gNextHandle = 1000;

static NSMutableDictionary<NSNumber *, NSNumber *> *gHandleToExt = nil;  // handle -> fake ext addr
static NSMutableDictionary<NSString *, NSString *> *gIssuedTokens = nil; // token -> path
static NSMutableArray<NSString *> *gIssuedPaths = nil;                   // every path ever issued

static uint64_t ClassNodeAddr(unsigned bucket) { return KADDR(0x5100 + bucket * 0x100); }
static uint64_t ExtSetAddr(void) { return KADDR(0x5000); }

static void LinkExtensionRecord(uint64_t extAddr, unsigned bucket)
{
    uint64_t cn = ClassNodeAddr(bucket);
    KPut64(ExtSetAddr() + 8 * bucket, cn);
    KPut64(extAddr, KGet64(cn + 8));   // ext->next = class_node->head
    KPut64(cn + 8, extAddr);           // class_node->head = ext
}

static void UnlinkExtensionRecord(uint64_t target)
{
    for (unsigned b = 0; b < 9; b++) {
        uint64_t cn = KGet64(ExtSetAddr() + 8 * b);
        if (!cn) continue;
        uint64_t prevNextSlot = cn + 8;
        uint64_t cur = KGet64(prevNextSlot);
        for (unsigned guard = 0; cur && guard < 100; guard++) {
            if (cur == target) {
                KPut64(prevNextSlot, KGet64(target));   // prev->next = target->next
                // Record is freed: clear its bytes and path buffer.
                uint64_t pathPtr = KGet64(target + 0x40);
                memset(gKMem + (target - KBASE), 0, EXT_SIZE);
                if (is_kaddr_valid(pathPtr)) {
                    memset(gKMem + (pathPtr - KBASE), 0, 128);
                }
                [gReleasedRecords addObject:@(target)];
                return;
            }
            prevNextSlot = cur;   // next pointer is at +0 of current record
            cur = KGet64(cur);
        }
    }
}

// Prefix match with path-component boundary (and length 0 = every path).
static BOOL PathPrefixMatches(const char *prefix, uint64_t prefixLen, const char *path)
{
    if (prefixLen == 0) return YES;
    size_t plen = strlen(path);
    if (prefixLen > plen || memcmp(prefix, path, (size_t)prefixLen) != 0) return NO;
    return prefixLen == plen || prefix[prefixLen] == '/' || path[prefixLen] == '/';
}

// Scans the simulated kernel extension set just like libsandbox does:
// ANY currently-linked file extension whose stored prefix matches allows.
static BOOL SimKernelSetAllows(const char *path)
{
    for (unsigned b = 0; b < 9; b++) {
        uint64_t cn = KGet64(ExtSetAddr() + 8 * b);
        uint64_t ext = cn ? KGet64(cn + 8) : 0;
        for (unsigned guard = 0; ext && guard < 1000; guard++) {
            uint8_t type = 0;
            memcpy(&type, gKMem + (ext - KBASE) + 0x36, 1);
            uint64_t len = KGet64(ext + 0x48);
            uint64_t pathAddr = KGet64(ext + 0x40);
            if (type == 0 && pathAddr >= KBASE && pathAddr < KBASE + KSIZE) {
                const char *stored = (const char *)(gKMem + (pathAddr - KBASE));
                if (len == 0 || (len < 512 && strnlen(stored, 512) >= (size_t)len &&
                                 PathPrefixMatches(stored, len, path))) {
                    return YES;
                }
            }
            ext = KGet64(ext);
        }
    }
    return NO;
}

static uint64_t MakeExtensionRecord(const char *path, unsigned bucket)
{
    uint64_t extOff = gNextExtOff;
    gNextExtOff += EXT_SIZE;
    uint64_t strOff = gNextStrOff;
    gNextStrOff += 0x200;
    assert(gNextStrOff < KSIZE - 0x1000);

    uint64_t ext = KADDR(extOff), strp = KADDR(strOff);
    size_t len = strlen(path);
    strcpy((char *)(gKMem + (strOff)), path);
    KPut64(ext + 0x00, 0);
    gKMem[ext - KBASE + 0x36] = 0;      // file type
    KPut64(ext + 0x40, strp);
    KPut64(ext + 0x48, (uint64_t)len);
    LinkExtensionRecord(ext, bucket);
    return ext;
}

char *sandbox_extension_issue_file(const char *extension_class, const char *path, uint32_t flags)
{
    (void)extension_class; (void)flags;
    if (!gIssuedPaths) {
        gIssuedPaths = [NSMutableArray array];
        gIssuedTokens = [NSMutableDictionary dictionary];
        gIssuedTokens = [NSMutableDictionary dictionary];
    }
    if (!SimKernelSetAllows(path)) {
        errno = EPERM;
        return NULL;
    }
    NSString *p = @(path);
    NSString *token = [NSString stringWithFormat:@"SIMTOK-%lu", (unsigned long)gIssuedPaths.count];
    [gIssuedPaths addObject:p];
    gIssuedTokens[token] = p;
    return strdup(token.UTF8String);
}

int64_t sandbox_extension_consume(const char *extension_token)
{
    if (!extension_token || !gIssuedTokens) return -1;
    NSString *path = gIssuedTokens[[NSString stringWithUTF8String:extension_token]];
    if (!path) return -1;
    if (!gHandleToExt) gHandleToExt = [NSMutableDictionary dictionary];
    uint64_t ext = MakeExtensionRecord(path.fileSystemRepresentation, 0);
    int64_t handle = (int64_t)gNextHandle++;
    gHandleToExt[@(handle)] = @(ext);
    return handle;
}

int sandbox_extension_release(int64_t extension_handle)
{
    if (!gHandleToExt) return -1;
    NSNumber *key = @(extension_handle);
    NSNumber *extNum = gHandleToExt[key];
    if (!extNum) return -1;
    [gHandleToExt removeObjectForKey:key];
    UnlinkExtensionRecord(extNum.unsignedLongLongValue);
    return 0;
}

int sandbox_check(pid_t pid, const char *operation, enum sandbox_filter_type type, ...)
{
    (void)type;
    va_list ap;
    va_start(ap, type);
    const char *path = va_arg(ap, const char *);
    va_end(ap);
    if (pid != getpid() || !path || !gHandleToExt) return -1;
    if (gSimDenySandboxCheck) return -1;

    (void)operation;
    for (NSNumber *h in gHandleToExt.allKeys) {
        uint64_t ext = gHandleToExt[h].unsignedLongLongValue;
        uint64_t pathAddr = KGet64(ext + 0x40);
        uint64_t len = KGet64(ext + 0x48);
        if (pathAddr < KBASE || pathAddr >= KBASE + KSIZE) continue;
        const char *prefix = (const char *)(gKMem + (pathAddr - KBASE));
        if (PathPrefixMatches(prefix, len, path)) return 0;
    }
    return -1;
}

// --- In-memory NSUserDefaults so tests never touch cfprefsd or disk ---

static NSMutableDictionary *gMemDefaultsStore = nil;

@interface TSDummyDefaults : NSUserDefaults
@end
@implementation TSDummyDefaults
- (id)objectForKey:(NSString *)key { return gMemDefaultsStore[key]; }
- (NSDictionary *)dictionaryForKey:(NSString *)key {
    id v = gMemDefaultsStore[key];
    return [v isKindOfClass:NSDictionary.class] ? v : nil;
}
- (void)setObject:(id)value forKey:(NSString *)key {
    if (value) gMemDefaultsStore[key] = value; else [gMemDefaultsStore removeObjectForKey:key];
}
- (void)removeObjectForKey:(NSString *)key { [gMemDefaultsStore removeObjectForKey:key]; }
- (BOOL)synchronize { return YES; }
@end

static TSDummyDefaults *gDummyDefaults = nil;
static IMP gOrigStandardDefaultsIMP = NULL;

static void InstallMemDefaults(void)
{
    gMemDefaultsStore = [NSMutableDictionary dictionary];
    gDummyDefaults = [TSDummyDefaults alloc];
    Method m = class_getClassMethod([NSUserDefaults class], @selector(standardUserDefaults));
    gOrigStandardDefaultsIMP = method_getImplementation(m);
    method_setImplementation(m, imp_implementationWithBlock(^id(id self) {
        (void)self;
        return gDummyDefaults;
    }));
}

// --- Test scenario setup ---

static uint64_t FindRecordByPath(const char *path)
{
    for (unsigned b = 0; b < 9; b++) {
        uint64_t cn = KGet64(ExtSetAddr() + 8 * b);
        uint64_t ext = cn ? KGet64(cn + 8) : 0;
        for (unsigned guard = 0; ext && guard < 1000; guard++) {
            uint64_t pathAddr = KGet64(ext + 0x40);
            uint64_t len = KGet64(ext + 0x48);
            if (pathAddr >= KBASE && pathAddr < KBASE + KSIZE) {
                const char *s = (const char *)(gKMem + (pathAddr - KBASE));
                if (len == strlen(path) && strcmp(s, path) == 0) return ext;
            }
            ext = KGet64(ext);
        }
    }
    return 0;
}

static BOOL SetContainsLengthZeroRecord(void)
{
    for (unsigned b = 0; b < 9; b++) {
        uint64_t cn = KGet64(ExtSetAddr() + 8 * b);
        uint64_t ext = cn ? KGet64(cn + 8) : 0;
        for (unsigned guard = 0; ext && guard < 1000; guard++) {
            if (KGet64(ext + 0x48) == 0) return YES;
            ext = KGet64(ext);
        }
    }
    return NO;
}

static NSUInteger CountLiveRecords(void)
{
    NSUInteger count = 0;
    for (unsigned b = 0; b < 9; b++) {
        uint64_t cn = KGet64(ExtSetAddr() + 8 * b);
        uint64_t ext = cn ? KGet64(cn + 8) : 0;
        for (unsigned guard = 0; ext && guard < 1000; guard++) {
            count++;
            ext = KGet64(ext);
        }
    }
    return count;
}

int main(int argc, char **argv)
{
    @autoreleasepool {
        assert(argc >= 2);
        gSelfProcAddr = KADDR(0x0300);
        gAllprocSlot = KADDR(0x0100);
        NSString *mode = @(argv[1]);
        NSString *stateFile = @(argv[2]);
        InstallMemDefaults();

        char ownResolved[PATH_MAX] = {0};
        NSString *tmpStd = [NSTemporaryDirectory() stringByStandardizingPath];
        if (!realpath(tmpStd.fileSystemRepresentation, ownResolved))
            strlcpy(ownResolved, tmpStd.fileSystemRepresentation, sizeof(ownResolved));
        // Like iOS: our extension is for the container's tmp dir; the bootstrap
        // container extension covers its parent directory, not the tmp path itself.
        NSString *containerRoot = [@(ownResolved).stringByDeletingLastPathComponent copy];

        gKMem = calloc(KSIZE, 1);
        assert(gKMem);
        KPut64(gAllprocSlot, gSelfProcAddr);
        KPut32(gSelfProcAddr + off_proc_p_pid, (uint32_t)getpid());
        uint64_t ro = KADDR(0x1000), ucred = KADDR(0x2000), label = KADDR(0x3000), sandbox = KADDR(0x4000);
        KPut64(gSelfProcAddr + off_proc_p_proc_ro, ro);
        KPut64(ro + 0, gSelfProcAddr);
        KPut64(ro + off_proc_ro_p_ucred, ucred);
        KPut64(ucred + off_ucred_cr_label, label);
        KPut64(label + off_label_l_perpolicy_sandbox, sandbox);
        KPut64(sandbox + 0x10, ExtSetAddr());
        gNextExtOff = 0x10000;
        gNextStrOff = 0x18000;
        MakeExtensionRecord(containerRoot.UTF8String, 2);
        MakeExtensionRecord("/Applications/Decoy.app", 4);

        gReleasedRecords = [NSMutableArray array];
        gHandleToExt = [NSMutableDictionary dictionary];
        gIssuedPaths = [NSMutableArray array];
        gIssuedTokens = [NSMutableDictionary dictionary];

        NSString *tempDir = [stateFile stringByDeletingLastPathComponent];

        if ([mode isEqualToString:@"full"]) {
            NSString *error = nil;
            BOOL ok = terminus_sbx_escape(&error);
            if (!ok) {
                fprintf(stderr, "FAIL: escape failed: %s\n", error.UTF8String);
                return 2;
            }
            assert(terminus_sbx_is_escaped());

            // Own temporary extension was found, length-cleared, and released/freed:
            // its record must be gone and its handle released.
            assert(gReleasedRecords.count == 1);
            assert(FindRecordByPath(ownResolved) == 0);   // consumed tmp record unlinked & freed
            assert(FindRecordByPath(containerRoot.UTF8String) != 0);
            assert(!SetContainsLengthZeroRecord());        // no length-0 patch survives!
            assert(gHandleToExt.count == 2);               // only "/" and "/private/var" held open

            // The decoy extension is untouched and still linked.
            uint64_t decoyExt = FindRecordByPath("/Applications/Decoy.app");
            assert(decoyExt != 0);
            assert(KGet64(decoyExt + 0x48) == strlen("/Applications/Decoy.app"));

            // Exactly two token strings were issued (root and /private/var).
            assert(gIssuedPaths.count == 3);   // own + "/" + "/private/var"

            // Persist simulated token cache map + defaults for run 2 (no-KRW run).
            NSDictionary *persist = @{
                @"defaults": gMemDefaultsStore,
                @"tokens": gIssuedTokens,
            };
            NSData *data = [NSJSONSerialization dataWithJSONObject:persist options:0 error:nil];
            assert([data writeToFile:stateFile atomically:YES]);

            // Idempotent second call in the same process: no new kernel writes.
            NSUInteger writesBefore = gKWriteCalls;
            assert(terminus_sbx_escape(&error));
            assert(gKWriteCalls == writesBefore);

            // --- APFS inode helpers: layout-mismatch and write-target checks ---
            NSString *filePath = [tempDir stringByAppendingPathComponent:@"apfs-target.bin"];
            NSData *content = [@"hello" dataUsingEncoding:NSUTF8StringEncoding];
            assert([content writeToFile:filePath atomically:YES]);
            struct stat st = {0};
            assert(lstat(filePath.fileSystemRepresentation, &st) == 0);

            // Build fake fd table mapping any fd 0..63 to our child vnode/fsnode
            // so open(path)'s descriptor resolves to the simulated vnode.
            uint64_t ofiles = KADDR(0x20000), fp = KADDR(0x21000), glob = KADDR(0x22000);
            uint64_t vp = KADDR(0x23000), fsnode = KADDR(0x24000);
            KPut64(gSelfProcAddr + off_proc_p_fd + off_filedesc_fd_ofiles, ofiles);
            for (uint64_t fd = 0; fd < 64; fd++) KPut64(ofiles + 8 * fd, fp);
            KPut64(fp + off_fileproc_fp_glob, glob);
            KPut64(glob + off_fileglob_fg_data, vp);
            KPut64(vp + off_vnode_v_data, fsnode);

            // 1) Mismatched kernel uid vs real lstat(): must refuse with ZERO writes.
            KPut64(fsnode + 0x08, (uint64_t)st.st_ino);
            KPut32(fsnode + 0x80, (uint32_t)st.st_uid + 1);
            KPut32(fsnode + 0x84, (uint32_t)st.st_gid);
            KPut32(fsnode + 0x88, (uint32_t)(uint16_t)st.st_mode);

            NSUInteger beforeWrites = gKWriteCalls;
            assert(terminus_apfs_chown(filePath.fileSystemRepresentation, 0, 0) == -1);
            assert(gKWriteCalls == beforeWrites);   // zero writes on layout mismatch

            // 2) Fix uid/gid/mode in fake fsnode to match lstat: chown targets
            // fsnode+0x80 with an 8-byte write and leaves mode at +0x88 intact.
            KPut64(fsnode + 0x80, (uint64_t)st.st_uid | ((uint64_t)st.st_gid << 32));
            uint32_t sentinel = 0x55550000u | ((uint32_t)(uint16_t)st.st_mode);
            KPut32(fsnode + 0x88, sentinel);
            // Chown early-return check when owner already matches:
            KPut64(fsnode + 0x80, (uint64_t)st.st_uid | ((uint64_t)st.st_gid << 32));
            assert(terminus_apfs_chown(filePath.fileSystemRepresentation, st.st_uid, st.st_gid) == 0);
            assert(gKWriteCalls == beforeWrites);
            // Real chown write (gid differs in fake lstat view -> verified after write):
            assert(terminus_apfs_chown(filePath.fileSystemRepresentation, st.st_uid, (gid_t)(st.st_gid + 1)) == -1);
            assert(gLastWriteAddr == fsnode + 0x80 && gLastWriteSize == 8);
            assert(KGet64(fsnode + 0x88) == (uint64_t)sentinel);

            // 3) Mode write targets exactly fsnode+0x88 with 2 bytes (open path).
            KPut64(fsnode + 0x80, (uint64_t)st.st_uid | ((uint64_t)st.st_gid << 32));
            assert(terminus_apfs_chmod(filePath.fileSystemRepresentation, S_IFREG | 0600) == -1);
            assert(gLastWriteAddr == fsnode + 0x88 && gLastWriteSize == 2);
            uint16_t writtenMode = 0;
            memcpy(&writtenMode, gKMem + (fsnode + 0x88 - KBASE), 2);
            assert(writtenMode == (uint16_t)(S_IFREG | 0600));

            // 3b) Namecache fallback for an unopenable (mode 0000) file:
            // open() fails EACCES, parent vnode's name cache finds the child.
            NSString *lockedPath = [tempDir stringByAppendingPathComponent:@"locked.bin"];
            assert([content writeToFile:lockedPath atomically:YES]);
            assert(chmod(lockedPath.fileSystemRepresentation, 0000) == 0);
            struct stat lst = {0};
            assert(lstat(lockedPath.fileSystemRepresentation, &lst) == 0);
            uint64_t pVp = KADDR(0x28000), nc = KADDR(0x29000), childVp = KADDR(0x2a000), childFs = KADDR(0x2b000);
            KPut64(pVp + off_vnode_v_data, 0);   // parent fsnode not needed
            KPut64(glob + off_fileglob_fg_data, pVp);   // open parent -> pVp
            KPut64(pVp + off_vnode_v_ncchildren_tqh_first, nc);
            KPut64(nc + off_namecache_nc_vp, childVp);
            KPut64(nc + off_namecache_nc_child_tqe_next, 0);
            KPut64(childVp + off_vnode_v_data, childFs);
            KPut64(childFs + 0x08, (uint64_t)lst.st_ino);
            KPut64(childFs + 0x80, (uint64_t)lst.st_uid | ((uint64_t)lst.st_gid << 32));
            KPut32(childFs + 0x88, (uint32_t)(uint16_t)lst.st_mode);
            assert(terminus_apfs_chmod(lockedPath.fileSystemRepresentation, S_IFREG | 0644) == -1);
            assert(gLastWriteAddr == childFs + 0x88 && gLastWriteSize == 2);
            assert(chmod(lockedPath.fileSystemRepresentation, 0644) == 0);
            // Restore glob for any later open-based checks.
            KPut64(glob + off_fileglob_fg_data, vp);

            // 4) Symlinks refused without writes.
            NSString *linkPath = [tempDir stringByAppendingPathComponent:@"apfs-link"];
            assert(symlink(filePath.fileSystemRepresentation, linkPath.fileSystemRepresentation) == 0);
            beforeWrites = gKWriteCalls;
            assert(terminus_apfs_chown(linkPath.fileSystemRepresentation, 0, 0) == -1);
            assert(terminus_apfs_chmod(linkPath.fileSystemRepresentation, S_IFREG | 0600) == -1);
            assert(gKWriteCalls == beforeWrites);

            // 5) Extension-length write failure: nothing leaks, handle released.
            // (Fresh kernel state without cached tokens so the real path runs.)
            gKWriteCalls = 0;
            NSLog(@"[SIM] full scenario passed");
            return 0;
        }

        if ([mode isEqualToString:@"fail-write"]) {
            // No cache, exact-zero and buffer writes both fail -> clean refusal.
            gSimForceWriteFail = YES;
            NSString *error = nil;
            BOOL ok = terminus_sbx_escape(&error);
            assert(!ok && error.length > 0);
            assert(gIssuedPaths.count == 1);   // only own container token was issued
            assert(gHandleToExt.count == 0);   // own handle was released, nothing held
            assert(CountLiveRecords() == 2);   // bootstrap container + decoy records still intact
            assert(FindRecordByPath(ownResolved) == 0);   // own record freed
            assert(!SetContainsLengthZeroRecord());
            assert(!terminus_sbx_is_escaped());
            NSLog(@"[SIM] fail-write scenario passed");
            return 0;
        }

        if ([mode isEqualToString:@"cached"]) {
            // Simulate a fresh process after relaunch in the same boot: load
            // saved token strings + NSUserDefaults cache, disable kernel R/W
            // completely, and verify cached tokens grant root access without KRW.
            NSData *data = [NSData dataWithContentsOfFile:stateFile];
            NSDictionary *persist = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            assert([persist isKindOfClass:NSDictionary.class]);
            [gMemDefaultsStore setDictionary:persist[@"defaults"]];
            gIssuedTokens = [persist[@"tokens"] mutableCopy];
            gFakeKRWReady = NO;   // NO kernel R/W available!

            NSString *error = nil;
            BOOL ok = terminus_sbx_escape(&error);
            assert(ok);
            assert(terminus_sbx_is_escaped());
            assert(gKWriteCalls == 0 && gKReadCalls == 0);
            NSLog(@"[SIM] cached scenario passed");
            return 0;
        }

        if ([mode isEqualToString:@"cached-fail"]) {
            // A stale cache: the tokens consume, but the access proof fails.
            // The attempt's handles must be released and the cache cleared,
            // leaving no root records or held handles behind.
            NSData *data = [NSData dataWithContentsOfFile:stateFile];
            NSDictionary *persist = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
            assert([persist isKindOfClass:NSDictionary.class]);
            [gMemDefaultsStore setDictionary:persist[@"defaults"]];
            gIssuedTokens = [persist[@"tokens"] mutableCopy];
            gFakeKRWReady = NO;
            gSimDenySandboxCheck = YES;

            NSString *error = nil;
            BOOL ok = terminus_sbx_escape(&error);
            assert(!ok && error.length > 0);
            assert(gHandleToExt.count == 0);           // every attempt handle released
            assert(gMemDefaultsStore[@"TerminusRootFileTokens"] == nil);
            assert(CountLiveRecords() == 2);           // only the original two records remain
            assert(!SetContainsLengthZeroRecord());
            NSLog(@"[SIM] cached-fail scenario passed");
            return 0;
        }

        fprintf(stderr, "unknown mode %s\n", mode.UTF8String);
        return 64;
    }
}
