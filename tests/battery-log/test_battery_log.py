#!/usr/bin/env python3
"""iOS 27 reads battery details from a copy of iOS's battery log first."""
import pathlib, re, sqlite3, subprocess, tempfile
ROOT = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
MAIN = '''
#import "battery_log.h"
int main(int c, char **v) { @autoreleasepool {
    NSString *e = nil; NSDictionary *d = battery_log_read_database(@(v[1]), &e);
    printf("%s|%d|%d|%d|%d|%s\\n", d ? "ok" : "nil", [d[@"CycleCount"] intValue], [d[@"Temperature"] intValue],
           [d[@"DesignCapacity"] intValue], d[@"Secret"] != nil, e.UTF8String ?: "");
} }'''
with tempfile.TemporaryDirectory() as t:
    t = pathlib.Path(t); (t / "main.m").write_text(MAIN)
    subprocess.run(["xcrun", "--sdk", "macosx", "clang", "-fobjc-arc", "-fmodules", "-Werror=incompatible-pointer-types",
                    "-I", ROOT / "utils", t / "main.m", ROOT / "utils/battery_log.m", "-framework", "Foundation",
                    "-lsqlite3", "-o", t / "t"], check=True)
    def read(name, *sql):
        db = sqlite3.connect(t / name)
        for s in sql: db.execute(s)
        db.commit(); db.close()
        return subprocess.run([t / "t", t / name], capture_output=True, text=True, check=True).stdout.strip()
    T = "PLBatteryAgent_EventBackward_Battery"
    make = f"create table {T} (ID integer, timestamp real, CycleCount integer, Temperature real, DesignCapacity integer, Secret integer)"
    # Newest by time, not by row; degrees become hundredths; other columns stay out.
    assert read("a", make, f"insert into {T} values (1, 20, 812, 27.5, 3046, 9)", f"insert into {T} values (2, 10, 811, 30, 3046, 9)") == "ok|812|2750|3046|0|"
    assert read("b", make, f"insert into {T} values (1, 20, 812, 2750, 3046, 9)").startswith("ok|812|2750|")
    assert "no entries" in read("c", make)
    assert "could not be read" in read("d", "create table other (x)")
    assert "no cycle count" in read("e", make, f"insert into {T} values (1, 1, null, 25, 3046, 9)")
settings = (ROOT / "SettingsViewController.m").read_text()
f = settings[settings.index("void settings_battery_info_async("):]; f = f[:f.index("\n}\n")]
assert "terminus_backend_springboard_session_supported()" in f
# The log comes before any SpringBoard session, and phones that can't open one never try.
assert f.index("settings_battery_props_log(") < f.index("settings_ensure_springboard_remote_call_locked")
assert re.search(r"if \(ready && file_access_applies\(\) &&\s*!terminus_backend_springboard_session_supported\(\) &&\s*!TerminusA13LegacySessionSupported\(\).*?else if \(ready\).*?settings_ensure_springboard_remote_call_locked", f, re.S)
print("battery log ok")
