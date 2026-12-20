// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import Foundation

public struct Sighting: Codable, Identifiable, Hashable, Sendable {
    public var id = UUID()
    public var fish: String
    public var date: Date
    public var place: String?
    public var note = ""
    public init(fish: String, date: Date, place: String? = nil, note: String = "") { self.fish = fish; self.date = date; self.place = place; self.note = note }
}

/// Everything the app remembers. It stays on the person's own devices.
public struct AppState: Codable, Equatable, Sendable {
    public var region: Region
    public var favourites: [String] = []
    public var sightings: [Sighting] = []
    public var check = SeaCheck()
    public init(region: Region = .initial(country: Locale.current.region?.identifier)) { self.region = region }
    /// The place whose sunrise and sunset stand for the region.
    public var place: Place? { Library.places.first { $0.region == region } }
}

/// One JSON file in the App Group folder, read by the app and its widgets.
public struct Store: Sendable {
    public let folder: URL
    public init(folder: URL) { self.folder = folder }
    private var file: URL { folder.appending(path: "state.json") }

    public func load() -> AppState {
        guard let data = try? Data(contentsOf: file) else { return AppState() }
        if let state = try? JSONDecoder().decode(AppState.self, from: data) { return state }
        // Keep an unreadable file next to the new one instead of overwriting it.
        let kept = folder.appending(path: "state-unreadable.json")
        try? FileManager.default.removeItem(at: kept)
        try? FileManager.default.copyItem(at: file, to: kept)
        return AppState()
    }
    public func save(_ state: AppState) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        #if os(macOS)
        try JSONEncoder().encode(state).write(to: file, options: .atomic)
        #else
        // Widgets on the Lock Screen read this file while the phone is locked.
        try JSONEncoder().encode(state).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        #endif
    }
}
