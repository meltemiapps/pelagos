#!/usr/bin/env bash
# Runs the tests on this project's own simulator, then shuts it down.
set -uo pipefail
source "$(dirname "$0")/env.sh"
bash "$ROOT/scripts/simulator.sh" >/dev/null || exit 1
cd "$ROOT" && xcodegen generate --quiet || exit 1
N="Pelagos iPhone"; LOG="$BUILD/logs/test.log"; RES="$BUILD/results/test.xcresult"; rm -rf "$RES"
# DVTSimulatorSetLocation points Xcode at the simulators in build/.
xcodebuild test "${XC_PATHS[@]}" "-DVTSimulatorSetLocation=$DEVICES" -scheme Pelagos -destination "platform=iOS Simulator,name=$N" -parallel-testing-enabled NO -resultBundlePath "$RES" "$@" > "$LOG" 2>&1; S=$?
grep -E "error:|warning:|Executed [0-9]+ test|Test run with|\*\* " "$LOG" | sort -u | head -40
sim shutdown "$N" 2>/dev/null
exit $S
