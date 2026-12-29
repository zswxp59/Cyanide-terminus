//
//  lock_duration.h
//  Cyanide
//
//  Lock Screen Duration on iOS 27: one value in com.apple.springboard,
//  saved through iOS's settings service. No SpringBoard session, so it also
//  works on phones where that session can't open.
//

#import <Foundation/Foundation.h>

// Whether Cyanide can read and write SpringBoard's settings file now. Uses file
// access or this boot's root access; never starts a kernel run.
BOOL cy_lock_duration_ready(void);
// seconds < 1 removes the value (stock timing). YES once the file has it.
BOOL cy_lock_duration_set(long long seconds);
// NO if the file can't be read. 0 = not set.
BOOL cy_lock_duration_read(long long *seconds);
