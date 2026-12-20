// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// The guide that comes with the app, the widgets and the watch app. It is read from JSON files and needs no network.
public enum Library {
    public enum Relation: String, CaseIterable, Sendable { case eats, eatenBy, similar }

    /// Reads one of the JSON files. Contributors can check their own file with the same call.
    public static func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T { try JSONDecoder().decode(type, from: data) }
    private static func read<T: Decodable>(_ name: String, _ type: [T].Type) -> [T] {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else { return [] }
        return (try? decode(type, from: data)) ?? []
    }
    public static let fish: [Fish] = read("fish", [Fish].self)
    public static let places: [Place] = read("places", [Place].self)
    public static let articles: [Article] = read("articles", [Article].self)
    private static let index = Dictionary(fish.map { ($0.id, $0) }, uniquingKeysWith: { a, _ in a })

    public static func fish(_ id: String) -> Fish? { index[id] }
    public static func place(_ id: String) -> Place? { places.first { $0.id == id } }
    /// A small picture, for lists, widgets and the watch.
    public static func thumbnail(_ id: String) -> URL? { Bundle.module.url(forResource: "t-\(id)", withExtension: "heic") }

    /// The links of one fish: what it hunts, what hunts it and what it is easily confused with or related to.
    public static func related(to f: Fish) -> [(relation: Relation, fish: [Fish])] {
        let all: [(Relation, [Fish])] = [
            (.eats, f.eats.compactMap(fish)), (.eatenBy, fish.filter { $0.eats.contains(f.id) }),
            (.similar, fish.filter { $0.id != f.id && (f.like.contains($0.id) || $0.like.contains(f.id)) })]
        return all.filter { !$0.1.isEmpty }.map { (relation: $0.0, fish: $0.1) }
    }

    public static func search(_ text: String, region: Region? = nil, group: FishGroup? = nil, habitat: Habitat? = nil, language: String) -> [Fish] {
        let q = Languages.fold(text.trimmingCharacters(in: .whitespaces))
        return fish.filter { f in
            (region == nil || f.regions.contains(region!)) && (group == nil || f.group == group) && (habitat == nil || f.habitat == habitat)
                && (q.isEmpty || Languages.fold(f.scientific).contains(q) || f.names.values.contains { Languages.fold($0).contains(q) })
        }
        .sorted { $0.name(language).localizedCompare($1.name(language)) == .orderedAscending }
    }

    /// Fish that are recorded most in this month, best first. Ties keep the same order for everyone.
    public static func inSeason(_ region: Region, month: Int) -> [Fish] {
        fish.filter { $0.regions.contains(region) && $0.level(region, month: month) >= 2 }
            .sorted { ($1.level(region, month: month), $0.id) < ($0.level(region, month: month), $1.id) }
    }

    /// The same fish for everyone in a region on a given day. It prefers fish that are recorded there in this month.
    public static func fishOfTheDay(_ date: Date, region: Region, calendar: Calendar = .current) -> Fish? {
        let home = fish.filter { $0.regions.contains(region) }
        let season = inSeason(region, month: calendar.component(.month, from: date)).sorted { $0.id < $1.id }
        let pool = season.count >= 8 ? season : home
        guard !pool.isEmpty else { return nil }
        // A step that shares no factor with the pool visits every fish before any of them returns.
        var step = 11; while gcd(step, pool.count) != 1 { step += 1 }
        let d = calendar.dateComponents([.year, .month, .day], from: date)
        var utc = Calendar(identifier: .gregorian); utc.timeZone = .gmt
        let day = Int(((utc.date(from: DateComponents(year: d.year, month: d.month, day: d.day)) ?? date).timeIntervalSinceReferenceDate / 86_400).rounded())
        return pool[((day * step) % pool.count + pool.count) % pool.count]
    }
    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
}
