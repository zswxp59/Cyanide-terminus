#!/usr/bin/env python3
"""Kernelcache download retry/error tests and iPhone 14 profile validation.

Issues #98 and #129 both end in the same silent Terminus failure: the exact-build
kernelcache could not be downloaded. A single failed attempt used to be fatal,
and the bundled grabber's reason was lost. The downloader now retries three
times and carries the grabber's last error into the Terminus error/alert.
Issue #123 reported that the iPhone14,7 / 24B156 profile had been validated
for Terminus kernel R/W on a physical phone; its metadata said otherwise.
"""
from pathlib import Path
import json
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[2]
KRW = ROOT / "Cyanide/terminus/sources/krw/krw.m"
GRAB_H = ROOT / "Cyanide/terminus/third_party/libgrabkernel2/include/grabkernel.h"
GRAB_M = ROOT / "Cyanide/terminus/third_party/libgrabkernel2/src/grabkernel.m"
PROFILE = ROOT / "tools/terminus/device_profiles/iphone14,7-24b156.json"


def function_body(text, signature, open_char="{", close_char="}"):
    start = text.index(signature)
    begin = text.index(open_char, start)
    depth = 0
    for index in range(begin, len(text)):
        char = text[index]
        if char == open_char:
            depth += 1
        elif char == close_char:
            depth -= 1
            if depth == 0:
                return text[start:index + 1]
    raise AssertionError(f"unbalanced function: {signature}")


class KernelcacheDownloadTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.krw = KRW.read_text()
        cls.grab_h = GRAB_H.read_text()
        cls.grab_m = GRAB_M.read_text()
        cls.download = function_body(
            cls.krw,
            "- (BOOL)downloadKernelcacheToURL:(NSURL *)url",
        )

    def test_download_retries_and_reports_attempts(self):
        self.assertIn("for (NSUInteger attempt = 1; attempt <= 3; ++attempt)", self.download)
        self.assertIn("grab_kernelcache_for(os, imageBuild, machine, board,", self.download)
        self.assertIn("grab_kernelcache_last_error()", self.download)
        self.assertIn("KASLR KERNELCACHE attempt %lu/3 failed: %@", self.download)
        self.assertIn("[NSThread sleepForTimeInterval:(NSTimeInterval)attempt];", self.download)
        self.assertIn("image missing or smaller than 1 MB", self.download)
        # Success is only accepted after the file is real; a failed attempt is
        # always removed before the next one.
        self.assertIn("downloaded && size.unsignedLongLongValue >= (1ULL << 20)", self.download)
        self.assertIn("NSURLIsExcludedFromBackupKey", self.download)
        attempts = self.download.index("for (NSUInteger attempt = 1; attempt <= 3; ++attempt)")
        remove = self.download.index("removeItemAtURL:url error:nil", attempts)
        grab = self.download.index("grab_kernelcache_for(os, imageBuild", attempts)
        self.assertLess(remove, grab, "each attempt must remove any partial file first")

    def test_failure_reason_reaches_terminus_error(self):
        self.assertIn("NSString *downloadError = nil;", self.krw)
        self.assertIn("machine:machine build:build\n                                                  error:&downloadError", self.krw)
        self.assertIn('@"could not download the exact-build kernelcache: %@"', self.krw)
        self.assertIn("return [self fail:message code:12 error:error];", self.krw)
        self.assertIn("if (errorOut) *errorOut = failures.lastObject", self.download)
        self.assertIn("if (errorOut) *errorOut = @\"hw.target is hidden\";", self.download)

    def test_grabber_exposes_last_error_api(self):
        self.assertIn("NSString *grab_kernelcache_last_error(void);", self.grab_h)
        self.assertIn("static void SetGrabError(NSString *message)", self.grab_m)
        self.assertIn("NSString *grab_kernelcache_last_error(void)", self.grab_m)
        self.assertIn('SetGrabError(@"missing board configuration");', self.grab_m)
        self.assertIn('SetGrabError(@"missing firmware URL");', self.grab_m)
        self.assertIn('SetGrabError(@"missing output path");', self.grab_m)
        self.assertIn('SetGrabError([NSString stringWithFormat:@"could not open firmware archive: %@",', self.grab_m)
        self.assertIn('SetGrabError([NSString stringWithFormat:@"no firmware URL for %@ %@ (%@)",', self.grab_m)

    def test_grabber_error_api_returns_a_local_failure(self):
        harness = '''
#import <Foundation/Foundation.h>
#import "grabkernel.h"
bool download_kernelcache_for(NSString *boardconfig, NSString *zipURL, bool isOTA, NSString *outPath);

int main(void) {
    @autoreleasepool {
        if (grab_kernelcache_last_error() != nil) {
            fprintf(stderr, "a fresh grabber must have no error\\n");
            return 1;
        }
        BOOL ok = download_kernelcache_for(nil, @"https://example.invalid/x.ipsw", false, @"/tmp/unused.im4p");
        NSString *why = grab_kernelcache_last_error();
        if (ok || ![why isEqualToString:@"missing board configuration"]) {
            fprintf(stderr, "wrong local failure: ok=%d why=%s\\n", ok, why.UTF8String ?: "(nil)");
            return 2;
        }
        ok = download_kernelcache_for(@"v64sap", nil, false, @"/tmp/unused.im4p");
        why = grab_kernelcache_last_error();
        if (ok || ![why isEqualToString:@"missing firmware URL"]) {
            fprintf(stderr, "wrong missing-URL failure: ok=%d why=%s\\n", ok, why.UTF8String ?: "(nil)");
            return 3;
        }
        puts("grabber last-error API: PASS");
    }
    return 0;
}
'''
        sources = [
            ROOT / "Cyanide/terminus/third_party/libgrabkernel2/src/grabkernel.m",
            ROOT / "Cyanide/terminus/third_party/libgrabkernel2/src/appledb.m",
            ROOT / "Cyanide/terminus/third_party/libgrabkernel2/src/utils.m",
            ROOT / "Cyanide/terminus/third_party/partial/src/partial.m",
        ]
        includes = [
            ROOT / "Cyanide/terminus/third_party/libgrabkernel2/include",
            ROOT / "Cyanide/terminus/third_party/partial/include",
        ]
        with tempfile.TemporaryDirectory(prefix="cyanide-grab-error-") as temporary:
            base = Path(temporary)
            harness_path = base / "grab_error.m"
            executable = base / "grab_error"
            harness_path.write_text(harness)
            command = ["xcrun", "clang", "-fobjc-arc", "-framework", "Foundation", "-lz"]
            for include in includes:
                command += ["-I", str(include)]
            command += [str(source) for source in sources] + [str(harness_path), "-o", str(executable)]
            subprocess.run(command, check=True)
            subprocess.run([str(executable)], check=True)


class IPhone14ValidationTests(unittest.TestCase):
    def test_profile_marks_the_reported_validation(self):
        profile = json.loads(PROFILE.read_text())
        self.assertIs(profile["runtime_validated"], True)
        self.assertEqual(profile["machine"], "iPhone14,7")
        self.assertEqual(profile["build"], "24B156")
        self.assertEqual(
            profile["kernel_sha256"],
            "3bdfeb700abb35393b185234acc5ee95b153be8c5cbc2f55fcc01dd7f83a9b6b",
        )
        self.assertIn("validated", profile["status"].lower())
        self.assertIn("issue #123", profile["source"])
        self.assertIn("evidence", profile)

    def test_identity_manifest_keeps_the_iphone14_7_pair(self):
        # Upstream removed per-target carrier metadata. Cyanide keeps only the
        # canonical identifier row that its offset allowlist and helper use.
        manifest = (ROOT / "Cyanide/terminus/sources/krw/target_profile.m").read_text()
        self.assertIn(
            '{ .identifier = "iphone14,7-24B156", .machine = "iPhone14,7", '
            '.build = "24B156" },', manifest)
        self.assertNotIn("zero_s9_h18.hwx", manifest)
        self.assertNotIn("KRWCapabilityArbitraryMappedWrite", manifest)


if __name__ == "__main__":
    unittest.main()
