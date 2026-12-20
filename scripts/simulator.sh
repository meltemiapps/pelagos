#!/usr/bin/env bash
# Creates this project's test iPhone in build/ if it is missing. It never boots it.
set -euo pipefail
source "$(dirname "$0")/env.sh"
sim list devices | grep -q "Pelagos iPhone (" || sim create "Pelagos iPhone" com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro com.apple.CoreSimulator.SimRuntime.iOS-27-2
sim list devices | grep Pelagos
