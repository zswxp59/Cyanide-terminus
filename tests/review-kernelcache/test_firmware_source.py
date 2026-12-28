#!/usr/bin/env python3
"""The kernelcache downloader must choose a range-capable restore image.

Appledb can return OTA assets or an empty per-build entry depending on timing.
The partial ZIP reader needs an IPSW restore image and range requests. A CDN
may omit Accept-Ranges on HEAD even though a ranged GET succeeds, so the
metadata check probes one byte before failing. The known iPhone 17 restore
images are pinned because issues #98 and #142 both failed before the download
reached the KASLR code.
"""
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "Cyanide/terminus/third_party/libgrabkernel2/src"
PARTIAL = ROOT / "Cyanide/terminus/third_party/partial/src/partial.m"


def main():
    appledb = (SRC / "appledb.m").read_text()
    assert 'for (NSString *wantedType in @[@"ipsw", @"ota"])' in appledb
    assert 'https://updates.cdn-apple.com/2026FallFCS/59ffd938-75b6-41e5-af04-f4295ee8aeb3/iPhone17,1_27.0.1_24A446_Restore.ipsw' in appledb
    assert 'getFirmwareURLForPinnedBuild' in appledb

    partial = PARTIAL.read_text()
    assert "_getBytesInRange:NSMakeRange(0, 1)" in partial
    assert "Accept-Ranges missing; ranged GET probe succeeded" in partial

    harness = r'''
#import <Foundation/Foundation.h>
#import "appledb.m"

int main(void) {
    @autoreleasepool {
        NSArray *sources = @[
            @{ @"type": @"ota", @"deviceMap": @[@"iPhone17,1"],
               @"links": @[@{ @"url": @"https://example.invalid/ota.aea", @"active": @YES }] },
            @{ @"type": @"ipsw", @"deviceMap": @[@"iPhone17,1"],
               @"links": @[@{ @"url": @"https://example.invalid/iPhone17,1_Restore.ipsw", @"active": @YES }] },
        ];
        bool isOTA = true;
        NSString *url = bestLinkFromSources(sources, @"iPhone17,1", &isOTA);
        if (![url isEqualToString:@"https://example.invalid/iPhone17,1_Restore.ipsw"] || isOTA) {
            fprintf(stderr, "restore IPSW was not preferred: %s OTA=%d\n", url.UTF8String ?: "(nil)", isOTA);
            return 1;
        }

        NSArray *otaOnly = @[ @{ @"type": @"ota", @"deviceMap": @[@"iPhone17,1"],
            @"links": @[@{ @"url": @"https://example.invalid/ota.aea", @"active": @YES }] } ];
        isOTA = false;
        url = bestLinkFromSources(otaOnly, @"iPhone17,1", &isOTA);
        if (![url isEqualToString:@"https://example.invalid/ota.aea"] || !isOTA) {
            fprintf(stderr, "OTA fallback changed\n");
            return 2;
        }

        bool pinOTA = true;
        NSString *pin = getFirmwareURLForPinnedBuild(@"iOS", @"24A446", @"iPhone17,1", &pinOTA);
        if (![pin containsString:@"iPhone17,1_27.0.1_24A446_Restore.ipsw"] || pinOTA) {
            fprintf(stderr, "iPhone17,1 pin missing\n");
            return 3;
        }
        puts("firmware restore preference and pins: PASS");
    }
    return 0;
}
'''
    with tempfile.TemporaryDirectory(prefix="cyanide-firmware-source-") as tmp:
        base = Path(tmp)
        path = base / "firmware_source.m"
        exe = base / "firmware_source"
        path.write_text(harness)
        cmd = ["xcrun", "clang", "-fobjc-arc", "-framework", "Foundation", "-lz",
               "-I", str(SRC),
               "-I", str(ROOT / "Cyanide/terminus/third_party/libgrabkernel2/include"),
               "-I", str(ROOT / "Cyanide/terminus/third_party/partial/include"),
               str(path), str(SRC / "utils.m"), "-o", str(exe)]
        subprocess.run(cmd, check=True)
        subprocess.run([str(exe)], check=True)
    print("PASS: downloader prefers restore IPSW, pins iPhone17,1, and probes range GET")


if __name__ == "__main__":
    main()
