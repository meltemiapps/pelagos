// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import SwiftUI

struct MoreView: View {
    @Environment(Model.self) private var model
    var body: some View {
        Page(title: L("More")) {
            RowLink(route: .sightings, symbol: "eye.fill", title: L("Fish I have seen"), detail: L("Different fish: \(Set(model.state.sightings.map(\.fish)).count)"), id: "sightings")
            RowLink(route: .favourites, symbol: "heart.fill", title: L("Saved fish"), id: "favourites")
            RowLink(route: .guides, symbol: "book.fill", title: L("Guides and advice"), id: "guides")
            RowLink(route: .settings, symbol: "gearshape.fill", title: L("Settings"), id: "settings")
            RowLink(route: .privacy, symbol: "hand.raised.fill", title: L("Privacy"), id: "privacy")
            RowLink(route: .license, symbol: "doc.text.fill", title: L("Licence: GPLv3"), id: "license")
            RowLink(route: .credits, symbol: "camera.fill", title: L("Photos, videos and data"), id: "credits")
            VStack(spacing: 8) {
                LogoView(size: 120)
                Text(verbatim: "Πέλαγος • Pelagos").font(.system(.title2, design: .serif).weight(.semibold))
                Text(verbatim: "\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))").font(.footnote).foregroundStyle(Color.soft)
                Link("meltemiapps.co.uk", destination: URL(string: "https://www.meltemiapps.co.uk")!).frame(minHeight: 44)
            }
            .frame(maxWidth: .infinity).glassCard()
        }
    }
}

struct FavouritesView: View {
    @Environment(Model.self) private var model
    var body: some View {
        let all = model.state.favourites.compactMap(Library.fish)
        Page(title: L("Saved fish")) {
            if all.isEmpty { ContentUnavailableView(L("Nothing here yet"), systemImage: "heart").glassCard() }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 156), spacing: 12, alignment: .top)], spacing: 12) { ForEach(all) { FishTile(fish: $0) } }
        }
    }
}

struct SightingsView: View {
    @Environment(Model.self) private var model
    var body: some View {
        Page(title: L("Fish I have seen")) {
            if model.state.sightings.isEmpty { ContentUnavailableView(L("Nothing here yet"), systemImage: "eye", description: Text(L("Open a fish and tap “I saw it”."))).glassCard() }
            ForEach(model.state.sightings) { s in
                if let f = Library.fish(s.fish) {
                    HStack(spacing: 14) {
                        FishImage(url: Library.thumbnail(f.id), habitat: f.habitat, pixels: 200).frame(width: 64, height: 64).clipShape(.rect(cornerRadius: 14))
                        VStack(alignment: .leading, spacing: 3) {
                            Text(f.name(Texts.language)).font(.headline)
                            Text(([Texts.day(s.date)] + [s.place.flatMap(Library.place)?.name(Texts.language)].compactMap { $0 }).joined(separator: " · ")).font(.subheadline).foregroundStyle(Color.soft)
                            if !s.note.isEmpty { Text(s.note).font(.subheadline) }
                        }
                        Spacer(minLength: 0)
                        Button(role: .destructive) { model.delete(s) } label: { Image(systemName: "trash").frame(width: 44, height: 44) }.foregroundStyle(Color.coral).accessibilityLabel(L("Delete")).accessibilityIdentifier("delete-sighting")
                    }
                    .glassCard().accessibilityIdentifier("sighting-\(f.id)")
                }
            }
            Text(L("This stays on your device.")).font(.caption).foregroundStyle(Color.soft)
        }
    }
}

struct SightingEditor: View {
    let fish: Fish
    @Environment(Model.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var date = Model.now
    @State private var place: String?
    @State private var note = ""
    var body: some View {
        NavigationStack {
            Form {
                DatePicker(L("Day"), selection: $date, in: ...Date.now, displayedComponents: .date)
                Picker(L("Place"), selection: $place) {
                    Text(L("Not given")).tag(String?.none)
                    ForEach(Library.places) { Text($0.name(Texts.language)).tag(Optional($0.id)) }
                }
                TextField(L("Note"), text: $note, axis: .vertical).lineLimit(2...6).accessibilityIdentifier("note")
            }
            .scrollContentBackground(.hidden).background { AegeanBackground(habitat: fish.habitat) }
            .navigationTitle(Text(fish.name(Texts.language))).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(L("Cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Save")) { model.add(Sighting(fish: fish.id, date: date, place: place, note: note.trimmingCharacters(in: .whitespacesAndNewlines))); dismiss() }.accessibilityIdentifier("save-sighting")
                }
            }
        }
        .presentationDetents([.medium, .large]).preferredColorScheme(.dark)
    }
}

