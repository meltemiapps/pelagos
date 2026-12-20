// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

/// The person enters what they see. The app answers with careful, simple advice.
struct SeaView: View {
    @Environment(Model.self) private var model
    private func bind<T>(_ key: WritableKeyPath<SeaCheck, T>) -> Binding<T> { Binding(get: { model.state.check[keyPath: key] }, set: { v in model.change { $0.check[keyPath: key] = v } }) }

    var body: some View {
        let sea = model.sea, check = model.state.check, a = check.advice(waterTemperature: sea.temperature, isDark: sea.isDark)
        Page(title: L("Sea check"), habitat: model.state.region.habitat) {
            VStack(alignment: .leading, spacing: 10) {
                Label(Texts.verdict(a.verdict), systemImage: Texts.symbol(a.verdict)).font(.system(.title, design: .serif).weight(.semibold))
                    .foregroundStyle(a.verdict == .good ? Color.foam : a.verdict == .careful ? .finGold : .coral).accessibilityIdentifier("verdict")
                ForEach(a.reasons, id: \.self) { Text(Texts.reason($0)) }
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 18) {
                Text(L("What do you see now?")).font(.headline)
                choice(L("Plan"), bind(\.activity), SeaCheck.Activity.allCases, Texts.activity).accessibilityIdentifier("activity")
                Stepper(value: bind(\.wind), in: 0...12) { Text(L("Wind: \(check.wind) Beaufort")) }.accessibilityIdentifier("wind")
                choice(L("Waves"), bind(\.waves), SeaCheck.Waves.allCases, Texts.waves).accessibilityIdentifier("waves")
                Toggle(L("Clear water"), isOn: bind(\.clearWater))
                Toggle(L("Thunder or dark storm clouds"), isOn: bind(\.thunder)).accessibilityIdentifier("thunder")
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 8) { RegionPicker(); SeaStrip(sea: sea) }.glassCard()
            ForEach(["conditions", "safety", "stings"], id: \.self) { id in
                if let a = Library.articles.first(where: { $0.id == id }) { RowLink(route: .article(id), symbol: a.symbol, title: a.text(Texts.language).title, id: "article-\(id)") }
            }
            Text(L("This is general advice. It does not replace an official forecast, a flag on the beach or a lifeguard.")).font(.footnote).foregroundStyle(Color.soft)
        }
    }
    private func choice<T: Hashable>(_ title: String, _ selection: Binding<T>, _ all: [T], _ name: @escaping (T) -> String) -> some View {
        HStack { Text(title); Spacer(); Picker(title, selection: selection) { ForEach(all, id: \.self) { Text(name($0)).tag($0) } }.labelsHidden() }.frame(minHeight: 44)
    }
}

struct GuidesView: View {
    var body: some View {
        Page(title: L("Guides and advice"), habitat: .seagrass) {
            ForEach(Library.articles) { a in
                let t = a.text(Texts.language)
                RowLink(route: .article(a.id), symbol: a.symbol, title: t.title, detail: t.paragraphs.first ?? "", id: "article-\(a.id)")
            }
        }
    }
}

struct ArticleView: View {
    let article: Article
    var body: some View {
        let t = article.text(Texts.language)
        Page(title: t.title, habitat: .open) {
            VStack(alignment: .leading, spacing: 14) {
                Image(systemName: article.symbol).font(.largeTitle).foregroundStyle(Color.finGold).accessibilityHidden(true)
                Text(t.title).font(.system(.largeTitle, design: .serif).weight(.semibold)).accessibilityAddTraits(.isHeader)
                ForEach(t.paragraphs, id: \.self) { Text($0).font(.system(.body, design: .serif)).lineSpacing(5) }
                if article.id == "stings", let u = URL(string: "tel:112") { Link(destination: u) { Label(L("Call 112"), systemImage: "phone.fill") }.buttonStyle(GlassButtonStyle(prominent: true)) }
            }
            .glassCard(padding: 20)
        }
    }
}
