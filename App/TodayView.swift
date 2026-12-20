// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

struct TodayView: View {
    @Environment(Model.self) private var model
    @Environment(\.dynamicTypeSize) private var size
    @Environment(\.horizontalSizeClass) private var width
    var body: some View {
        let sea = model.sea
        Page(title: L("Today"), habitat: model.state.region.habitat) {
            HStack(spacing: 14) {
                LogoView(size: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: "Pelagos").font(.system(.largeTitle, design: .serif).weight(.semibold)).accessibilityAddTraits(.isHeader)
                    RegionPicker()
                }
                Spacer(minLength: 0)
            }
            if let f = sea.fishOfTheDay { hero(f) }
            SeaStrip(sea: sea).glassCard().accessibilityIdentifier("sea-strip")
            if !sea.season.isEmpty {
                Heading(L("Seen most in this month"))
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 12) { ForEach(sea.season.prefix(16)) { FishTile(fish: $0).frame(width: size.isAccessibilitySize ? 260 : 156) } }
                }
                .scrollClipDisabled()
            }
            RowLink(route: .guides, symbol: "book.fill", title: L("Guides and advice"), id: "guides")
        }
    }
    private func hero(_ f: Fish) -> some View {
        NavigationLink(value: Route.fish(f.id)) {
            VStack(alignment: .leading, spacing: 0) {
                FishImage(url: Media.photo(f.id) ?? Library.thumbnail(f.id), habitat: f.habitat, pixels: 1280).frame(height: width == .regular ? 400 : 240)
                VStack(alignment: .leading, spacing: 6) {
                    Text(L("Fish of the day")).font(.caption.bold()).foregroundStyle(Color.finGold)
                    Text(f.name(Texts.language)).font(.system(.title, design: .serif).weight(.semibold))
                    Text(f.story(Texts.language).story).font(.subheadline).foregroundStyle(Color.soft).lineLimit(3)
                }
                .multilineTextAlignment(.leading).padding(16)
            }
            .clipShape(.rect(cornerRadius: 26, style: .continuous)).glassCard(padding: 0)
        }
        .buttonStyle(.plain).accessibilityIdentifier("fish-of-the-day")
    }
}

struct RegionPicker: View {
    @Environment(Model.self) private var model
    var body: some View {
        Menu {
            Picker(L("Region"), selection: Binding(get: { model.state.region }, set: { r in model.change { $0.region = r } })) {
                ForEach(Region.allCases, id: \.self) { Text(Texts.region($0)).tag($0) }
            }
        } label: {
            HStack(spacing: 6) { Text(Texts.region(model.state.region)); Image(systemName: "chevron.up.chevron.down").font(.caption).accessibilityHidden(true) }.font(.subheadline.bold()).foregroundStyle(Color.finGold).frame(minHeight: 44)
        }
        .accessibilityIdentifier("region")
    }
}

/// Sun, Moon and typical water temperature.
struct SeaStrip: View {
    @Environment(\.dynamicTypeSize) private var size
    let sea: SeaNow
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 260 : 136), alignment: .leading)], alignment: .leading, spacing: 14) {
                item(Image(systemName: "thermometer.medium"), Texts.degrees(sea.temperature), L("Usual sea surface"))
                item(MoonIcon(phase: sea.moon), Texts.moon(sea.moon), Sky.springTide(sea.date) ? L("Larger tides") : L("Smaller tides"))
                if let s = sea.sun { item(Image(systemName: "sunrise.fill"), Texts.time(s.rise, sea.zone), Texts.clock(L("Sunrise"), sea.zone, sea.date)); item(Image(systemName: "sunset.fill"), Texts.time(s.set, sea.zone), Texts.clock(L("Sunset"), sea.zone, sea.date)) }
            }
            Text(L("Worked out on this device. Not a live measurement or a forecast.")).font(.caption).foregroundStyle(Color.soft)
        }
    }
    private func item(_ icon: some View, _ value: String, _ label: String) -> some View {
        HStack(spacing: 10) {
            icon.font(.title3).foregroundStyle(Color.finGold).frame(width: 28).dynamicTypeSize(...DynamicTypeSize.xxxLarge).accessibilityHidden(true)
            VStack(alignment: .leading) { Text(value).font(.headline); Text(label).font(.caption).foregroundStyle(Color.soft) }
        }
        .accessibilityElement(children: .combine)
    }
}

/// Fish side by side, or one below the other when the text is very large.
struct FishGrid: View {
    @Environment(\.dynamicTypeSize) private var size
    let fish: [Fish]
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: size.isAccessibilitySize ? 300 : 156), spacing: 12, alignment: .top)], spacing: 12) { ForEach(fish) { FishTile(fish: $0) } }
    }
}

struct FishTile: View {
    let fish: Fish
    var body: some View {
        NavigationLink(value: Route.fish(fish.id)) {
            VStack(alignment: .leading, spacing: 0) {
                FishImage(url: Library.thumbnail(fish.id), habitat: fish.habitat).frame(height: 108)
                VStack(alignment: .leading, spacing: 2) {
                    Text(fish.name(Texts.language)).font(.subheadline.bold()).lineLimit(2, reservesSpace: true)
                    Text(verbatim: fish.scientific).font(.caption).italic().foregroundStyle(Color.soft).lineLimit(1)
                }
                .multilineTextAlignment(.leading).padding(10)
            }
            .clipShape(.rect(cornerRadius: 20, style: .continuous)).glassCard(padding: 0, radius: 20)
        }
        .buttonStyle(.plain).accessibilityIdentifier("fish-\(fish.id)")
    }
}