struct SettingsView: View {
    @Environment(Model.self) private var model
    var body: some View {
        @Bindable var lang = Lang.shared
        Page(title: L("Settings")) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(L("Language")).font(.headline); Spacer()
                    Picker(L("Language"), selection: $lang.choice) {
                        Text(L("Same as device")).tag(String?.none)
                        ForEach(Languages.supported, id: \.self) { Text(verbatim: Lang.ownName($0)).tag(Optional($0)) }
                    }
                    .accessibilityIdentifier("language")
                }
                HStack {
                    Text(L("If the device’s language is missing")).font(.subheadline); Spacer()
                    Picker(L("If the device’s language is missing"), selection: $lang.fallback) { Text(verbatim: "English").tag("en"); Text(verbatim: "Ελληνικά").tag("el") }.accessibilityIdentifier("fallback")
                }
                HStack { Text(L("Region")).font(.headline); Spacer(); RegionPicker() }
            }
            .labelsHidden().glassCard()
            .onChange(of: lang.code) { model.languageChanged() }
        }
    }
}

struct PrivacyView: View {
    @State private var report: PrivacyAudit.Report?
    var body: some View {
        Page(title: L("Privacy")) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L("Pelagos collects nothing.")).font(.system(.title2, design: .serif).weight(.semibold)).accessibilityIdentifier("collects-nothing")
                Text(L("No accounts, no adverts, no analytics and no tracking. Your notes, saved fish and clips stay on your devices."))
                Text(L("The app never connects to the internet. Everything you see is inside it. Only links you tap open your browser, Maps or the phone."))
                Text(L("It does not ask for your location. You choose the region yourself."))
            }
            .glassCard()
            VStack(alignment: .leading, spacing: 10) {
                Text(L("Check this app now")).font(.headline)
                if let r = report {
                    check(L("No known tracking code found"), r.findings.isEmpty)
                    check(L("Privacy manifest declares no tracking and no collected data"), r.hasManifest && r.declaresNoTracking)
                    check(L("GPLv3 licence included"), r.hasLicense)
                } else { ProgressView().tint(.white) }
            }
            .glassCard().accessibilityIdentifier(report?.passes == true ? "audit-passed" : "audit")
        }
        .task { report = await Task.detached { PrivacyAudit.audit(bundle: Bundle.main.bundleURL) }.value }
    }
    private func check(_ text: String, _ ok: Bool) -> some View {
        Label(text, systemImage: ok ? "checkmark.circle.fill" : "xmark.octagon.fill").foregroundStyle(ok ? Color.foam : Color.coral)
    }
}

struct LicenseView: View {
    @State private var text: [String] = []
    var body: some View {
        Page(title: L("Licence: GPLv3")) {
            Text(L("Pelagos is free software. You may use, study, share and change it under the GNU General Public License, version 3 or later.")).glassCard()
            // In parts, because one very long text is slow to lay out.
            LazyVStack(alignment: .leading, spacing: 10) { ForEach(Array(text.enumerated()), id: \.offset) { Text(verbatim: $0.element).font(.system(.caption, design: .monospaced)) } }.glassCard()
        }
        .task { text = (Bundle.main.url(forResource: "LICENSE", withExtension: nil).flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? "").components(separatedBy: "\n\n") }
    }
}

struct CreditsView: View {
    var body: some View {
        Page(title: L("Photos, videos and data")) {
            VStack(alignment: .leading, spacing: 8) {
                Text(L("Photos and videos come from Wikimedia Commons, under the licence named beside each one. They were resized for this app."))
                ForEach(Self.sources, id: \.0) { name, url in if let u = URL(string: url) { Link(destination: u) { Text(verbatim: name).underline().multilineTextAlignment(.leading) }.font(.subheadline).foregroundStyle(Color.foam).frame(minHeight: 32) } }
            }
            .glassCard()
            LazyVStack(alignment: .leading, spacing: 12) {
                ForEach(Library.fish) { f in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(f.name(Texts.language)).font(.subheadline.bold())
                        if let c = f.photo { CreditLine(credit: c) }
                        if let c = f.video { HStack(alignment: .firstTextBaseline) { Image(systemName: "video.fill").font(.caption).accessibilityLabel(L("Video")); CreditLine(credit: c) } }
                    }
                }
            }
            .glassCard()
        }
    }
    static let sources = [("GBIF occurrence records, CC0 and CC BY 4.0", "https://www.gbif.org"), ("Wikidata, CC0", "https://www.wikidata.org"), ("Wikimedia Commons", "https://commons.wikimedia.org")]
}
