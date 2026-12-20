// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI
import ImageIO

extension Color {
    init(hex: UInt32) { self.init(red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255) }
    // Taken from the app icon: Aegean blues, the turquoise of the waves and the gold of the fins.
    static let abyss = Color(hex: 0x06203A)
    static let aegean = Color(hex: 0x10507A)
    static let lagoon = Color(hex: 0x2C8FB0)
    static let foam = Color(hex: 0xBDEBF2)
    static let finGold = Color(hex: 0xF2CF85)
    static let coral = Color(hex: 0xFF9E80)
    static let soft = Color.white.opacity(0.86)
}

/// Each habitat lends its own light to the Aegean water.
extension Habitat {
    var glow: Color {
        switch self {
        case .reef: Color(hex: 0x2A86B8); case .sand: Color(hex: 0x9C8A5E); case .seagrass: Color(hex: 0x2F8F7A); case .open: Color(hex: 0x1C74C7); case .deep: Color(hex: 0x3A3F8F)
        case .estuary: Color(hex: 0x4E8C8C); case .kelp: Color(hex: 0x5C7F3E); case .river: Color(hex: 0x2E8F9E); case .lake: Color(hex: 0x3E7FA8)
        }
    }
    var symbol: String {
        switch self {
        case .reef: "mountain.2.fill"; case .sand: "beach.umbrella.fill"; case .seagrass: "leaf.fill"; case .open: "water.waves"; case .deep: "arrow.down.to.line"
        case .estuary: "arrow.triangle.merge"; case .kelp: "laurel.leading"; case .river: "drop.fill"; case .lake: "circle.dotted.circle"
        }
    }
    var gradient: LinearGradient { LinearGradient(colors: [glow.mix(with: .lagoon, by: 0.35), .aegean, .abyss], startPoint: .topLeading, endPoint: .bottomTrailing) }
}

enum Aegean {
    static let rim = LinearGradient(colors: [.white.opacity(0.7), .white.opacity(0.12), .foam.opacity(0.35), .finGold.opacity(0.28), .white.opacity(0.4)], startPoint: .topLeading, endPoint: .bottomTrailing)
}

/// Deep water lit from one corner in the colour of the habitat. The light drifts slowly, and holds still with Reduce Motion, in Low Power Mode or behind another app.
struct AegeanBackground: View {
    var habitat = Habitat.reef
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase
    private var still: Bool { reduceMotion || phase != .active || ProcessInfo.processInfo.isLowPowerModeEnabled || ProcessInfo.processInfo.arguments.contains("-uitest") }

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 15, paused: still)) { context in
            let t = still ? 0 : context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 10_000)
            let a = Float(0.07 * sin(t / 7)), b = Float(0.07 * cos(t / 9))
            MeshGradient(width: 3, height: 3,
                         points: [[0, 0], [0.5, 0], [1, 0], [0, 0.45 + a], [0.52 + b, 0.42 + a], [1, 0.5 - b], [0, 1], [0.5, 1], [1, 1]],
                         colors: [.lagoon, .aegean.mix(with: habitat.glow, by: 0.5), habitat.glow.mix(with: .abyss, by: 0.15), .aegean, .aegean.mix(with: .abyss, by: 0.3), .aegean.mix(with: habitat.glow, by: 0.3), .abyss, Color(hex: 0x0A3050), .abyss])
        }
        .ignoresSafeArea().accessibilityHidden(true)
    }
}

/// A pane of glass. System Liquid Glass from version 26, a frosted material before that, plain deep blue when the person asks for less transparency or more contrast.
struct GlassCard: ViewModifier {
    var padding: CGFloat = 16
    var radius: CGFloat = 26
    @Environment(\.accessibilityReduceTransparency) private var solid
    @Environment(\.colorSchemeContrast) private var contrast

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let inner = content.padding(padding).frame(maxWidth: .infinity, alignment: .leading)
        Group {
            if solid || contrast == .increased { inner.background(Color.abyss, in: shape) }
            else if #available(iOS 26, watchOS 26, *) { inner.glassEffect(.regular.tint(Color.abyss.opacity(0.5)), in: shape) }
            else { inner.background { shape.fill(.ultraThinMaterial).overlay { shape.fill(Color.abyss.opacity(0.45)) } } }
        }
        .overlay { shape.strokeBorder(contrast == .increased ? AnyShapeStyle(.white) : AnyShapeStyle(Aegean.rim), lineWidth: contrast == .increased ? 1.5 : 0.8).allowsHitTesting(false) }
    }
}

