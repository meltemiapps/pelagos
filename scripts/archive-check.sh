#!/usr/bin/env bash
# Release archive without signing: proves that the iPhone, iPad and Apple Watch apps and all widgets build for real devices,
# then checks the things App Store Connect rejects most often.
set -uo pipefail
source "$(dirname "$0")/env.sh"
XC_PATHS[3]="$BUILD/DerivedData-archive"       # apart from the test builds
cd "$ROOT" && xcodegen generate --quiet || exit 1
A="$BUILD/Pelagos.xcarchive"; LOG="$BUILD/logs/archive-check.log"; rm -rf "$A"
xcodebuild -scheme Pelagos -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO "${XC_PATHS[@]}" \
  archive -archivePath "$A" > "$LOG" 2>&1 || { grep -E "error:" "$LOG" | sort -u; exit 1; }
grep -E "warning:|\*\* ARCHIVE" "$LOG" | sort -u
python3 - "$A/Products/Applications/Pelagos.app" <<'P'
import pathlib, plistlib, subprocess, sys
app = pathlib.Path(sys.argv[1]); bad = []
parts = [app, app/"PlugIns/PelagosWidgets.appex", app/"Watch/PelagosWatch.app", app/"Watch/PelagosWatch.app/PlugIns/PelagosWatchWidgets.appex"]
versions = set()
for p in parts:
    i = plistlib.loads((p/"Info.plist").read_bytes()); versions.add((i["CFBundleShortVersionString"], i["CFBundleVersion"]))
    print(f'{p.name}: {i["CFBundleIdentifier"]} "{i["CFBundleDisplayName"]}" {i["CFBundleShortVersionString"]} ({i["CFBundleVersion"]}), needs {i["MinimumOSVersion"]}, {len(list(p.glob("*.lproj")))} languages')
    if not (p/"PrivacyInfo.xcprivacy").exists(): bad.append(f"{p.name}: no privacy manifest")
    if i.get("ITSAppUsesNonExemptEncryption") is not False: bad.append(f"{p.name}: no export compliance answer")
    if p.suffix == ".app" and not i.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon"): bad.append(f"{p.name}: no icon")
    exe = p/i["CFBundleExecutable"]
    links = subprocess.run(["otool", "-L", str(exe)], capture_output=True, text=True).stdout; words = subprocess.run(["strings", "-a", str(exe)], capture_output=True, text=True).stdout.lower()
    bad += [f"{p.name}: links {x}" for x in ("AdSupport", "AppTrackingTransparency", "CoreLocation", "WebKit", "AdServices", "CFNetwork") if f"/{x}.framework" in links]
    bad += [f"{p.name}: contains {x}" for x in ("google-analytics.com", "firebaseapp", "firebaseio", "doubleclick", "app-measurement.com", "facebook.com", "appsflyer", "adjust.com", "mixpanel", "amplitude", "sentry.io", "crashlytics", "segment.io", "posthog") if x in words]
bad += [f"unexpected framework: {x.name}" for x in app.rglob("*.framework")]
if len(versions) > 1: bad.append(f"versions differ: {versions}")
print("\n".join(bad) or "Archive checks passed"); sys.exit(bool(bad))
P
