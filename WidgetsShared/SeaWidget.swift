// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI
import WidgetKit

struct SeaWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PelagosSea", intent: ChooseRegion.self, provider: SeaProvider()) { SeaWidgetView(entry: $0) }
            .configurationDisplayName("Sea and season")
            .description("Usual water temperature, sun, Moon and the fish of this month.")
            #if os(watchOS)
            .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
            #else
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
            #endif
    }
}

struct SeaWidgetView: View {
    let entry: SeaEntry
    @Environment(\.widgetFamily) private var family
    init(entry: SeaEntry) { self.entry = entry; Lang.shared.reload() }

    /// The sunrise or sunset that comes next, with its symbol.
    private func next(_ s: SeaNow) -> (symbol: String, text: String)? {
        guard let sun = s.sun else { return nil }
        if s.date < sun.rise { return ("sunrise.fill", Texts.time(sun.rise, s.zone)) }
        if s.date < sun.set { return ("sunset.fill", Texts.time(sun.set, s.zone)) }
        return SeaNow(region: s.region, date: s.date.addingTimeInterval(43_200)).sun.map { ("sunrise.fill", Texts.time($0.rise, s.zone)) }
    }

    var body: some View {
        let s = entry.sea, t = Texts.degrees(s.temperature), sun = next(s)
        Group {
            switch family {
            case .accessoryInline: Label("\(t) · \(sun?.text ?? Texts.moon(s.moon))", systemImage: "water.waves")
            case .accessoryCircular: ZStack { AccessoryWidgetBackground(); VStack(spacing: 0) { Image(systemName: "water.waves").font(.caption); Text(t).font(.headline).minimumScaleFactor(0.6) }.padding(4) }
            #if os(watchOS)
            case .accessoryCorner: Text(t).font(.title3.bold()).widgetLabel { Text(sun?.text ?? "") }
            #endif
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Label("\(L("Usual sea surface")) \(t)", systemImage: "water.waves").font(.headline).widgetAccentable()
                    if let sun { Label(sun.text, systemImage: sun.symbol).font(.caption) }
                    Text(s.season.prefix(2).map { $0.name(Texts.language) }.joined(separator: ", ")).font(.caption2)
                }
                .lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, alignment: .leading)
            #if os(iOS)
            case .systemMedium: HStack(alignment: .top, spacing: 14) { numbers(s, t, sun); list(s, 4) }
            case .systemLarge: VStack(alignment: .leading, spacing: 14) { numbers(s, t, sun); list(s, 6); Spacer(minLength: 0) }
            case .systemSmall: numbers(s, t, sun)
            #endif
            default: Text(t)
            }
        }
        .environment(\.locale, Lang.shared.locale)
        .modifier(WidgetLook(family: family, habitat: entry.region.habitat))
        .widgetURL(URL(string: "pelagos://sea"))
    }
    #if os(iOS)
    private func numbers(_ s: SeaNow, _ t: String, _ sun: (symbol: String, text: String)?) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(Texts.region(s.region)).font(.caption.bold()).foregroundStyle(Color.finGold).lineLimit(2)
            Text(t).font(.system(size: 36, weight: .semibold, design: .serif))
            Text(L("Usual sea surface")).font(.caption2).foregroundStyle(Color.soft)
            if let sun { Label(sun.text, systemImage: sun.symbol) }
            Label { Text(Texts.moon(s.moon)) } icon: { MoonIcon(phase: s.moon) }
        }
        .font(.caption).lineLimit(1).minimumScaleFactor(0.7).frame(maxWidth: .infinity, alignment: .leading)
    }
    private func list(_ s: SeaNow, _ n: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(L("Seen most in this month")).font(.caption.bold()).foregroundStyle(Color.finGold)
            ForEach(s.season.prefix(n)) { f in
                HStack(spacing: 8) {
                    FishImage(url: Library.thumbnail(f.id), habitat: f.habitat, pixels: 80).frame(width: 26, height: 22).clipShape(.rect(cornerRadius: 6))
                    Text(f.name(Texts.language)).font(.caption)
                }
            }
        }
        .lineLimit(1).minimumScaleFactor(0.8).frame(maxWidth: .infinity, alignment: .leading)
    }
    #endif
}
