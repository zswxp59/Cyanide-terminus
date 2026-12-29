//
//  update_notice_remote.h
//  Cyanide
//
//  Removes the update notices that softwareupdateservicesd already posted.
//  Follow-up items live behind CoreFollowUp, whose XPC service only accepts
//  callers with com.apple.private.followup, and the Settings icon badge is
//  derived from SpringBoard's badgedForSoftwareUpdate preference. Cyanide
//  doesn't have that entitlement, but SpringBoard does, so these run inside
//  SpringBoard through the same RemoteCall channel the tweaks use.
//

#import <Foundation/Foundation.h>

typedef struct {
    int followUpsSeen;          // pending follow-ups seen across both lists
    int updateFollowUpsSeen;    // unique Software Update follow-ups found
    int updateFollowUpsCleared;
    int updateFollowUpsRemaining;
    BOOL queryFailed;
    BOOL iconBadgeWasSet;
    BOOL iconBadgeCleared;
    BOOL settingsAppUnavailable;
    BOOL badgeSwitchReset;      // SpringBoard's own update-badge preference reset
} CYUpdateNoticeClearResult;

// Needs kernel access and an open SpringBoard RemoteCall session. Only
// follow-ups whose client identifier belongs to Software Update are touched.
// Queries the Settings top-level list as well as FLFollowUpController. Returns
// YES when the lists can be read and no update follow-up remains.
BOOL cy_update_notice_clear_in_springboard(CYUpdateNoticeClearResult *result, NSString **error);
