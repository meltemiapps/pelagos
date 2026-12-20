// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import PelagosCore
import Foundation
import Observation
import WidgetKit

/// The app's data and every change to it. The iPhone, iPad and Apple Watch apps all use this one.
@MainActor @Observable
final class Model {
    nonisolated static let isUITest = ProcessInfo.processInfo.arguments.contains("-uitest")
    private(set) var state: AppState
    private(set) var saveFailed = false
    @ObservationIgnored private let store: Store
    @ObservationIgnored private var sync: Sync?
    @ObservationIgnored private let leads: Bool

    /// The iPhone or iPad leads and the watch follows.
    init(leads: Bool) {
        self.leads = leads
        var store = AppGroup.store
        if Self.isUITest {
            // UI tests start from a clean folder of their own and never touch real data.
            store = Store(folder: URL.temporaryDirectory.appending(path: "uitest"))
            try? FileManager.default.removeItem(at: store.folder)
            Lang.shared.choice = nil; Lang.shared.fallback = "en"
        }
        self.store = store
        state = store.load()
        if Self.isUITest { state.region = .aegean }
    }

    /// The current time, or the one a test or a screenshot asks for with -now 2026-12-24T10:00:00Z.
    nonisolated static var now: Date {
        guard let s = UserDefaults.standard.string(forKey: "now"), let d = ISO8601DateFormatter().date(from: s) else { return .now }
        return d
    }
    var sea: SeaNow { SeaNow(region: state.region, date: Self.now) }

    func start() {
        guard !Self.isUITest, sync == nil else { return }
        sync = Sync(received: { [weak self] in self?.receive($0) }, ready: { [weak self] in self?.send() })
    }

    func change(_ edit: (inout AppState) -> Void) {
        var new = state
        edit(&new)
        guard new != state else { return }
        state = new
        write(); send()
        WidgetCenter.shared.reloadAllTimelines()
    }
    private func write() { do { try store.save(state); saveFailed = false } catch { saveFailed = true } }
    func retrySave() { write() }
    func languageChanged() { send(); WidgetCenter.shared.reloadAllTimelines() }

    func isFavourite(_ f: Fish) -> Bool { state.favourites.contains(f.id) }
    func toggleFavourite(_ f: Fish) { change { s in if let i = s.favourites.firstIndex(of: f.id) { s.favourites.remove(at: i) } else { s.favourites.append(f.id) } } }
    func add(_ s: Sighting) { change { $0.sightings.insert(s, at: 0) } }
    func delete(_ s: Sighting) { change { $0.sightings.removeAll { $0.id == s.id } } }

    // MARK: Apple Watch
    private func send() {
        guard leads else { return }
        var s = state; s.sightings = []                     // notes stay on this device
        sync?.send(.init(state: s, language: Lang.shared.choice))
    }
    private func receive(_ p: Sync.Payload) {
        guard !leads else { return }
        Lang.shared.choice = p.language
        state = p.state
        write()
        WidgetCenter.shared.reloadAllTimelines()
    }
}
