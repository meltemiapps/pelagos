// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI
import WidgetKit

struct FishWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: "PelagosFish", intent: ChooseRegion.self, provider: SeaProvider()) { FishWidgetView(entry: $0) }
            .configurationDisplayName("Fish of the day")
            .description("A new fish and its story every day.")
            #if os(watchOS)
            .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline, .accessoryCorner])
            #else
            .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline])
            #endif
    }
}

struct FishWidgetView: View {
    let entry: SeaEntry
    @Environment(\.widgetFamily) private var family
    init(entry: SeaEntry) { self.entry = entry; Lang.shared.reload() }

    var body: some View {
        let fish = entry.sea.fishOfTheDay, l = Texts.language, name = fish?.name(l) ?? "Pelagos"
        Group {
            switch family {
            case .accessoryInline: Label(name, systemImage: "fish.fill")
            case .accessoryCircular: ZStack { AccessoryWidgetBackground(); VStack(spacing: 1) { Image(systemName: "fish.fill").font(.title3); Text(name).font(.system(size: 9)).lineLimit(1).minimumScaleFactor(0.6) }.padding(4) }
            #if os(watchOS)
            case .accessoryCorner: Image(systemName: "fish.fill").font(.title2).widgetLabel { Text(name) }
            #endif
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 1) {
                    Label(L("Fish of the day"), systemImage: "fish.fill").font(.caption.bold()).widgetAccentable()
                    Text(name).font(.headline); Text(fish?.story(l).look ?? "").font(.caption2).lineLimit(2)
                }
                .lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
            #if os(iOS)
            case .systemMedium:
                HStack(spacing: 14) { picture(fish).frame(width: 130).clipShape(.rect(cornerRadius: 16, style: .continuous)); words(fish, lines: 3) }
            case .systemLarge:
                VStack(alignment: .leading, spacing: 12) {
                    picture(fish).frame(maxHeight: 160).clipShape(.rect(cornerRadius: 18, style: .continuous))
                    words(fish, lines: 7)
                    Spacer(minLength: 0)
                }
            case .systemSmall:
                VStack(alignment: .leading, spacing: 6) {
                    picture(fish).clipShape(.rect(cornerRadius: 12, style: .continuous))
                    Text(name).font(.headline).lineLimit(2).minimumScaleFactor(0.7)
                }
            #endif
            default: Text(name)
            }
        }
        .environment(\.locale, Lang.shared.locale)
        .modifier(WidgetLook(family: family, habitat: fish?.habitat ?? .reef))
        .widgetURL(URL(string: fish.map { "pelagos://fish/\($0.id)" } ?? "pelagos://today"))
    }
    #if os(iOS)
    private func picture(_ f: Fish?) -> some View { FishImage(url: f.flatMap { Library.thumbnail($0.id) }, habitat: f?.habitat ?? .reef) }
    private func words(_ f: Fish?, lines: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(L("Fish of the day")).font(.caption.bold()).foregroundStyle(Color.finGold)
            Text(f?.name(Texts.language) ?? "Pelagos").font(.system(.title3, design: .serif).weight(.semibold)).lineLimit(2).minimumScaleFactor(0.7)
            Text(f?.story(Texts.language).story ?? "").font(.caption).foregroundStyle(Color.soft).lineLimit(lines)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    #endif
}
