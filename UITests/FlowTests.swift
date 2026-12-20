// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import XCTest

@MainActor
final class FlowTests: XCTestCase {
    private var app: XCUIApplication!
    private let areas = ["today", "fish", "places", "sea", "more"]
    override func setUp() async throws { continueAfterFailure = false }

    /// Starts from clean data in the Aegean on a June morning.
    private func launch(_ language: String = "en", more: [String] = []) {
        app = XCUIApplication()
        app.launchArguments = ["-uitest", "-now", "2026-06-15T08:00:00Z", "-AppleLanguages", "(\(language))", "-AppleLocale", language] + more
        app.launch(); XCTAssertTrue(app.wait(for: .runningForeground, timeout: 30))
    }
    private func id(_ name: String) -> XCUIElement { app.descendants(matching: .any)[name].firstMatch }
    private func see(_ e: XCUIElement, line: UInt = #line) { XCTAssertTrue(e.waitForExistence(timeout: 15), "\(e)", line: line) }

    /// Tabs on iPhone, sidebar on iPad.
    private func go(_ area: String) {
        let row = id("go-\(area)")
        if app.tabBars.firstMatch.waitForExistence(timeout: 3) { app.tabBars.buttons.element(boundBy: areas.firstIndex(of: area)!).tap() }
        else {
            if !row.waitForExistence(timeout: 3) { app.navigationBars.buttons.firstMatch.tap() }
            see(row); row.tap()
        }
    }
    /// Scrolls until the element can be tapped, then taps it.
    private func tap(_ name: String, line: UInt = #line) {
        let e = id(name); _ = e.waitForExistence(timeout: 3)
        for _ in 0..<14 where !(e.exists && e.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(e.isHittable, "\(name) cannot be tapped", line: line); e.tap()
    }
    private func shot(_ name: String) { let a = XCTAttachment(screenshot: app.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }

    func testEveryAreaOpens() {
        launch(); see(id("fish-of-the-day")); see(id("sea-strip"))
        for a in areas { go(a); sleep(1); shot(a) }
    }
    func testFishOfTheDayOpensItsStory() {
        launch(); tap("fish-of-the-day"); see(id("fish-name")); tap("photo"); see(id("close-photo")); shot("photo"); id("close-photo").tap(); see(id("fish-name"))
    }
    func testSearchInGreekWithoutAccents() {
        launch(); go("fish"); let s = app.searchFields.firstMatch; see(s); s.tap(); s.typeText("τσιπουρα"); see(id("fish-gilthead"))
        XCTAssertTrue(id("count").label.hasSuffix(" 1"), id("count").label); shot("search")
    }
    func testFilterByGroup() {
        launch(); go("fish"); tap("filter-group"); let b = app.buttons["Sharks"].firstMatch; see(b); b.tap()
        see(id("count")); XCTAssertNotEqual(id("count").label, "Fish with stories: 70"); shot("sharks")
    }
    func testFavouriteAndSighting() {
        launch(more: ["-open", "pelagos://fish/gilthead"]); see(id("fish-name")); XCTAssertEqual(id("fish-name").label, "Gilthead seabream")
        tap("favourite"); tap("saw-it"); see(id("save-sighting")); shot("editor"); id("save-sighting").tap()
        go("more"); tap("favourites"); see(id("fish-gilthead"))
        app.navigationBars.buttons.firstMatch.exists ? back() : (); tap("sightings"); see(id("delete-sighting")); shot("sightings"); id("delete-sighting").tap()
        XCTAssertTrue(id("delete-sighting").waitForNonExistence(timeout: 10))
    }
    private func back() { let b = app.navigationBars.buttons["BackButton"].firstMatch; b.exists ? b.tap() : app.navigationBars.buttons.element(boundBy: app.navigationBars.buttons.count > 1 ? 1 : 0).tap() }
    func testVenomousFishWarnsAndLeadsToFirstAid() {
        launch(more: ["-open", "pelagos://fish/lionfish"]); see(id("hazards")); shot("lionfish"); tap("First aid for stings and poison"); see(app.staticTexts.matching(NSPredicate(format: "label CONTAINS '112'")).firstMatch)
    }
    func testFishWithAndWithoutVideo() {
        launch(more: ["-open", "pelagos://fish/gilthead"]); see(id("fish-name")); let v = id("bundled-video")
        for _ in 0..<14 where !(v.exists && v.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(v.exists); shot("video"); app.terminate()
        launch(more: ["-open", "pelagos://fish/whitebream"]); see(id("fish-name")); let n = id("no-video")
        for _ in 0..<14 where !(n.exists && n.isHittable) { app.swipeUp(velocity: .slow) }
        XCTAssertTrue(n.exists); see(id("add-clip")); shot("no-video")
    }
    func testPlaceShowsItsFish() {
        launch(); go("places"); let p = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'place-'")).firstMatch; see(p); p.tap(); see(id("place-name")); shot("place")
    }
    func testSeaCheckChangesWithThunder() {
        launch(); go("sea"); see(id("verdict")); XCTAssertEqual(id("verdict").label, "Looks good")
        let t = app.switches["thunder"].firstMatch; for _ in 0..<6 where !(t.exists && t.isHittable) { app.swipeUp(velocity: .slow) }
        t.switches.firstMatch.exists ? t.switches.firstMatch.tap() : t.tap()
        for _ in 0..<3 { app.swipeDown() }
        XCTAssertEqual(id("verdict").label, "Stay ashore"); shot("thunder")
    }
    func testCatalogueSearch() {
        launch(); go("fish"); let s = app.searchFields.firstMatch; see(s); s.tap(); s.typeText("zzz\n"); tap("catalogue")
        see(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'idae'")).firstMatch); shot("catalogue")
    }

    func testDeviceLanguageIsUsedWhenSupported() {
        for (language, text) in [("en", "Pelagos collects nothing."), ("el", "Το Pelagos δεν συλλέγει τίποτα."), ("fr", "Pelagos ne collecte rien."), ("de", "Pelagos sammelt nichts."), ("es", "Pelagos no recopila nada."), ("it", "Pelagos non raccoglie nulla."), ("sv", "Pelagos samlar inte in något."), ("pl", "Pelagos niczego nie zbiera."), ("pt-PT", "O Pelagos não recolhe nada."), ("nl", "Pelagos verzamelt niets.")] {
            launch(language); go("more"); tap("privacy"); see(id("collects-nothing")); XCTAssertEqual(id("collects-nothing").label, text, language); app.terminate()
        }
    }
    func testUnsupportedLanguageFallsBackAndGreekCanBeChosen() {
        launch("ja"); go("more"); tap("settings"); see(app.navigationBars["Settings"]); tap("fallback")
        let greek = app.buttons["Ελληνικά"].firstMatch; see(greek); greek.tap(); see(app.navigationBars["Ρυθμίσεις"])
    }
    func testLanguageCanBeChangedInTheApp() {
        launch(); go("more"); tap("settings"); tap("language"); let greek = app.buttons["Ελληνικά"].firstMatch; see(greek); greek.tap()
        see(app.navigationBars["Ρυθμίσεις"]); shot("settings-greek")
    }
    func testPrivacyScreenPassesItsOwnCheck() { launch(); go("more"); tap("privacy"); see(id("audit-passed")); shot("privacy") }
    func testLicenceAndCredits() {
        launch(); go("more"); tap("license"); see(app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'GNU GENERAL PUBLIC LICENSE'")).firstMatch); app.terminate()
        launch(); go("more"); tap("credits"); see(app.staticTexts["Wikidata, CC0"]); shot("credits")
    }
    func testLargestTextKeepsEveryAreaUsable() {
        launch(more: ["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"]); for a in areas { go(a); sleep(1); shot("large-\(a)") }
    }
    /// Pictures for the App Store and for looking at the design, in both main languages.
    func testPicturesInGreekAndEnglish() {
        for l in ["el", "en"] {
            launch(l); sleep(2); for a in areas { go(a); sleep(1); shot("\(l)-\(a)") }
            app.terminate(); launch(l, more: ["-open", "pelagos://fish/gilthead"]); see(id("fish-name")); sleep(1); shot("\(l)-story"); app.swipeUp(); sleep(1); shot("\(l)-story-2"); app.terminate()
        }
    }
}
