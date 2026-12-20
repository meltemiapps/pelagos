// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AVKit
import PelagosCore
import SwiftUI

struct FishView: View {
    let fish: Fish
    @Environment(Model.self) private var model
    @State private var adding = false
    @State private var zoomed = false

    var body: some View {
        let l = Texts.language, t = fish.story(l)
        Page(title: fish.name(l), habitat: fish.habitat) {
            VStack(alignment: .leading, spacing: 0) {
                Button { zoomed = true } label: { FishImage(url: Media.photo(fish.id) ?? Library.thumbnail(fish.id), habitat: fish.habitat, pixels: 1400).frame(height: 280) }
                    .buttonStyle(.plain).accessibilityLabel(L("Photo of \(fish.name(l))")).accessibilityIdentifier("photo")
                VStack(alignment: .leading, spacing: 6) {
                    Text(fish.name(l)).font(.system(.largeTitle, design: .serif).weight(.semibold)).accessibilityAddTraits(.isHeader).accessibilityIdentifier("fish-name")
                    Text(verbatim: fish.scientific).font(.title3).italic().foregroundStyle(Color.soft)
                    if let c = fish.photo { CreditLine(credit: c) }
                }
                .padding(16)
            }
            .clipShape(.rect(cornerRadius: 26, style: .continuous)).glassCard(padding: 0)
            HStack(spacing: 12) {
                Button { model.toggleFavourite(fish) } label: { Label(model.isFavourite(fish) ? L("Saved") : L("Save"), systemImage: model.isFavourite(fish) ? "heart.fill" : "heart") }
                    .buttonStyle(GlassButtonStyle(prominent: model.isFavourite(fish))).accessibilityIdentifier("favourite")
                Button { adding = true } label: { Label(L("I saw it"), systemImage: "eye.fill") }.buttonStyle(GlassButtonStyle()).accessibilityIdentifier("saw-it")
            }
            if !fish.hazards.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(fish.hazards, id: \.self) { h in Label(Texts.hazard(h), systemImage: h == .invasive ? "arrow.right.to.line.circle.fill" : "exclamationmark.triangle.fill").font(.headline).foregroundStyle(h == .invasive ? Color.foam : .coral) }
                    if fish.hazards.contains(where: { $0 != .invasive }) { NavigationLink(value: Route.article("stings")) { Text(L("First aid for stings and poison")).underline().frame(minHeight: 44) }.foregroundStyle(Color.finGold) }
                }
                .glassCard().accessibilityIdentifier("hazards")
            }
            card(L("How to know it"), "eye", t.look)
            card(L("Story and history"), "book", t.story)
            card(L("Advice"), "lightbulb", t.tip)
            if l != "el" && l != "en" { Text(L("The stories are written in Greek and English.")).font(.footnote).foregroundStyle(Color.soft).frame(maxWidth: .infinity, alignment: .leading) }
            facts
            season
            VideoCard(fish: fish)
            ForEach(Library.related(to: fish), id: \.relation) { r in
                Heading(Texts.relation(r.relation))
                ScrollView(.horizontal, showsIndicators: false) { LazyHStack(spacing: 12) { ForEach(r.fish) { FishTile(fish: $0).frame(width: 156) } } }.scrollClipDisabled()
            }
            let places = Library.places.filter { $0.fish.contains(fish.id) }
            if !places.isEmpty {
                Heading(L("Where to look"))
                ForEach(places) { p in RowLink(route: .place(p.id), symbol: p.habitat.symbol, title: p.name(l), detail: Lang.shared.country(p.country), id: "place-\(p.id)") }
            }
        }
        .sheet(isPresented: $adding) { SightingEditor(fish: fish) }
        .fullScreenCover(isPresented: $zoomed) { PhotoViewer(fish: fish) }
    }

    private func card(_ title: String, _ symbol: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(title, systemImage: symbol).font(.headline).foregroundStyle(Color.finGold).accessibilityAddTraits(.isHeader)
            Text(text).font(.system(.body, design: .serif)).lineSpacing(4)
        }
        .glassCard()
    }

    private var facts: some View {
        VStack(alignment: .leading, spacing: 12) {
            fact(L("Group"), Texts.group(fish.group))
            fact(L("Family"), [fish.family, fish.order].filter { !$0.isEmpty }.joined(separator: " · "))
            fact(L("Habitat"), Texts.habitat(fish.habitat))
            fact(L("Usual depth"), Texts.depth(fish.depth))
            fact(L("Length up to about"), Texts.length(fish.size))
            if let s = fish.status { fact(L("Red List status"), Texts.status(s)) }
            fact(L("Region"), fish.regions.map(Texts.region).joined(separator: "\n"))
        }
        .glassCard()
    }
    private func fact(_ title: String, _ value: String) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .firstTextBaseline) { Text(title).foregroundStyle(Color.soft); Spacer(minLength: 16); Text(value).bold().multilineTextAlignment(.trailing) }
            VStack(alignment: .leading, spacing: 2) { Text(title).foregroundStyle(Color.soft); Text(value).bold() }
        }
        .font(.subheadline).accessibilityElement(children: .combine)
    }

    @ViewBuilder private var season: some View {
        let region = fish.season(model.state.region) != nil ? model.state.region : fish.regions.first { fish.season($0) != nil }
        if let region, let levels = fish.season(region) {
            VStack(alignment: .leading, spacing: 10) {
                Text(L("Best months")).font(.headline).foregroundStyle(Color.finGold)
                Text(Texts.region(region)).font(.subheadline).foregroundStyle(Color.soft)
                MonthBars(levels: levels, month: model.sea.month)
                Text(L("How often people record it, from open GBIF data.")).font(.caption).foregroundStyle(Color.soft)
            }
            .glassCard()
        }
    }
}

struct CreditLine: View {
    let credit: Credit
    var body: some View {
        if let url = URL(string: credit.page) { Link(destination: url) { text.underline() }.foregroundStyle(Color.foam) } else { text }
    }
    private var text: some View { Text(verbatim: "© \(credit.author) · \(credit.license)").font(.caption).multilineTextAlignment(.leading) }
}

/// The whole photo on black, with pinch to zoom.
struct PhotoViewer: View {
    let fish: Fish
    @Environment(\.dismiss) private var dismiss
    @State private var scale = 1.0
    @GestureState private var pinch = 1.0
    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            if let u = Media.photo(fish.id) ?? Library.thumbnail(fish.id), let i = UIImage(contentsOfFile: u.path) {
                Image(uiImage: i).resizable().scaledToFit().scaleEffect(scale * pinch).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .gesture(MagnifyGesture().updating($pinch) { v, s, _ in s = v.magnification }.onEnded { scale = min(max(scale * $0.magnification, 1), 5) })
                    .onTapGesture(count: 2) { withAnimation { scale = scale > 1 ? 1 : 2.5 } }
                    .accessibilityLabel(L("Photo of \(fish.name(Texts.language))"))
            }
            Button { dismiss() } label: { Image(systemName: "xmark") }.buttonStyle(GlassButtonStyle(wide: false)).padding().accessibilityLabel(L("Close")).accessibilityIdentifier("close-photo")
        }
        .foregroundStyle(.white)
    }
}
