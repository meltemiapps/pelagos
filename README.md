# Pelagos Fish Finder

iPhone, iPad and Apple Watch guide to fish. GPL-3.0-or-later. No tracking, no data collection.

Always build through `scripts/`, never with plain `xcodebuild`: the scripts keep DerivedData, archives, package caches,
temporary files and simulators in `build/`, on the same SSD as the source.

- `scripts/simulator.sh` creates the test iPhone
- `scripts/build.sh` builds the iOS and watchOS apps
- `scripts/test.sh` runs the tests on that iPhone
- `scripts/archive.sh` makes an unsigned archive
