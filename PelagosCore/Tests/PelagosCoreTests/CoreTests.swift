// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import XCTest

final class CoreTests: XCTestCase {
    private func utc(_ s: String) -> Date { ISO8601DateFormatter().date(from: s)! }
    private var athens: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Athens")!; return c }

    // MARK: Languages
    func testSupportedDeviceLanguageComesFirst() {
        for (device, app) in [("el-GR", "el"), ("en-GB", "en"), ("fr-CA", "fr"), ("de-AT", "de"), ("pt-BR", "pt-PT"), ("nn-NO", "nb"), ("sr-Latn-RS", "sr"), ("sv", "sv"), ("uk-UA", "uk")] {
            XCTAssertEqual(Languages.resolve(preferred: [device]), app, device)
        }
        XCTAssertEqual(Languages.resolve(preferred: ["ja-JP", "it-IT", "en"]), "it", "the second device language is used when the first is missing")
    }
    func testOtherLanguagesFallBackToEnglishOrGreek() {
        for d in ["ja", "ar-EG", "zh-Hans", "hi"] {
            XCTAssertEqual(Languages.resolve(preferred: [d]), "en")
            XCTAssertEqual(Languages.resolve(preferred: [d], fallback: "el"), "el")
        }
        XCTAssertEqual(Languages.resolve(preferred: []), "en"); XCTAssertEqual(Languages.resolve(preferred: ["ja"], fallback: "nonsense"), "en")
    }
    func testStoriesAreGreekOrEnglish() { XCTAssertEqual(["el", "en", "fr", "pt-PT"].map(Languages.story), ["el", "en", "en", "en"]) }

    // MARK: Search
    func testSearchIgnoresAccentsAndCase() {
        for q in ["τσιπουρα", "ΤΣΙΠΟΎΡΑ", "Gilt", "sparus AUR", " gilthead "] { XCTAssertTrue(Library.search(q, language: "en").contains { $0.id == "gilthead" }, q) }
        XCTAssertTrue(Library.search("no such fish", language: "en").isEmpty)
        XCTAssertEqual(Library.search("", language: "el").count, Library.fish.count)
    }
    func testFiltersWorkTogether() {
        for r in Region.allCases { for f in Library.search("", region: r, group: .sharks, language: "en") { XCTAssertTrue(f.regions.contains(r)); XCTAssertEqual(f.group, .sharks) } }
        XCTAssertTrue(Library.search("", habitat: .river, language: "en").allSatisfy { $0.habitat == .river })
    }

    // MARK: Fish of the day
    func testEveryRegionHasAFishEveryDay() {
        for r in Region.allCases { for d in stride(from: 0, to: 366, by: 5) { XCTAssertNotNil(Library.fishOfTheDay(utc("2026-01-01T12:00:00Z").addingTimeInterval(Double(d) * 86_400), region: r), "\(r) \(d)") } }
    }
    func testFishChangesAtLocalMidnightAndDoesNotRepeatSoon() {
        let c = athens
        XCTAssertEqual(Library.fishOfTheDay(utc("2026-06-14T21:00:00Z"), region: .aegean, calendar: c), Library.fishOfTheDay(utc("2026-06-15T20:59:59Z"), region: .aegean, calendar: c))
        let week = (1...7).compactMap { Library.fishOfTheDay(utc("2026-06-0\($0)T12:00:00Z"), region: .aegean, calendar: c)?.id }
        XCTAssertEqual(Set(week).count, 7)
    }

    // MARK: Sun and Moon
    func testSunInAthens() throws {
        let s = try XCTUnwrap(Sky.sun(on: utc("2026-06-21T12:00:00Z"), latitude: 37.98, longitude: 23.73, calendar: athens))
        XCTAssertEqual(s.rise.timeIntervalSince(utc("2026-06-21T03:03:00Z")), 0, accuracy: 180); XCTAssertEqual(s.set.timeIntervalSince(utc("2026-06-21T17:51:00Z")), 0, accuracy: 180)
    }
    func testMidnightSunHasNoSunset() { XCTAssertNil(Sky.sun(on: utc("2026-06-21T12:00:00Z"), latitude: 71, longitude: 25)) }
    func testMoonAtTheEclipsesOf2026() {
        let new = Sky.moonAngle(utc("2026-08-12T17:37:00Z")), full = Sky.moonAngle(utc("2026-08-28T04:18:00Z"))
        XCTAssertLessThan(min(new, 360 - new), 1.5); XCTAssertEqual(full, 180, accuracy: 1.5)
        XCTAssertEqual(Sky.moonPhase(utc("2026-08-12T17:37:00Z")), 0); XCTAssertEqual(Sky.moonPhase(utc("2026-08-28T04:18:00Z")), 4)
        XCTAssertTrue(Sky.springTide(utc("2026-08-12T17:37:00Z"))); XCTAssertFalse(Sky.springTide(utc("2026-08-20T04:00:00Z")))
    }

