// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

/// What the person sees outside, and simple, careful advice from it. It does not replace an official forecast.
public struct SeaCheck: Codable, Equatable, Sendable {
    public enum Activity: String, Codable, CaseIterable, Sendable { case shore, snorkel, boat }
    public enum Waves: Int, Codable, CaseIterable, Sendable { case calm, small, moderate, rough }
    public enum Verdict: Int, Comparable, Sendable { case good, careful, stay; public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue } }
    public enum Reason: String, CaseIterable, Sendable { case thunder, wind, waves, murky, cold, dark, fine }

    public var activity = Activity.shore
    /// Beaufort.
    public var wind = 2
    public var waves = Waves.calm
    public var clearWater = true
    public var thunder = false
    public init(activity: Activity = .shore, wind: Int = 2, waves: Waves = .calm, clearWater: Bool = true, thunder: Bool = false) {
        self.activity = activity; self.wind = wind; self.waves = waves; self.clearWater = clearWater; self.thunder = thunder
    }

    public func advice(waterTemperature: Int, isDark: Bool = false) -> (verdict: Verdict, reasons: [Reason]) {
        var v = Verdict.good, r: [Reason] = []
        func add(_ reason: Reason, _ level: Verdict) { if level > .good { r.append(reason); v = max(v, level) } }
        func level(_ value: Int, _ careful: Int, _ stay: Int) -> Verdict { value >= stay ? .stay : value >= careful ? .careful : .good }
        add(.thunder, thunder ? .stay : .good)
        switch activity {
        case .shore: add(.wind, level(wind, 5, 7)); add(.waves, level(waves.rawValue, 2, 3))
        case .snorkel: add(.wind, level(wind, 3, 5)); add(.waves, level(waves.rawValue, 1, 2)); add(.murky, clearWater ? .good : .careful); add(.cold, waterTemperature < 18 ? .careful : .good)
        case .boat: add(.wind, level(wind, 4, 6)); add(.waves, level(waves.rawValue, 2, 3)); add(.cold, waterTemperature < 15 ? .careful : .good)
        }
        add(.dark, isDark ? (activity == .snorkel ? .stay : .careful) : .good)
        return (v, r.isEmpty ? [.fine] : r)
    }
}
