// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

@main
struct PelagosWatchApp: App {
    @State private var model = Model(leads: false)
    @State private var page = UserDefaults.standard.string(forKey: "page") ?? "today"
    @State private var path: [String] = UserDefaults.standard.string(forKey: "fish").map { [$0] } ?? []
    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $path) {
                TabView(selection: $page) {
                    today.watchPage("today", model.state.region.habitat)
                    SeaPage().watchPage("sea", model.state.region.habitat)
                    season.watchPage("season", .seagrass)
                }
                .tabViewStyle(.verticalPage)
                .navigationDestination(for: String.self) { id in if let f = Library.fish(id) { WatchFishView(fish: f) } }
            }
            .environment(model).environment(\.locale, Lang.shared.locale).tint(.finGold)
            .task { model.start() }
            .onOpenURL { u in
                guard u.scheme == "pelagos" else { return }
                if u.host() == "fish", let id = u.pathComponents.dropFirst().first, Library.fish(id) != nil { path = [id] } else { path = []; page = u.host() == "sea" ? "sea" : "today" }
            }
        }
    }

    @ViewBuilder private var today: some View {
        if let f = model.sea.fishOfTheDay {
            NavigationLink(value: f.id) {
                VStack(spacing: 4) {
                    Text(L("Fish of the day")).font(.caption2).foregroundStyle(Color.finGold)
                    FishImage(url: Library.thumbnail(f.id), habitat: f.habitat).clipShape(.rect(cornerRadius: 14, style: .continuous))
                    Text(f.name(Texts.language)).font(.headline).lineLimit(2).minimumScaleFactor(0.7).multilineTextAlignment(.center)
                }
            }
            .buttonStyle(.plain)
        }
    }
    private var season: some View {
        let sea = model.sea, all = sea.season.isEmpty ? Library.fish.filter { $0.regions.contains(sea.region) } : sea.season
        return ScrollView {
            LazyVStack(alignment: .leading, spacing: 6) {
                Text(L("Seen most in this month")).font(.headline).foregroundStyle(Color.finGold)
                ForEach(all.prefix(15)) { f in
                    NavigationLink(value: f.id) {
                        HStack(spacing: 8) {
                            FishImage(url: Library.thumbnail(f.id), habitat: f.habitat, pixels: 120).frame(width: 40, height: 34).clipShape(.rect(cornerRadius: 8))
                            Text(f.name(Texts.language)).font(.footnote).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct SeaPage: View {
    @Environment(Model.self) private var model
    var body: some View {
        let s = model.sea
        VStack(alignment: .leading, spacing: 6) {
            Text(Texts.region(s.region)).font(.headline).foregroundStyle(Color.finGold)
            Label("\(L("Usual sea surface")) \(Texts.degrees(s.temperature))", systemImage: "thermometer.medium")
            if let sun = s.sun { Label(Texts.time(sun.rise, s.zone), systemImage: "sunrise.fill"); Label(Texts.time(sun.set, s.zone), systemImage: "sunset.fill") }
            Label { Text(Texts.moon(s.moon)) } icon: { MoonIcon(phase: s.moon) }
        }
        .font(.footnote).lineLimit(1).minimumScaleFactor(0.6).frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct WatchFishView: View {
    let fish: Fish
    var body: some View {
        let l = Texts.language, t = fish.story(l)
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                FishImage(url: Library.thumbnail(fish.id), habitat: fish.habitat).frame(height: 96).clipShape(.rect(cornerRadius: 14, style: .continuous))
                Text(fish.name(l)).font(.headline)
                Text(verbatim: fish.scientific).font(.caption2).italic().foregroundStyle(Color.soft)
                ForEach(fish.hazards, id: \.self) { Label(Texts.hazard($0), systemImage: "exclamationmark.triangle.fill").font(.caption).foregroundStyle(Color.coral) }
                ForEach([t.look, t.story, t.tip], id: \.self) { Text($0).font(.footnote) }
            }
            .foregroundStyle(.white)
        }
        .containerBackground(fish.habitat.gradient, for: .navigation)
    }
}

private extension View {
    func watchPage(_ tag: String, _ habitat: Habitat) -> some View {
        frame(maxWidth: .infinity, maxHeight: .infinity).foregroundStyle(.white).containerBackground(for: .tabView) { habitat.gradient }.tag(tag)
    }
}
