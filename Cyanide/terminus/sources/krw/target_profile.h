// Part of Terminus, https://github.com/Revealer-team/Terminus
// Copyright (C) 2026 Terminus contributors. License: GPL-3.0.
// Modified for Cyanide since 2026-12-26. See PROVENANCE.txt and
// LICENSE-Terminus-GPL-3.0.txt in Cyanide/terminus.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

// Cyanide-only canonical identity for a machine/build pair. Kernel carrier
// geometry no longer lives here; upstream KRW derives it from the exact
// kernelcache and the live ANE subtype at initialization.
typedef struct {
    const char *identifier;
    const char *machine;
    const char *build;
} KRWTargetProfile;

FOUNDATION_EXPORT const KRWTargetProfile *_Nullable
KRWTargetProfileFind(NSString *machine, NSString *build);

FOUNDATION_EXPORT NSString *KRWTargetProfileName(const KRWTargetProfile *profile);

NS_ASSUME_NONNULL_END
