#!/usr/bin/env bash
# App Store screenshots in English and Greek from this project's simulators, with a clean status bar.
# Writes docs/appstore/screenshots/<device>/<lang>-<n>-<screen>.png. Run scripts/build.sh first.
set -uo pipefail
source "$(dirname "$0")/env.sh"
cd "$ROOT"; OUT=docs/appstore/screenshots; P=$BUILD/DerivedData/Build/Products
SCREENS=("1-today|today|" "2-fish|fish|" "3-story|fish/gilthead|" "4-place|places/alonissos|" "5-sea|sea|")
shoot() { # device, kind, app path, bundle id
  local D="$1" K="$2"; mkdir -p "$OUT/$K"; rm -f "$OUT/$K/"*.png
  sim bootstatus "$D" -b >/dev/null; sim install "$D" "$3"
  [ "$K" != watch ] && sim status_bar "$D" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 --operatorName "" >/dev/null 2>&1
  for l in en el; do
    if [ "$K" = watch ]; then
      for s in "1-today|-page today" "2-sea|-page sea" "3-season|-page season" "4-fish|-fish gilthead"; do
        sim launch --terminate-running-process "$D" "$4" -uitest -now 2026-06-15T08:00:00Z ${s#*|} -AppleLanguages "($l)" >/dev/null; sleep 8
        sim io "$D" screenshot "$OUT/$K/$l-${s%%|*}.png" >/dev/null 2>&1; done
    else
      for s in "${SCREENS[@]}"; do IFS='|' read -r n u x <<< "$s"
        sim launch --terminate-running-process "$D" "$4" -uitest -now 2026-06-15T08:00:00Z -open "pelagos://$u" -AppleLanguages "($l)" -AppleLocale "$l" >/dev/null; sleep 7
        sim io "$D" screenshot "$OUT/$K/$l-$n.png" >/dev/null 2>&1; done
    fi
  done
  sim shutdown "$D"
}
shoot "Pelagos iPhone" iphone "$P/Debug-iphonesimulator/Pelagos.app" uk.co.meltemiapps.pelagos
shoot "Pelagos iPad" ipad "$P/Debug-iphonesimulator/Pelagos.app" uk.co.meltemiapps.pelagos
shoot "Pelagos Watch" watch "$P/Debug-watchsimulator/PelagosWatch.app" uk.co.meltemiapps.pelagos.watchkitapp
ls "$OUT"/*/ | head -40
