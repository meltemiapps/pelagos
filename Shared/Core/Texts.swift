// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import Foundation

/// Words for the values of the core package, in the chosen language.
@MainActor enum Texts {
    static var language: String { Lang.shared.code }
    static func group(_ g: FishGroup) -> String {
        switch g {
        case .breams: L("Sea breams"); case .bass: L("Bass and groupers"); case .tunas: L("Ocean hunters"); case .silver: L("Small silver fish"); case .wrasses: L("Wrasses and parrotfish")
        case .flatfish: L("Flatfish"); case .cods: L("Cod family"); case .eels: L("Eels"); case .spiny: L("Spiny and venomous"); case .curious: L("Curious shapes")
        case .rays: L("Rays"); case .sharks: L("Sharks"); case .salmonids: L("Salmon and trout"); case .river: L("Rivers and lakes")
        }
    }
    static func habitat(_ h: Habitat) -> String {
        switch h {
        case .reef: L("Rocky reef"); case .sand: L("Sand"); case .seagrass: L("Seagrass"); case .open: L("Open sea"); case .deep: L("Deep water")
        case .estuary: L("River mouth"); case .kelp: L("Kelp forest"); case .river: L("River"); case .lake: L("Lake")
        }
    }
    static func region(_ r: Region) -> String {
        switch r {
        case .aegean: L("Aegean and Cyprus"); case .mediterranean: L("Central Mediterranean"); case .blacksea: L("Black Sea"); case .iberian: L("Iberian Atlantic")
        case .atlantic: L("Northeast Atlantic"); case .nordic: L("Nordic seas and fjords"); case .baltic: L("Baltic Sea"); case .rivers: L("Rivers and lakes")
        }
    }
    static func hazard(_ h: Hazard) -> String {
        switch h {
        case .venom: L("Venomous spines"); case .bite: L("Can bite"); case .shock: L("Electric shock"); case .toxic: L("Can make you ill if eaten"); case .deadly: L("Deadly to eat"); case .invasive: L("Newcomer to this sea")
        }
    }
    static func status(_ s: Status) -> String {
        switch s {
        case .LC: L("Least concern"); case .NT: L("Near threatened"); case .VU: L("Vulnerable"); case .EN: L("Endangered"); case .CR: L("Critically endangered")
        case .EW: L("Extinct in the wild"); case .EX: L("Extinct"); case .DD: L("Too little data")
        }
    }
    static func relation(_ r: Library.Relation) -> String { switch r { case .eats: L("It hunts"); case .eatenBy: L("Hunted by"); case .similar: L("Similar or related") } }
    static func activity(_ a: SeaCheck.Activity) -> String { switch a { case .shore: L("On the shore"); case .snorkel: L("Swim or snorkel"); case .boat: L("Small boat") } }
    static func waves(_ w: SeaCheck.Waves) -> String { switch w { case .calm: L("Calm"); case .small: L("Small"); case .moderate: L("Moderate"); case .rough: L("Rough") } }
    static func verdict(_ v: SeaCheck.Verdict) -> String { switch v { case .good: L("Looks good"); case .careful: L("Take care"); case .stay: L("Stay ashore") } }
    static func symbol(_ v: SeaCheck.Verdict) -> String { switch v { case .good: "checkmark.seal.fill"; case .careful: "exclamationmark.triangle.fill"; case .stay: "hand.raised.fill" } }
    static func reason(_ r: SeaCheck.Reason) -> String {
        switch r {
        case .thunder: L("Thunder nearby: leave the water and the open shore."); case .wind: L("The wind is strong for this plan."); case .waves: L("The waves are high for this plan.")
        case .murky: L("In cloudy water others cannot see you."); case .cold: L("The water is usually cold this month. Wear a suit and keep it short."); case .dark: L("It is dark or getting dark.")
        case .fine: L("Nothing you entered speaks against it. Check the official forecast too.")
        }
    }
    static func moon(_ phase: Int) -> String {
        switch phase { case 0: L("New moon"); case 1: L("Waxing crescent"); case 2: L("First quarter"); case 3: L("Waxing gibbous"); case 4: L("Full moon"); case 5: L("Waning gibbous"); case 6: L("Last quarter"); default: L("Waning crescent") }
    }
    static func moonSymbol(_ phase: Int) -> String {
        ["moonphase.new.moon", "moonphase.waxing.crescent", "moonphase.first.quarter", "moonphase.waxing.gibbous", "moonphase.full.moon", "moonphase.waning.gibbous", "moonphase.last.quarter", "moonphase.waning.crescent"][phase] + ".inverse"
    }

    // MARK: Numbers and dates
    static func degrees(_ c: Int) -> String {
        Measurement(value: Double(c), unit: UnitTemperature.celsius).formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0))).locale(Lang.shared.locale))
    }
    static func depth(_ d: [Int]) -> String { d.count == 2 ? "\(d[0].formatted(.number.locale(Lang.shared.locale)))–\(metres(d[1]))" : "" }
    private static func metres(_ m: Int) -> String { Measurement(value: Double(m), unit: UnitLength.meters).formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(Lang.shared.locale)) }
    static func length(_ cm: Int) -> String {
        let m = cm >= 200 ? Measurement(value: Double(cm) / 100, unit: UnitLength.meters) : Measurement(value: Double(cm), unit: UnitLength.centimeters)
        return m.formatted(.measurement(width: .abbreviated, usage: .asProvided).locale(Lang.shared.locale))
    }
    static func time(_ d: Date, _ zone: TimeZone) -> String { d.formatted(Date.FormatStyle(date: .omitted, time: .shortened, locale: Lang.shared.locale, timeZone: zone)) }
    /// Names the city whose clock a time follows, when that is not the device's own time.
    static func clock(_ label: String, _ zone: TimeZone, _ date: Date) -> String {
        guard zone.secondsFromGMT(for: date) != TimeZone.current.secondsFromGMT(for: date) else { return label }
        let f = DateFormatter(); f.locale = Lang.shared.locale; f.timeZone = zone; f.dateFormat = "VVV"
        return "\(label) · \(f.string(from: date))"
    }
    static func day(_ d: Date) -> String { d.formatted(Date.FormatStyle(date: .long, time: .omitted, locale: Lang.shared.locale)) }
    private static var calendar: Calendar { var c = Calendar(identifier: .gregorian); c.locale = Lang.shared.locale; return c }
    static func monthLetter(_ m: Int) -> String { calendar.veryShortStandaloneMonthSymbols[(m + 11) % 12] }
    static func month(_ m: Int) -> String { calendar.standaloneMonthSymbols[(m + 11) % 12] }
    static func bestMonths(_ levels: [Int]) -> String { levels.enumerated().filter { $0.element == 3 }.map { month($0.offset + 1) }.formatted(.list(type: .and).locale(Lang.shared.locale)) }
}

/// What the sky and the sea are doing at the region's own place.
struct SeaNow {
    let region: Region
    let date: Date
    var month: Int { Calendar.current.component(.month, from: date) }
    var temperature: Int { region.temperature(month: month) }
    var place: Place? { Library.places.first { $0.region == region } }
    var zone: TimeZone { place?.timeZone ?? .current }
    var sun: (rise: Date, set: Date)? { place?.sun(on: date) }
    var isDark: Bool { sun.map { date < $0.rise - 1800 || date > $0.set + 1800 } ?? false }
    var moon: Int { Sky.moonPhase(date) }
    var fishOfTheDay: Fish? { Library.fishOfTheDay(date, region: region) }
    var season: [Fish] { Library.inSeason(region, month: month) }
}
