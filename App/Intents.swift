// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AppIntents
import PelagosCore

struct FishOfTheDayIntent: AppIntent {
    static let title: LocalizedStringResource = "Fish of the day"
    static let description = IntentDescription("Tells you today’s fish for your region.")
    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        Lang.shared.reload()
        let sea = SeaNow(region: AppGroup.store.load().region, date: .now)
        guard let f = sea.fishOfTheDay else { return .result(dialog: "Pelagos") }
        return .result(dialog: "\(f.name(Texts.language)). \(f.story(Texts.language).look)")
    }
}

struct PelagosShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: FishOfTheDayIntent(), phrases: ["Fish of the day in \(.applicationName)"], shortTitle: "Fish of the day", systemImageName: "fish.fill")
    }
}