struct GlassButtonStyle: ButtonStyle {
    var prominent = false
    var wide = true
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceTransparency) private var solid
    func makeBody(configuration: Configuration) -> some View {
        let label = configuration.label.font(.headline).multilineTextAlignment(.center)
            .padding(.horizontal, 18).padding(.vertical, 12).frame(maxWidth: wide ? .infinity : nil, minHeight: 48)
            .foregroundStyle(prominent ? Color.abyss : .white)
        Group {
            if solid { label.background(prominent ? Color.finGold : .aegean, in: .capsule) }
            else if #available(iOS 26, watchOS 26, *) { label.glassEffect(prominent ? .regular.tint(.finGold).interactive() : .regular.interactive(), in: .capsule) }
            else { label.background(prominent ? AnyShapeStyle(Color.finGold) : AnyShapeStyle(.ultraThinMaterial), in: .capsule).overlay { Capsule().strokeBorder(Aegean.rim, lineWidth: 0.8) } }
        }
        .opacity(configuration.isPressed ? 0.75 : isEnabled ? 1 : 0.5).contentShape(.capsule)
    }
}

extension View {
    func glassCard(padding: CGFloat = 16, radius: CGFloat = 26) -> some View { modifier(GlassCard(padding: padding, radius: radius)) }
}

/// The glass fish of the app icon.
struct LogoView: View {
    var size: CGFloat = 40
    var body: some View {
        Image(size > 56 ? "Logo" : "LogoSmall").resizable().scaledToFill().frame(width: size, height: size)
            .clipShape(.rect(cornerRadius: size * 0.225, style: .continuous))
            .overlay { RoundedRectangle(cornerRadius: size * 0.225, style: .continuous).strokeBorder(Aegean.rim, lineWidth: 0.8) }
            .accessibilityHidden(true)
    }
}

/// The Moon with its lit part bright. iOS swaps these symbols in dark mode and watchOS does not, so the mode is fixed for the symbol alone.
struct MoonIcon: View {
    let phase: Int
    var body: some View { Image(systemName: Texts.moonSymbol(phase)).symbolRenderingMode(.hierarchical).environment(\.colorScheme, .light) }
}

/// A bundled picture, or the habitat's colours when there is none. Pictures are decoded at the size they are needed.
struct FishImage: View {
    let url: URL?
    let habitat: Habitat
    var pixels = 420
    var body: some View {
        // The colour decides the size and the picture fills it, so a wide photo never stretches its card.
        Rectangle().fill(habitat.gradient).overlay {
            if let image = Self.load(url, pixels) { Image(decorative: image, scale: 1).resizable().scaledToFill() }
            else { Image(systemName: "fish.fill").font(.title).foregroundStyle(Color.foam.opacity(0.7)) }
        }
        .clipped().accessibilityHidden(true)
    }
    nonisolated(unsafe) private static let cache = NSCache<NSString, CGImage>()
    private static func load(_ url: URL?, _ pixels: Int) -> CGImage? {
        guard let url else { return nil }
        let key = "\(url.lastPathComponent)-\(pixels)" as NSString
        if let hit = cache.object(forKey: key) { return hit }
        guard let s = CGImageSourceCreateWithURL(url as CFURL, nil),
              let i = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: pixels] as CFDictionary) else { return nil }
        cache.setObject(i, forKey: key)
        return i
    }
}

/// Twelve bars, January first. The current month is bright.
struct MonthBars: View {
    let levels: [Int]
    let month: Int
    var body: some View {
        HStack(alignment: .bottom, spacing: 4) {
            ForEach(1...12, id: \.self) { m in
                let level = levels.indices.contains(m - 1) ? levels[m - 1] : 0
                VStack(spacing: 4) {
                    Spacer(minLength: 0)
                    RoundedRectangle(cornerRadius: 3).fill(m == month ? Color.finGold : level == 0 ? .white.opacity(0.25) : .foam.opacity(0.8)).frame(height: 4 + CGFloat(level) * 14)
                    Text(Texts.monthLetter(m)).font(.caption2).foregroundStyle(m == month ? Color.finGold : .soft).lineLimit(1).minimumScaleFactor(0.5)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 66)
        .accessibilityElement(children: .ignore).accessibilityLabel(L("Best months")).accessibilityValue(Texts.bestMonths(levels))
    }
}
