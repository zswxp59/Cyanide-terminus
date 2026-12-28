//  build_alias.h
//  iOS 27.0 phones that use their iOS 27.0.1 profile.

#ifndef KRW_BUILD_ALIAS_H
#define KRW_BUILD_ALIAS_H

#include <stddef.h>
#include <string.h>

// iOS 27.0 (24A437) and its release candidate (24A435) carry the same
// com.apple.kernel and ANE driver as 27.0.1 (24A446), byte for byte and at the
// same addresses. Only unrelated drivers and metadata differ. That was checked
// for exactly these phones, against Apple's kernelcaches, with
// tools/terminus/compare_kernelcaches.py (see VALIDATION.md).
//
// Returns the build whose profile and offsets apply: 24A446 for those pairs,
// otherwise the build passed in. Never use it to download a kernelcache.
static inline const char *KRWOffsetsBuild(const char *machine,
                                          const char *build) {
    static const char *const kPhones[] = {
        "iPhone14,2", "iPhone14,3", "iPhone14,4", "iPhone14,5", "iPhone14,6",
        "iPhone14,7", "iPhone14,8", "iPhone15,2", "iPhone15,3", "iPhone15,4",
        "iPhone15,5", "iPhone16,1", "iPhone16,2", "iPhone17,1", "iPhone17,2",
        "iPhone17,3", "iPhone17,4", "iPhone17,5", "iPhone18,1", "iPhone18,2",
        "iPhone18,3", "iPhone18,4", "iPhone18,5",
    };
    // Apple published no 24A435 firmware for these: the iPhone 18 Pro models
    // and the A13 iPhones (iPhone 11 family and SE 2). Their 24A437
    // kernelcaches match the 24A446 kernel and ANE driver.
    static const char *const kPhones24A437Only[] = {
        "iPhone19,2", "iPhone19,3", "iPhone19,7",
        "iPhone12,1", "iPhone12,3", "iPhone12,5", "iPhone12,8",
    };
    if (!machine || !build) return build;
    const int is437 = strcmp(build, "24A437") == 0;
    if (!is437 && strcmp(build, "24A435") != 0) return build;
    for (size_t i = 0; i < sizeof(kPhones) / sizeof(kPhones[0]); ++i) {
        if (strcmp(machine, kPhones[i]) == 0) return "24A446";
    }
    for (size_t i = 0; is437 && i < sizeof(kPhones24A437Only) /
                                    sizeof(kPhones24A437Only[0]); ++i) {
        if (strcmp(machine, kPhones24A437Only[i]) == 0) return "24A446";
    }
    return build;
}

#endif
