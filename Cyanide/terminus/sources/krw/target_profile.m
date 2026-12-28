// Part of Terminus, https://github.com/Revealer-team/Terminus
// Copyright (C) 2026 Terminus contributors. License: GPL-3.0.
// Modified for Cyanide since 2026-12-26. See PROVENANCE.txt and
// LICENSE-Terminus-GPL-3.0.txt in Cyanide/terminus.

#import "target_profile.h"
#import "build_alias.h"

// Identity-only manifest. Upstream Terminus no longer uses a per-target
// static layout table: KRW derives its carrier plan from the exact kernelcache
// and the live ANE subtype. Cyanide still needs the canonical identifier for
// its own pre-init offset allowlist, the legacy allproc constants, and the
// helper protocol. Keep the identifiers stable even as the KRW core changes.
static const KRWTargetProfile kProfiles[] = {
    { .identifier = "ipad16,1-24B156", .machine = "iPad16,1", .build = "24B156" },
    { .identifier = "iphone16,2-24A446", .machine = "iPhone16,2", .build = "24A446" },
    { .identifier = "iphone12,1-24A446", .machine = "iPhone12,1", .build = "24A446" },
    { .identifier = "iphone12,3-24A446", .machine = "iPhone12,3", .build = "24A446" },
    { .identifier = "iphone12,5-24A446", .machine = "iPhone12,5", .build = "24A446" },
    { .identifier = "iphone12,1-24B156", .machine = "iPhone12,1", .build = "24B156" },
    { .identifier = "iphone12,3-24B156", .machine = "iPhone12,3", .build = "24B156" },
    { .identifier = "iphone12,5-24B156", .machine = "iPhone12,5", .build = "24B156" },
    { .identifier = "iphone15,3-24B156", .machine = "iPhone15,3", .build = "24B156" },
    { .identifier = "iphone12,8-24B156", .machine = "iPhone12,8", .build = "24B156" },
    { .identifier = "iphone12,8-24A446", .machine = "iPhone12,8", .build = "24A446" },
    { .identifier = "iphone19,2-24A446", .machine = "iPhone19,2", .build = "24A446" },
    { .identifier = "iphone19,7-24A446", .machine = "iPhone19,7", .build = "24A446" },
    { .identifier = "iphone19,4-24A94425", .machine = "iPhone19,4", .build = "24A94425" },
    { .identifier = "iphone19,4-24A94232", .machine = "iPhone19,4", .build = "24A94232" },
    { .identifier = "iphone18,2-24A446-kaslr", .machine = "iPhone18,2", .build = "24A446" },
    { .identifier = "ipad13,17-24A446", .machine = "iPad13,17", .build = "24A446" },
    { .identifier = "iphone15,3-24B5089g", .machine = "iPhone15,3", .build = "24B5089g" },
    { .identifier = "iphone18,2-24B156", .machine = "iPhone18,2", .build = "24B156" },
    { .identifier = "iphone12,1-24B119", .machine = "iPhone12,1", .build = "24B119" },
    { .identifier = "iphone17,1-24A446", .machine = "iPhone17,1", .build = "24A446" },
    { .identifier = "iphone17,5-24A446", .machine = "iPhone17,5", .build = "24A446" },
    { .identifier = "iphone16,1-24B156", .machine = "iPhone16,1", .build = "24B156" },
    { .identifier = "iphone19,4-24B91034", .machine = "iPhone19,4", .build = "24B91034" },
    { .identifier = "iphone14,3-24A446", .machine = "iPhone14,3", .build = "24A446" },
    { .identifier = "iphone19,3-24A446", .machine = "iPhone19,3", .build = "24A446" },
    { .identifier = "iphone13,1-24B119", .machine = "iPhone13,1", .build = "24B119" },
    { .identifier = "iphone13,2-24B119", .machine = "iPhone13,2", .build = "24B119" },
    { .identifier = "iphone13,3-24B119", .machine = "iPhone13,3", .build = "24B119" },
    { .identifier = "iphone13,4-24B119", .machine = "iPhone13,4", .build = "24B119" },
    { .identifier = "iphone13,1-24B156", .machine = "iPhone13,1", .build = "24B156" },
    { .identifier = "iphone13,2-24B156", .machine = "iPhone13,2", .build = "24B156" },
    { .identifier = "iphone13,3-24B156", .machine = "iPhone13,3", .build = "24B156" },
    { .identifier = "iphone13,4-24B156", .machine = "iPhone13,4", .build = "24B156" },
    { .identifier = "iphone13,1-24A446", .machine = "iPhone13,1", .build = "24A446" },
    { .identifier = "iphone13,2-24A446", .machine = "iPhone13,2", .build = "24A446" },
    { .identifier = "iphone13,3-24A446", .machine = "iPhone13,3", .build = "24A446" },
    { .identifier = "iphone13,4-24A446", .machine = "iPhone13,4", .build = "24A446" },
    { .identifier = "iphone14,2-24A446", .machine = "iPhone14,2", .build = "24A446" },
    { .identifier = "iphone14,5-24A446", .machine = "iPhone14,5", .build = "24A446" },
    { .identifier = "iphone14,4-24A446", .machine = "iPhone14,4", .build = "24A446" },
    { .identifier = "iphone14,7-24A446", .machine = "iPhone14,7", .build = "24A446" },
    { .identifier = "iphone14,8-24A446", .machine = "iPhone14,8", .build = "24A446" },
    { .identifier = "iphone14,6-24A446", .machine = "iPhone14,6", .build = "24A446" },
    { .identifier = "iphone15,4-24A446", .machine = "iPhone15,4", .build = "24A446" },
    { .identifier = "iphone15,5-24A446", .machine = "iPhone15,5", .build = "24A446" },
    { .identifier = "iphone15,2-24A446", .machine = "iPhone15,2", .build = "24A446" },
    { .identifier = "iphone15,3-24A446", .machine = "iPhone15,3", .build = "24A446" },
    { .identifier = "iphone14,2-24B119", .machine = "iPhone14,2", .build = "24B119" },
    { .identifier = "iphone14,3-24B119", .machine = "iPhone14,3", .build = "24B119" },
    { .identifier = "iphone14,5-24B119", .machine = "iPhone14,5", .build = "24B119" },
    { .identifier = "iphone14,6-24B119", .machine = "iPhone14,6", .build = "24B119" },
    { .identifier = "iphone14,7-24B119", .machine = "iPhone14,7", .build = "24B119" },
    { .identifier = "iphone14,8-24B119", .machine = "iPhone14,8", .build = "24B119" },
    { .identifier = "iphone14,4-24B119", .machine = "iPhone14,4", .build = "24B119" },
    { .identifier = "iphone18,1-24A446-kaslr", .machine = "iPhone18,1", .build = "24A446" },
    { .identifier = "iphone18,3-24A446-kaslr", .machine = "iPhone18,3", .build = "24A446" },
    { .identifier = "iphone18,4-24A446", .machine = "iPhone18,4", .build = "24A446" },
    { .identifier = "iphone18,5-24A446", .machine = "iPhone18,5", .build = "24A446" },
    { .identifier = "iphone18,1-24B156", .machine = "iPhone18,1", .build = "24B156" },
    { .identifier = "iphone18,3-24B119", .machine = "iPhone18,3", .build = "24B119" },
    { .identifier = "iphone14,2-24B156", .machine = "iPhone14,2", .build = "24B156" },
    { .identifier = "iphone14,3-24B156", .machine = "iPhone14,3", .build = "24B156" },
    { .identifier = "iphone14,4-24B156", .machine = "iPhone14,4", .build = "24B156" },
    { .identifier = "iphone14,6-24B156", .machine = "iPhone14,6", .build = "24B156" },
    { .identifier = "iphone14,7-24B156", .machine = "iPhone14,7", .build = "24B156" },
    { .identifier = "iphone14,8-24B156", .machine = "iPhone14,8", .build = "24B156" },
    { .identifier = "iphone14,5-24B156", .machine = "iPhone14,5", .build = "24B156" },
    { .identifier = "iphone17,3-24A446", .machine = "iPhone17,3", .build = "24A446" },
    { .identifier = "iphone16,1-24A446", .machine = "iPhone16,1", .build = "24A446" },
    { .identifier = "iphone18,3-24B156", .machine = "iPhone18,3", .build = "24B156" },
    { .identifier = "iphone18,4-24B156", .machine = "iPhone18,4", .build = "24B156" },
    { .identifier = "iphone15,2-24B156", .machine = "iPhone15,2", .build = "24B156" },
    { .identifier = "iphone15,2-24B119", .machine = "iPhone15,2", .build = "24B119" },
    { .identifier = "iphone17,2-24A446", .machine = "iPhone17,2", .build = "24A446" },
    { .identifier = "iphone17,4-24A446", .machine = "iPhone17,4", .build = "24A446" },
    { .identifier = "iphone17,2-24B156", .machine = "iPhone17,2", .build = "24B156" },
    { .identifier = "iphone12,3-24B119", .machine = "iPhone12,3", .build = "24B119" },
    { .identifier = "iphone12,5-24B119", .machine = "iPhone12,5", .build = "24B119" },
    { .identifier = "iphone12,8-24B119", .machine = "iPhone12,8", .build = "24B119" },
    { .identifier = "iphone15,3-24B119", .machine = "iPhone15,3", .build = "24B119" },
    { .identifier = "iphone15,4-24B119", .machine = "iPhone15,4", .build = "24B119" },
    { .identifier = "iphone15,5-24B119", .machine = "iPhone15,5", .build = "24B119" },
    { .identifier = "iphone16,1-24B119", .machine = "iPhone16,1", .build = "24B119" },
    { .identifier = "iphone16,2-24B119", .machine = "iPhone16,2", .build = "24B119" },
    { .identifier = "iphone17,1-24B119", .machine = "iPhone17,1", .build = "24B119" },
    { .identifier = "iphone17,2-24B119", .machine = "iPhone17,2", .build = "24B119" },
    { .identifier = "iphone17,4-24B119", .machine = "iPhone17,4", .build = "24B119" },
    { .identifier = "iphone17,3-24B119", .machine = "iPhone17,3", .build = "24B119" },
    { .identifier = "iphone17,5-24B119", .machine = "iPhone17,5", .build = "24B119" },
    { .identifier = "iphone18,1-24B119", .machine = "iPhone18,1", .build = "24B119" },
    { .identifier = "iphone18,2-24B119", .machine = "iPhone18,2", .build = "24B119" },
    { .identifier = "iphone18,4-24B119", .machine = "iPhone18,4", .build = "24B119" },
    { .identifier = "iphone18,5-24B119", .machine = "iPhone18,5", .build = "24B119" },
    { .identifier = "iphone19,2-24B119", .machine = "iPhone19,2", .build = "24B119" },
    { .identifier = "iphone19,3-24B119", .machine = "iPhone19,3", .build = "24B119" },
    { .identifier = "iphone19,7-24B119", .machine = "iPhone19,7", .build = "24B119" },
    { .identifier = "iphone15,4-24B156", .machine = "iPhone15,4", .build = "24B156" },
    { .identifier = "iphone15,5-24B156", .machine = "iPhone15,5", .build = "24B156" },
    { .identifier = "iphone16,2-24B156", .machine = "iPhone16,2", .build = "24B156" },
    { .identifier = "iphone17,1-24B156", .machine = "iPhone17,1", .build = "24B156" },
    { .identifier = "iphone17,4-24B156", .machine = "iPhone17,4", .build = "24B156" },
    { .identifier = "iphone17,3-24B156", .machine = "iPhone17,3", .build = "24B156" },
    { .identifier = "iphone17,5-24B156", .machine = "iPhone17,5", .build = "24B156" },
    { .identifier = "iphone18,5-24B156", .machine = "iPhone18,5", .build = "24B156" },
    { .identifier = "iphone19,2-24B156", .machine = "iPhone19,2", .build = "24B156" },
    { .identifier = "iphone19,3-24B156", .machine = "iPhone19,3", .build = "24B156" },
    { .identifier = "iphone19,7-24B156", .machine = "iPhone19,7", .build = "24B156" },
};

const KRWTargetProfile *KRWTargetProfileFind(NSString *machine,
                                             NSString *build) {
    if (!machine.length || !build.length) return NULL;
    build = @(KRWOffsetsBuild(machine.UTF8String, build.UTF8String));
    for (size_t i = 0; i < sizeof(kProfiles) / sizeof(kProfiles[0]); ++i) {
        const KRWTargetProfile *profile = &kProfiles[i];
        if ([machine isEqualToString:@(profile->machine)] &&
            [build isEqualToString:@(profile->build)]) {
            return profile;
        }
    }
    return NULL;
}

NSString *KRWTargetProfileName(const KRWTargetProfile *profile) {
    return profile ? @(profile->identifier) : @"unsupported";
}
