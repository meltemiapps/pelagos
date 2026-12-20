#!/usr/bin/env bash
# Builds the iPhone and iPad app and the Apple Watch app for the simulator.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT" && xcodegen generate --quiet || exit 1
S=0
for t in "Pelagos:iOS" "PelagosWatch:watchOS"; do
  LOG="$BUILD/logs/build-${t%%:*}.log"
  xcodebuild build "${XC_PATHS[@]}" -scheme "${t%%:*}" -destination "generic/platform=${t##*:} Simulator" > "$LOG" 2>&1 || S=1
  echo "== ${t%%:*}"; grep -E "error:|warning:|\*\* " "$LOG" | sort -u | head -40
done
exit $S
