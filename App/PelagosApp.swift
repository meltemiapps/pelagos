// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

@main
struct PelagosApp: App {
    @State private var model = Model(leads: true)
    @Environment(\.scenePhase) private var phase

    var body: some Scene {
        WindowGroup {
            RootView().environment(model).environment(\.locale, Lang.shared.locale)
                .preferredColorScheme(.dark).tint(.finGold)
                .task { model.start() }
                .onChange(of: phase, initial: true) { _, new in if new == .active { Lang.shared.reload() } }
        }
    }
}

enum Area: String, CaseIterable, Identifiable {
    case today, fish, places, sea, more
    var id: Self { self }
    @MainActor var title: String {
        switch self { case .today: L("Today"); case .fish: L("Fish"); case .places: L("Places"); case .sea: L("Sea check"); case .more: L("More") }
    }
    var symbol: String {
        switch self { case .today: "sun.horizon.fill"; case .fish: "fish.fill"; case .places: "map.fill"; case .sea: "water.waves"; case .more: "ellipsis.circle.fill" }
    }
}

/// Where a tap can lead. One list for every screen, so that links work the same everywhere.
enum Route: Hashable { case fish(String), place(String), article(String), catalogue, guides, sightings, favourites, settings, privacy, license, credits }

/// Tabs on iPhone and in narrow iPad windows, a sidebar everywhere else.
struct RootView: View {
    @Environment(Model.self) private var model
    @Environment(\.horizontalSizeClass) private var width
    @State private var area: Area? = .today
    @State private var paths: [Area: [Route]] = [:]

    var body: some View {
        Group {
            if width == .regular {
                NavigationSplitView {
                    List(Area.allCases, selection: $area) { a in
                        Label(a.title, systemImage: a.symbol).foregroundStyle(area == a ? Color.abyss : .white).tag(a).accessibilityIdentifier("go-\(a.rawValue)")
                    }
                    .navigationTitle(Text(verbatim: "Pelagos"))
                    .safeAreaInset(edge: .bottom) { LogoView(size: 110).padding() }
                } detail: { stack(area ?? .today).id(area) }
            } else {
                TabView(selection: $area) {
                    ForEach(Area.allCases) { a in stack(a).tabItem { Label(a.title, systemImage: a.symbol) }.tag(Optional(a)) }
                }
            }
        }
        .alert(L("Your changes could not be saved."), isPresented: .constant(model.saveFailed)) { Button(L("Try again")) { model.retrySave() } }
        .onOpenURL(perform: open)
        .task { if let s = UserDefaults.standard.string(forKey: "open"), let u = URL(string: s) { open(u) } }
    }

    /// pelagos://fish/seabass, pelagos://sea and so on. Widgets and shortcuts use these.
    private func open(_ url: URL) {
        guard url.scheme == "pelagos", let a = url.host().flatMap(Area.init) else { return }
        let id = url.pathComponents.dropFirst().first
        switch (a, id) {
        case (.fish, let id?) where Library.fish(id) != nil: paths[a] = [.fish(id)]
        case (.places, let id?) where Library.place(id) != nil: paths[a] = [.place(id)]
        default: paths[a] = []
        }
        area = a
    }

    private func stack(_ a: Area) -> some View {
        NavigationStack(path: Binding(get: { paths[a] ?? [] }, set: { paths[a] = $0 })) {
            Group {
                switch a { case .today: TodayView(); case .fish: FishListView(); case .places: PlacesView(); case .sea: SeaView(); case .more: MoreView() }
            }
            .navigationDestination(for: Route.self) { r in
                switch r {
                case .fish(let id): if let f = Library.fish(id) { FishView(fish: f) }
                case .place(let id): if let p = Library.place(id) { PlaceView(place: p) }
                case .article(let id): if let a = Library.articles.first(where: { $0.id == id }) { ArticleView(article: a) }
                case .catalogue: CatalogueView()
                case .guides: GuidesView()
                case .sightings: SightingsView()
                case .favourites: FavouritesView()
                case .settings: SettingsView()
                case .privacy: PrivacyView()
                case .license: LicenseView()
                case .credits: CreditsView()
                }
            }
        }
    }
}

/// A scrolling column of glass cards over the water.
struct Page<Content: View>: View {
    let title: String
    var habitat = Habitat.reef
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(spacing: 16) { content }.padding(.horizontal, 16).padding(.vertical, 12).frame(maxWidth: 820).frame(maxWidth: .infinity)
        }
        .foregroundStyle(.white)
        .background { AegeanBackground(habitat: habitat) }
        .navigationTitle(Text(verbatim: title)).navigationBarTitleDisplayMode(.inline)
    }
}

struct Heading: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.system(.title3, design: .serif).weight(.semibold)).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader) }
}

/// One tappable line: symbol, title and a few words.
struct RowLink: View {
    let route: Route
    let symbol, title: String
    var detail = ""
    var id = ""
    var body: some View {
        NavigationLink(value: route) {
            HStack(spacing: 14) {
                Image(systemName: symbol).font(.title3).foregroundStyle(Color.finGold).frame(width: 32).dynamicTypeSize(...DynamicTypeSize.xxxLarge).accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.headline)
                    if !detail.isEmpty { Text(detail).font(.subheadline).foregroundStyle(Color.soft).lineLimit(2) }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.forward").foregroundStyle(Color.soft).accessibilityHidden(true)
            }
            .glassCard()
        }
        .buttonStyle(.plain).accessibilityIdentifier(id)
    }
}

/// Files that only the main app carries: large photos, videos and the catalogue.
enum Media {
    static func photo(_ id: String) -> URL? { Bundle.main.url(forResource: "p-\(id)", withExtension: "heic") }
    static func video(_ id: String) -> URL? { Bundle.main.url(forResource: "v-\(id)", withExtension: "mp4") }
    static let catalogue: [CatalogFish] = Bundle.main.url(forResource: "catalogue", withExtension: "json").flatMap { try? Data(contentsOf: $0) }.flatMap { try? Library.decode([CatalogFish].self, from: $0) } ?? []
}
