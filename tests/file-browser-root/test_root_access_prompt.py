#!/usr/bin/env python3
"""Root Access in the File Browser asks for kernel access itself instead of telling the user to run the chain."""
import pathlib
CY = pathlib.Path(__file__).resolve().parents[2] / "Cyanide"
F, S = (CY / "FileBrowserViewController.m").read_text(), (CY / "SettingsViewController.m").read_text()
def body(text, sig):
    i = text.index("\n" + sig); return text[i:text.index("\n}\n", i)]
b = body(F, "- (void)toggleRootAccess")
assert "if (fb_root_access_on()) { set(NO); return; }" in b          # turning off never asks
assert "if (ready) set(YES);" in b and b.count("set(YES)") == 1       # declined or failed: stays off
assert 'option(@"Root Access' not in F
b = body(S, "void settings_ensure_root_browser_async(")
assert b.index("pm_local_root_ensure_access(") < b.index("if (ready) { completion(YES); return; }") < b.index("settings_ensure_explicit_krw_async(")
# Left on from an earlier boot: one offer per folder, again on pull to refresh.
b = body(F, "- (void)offerRootAccessThenReload")
assert "if (self.askedForRoot) return;" in b and "self.askedForRoot = YES;" in b
assert "self.askedForRoot = NO;" in body(F, "- (void)pullToRefresh")
assert "if (self.offerRootOnAppear) [self offerRootAccessThenReload];" in body(F, "- (void)viewDidAppear:")
r = body(F, "- (void)reload\n")
assert "[me offerRootAccessThenReload]" in r and "request == me.reloadRequest" in r
b = body(F, "- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath\n{\n    [tableView deselectRowAtIndexPath:indexPath animated:YES];\n    if (!self.shown.count)")
assert b.index("if (e.viaRoot)") < b.index("settings_ensure_root_browser_async(") < b.rindex("[self openFile:e];")
print("root access prompt ok")
