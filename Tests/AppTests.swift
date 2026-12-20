// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import UIKit
import XCTest
@testable import Pelagos

/// Checks the finished app bundle, as it would be shipped. These tests run inside the app.
final class AppBundleTests: XCTestCase {
    private func strings(_ language: String, _ table: String = "Localizable") throws -> [String: String] {
        let url = try XCTUnwrap(Bundle.main.url(forResource: table, withExtension: "strings", subdirectory: nil, localization: language), "\(table) is missing in \(language)")
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: Data(contentsOf: url), format: nil) as? [String: String])
    }
    private func specifiers(_ s: String) -> [String] { s.matches(of: /%(?:\d+\$)?(lld|@|%)/).map { String($0.output.1) }.filter { $0 != "%" }.sorted() }

    func testEveryLanguageIsInTheAppAndItsWidgets() throws {
        XCTAssertEqual(Set(Bundle.main.localizations).subtracting(["Base"]), Set(Languages.supported))
        XCTAssertEqual(Languages.supported.count, 35); XCTAssertEqual(Languages.supported.prefix(2), ["el", "en"])
        for part in ["PlugIns/PelagosWidgets.appex", "Watch/PelagosWatch.app", "Watch/PelagosWatch.app/PlugIns/PelagosWatchWidgets.appex"] {
            let b = try XCTUnwrap(Bundle(url: Bundle.main.bundleURL.appending(path: part)), part)
            XCTAssertEqual(Set(b.localizations).subtracting(["Base"]), Set(Languages.supported), part)
        }
    }
    func testEveryTextIsTranslatedWithTheSamePlaceholders() throws {
        let keys = Set(try strings("el").keys); XCTAssertGreaterThan(keys.count, 150)
        for language in Languages.supported {
            let table = try strings(language); XCTAssertEqual(Set(table.keys), keys, language)
            for (key, value) in table {
                XCTAssertFalse(value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "\(language): \(key)")
                XCTAssertEqual(specifiers(value), specifiers(key), "\(language): \(key)")
            }
        }
    }
    func testTranslationsAreNotEnglish() throws {
        let english = try strings("en")
        for language in Languages.supported where language != "en" {
            let same = try strings(language).filter { english[$0.key] == $0.value }
            XCTAssertLessThan(same.count, 10, "\(language) repeats English: \(same.keys.sorted())")
        }
    }
    @MainActor func testLanguageChoiceAndFallbackAreRemembered() throws {
        let d = try XCTUnwrap(UserDefaults(suiteName: "test")); d.removePersistentDomain(forName: "test"); defer { d.removePersistentDomain(forName: "test") }
        let l = Lang(defaults: d); XCTAssertNil(l.choice); XCTAssertEqual(l.fallback, "en")
        for code in Languages.supported { l.choice = code; XCTAssertEqual(l.code, code); XCTAssertEqual(l.bundle.bundleURL.lastPathComponent, "\(code).lproj"); XCTAssertFalse(Lang.ownName(code).isEmpty) }
        l.choice = "sv"; l.fallback = "el"; let again = Lang(defaults: d); XCTAssertEqual(again.code, "sv"); XCTAssertEqual(again.fallback, "el")
        d.set("xx", forKey: "language"); XCTAssertNil(Lang(defaults: d).choice)
    }

    func testTheShippedAppKeepsItsPrivacyPromises() {
        let report = PrivacyAudit.audit(bundle: Bundle.main.bundleURL)
        XCTAssertEqual(report.findings, []); XCTAssertTrue(report.passes)
        let info = Bundle.main.infoDictionary ?? [:]
        // No tracking prompt, no background activity, no exception to secure connections and no permission at all.
        for key in info.keys { XCTAssertFalse(key.hasSuffix("UsageDescription"), key) }
        for key in ["UIBackgroundModes", "NSAppTransportSecurity", "SKAdNetworkItems"] { XCTAssertNil(info[key], key) }
    }
    func testNoNetworkCodeInAnyBinary() throws {
        // Frameworks that the programs load, and the names of the classes that open connections.
        for p in ["Pelagos", "PlugIns/PelagosWidgets.appex/PelagosWidgets", "Watch/PelagosWatch.app/PelagosWatch", "Watch/PelagosWatch.app/PlugIns/PelagosWatchWidgets.appex/PelagosWatchWidgets"] {
            for f in [p, p + ".debug.dylib"] {
                guard let d = try? Data(contentsOf: Bundle.main.bundleURL.appending(path: f), options: .mappedIfSafe) else { XCTAssertTrue(f.hasSuffix("dylib"), f); continue }
                for m in ["_OBJC_CLASS_$_NSURLSession", "_OBJC_CLASS_$_NSURLConnection", "Network.framework/Network", "WebKit.framework/WebKit", "CoreLocation.framework/CoreLocation", "AdSupport.framework", "AppTrackingTransparency.framework"] { XCTAssertNil(d.range(of: Data(m.utf8)), "\(f): \(m)") }
            }
        }
    }

    func testEveryFishHasAPhotoThatOpens() throws {
        for f in Library.fish {
            let i = try XCTUnwrap(Media.photo(f.id).flatMap { UIImage(contentsOfFile: $0.path) }, f.id); XCTAssertGreaterThanOrEqual(max(i.size.width, i.size.height) * i.scale, 900, f.id)
            XCTAssertNotNil(Library.thumbnail(f.id).flatMap { UIImage(contentsOfFile: $0.path) }, f.id)
            XCTAssertEqual(Media.video(f.id) != nil, f.video != nil, "\(f.id): video and credit must come together")
        }
    }
    func testCatalogue() {
        XCTAssertGreaterThan(Media.catalogue.count, 900); XCTAssertEqual(Set(Media.catalogue.map(\.scientific)).count, Media.catalogue.count)
        XCTAssertTrue(Set(Media.catalogue.map(\.scientific)).isDisjoint(with: Library.fish.map(\.scientific)))
    }
    func testLogoAndIcon() {
        XCTAssertNotNil(UIImage(named: "Logo")); let icons = Bundle.main.object(forInfoDictionaryKey: "CFBundleIcons") as? [String: Any]; XCTAssertNotNil(icons?["CFBundlePrimaryIcon"])
    }
    @MainActor func testOwnClipsAreAddedAndDeleted() throws {
        let f = URL.temporaryDirectory.appending(path: "clip.mov"); try Data("x".utf8).write(to: f); defer { try? FileManager.default.removeItem(at: f) }
        let added = try Clips.add(f, to: "test-fish"); XCTAssertEqual(Clips.all("test-fish").map(\.lastPathComponent), [added.lastPathComponent])
        Clips.delete(added); XCTAssertTrue(Clips.all("test-fish").isEmpty)
    }
}
