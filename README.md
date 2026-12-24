# Pelagos Fish Finder

**Coming soon to the App Store.** Website: [meltemiapps.co.uk/pelagos](https://meltemiapps.co.uk/pelagos/)

An iPhone, iPad and Apple Watch guide to the fish of European seas, rivers and lakes: their names, groups, stories, seasons,
places and the advice that goes with them. GPL-3.0-or-later. No tracking, no data collection, no network connections.

## Build

Needs Xcode 27 and XcodeGen. Always build through `scripts/`, never with plain `xcodebuild`: the scripts keep DerivedData,
archives, package caches, temporary files and simulators in `build/`, on the same disk as the source. They run under bash and
refuse to run outside `/Volumes/P310-01/Developer` unless `ALLOW_ANY_DISK=1` is set.

| Command | What it does |
| --- | --- |
| `bash scripts/build.sh` | Builds the iOS and watchOS apps for the simulator |
| `bash scripts/audit.sh` | Privacy, licence and translation checks on the source |
| `bash scripts/core-tests.sh` | Runs the tests of `PelagosCore` on the Mac, without a simulator |
| `bash scripts/test.sh` | Unit and screen tests on "Pelagos iPhone", then "Pelagos iPad" |
| `bash scripts/watch-test.sh` | Opens every page of the watch app in Greek and English |
| `bash scripts/shots.sh "Pelagos iPad"` | Copies the pictures of the last test run to `build/shots/` |
| `bash scripts/archive-check.sh` | Unsigned Release archive, with checks on what is inside |
| `bash scripts/ship-testflight.sh` | Signs and uploads to TestFlight. Never submits to App Review |

## Layout

- `PelagosCore/`: the data and all logic, without any user interface. JSON files and thumbnails are in its `Resources/`.
- `App/`, `Watch/`: the two apps. `SharedApp/` is their common model and the link between them.
- `Widgets/`, `WatchWidgets/`, `WidgetsShared/`: Home Screen, Lock Screen and watch face widgets.
- `Shared/`: language choice, words for data values, the glass look, texts and the privacy manifest.
- `tools/`: makes the icon, the texts and the fish data. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Licences

The code and the stories are GPL-3.0-or-later, see [LICENSE](LICENSE) and the extra permission for the App Store in
[COPYING.APPSTORE.md](COPYING.APPSTORE.md). Each photo and video keeps the free licence of its author, named in the app next to
the picture and on the credits screen. Names and Red List status come from Wikidata (CC0). Month by month records are counted
from GBIF occurrences under CC0 and CC BY 4.0.
