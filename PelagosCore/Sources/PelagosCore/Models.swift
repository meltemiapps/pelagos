// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// Friendly groups. Every fish of the guide belongs to one.
public enum FishGroup: String, Codable, CaseIterable, Sendable { case breams, bass, tunas, silver, wrasses, flatfish, cods, eels, spiny, curious, rays, sharks, salmonids, river }
public enum Habitat: String, Codable, CaseIterable, Sendable { case reef, sand, seagrass, open, deep, estuary, kelp, river, lake }
public enum Hazard: String, Codable, CaseIterable, Sendable { case venom, bite, shock, toxic, deadly, invasive }
/// IUCN Red List categories, as recorded in Wikidata.
public enum Status: String, Codable, CaseIterable, Sendable { case LC, NT, VU, EN, CR, EW, EX, DD }

public enum Region: String, Codable, CaseIterable, Sendable {
    case aegean, mediterranean, blacksea, iberian, atlantic, nordic, baltic, rivers

    /// Typical surface temperatures in °C, January first. Rounded averages for the whole region, not a measurement.
    public var temperatures: [Int] {
        switch self {
        case .aegean: [15, 15, 15, 16, 19, 23, 25, 26, 24, 21, 19, 17]
        case .mediterranean: [14, 13, 14, 15, 18, 22, 25, 26, 24, 21, 18, 15]
        case .blacksea: [8, 7, 8, 10, 16, 21, 25, 25, 22, 18, 14, 10]
        case .iberian: [15, 14, 14, 15, 16, 18, 19, 20, 20, 18, 17, 15]
        case .atlantic: [10, 9, 9, 10, 12, 14, 16, 17, 16, 14, 12, 11]
        case .nordic: [6, 5, 5, 6, 8, 11, 13, 14, 12, 10, 8, 7]
        case .baltic: [3, 2, 2, 4, 9, 14, 18, 18, 15, 11, 8, 5]
        case .rivers: [5, 5, 7, 10, 14, 18, 20, 20, 17, 12, 8, 5]
        }
    }
    public func temperature(month: Int) -> Int { temperatures[(month + 11) % 12] }
    /// The water that gives a region its colours.
    public var habitat: Habitat {
        switch self { case .aegean: .seagrass; case .mediterranean: .reef; case .blacksea: .estuary; case .iberian: .open; case .atlantic: .sand; case .nordic: .kelp; case .baltic: .lake; case .rivers: .river }
    }
    public static func initial(country: String?) -> Region {
        switch country {
        case "IT", "MT", "HR", "SI", "BA", "ME", "AL", "MC", "SM", "VA": .mediterranean
        case "BG", "RO", "UA", "RU", "GE", "MD": .blacksea
        case "ES", "PT", "AD", "GI": .iberian
        case "GB", "IE", "FR", "NL", "BE", "IM", "JE", "GG": .atlantic
        case "NO", "IS", "FO", "GL": .nordic
        case "SE", "FI", "EE", "LV", "LT", "PL", "DE", "DK", "AX": .baltic
        case "CZ", "SK", "HU", "AT", "CH", "RS", "MK", "BY", "LU", "LI", "XK": .rivers
        default: .aegean
        }
    }
}

public struct Credit: Codable, Hashable, Sendable { public let author, license, page: String }

/// A fish of the guide, with its stories.
public struct Fish: Codable, Identifiable, Hashable, Sendable {
    public struct Text: Codable, Hashable, Sendable { public let look, story, tip: String }
    public let id, scientific, order, family: String
    public let group: FishGroup
    public let habitat: Habitat
    public let regions: [Region]
    /// Metres, shallowest and deepest.
    public let depth: [Int]
    /// The greatest usual length in centimetres.
    public let size: Int
    public let hazards: [Hazard]
    public let status: Status?
    public let eats, like: [String]
    public let names: [String: String]
    public let text: [String: Text]
    /// Region to twelve digits from 0 to 3, January first: how often it is recorded compared with its own best month.
    public let seen: [String: String]
    public let photo: Credit?
    public let video: Credit?

    public func name(_ language: String) -> String { names[Languages.data(language)] ?? names["en"] ?? scientific }
    public func story(_ language: String) -> Text { text[Languages.story(language)] ?? text["en"] ?? Text(look: "", story: "", tip: "") }
    /// Twelve levels, or nil when there are too few records to say.
    public func season(_ region: Region) -> [Int]? { seen[region.rawValue].flatMap { s in let d = s.compactMap(\.wholeNumberValue); return d.count == 12 ? d : nil } }
    public func level(_ region: Region, month: Int) -> Int { season(region)?[(month + 11) % 12] ?? 0 }
}

/// One line of the wider catalogue: a fish without a story of its own.
public struct CatalogFish: Codable, Identifiable, Hashable, Sendable {
    public let scientific, order, family: String
    public let status: Status?
    public let names: [String: String]
    public let regions: [Region]
    public var id: String { scientific }
    public func name(_ language: String) -> String { names[Languages.data(language)] ?? names["en"] ?? scientific }
}

public struct Place: Codable, Identifiable, Hashable, Sendable {
    public let id, country: String
    public let region: Region
    public let habitat: Habitat
    public let latitude, longitude: Double
    public let names, tips: [String: String]
    public let fish: [String]
    public func name(_ language: String) -> String { names[Languages.story(language)] ?? id }
    public func tip(_ language: String) -> String { tips[Languages.story(language)] ?? "" }
    private static let zones = ["GR": "Athens", "CY": "Nicosia", "IT": "Rome", "FR": "Paris", "HR": "Zagreb", "MT": "Malta", "RO": "Bucharest", "TR": "Istanbul", "BG": "Sofia", "PT": "Lisbon", "ES": "Madrid",
                                "GB": "London", "IE": "Dublin", "NL": "Amsterdam", "NO": "Oslo", "SE": "Stockholm", "DK": "Copenhagen", "EE": "Tallinn", "SI": "Ljubljana", "CZ": "Prague"]
    /// Clock times at a place are always local. nil for a country that is not in the list yet.
    public var zoneName: String? {
        if country == "PT" && longitude < -20 { return "Atlantic/Azores" }
        if country == "ES" && latitude < 30 { return "Atlantic/Canary" }
        return country == "IS" ? "Atlantic/Reykjavik" : country == "CY" ? "Asia/Nicosia" : Self.zones[country].map { "Europe/" + $0 }
    }
    public var timeZone: TimeZone { zoneName.flatMap { TimeZone(identifier: $0) } ?? .current }
    public func sun(on date: Date) -> (rise: Date, set: Date)? {
        var c = Calendar(identifier: .gregorian); c.timeZone = timeZone
        return Sky.sun(on: date, latitude: latitude, longitude: longitude, calendar: c)
    }
}

public struct Article: Codable, Identifiable, Hashable, Sendable {
    public struct Body: Codable, Hashable, Sendable { public let title: String; public let paragraphs: [String] }
    public let id, symbol: String
    public let body: [String: Body]
    public func text(_ language: String) -> Body { body[Languages.story(language)] ?? body["en"] ?? Body(title: id, paragraphs: []) }
}