    // MARK: Sea advice
    func testThunderAlwaysMeansStayAshore() {
        for a in SeaCheck.Activity.allCases { let r = SeaCheck(activity: a, wind: 0, thunder: true).advice(waterTemperature: 25); XCTAssertEqual(r.verdict, .stay); XCTAssertEqual(r.reasons.first, .thunder) }
    }
    func testAdviceNeverGetsMilderWhenTheSeaGetsWorse() {
        for a in SeaCheck.Activity.allCases { for w in SeaCheck.Waves.allCases { for wind in 0..<12 {
            let now = SeaCheck(activity: a, wind: wind, waves: w).advice(waterTemperature: 20).verdict
            XCTAssertLessThanOrEqual(now, SeaCheck(activity: a, wind: wind + 1, waves: w).advice(waterTemperature: 20).verdict)
            if let up = SeaCheck.Waves(rawValue: w.rawValue + 1) { XCTAssertLessThanOrEqual(now, SeaCheck(activity: a, wind: wind, waves: up).advice(waterTemperature: 20).verdict) }
        } } }
    }
    func testCalmWarmDaylightIsGoodAndNightSnorkellingIsNot() {
        XCTAssertEqual(SeaCheck(activity: .snorkel, wind: 1).advice(waterTemperature: 24).reasons, [.fine])
        XCTAssertEqual(SeaCheck(activity: .snorkel, wind: 1).advice(waterTemperature: 24, isDark: true).verdict, .stay)
        XCTAssertEqual(SeaCheck(activity: .snorkel, wind: 1).advice(waterTemperature: 12).reasons, [.cold])
    }

    // MARK: Saved data
    func testStateSurvivesSaving() throws {
        let s = Store(folder: URL.temporaryDirectory.appending(path: UUID().uuidString)); defer { try? FileManager.default.removeItem(at: s.folder) }
        var a = AppState(region: .nordic); a.favourites = ["cod"]; a.sightings = [Sighting(fish: "cod", date: utc("2026-06-15T10:00:00Z"), note: "Καλό")]; a.check.wind = 7
        try s.save(a); XCTAssertEqual(s.load(), a)
    }
    func testUnreadableStateIsKept() throws {
        let s = Store(folder: URL.temporaryDirectory.appending(path: UUID().uuidString)); defer { try? FileManager.default.removeItem(at: s.folder) }
        try FileManager.default.createDirectory(at: s.folder, withIntermediateDirectories: true); try Data("broken".utf8).write(to: s.folder.appending(path: "state.json"))
        XCTAssertEqual(s.load().favourites, []); XCTAssertEqual(try String(contentsOf: s.folder.appending(path: "state-unreadable.json"), encoding: .utf8), "broken")
    }
    func testRegionFollowsTheDeviceCountry() { XCTAssertEqual(["GR", "CY", "IT", "PT", "NO", "FI", "CZ", "JP", nil].map(Region.initial), [.aegean, .aegean, .mediterranean, .iberian, .nordic, .baltic, .rivers, .aegean, .aegean]) }

    // MARK: Privacy check
    func testTheAuditFindsTrackingCode() {
        XCTAssertEqual(PrivacyAudit.scan(Data("xx\(PrivacyAudit.forbidden[0])xx".utf8), file: "a").count, 1)
        XCTAssertTrue(PrivacyAudit.scan(Data("a quiet sea".utf8), file: "a").isEmpty); XCTAssertFalse(PrivacyAudit.isGPL3("MIT"))
    }
}
