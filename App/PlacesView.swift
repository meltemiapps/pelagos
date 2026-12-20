// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

/// Places by sea region, then by country.
struct PlacesView: View {
    @Environment(Model.self) private var model
    var body: some View {
        let l = Texts.language
        Page(title: L("Places"), habitat: model.state.region.habitat) {
            RegionPicker().frame(maxWidth: .infinity, alignment: .leading)
            let order = [model.state.region] + Region.allCases.filter { $0 != model.state.region }
            ForEach(order, id: \.self) { r in
                Heading(Texts.region(r))
                ForEach(Library.places.filter { $0.region == r }) { p in
                    RowLink(route: .place(p.id), symbol: p.habitat.symbol, title: p.name(l), detail: "\(Lang.shared.country(p.country)) · \(Texts.habitat(p.habitat))", id: "place-\(p.id)")
                }
            }
        }
    }
}

struct PlaceView: View {
    let place: Place
    var body: some View {
        let l = Texts.language, sun = place.sun(on: Model.now), zone = place.timeZone
        Page(title: place.name(l), habitat: place.habitat) {
            VStack(alignment: .leading, spacing: 8) {
                Text(place.name(l)).font(.system(.largeTitle, design: .serif).weight(.semibold)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("place-name")
                Text(verbatim: "\(Lang.shared.country(place.country)) · \(Texts.region(place.region))").foregroundStyle(Color.finGold)
                Label(Texts.habitat(place.habitat), systemImage: place.habitat.symbol).font(.subheadline)
                Text(place.tip(l)).font(.system(.body, design: .serif)).lineSpacing(4)
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 10) {
                Label { Text(L("Usual sea surface")) + Text(verbatim: ": ") + Text(Texts.degrees(place.region.temperature(month: Calendar.current.component(.month, from: Model.now)))) } icon: { Image(systemName: "thermometer.medium") }
                if let sun {
                    Label { Text(Texts.clock(L("Sunrise"), zone, Model.now)) + Text(verbatim: ": ") + Text(Texts.time(sun.rise, zone)) } icon: { Image(systemName: "sunrise.fill") }
                    Label { Text(Texts.clock(L("Sunset"), zone, Model.now)) + Text(verbatim: ": ") + Text(Texts.time(sun.set, zone)) } icon: { Image(systemName: "sunset.fill") }
                }
            }
            .glassCard()
            Heading(L("Fish"))
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12, alignment: .top)], spacing: 12) { ForEach(place.fish.compactMap(Library.fish)) { FishTile(fish: $0) } }
            if let u = URL(string: "https://maps.apple.com/?ll=\(place.latitude),\(place.longitude)&z=10") {
                Link(destination: u) { Label(L("Open in Apple Maps"), systemImage: "map") }.buttonStyle(GlassButtonStyle())
                Text(L("This leaves Pelagos. Apple Maps uses the internet.")).font(.caption).foregroundStyle(Color.soft)
            }
        }
    }
}
