// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AVKit
import CoreTransferable
import PelagosCore
import PhotosUI
import SwiftUI

/// The person's own clips, one folder per fish. They are copied into the app and never leave the device.
enum Clips {
    private static var root: URL { (Model.isUITest ? URL.temporaryDirectory : URL.applicationSupportDirectory).appending(path: "Clips") }
    private static func folder(_ fish: String) -> URL { root.appending(path: fish) }
    static func all(_ fish: String) -> [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder(fish), includingPropertiesForKeys: nil)) ?? []).sorted { $0.lastPathComponent < $1.lastPathComponent }
    }
    @discardableResult static func add(_ source: URL, to fish: String) throws -> URL {
        try FileManager.default.createDirectory(at: folder(fish), withIntermediateDirectories: true)
        let target = folder(fish).appending(path: "\(Int(Date.now.timeIntervalSince1970 * 1000)).\(source.pathExtension.isEmpty ? "mov" : source.pathExtension)")
        try FileManager.default.copyItem(at: source, to: target)
        return target
    }
    static func delete(_ url: URL) { try? FileManager.default.removeItem(at: url) }
}

struct Movie: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { SentTransferredFile($0.url) } importing: { received in
            // The system deletes its own copy when this closure ends.
            let t = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).\(received.file.pathExtension)")
            try FileManager.default.copyItem(at: received.file, to: t)
            return Movie(url: t)
        }
    }
}

/// Plays the bundled clip and the person's own ones. Without any, it says so and offers to add one.
struct VideoCard: View {
    let fish: Fish
    @State private var clips: [URL] = []
    @State private var picked: PhotosPickerItem?
    @State private var busy = false
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(L("Video")).font(.headline).foregroundStyle(Color.finGold).accessibilityAddTraits(.isHeader)
            let bundled = Media.video(fish.id)
            if let u = bundled { Player(url: u).accessibilityIdentifier("bundled-video"); if let c = fish.video { CreditLine(credit: c) } }
            ForEach(clips, id: \.self) { u in
                Player(url: u)
                Button(role: .destructive) { Clips.delete(u); clips = Clips.all(fish.id) } label: { Label(L("Delete"), systemImage: "trash").frame(minHeight: 44) }.foregroundStyle(Color.coral)
            }
            if bundled == nil && clips.isEmpty { Text(L("No video for this fish yet. You can add your own.")).font(.subheadline).foregroundStyle(Color.soft).accessibilityIdentifier("no-video") }
            PhotosPicker(selection: $picked, matching: .videos) { [title = L("Add your own clip")] in Label(title, systemImage: "video.badge.plus") }.buttonStyle(GlassButtonStyle()).disabled(busy).accessibilityIdentifier("add-clip")
            if busy { ProgressView().tint(.white) }
            if failed { Text(L("This clip could not be added.")).font(.footnote).foregroundStyle(Color.coral) }
            Text(L("This stays on your device.")).font(.caption).foregroundStyle(Color.soft)
        }
        .glassCard()
        .onAppear { clips = Clips.all(fish.id) }
        .onChange(of: picked) { _, item in
            guard let item else { return }
            Task {
                busy = true; failed = false
                do {
                    guard let m = try await item.loadTransferable(type: Movie.self) else { throw CocoaError(.fileReadUnknown) }
                    defer { Clips.delete(m.url) }
                    try Clips.add(m.url, to: fish.id); clips = Clips.all(fish.id)
                } catch { failed = true }
                busy = false; picked = nil
            }
        }
    }
}

private struct Player: View {
    let url: URL
    @State private var player: AVPlayer?
    var body: some View {
        VideoPlayer(player: player).aspectRatio(16 / 9, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous))
            .onAppear { if player == nil { let p = AVPlayer(url: url); p.allowsExternalPlayback = false; player = p } }
            .onDisappear { player?.pause() }
    }
}
