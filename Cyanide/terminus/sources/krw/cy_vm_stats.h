//
//  cy_vm_stats.h
//  Cyanide
//
//  iOS 27 expands vm_statistics64 to 0x1a0 bytes / 104 words. This tree is
//  built with the iOS 26.2 SDK, whose struct is smaller. Terminus only uses
//  the host_statistics64 reply as an opaque cache buffer, so use an exact-size
//  stand-in instead of the SDK typedef.
//

#ifndef CY_VM_STATS_H
#define CY_VM_STATS_H

#include <mach/mach.h>

typedef struct {
    uint64_t words[0x34];
} CYANIDE_VM_STATISTICS64;

#define CYANIDE_HOST_VM_INFO64_COUNT ((mach_msg_type_number_t)0x68)

_Static_assert(sizeof(CYANIDE_VM_STATISTICS64) == 0x1a0,
               "iOS 27 HOST_VM_INFO64 layout must be 0x1a0 bytes");

#endif
