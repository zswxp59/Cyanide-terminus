// Runs the real S9 carrier proof against a simulated HOST_VM_INFO64 cache.
#define host_statistics64 fake_host_statistics64
#import "krw.m"

@implementation KRWTransport // never loads anything here
@end

static uint8_t gCache[0x1a0];
static BOOL gZeroLands, gMaxLands;
static int gRefreshes;        // this many zero stores are lost to a refresh
static uint64_t gResidue;
static const uint64_t kRelay = 0xfffffff00b842030ULL;

static void Refresh(void) { for (size_t i = 0; i < sizeof(gCache); i += 8) { uint64_t v = 0x1000 + i; memcpy(gCache + i, &v, 8); } }

kern_return_t fake_host_statistics64(host_t h, host_flavor_t f, host_info64_t out, mach_msg_type_number_t *count) {
    memcpy(out, gCache, *count * sizeof(uint32_t));
    return KERN_SUCCESS;
}

@implementation KRWContext (Test)
- (void)useTarget:(const KRWTarget *)p slide:(uint64_t)slide {
    _target = *p; self.slide = slide; self.ready = YES;
}
- (BOOL)accepts { return _acceptsS9CompletedLoad; }
@end

@interface FakeS9 : KRWContext { @public BOOL outside; } @end
@implementation FakeS9
- (void)emit:(NSString *)line {}
- (BOOL)store:(uint64_t)v at:(uint64_t)a lands:(BOOL)lands {
    if (a < kRelay || a + 8 > kRelay + sizeof(gCache)) { outside = YES; return YES; }
    if (lands) memcpy(gCache + (a - kRelay), &v, 8);
    return YES;
}
- (BOOL)zero64AtAddress:(uint64_t)a error:(NSError **)e {
    if (![self accepts]) return NO; // the load completes, as on the 16 Pro
    [self store:gResidue at:a lands:gZeroLands];
    if (gRefreshes > 0) { --gRefreshes; Refresh(); }
    return YES;
}
- (BOOL)write64MaxAtAddress:(uint64_t)a value:(uint64_t)v error:(NSError **)e {
    return [self accepts] && [self store:v at:a lands:gMaxLands];
}
@end

static int Check(const char *name, BOOL zero, BOOL max, int refreshes, uint64_t residue, BOOL expected) {
    KRWTarget p = {0};
    p.hostVMInfo64DataBase = kRelay; p.hostVMInfo64Size = sizeof(gCache);
    p.hwxCPUSubtype = 9; p.zeroMapCount = 1; p.zeroTemplate = "zero_s9_template";
    gZeroLands = zero; gMaxLands = max; gRefreshes = refreshes; gResidue = residue; Refresh();
    FakeS9 *k = class_createInstance([FakeS9 class], 0);
    [k useTarget:&p slide:0];
    NSError *error = nil;
    BOOL ok = [k proveS9CarriersWithError:&error];
    // Completed loads stay accepted only after a pass, and no store leaves the cache.
    BOOL pass = ok == expected && [k accepts] == expected && !k->outside;
    printf("%s %s\n", pass ? "ok  " : "FAIL", name);
    return !pass;
}

int main(void) { @autoreleasepool {
    int bad = Check("both stores land", YES, YES, 0, 0, YES);
    bad += Check("one store lost to a cache refresh", YES, YES, 1, 0, YES);
    bad += Check("zero loads but doesn't land (iPad case)", NO, YES, 0, 0, NO);
    bad += Check("max loads but doesn't land", YES, NO, 0, 0, NO);
    bad += Check("zero leaves residue behind", YES, YES, 0, 0x8707, NO);
    KRWTarget p = {0};
    p.hwxCPUSubtype = 9; p.zeroMapCount = 2; p.zeroTemplate = "zero_s9_h18";
    FakeS9 *other = class_createInstance([FakeS9 class], 0);
    [other useTarget:&p slide:0];
    BOOL skipped = ![other usesS9NativeZeroCarrier];
    printf("%s other carriers skip the proof\n", skipped ? "ok  " : "FAIL");
    return bad || !skipped;
} }
