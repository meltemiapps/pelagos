// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import XCTest

/// Checks the guide itself. Contributors who add a fish run these.
final class DataTests: XCTestCase {
    func testTheGuideIsThere() {
        XCTAssertGreaterThanOrEqual(Library.fish.count, 70); XCTAssertGreaterThanOrEqual(Library.places.count, 25); XCTAssertEqual(Library.articles.count, 8)
        XCTAssertEqual(Set(Library.fish.map(\.id)).count, Library.fish.count); XCTAssertEqual(Set(Library.fish.map(\.scientific)).count, Library.fish.count)
    }
    func testEveryFishIsCompleteInGreekAndEnglish() {
        for f in Library.fish {
            for l in ["en", "el"] {
                XCTAssertNotNil(f.names[l], "\(f.id) has no \(l) name"); let t = f.text[l]
                for s in [t?.look, t?.story, t?.tip] { XCTAssertGreaterThan(s?.count ?? 0, 25, "\(f.id) \(l)") }
            }
            XCTAssertNotNil((f.text["el"]?.story ?? "").range(of: "[α-ω]", options: .regularExpression), "\(f.id): the Greek story is not Greek")
            XCTAssertNotEqual(f.text["el"]?.story, f.text["en"]?.story)
            XCTAssertFalse(f.regions.isEmpty, f.id); XCTAssertEqual(f.depth.count, 2, f.id); XCTAssertLessThanOrEqual(f.depth[0], f.depth[1], f.id); XCTAssertGreaterThan(f.size, 0, f.id)
            XCTAssertFalse(f.family.isEmpty, f.id); XCTAssertEqual(f.scientific.split(separator: " ").count, 2, f.id)
        }
    }
    func testLinksBetweenFishWork() {
        for f in Library.fish { for o in f.eats + f.like { XCTAssertNotNil(Library.fish(o), "\(f.id) links to \(o)"); XCTAssertNotEqual(o, f.id) } }
        let linked = Library.fish.filter { !Library.related(to: $0).isEmpty }.count
        XCTAssertGreaterThan(Double(linked), Double(Library.fish.count) * 0.8)
    }
    func testSeasonsHaveTwelveMonths() {
        for f in Library.fish { for (r, s) in f.seen {
            XCTAssertNotNil(Region(rawValue: r)); XCTAssertEqual(s.count, 12); XCTAssertTrue(s.allSatisfy { "0123".contains($0) }); XCTAssertTrue(s.contains("3"), "\(f.id) \(r)")
        } }
    }
    func testEveryPhotoAndVideoNamesItsAuthorAndAFreeLicence() {
        for f in Library.fish {
            XCTAssertNotNil(f.photo, "\(f.id) has no photo"); XCTAssertNotNil(Library.thumbnail(f.id), "\(f.id) has no thumbnail")
            for c in [f.photo, f.video].compactMap({ $0 }) {
                XCTAssertFalse(c.author.isEmpty, f.id); XCTAssertEqual(URL(string: c.page)?.host(), "commons.wikimedia.org", f.id)
                XCTAssertNotNil(c.license.range(of: "^(CC0|CC BY(-SA)? [0-9.]+|Public domain)", options: [.regularExpression, .caseInsensitive]), "\(f.id): \(c.license)")
                XCTAssertNil(c.license.range(of: "NC|ND", options: .regularExpression), "\(f.id): \(c.license)")
            }
        }
    }
    func testPlaces() {
        for p in Library.places {
            XCTAssertFalse(p.name("en").isEmpty); XCTAssertNotEqual(p.name("el"), p.id); XCTAssertGreaterThan(p.tip("el").count, 25, p.id); XCTAssertGreaterThan(p.tip("en").count, 25, p.id)
            XCTAssertTrue((27...72).contains(p.latitude) && (-32...43).contains(p.longitude), p.id); XCTAssertFalse(p.fish.isEmpty); XCTAssertNotNil(p.zoneName.flatMap { TimeZone(identifier: $0) }, "\(p.id): add its country to Place.zones")
            for f in p.fish { XCTAssertTrue(Library.fish(f)?.regions.contains(p.region) == true, "\(p.id): \(f) does not live in \(p.region)") }
        }
        for r in Region.allCases { XCTAssertTrue(Library.places.contains { $0.region == r }, "\(r) has no place"); XCTAssertGreaterThanOrEqual(Library.fish.filter { $0.regions.contains(r) }.count, 8, "\(r)") }
    }
    func testGroupsAreAllUsed() { for g in FishGroup.allCases { XCTAssertTrue(Library.fish.contains { $0.group == g }, "\(g)") } }
    func testDangerousFishSaySo() {
        for (id, h) in [("weever", Hazard.venom), ("lionfish", .venom), ("pufferfish", .deadly)] { XCTAssertTrue(Library.fish(id)?.hazards.contains(h) == true, id) }
    }
    func testGuides() {
        for a in Library.articles { for l in ["en", "el"] { let t = a.text(l); XCTAssertFalse(t.title.isEmpty); XCTAssertEqual(t.paragraphs.count, 3, a.id) }; XCTAssertNotEqual(a.text("en").title, a.text("el").title) }
        for id in ["conditions", "safety", "stings"] { XCTAssertTrue(Library.articles.contains { $0.id == id }) }
    }
}
