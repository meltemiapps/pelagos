// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

struct FishListView: View {
    @State private var text = ""
    @State private var group: FishGroup?
    @State private var region: Region?
    @State private var habitat: Habitat?

    var body: some View {
        let found = Library.search(text, region: region, group: group, habitat: habitat, language: Texts.language)
        Page(title: L("Fish"), habitat: habitat ?? region?.habitat ?? .reef) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    filter(L("Group"), $group, FishGroup.allCases, Texts.group, "filter-group")
                    filter(L("Region"), $region, Region.allCases, Texts.region, "filter-region")
                    filter(L("Habitat"), $habitat, Habitat.allCases, Texts.habitat, "filter-habitat")
                }
            }
            .scrollClipDisabled()
            Text(L("Fish with stories: \(found.count)")).font(.subheadline).foregroundStyle(Color.soft).frame(maxWidth: .infinity, alignment: .leading).accessibilityIdentifier("count")
            if found.isEmpty { ContentUnavailableView(L("Nothing here yet"), systemImage: "fish").glassCard() }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12, alignment: .top)], spacing: 12) { ForEach(found) { FishTile(fish: $0) } }
            RowLink(route: .catalogue, symbol: "list.bullet.rectangle.fill", title: L("All recorded fish"), detail: L("Names and status of more fish: \(Media.catalogue.count)"), id: "catalogue")
        }
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(L("Name in any language")))
        .autocorrectionDisabled()
    }

    private func filter<T: Hashable>(_ title: String, _ selection: Binding<T?>, _ all: [T], _ name: @escaping (T) -> String, _ id: String) -> some View {
        Menu {
            Picker(title, selection: selection) { Text(L("All")).tag(T?.none); ForEach(all, id: \.self) { Text(name($0)).tag(Optional($0)) } }
        } label: {
            HStack(spacing: 6) { Text(selection.wrappedValue.map(name) ?? title); Image(systemName: "chevron.down").font(.caption).accessibilityHidden(true) }
        }
        .buttonStyle(GlassButtonStyle(prominent: selection.wrappedValue != nil, wide: false)).accessibilityIdentifier(id)
    }
}

/// Every fish with enough open records in the app's regions: name, family and status only.
struct CatalogueView: View {
    @State private var text = ""
    @State private var rows: [CatalogFish] = []
    var body: some View {
        List(rows) { f in
            VStack(alignment: .leading, spacing: 3) {
                Text(f.name(Texts.language)).font(.headline)
                Text(verbatim: "\(f.scientific) · \(f.family)").font(.subheadline).italic().foregroundStyle(Color.soft)
                Text(([f.status.map(Texts.status)].compactMap { $0 } + f.regions.map(Texts.region)).joined(separator: " · ")).font(.caption).foregroundStyle(Color.soft)
            }
            .foregroundStyle(.white).listRowBackground(Color.abyss.opacity(0.55)).accessibilityElement(children: .combine)
        }
        .scrollContentBackground(.hidden).background { AegeanBackground(habitat: .open) }
        .navigationTitle(Text(L("All recorded fish"))).navigationBarTitleDisplayMode(.inline)
        .searchable(text: $text, placement: .navigationBarDrawer(displayMode: .always), prompt: Text(L("Name in any language"))).autocorrectionDisabled()
        .task(id: text + Texts.language) {
            let q = Languages.fold(text.trimmingCharacters(in: .whitespaces)), l = Texts.language
            let found = await Task.detached {
                Media.catalogue.filter { f in q.isEmpty || Languages.fold(f.scientific + " " + f.family).contains(q) || f.names.values.contains { Languages.fold($0).contains(q) } }
                    .map { ($0, $0.name(l)) }.sorted { $0.1.localizedCompare($1.1) == .orderedAscending }.map(\.0)
            }.value
            if !Task.isCancelled { rows = found }
        }
    }
}
