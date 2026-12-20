# Release report: Pelagos 1.0.0 (1)

20 December 2026. Built on the Mac mini with Xcode 27.2, from `/Volumes/P310-01/Developer/PelagosFishFinder`.

## What is in the app

| Part | Contents |
| --- | --- |
| `Pelagos` (iPhone, iPad, iOS 18) | Today, Fish, Places, Sea check and More. Tabs on iPhone, a sidebar on iPad |
| `PelagosWatch` (watchOS 11) | Fish of the day, sea, fish of the month, fish stories. Saved fish and region follow the iPhone |
| `PelagosWidgets`, `PelagosWatchWidgets` | "Fish of the day" and "Sea and season" for the Home Screen, Lock Screen and watch face. A tap opens the story |
| `PelagosCore` | Data, search, Sun and Moon, sea advice, privacy check. No user interface |

Data: 70 fish with a story, history, advice, photo and linked fish; 12 short videos; 27 places; 8 sea and river regions; 8 guides; a wider list of
1,185 recorded fish with names and Red List status. All of it is inside the app, which makes no network connections.
Contributors add fish through JSON files, described in [CONTRIBUTING.md](CONTRIBUTING.md).

## Tests

| Check | Result |
| --- | --- |
| Unit, data, language and privacy tests | 36 of 36 on iPhone and on iPad |
| Screen tests, including the widget gallery and the largest text size | 18 of 18 on iPhone and on iPad |
| Watch app: 4 pages in English and Greek | 8 of 8 open and keep running |
| Source audit (`scripts/audit.sh`) | 8 of 8 |
| Release archive and its checks (`scripts/archive-check.sh`) | Passed, with the watch app and all widgets inside |

Three test rounds were needed, of the six allowed.

| Round | Result | What changed afterwards |
| --- | --- | --- |
| 1 | 2 of 18 screen tests failed, on both devices | The delete button of a sighting could not be reached on its own, also for VoiceOver. One test looked for a link as plain text. Lists were crowded at the largest text size |
| 2 | Everything passed | Looking at the pictures showed a wrong Moon symbol on the watch. Fixed on all devices |
| 3 | Everything passed | The fish of the day photo is taller on iPad, because the head was cut off. Four iPad screen tests and the archive were run again after that |

The screens were also looked at with Reduce Transparency on: the cards and the tab bar turn solid. Pictures are in [docs/demo](docs/demo).

## Warnings

- The code compiles with warnings treated as errors, so it has none. The Release archive log has none either.
- Simulator logs contain Apple system messages that do not come from this code.

## Privacy and licence

- [x] No analytics, crash reporting, advertising, accounts or third-party packages
- [x] No networking, web view or location code. Links such as Apple Maps open in their own app, only when tapped
- [x] No permission is asked for
- [x] `PrivacyInfo.xcprivacy` in all four bundles: no tracking, no collected data
- [x] Finished programs scanned for tracking domains, advertising frameworks and embedded frameworks: none
- [x] GPLv3 in `LICENSE`, SPDX header in every Swift file, App Store permission in `COPYING.APPSTORE.md`
- [x] Licence, photo, video and data credits are readable in the app
- [ ] The source is not public yet. The GPL requires that people who get the app can get the source, so publish it before the app is public

## TestFlight

**Not uploaded.** The app was archived and signed with the developer team, and the upload was tried on 20 December 2026. App Store Connect refused it:

> App record with bundle identifier "uk.co.meltemiapps.pelagos" not found on App Store Connect.

To finish:

1. In App Store Connect choose Apps, then +, then New App. Platform iOS, name "Pelagos Fish Finder" (or another free name), primary language
   English (U.K.), bundle ID `uk.co.meltemiapps.pelagos`, SKU `pelagos`.
2. Run `bash scripts/ship-testflight.sh`. It signs and uploads, and never submits to App Review. For every later upload run
   `BUMP=1 bash scripts/ship-testflight.sh`.

Instead of step 2, in Xcode: open `build/archives/Pelagos-1.xcarchive`, then in the Organizer choose Distribute App, App Store Connect, Upload.

With an App Store Connect API key and an exported `.ipa`:

```bash
xcrun altool --upload-app -f Pelagos.ipa -t ios --apiKey KEY_ID --apiIssuer ISSUER_ID
```

## Known limits

- Stories, places and guides exist in Greek and English. Other languages show them in English with a note. The interface is in 35 languages.
- The translations and the Greek and English stories have not been checked by native speakers or a marine biologist.
- Some fish names are missing in some languages, most in Maltese, Albanian and Latvian. The English name is shown then. In the wider list
  only 101 fish have a Greek name.
- The sea temperatures are typical monthly values, not measurements. The sea check works from what the person sees and enters, and it
  does not replace a forecast. First aid and poisonous fish advice should be read by a qualified person before release.
- "Best months" counts when people recorded a fish. It also reflects when people go diving.
- The grey mullet and the garfish are shown as drawings, since no good free photo was found. Video exists for 12 fish only.
- Tested in simulators only. The app has not run on a real iPhone, iPad or Apple Watch. VoiceOver was not tested by hand.

## Where things are on the disks

Source, builds, package cache, temporary files, archives and this project's three simulators are in this folder on the SSD.
Xcode and Apple's simulator system images are on the internal disk; Apple offers no supported way to move them. Apple's tools also write
small logs and preference files to `~/Library`. Nothing that was already on the internal disk was moved or deleted.

## Recommendations for later versions

1. Have a Greek and an English marine biologist read the stories, and native speakers check the main languages.
2. Add stories in Italian, Spanish, French and German first: most visitors to these seas read one of them.
3. Ask local diving centres for their own photos and videos under a free licence, for the fish that now have a drawing or no video.
4. Add the protected areas, minimum catch sizes and closed seasons of each country, with a link to the official source.
5. Offer an optional, user-started download of more photos, kept on the device, if the app grows past the App Store's comfortable size.
6. Test on a real iPhone, iPad and Apple Watch, and once with VoiceOver from start to end.
