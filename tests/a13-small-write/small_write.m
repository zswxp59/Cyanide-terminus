// Runs the real H12 write code against simulated A13 store primitives.
#import "krw.m"
#import "krw_ane_write.m"
#import "krw_bulk.m"

@implementation KRWTransport // never loads anything here
@end

static uint64_t gMemory;      // the one simulated kernel qword
static BOOL gDropMax;         // the final store never lands
static const uint64_t kTarget = 0xffffffe1d64497c8ULL;

@implementation KRWContext (Test)
- (void)useTarget:(const KRWTarget *)p {
    _target = *p; _bulk.active = YES; _bulk.ackReady = YES; self.ready = YES;
}
@end

@interface FakeA13 : KRWContext @end
@implementation FakeA13
- (void)emit:(NSString *)line {}
- (BOOL)zero64AtAddress:(uint64_t)a loadResult:(KRWModelLoadResult **)r error:(NSError **)e {
    gMemory = 0x8707; // what the real carrier leaves behind
    return YES;
}
- (BOOL)write64MaxAtAddress:(uint64_t)a value:(uint64_t)v loadResult:(KRWModelLoadResult **)r error:(NSError **)e {
    if (!gDropMax || v != 2) gMemory = MAX(gMemory, v);
    return YES;
}
- (BOOL)write64ExactAtAddress:(uint64_t)a value:(uint64_t)v error:(NSError **)e {
    if (v) return [super write64ExactAtAddress:a value:v error:e];
    gMemory = 0; // the residue-free direct route
    return YES;
}
- (BOOL)bulkReadAtAddress:(uint64_t)a output:(void *)o size:(size_t)s error:(NSError **)e {
    memcpy(o, &gMemory, s);
    return YES;
}
- (BOOL)waitForBulkReadValue:(uint64_t)v atAddress:(uint64_t)a error:(NSError **)e {
    return gMemory == v;
}
- (void)releaseObservedLoadResult:(KRWModelLoadResult *)r {}
@end

int main(void) { @autoreleasepool {
    KRWTarget a13 = {0};
    a13.hwxCPUSubtype = 3; a13.zeroMapCount = 1;
    a13.transientZeroWrite = YES;
    a13.readTemplate = "read_h12_template";
    a13.zeroTemplate = "zero_h12_template";
    a13.bulkReadCount = 4; a13.bulkReadAckCount = 12;
    FakeA13 *k = class_createInstance([FakeA13 class], 0);
    [k useTarget:&a13];
    int bad = 0;
    const uint64_t values[] = {2, 0x304, 0x73ed, 0, 0x1900000000, 0x200001000000f503, 0xffffffe1d64497c8, UINT64_MAX};
    for (size_t i = 0; i < sizeof(values) / sizeof(*values); ++i) for (int observed = 0; observed < 2; ++observed) {
        gMemory = 0x8002;
        NSError *error = nil;
        BOOL ok = observed ? [k observedWrite64AtAddress:kTarget value:values[i] error:&error]
                           : [k write64ExactAtAddress:kTarget value:values[i] error:&error];
        BOOL pass = ok && gMemory == values[i];
        bad += !pass;
        printf("%s %s write 0x%llx -> 0x%llx\n", pass ? "ok  " : "FAIL", observed ? "verified" : "direct  ", values[i], gMemory);
    }
    // A verified write whose store is lost must report failure and put the old value back.
    gMemory = 0x8002; gDropMax = YES;
    BOOL ok = [k observedWrite64AtAddress:kTarget value:2 error:NULL];
    BOOL pass = !ok && gMemory == 0x8002;
    printf("%s lost store reported, old value restored: 0x%llx\n", pass ? "ok  " : "FAIL", gMemory);
    return bad || !pass;
} }
