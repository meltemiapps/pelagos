#!/usr/bin/env bash
# Unsigned Release archive, kept in build/archives.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT" && xcodegen generate --quiet || exit 1
A="$BUILD/archives/Pelagos.xcarchive"; LOG="$BUILD/logs/archive.log"; rm -rf "$A"
xcodebuild archive "${XC_PATHS[@]}" -scheme Pelagos -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO -archivePath "$A" > "$LOG" 2>&1; S=$?
grep -E "error:|warning:|\*\* " "$LOG" | sort -u | head -40
exit $S
