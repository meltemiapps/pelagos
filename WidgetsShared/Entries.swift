// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import AppIntents
import PelagosCore
import SwiftUI
import WidgetKit

/// The region of one widget. Without a choice it follows the app.
enum RegionChoice: String, AppEnum {
    case app, aegean, mediterranean, blacksea, iberian, atlantic, nordic, baltic, rivers
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Region"
    static let caseDisplayRepresentations: [RegionChoice: DisplayRepresentation] = [
        .app: "Same as the app", .aegean: "Aegean and Cyprus", .mediterranean: "Central Mediterranean", .blacksea: "Black Sea", .iberian: "Iberian Atlantic",
        .atlantic: "Northeast Atlantic", .nordic: "Nordic seas and fjords", .baltic: "Baltic Sea", .rivers: "Rivers and lakes"]
}

struct ChooseRegion: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Region"
    static let description = IntentDescription("Chooses the sea region of this widget.")
    @Parameter(title: "Region", default: .app) var region: RegionChoice
}

struct SeaEntry: TimelineEntry {
    let date: Date
    let region: Region
    var sea: SeaNow { SeaNow(region: region, date: date) }
}

/// Entries for now, each later sunrise and sunset, and midnight, for two days. Nothing is fetched.
struct SeaProvider: AppIntentTimelineProvider {
    private func region(_ c: ChooseRegion) -> Region { Region(rawValue: c.region.rawValue) ?? AppGroup.store.load().region }
    func placeholder(in context: Context) -> SeaEntry { SeaEntry(date: .now, region: .aegean) }
    func snapshot(for c: ChooseRegion, in context: Context) async -> SeaEntry { SeaEntry(date: .now, region: region(c)) }
    func timeline(for c: ChooseRegion, in context: Context) async -> Timeline<SeaEntry> {
        let r = region(c), now = Date.now
        return Timeline(entries: Self.dates(from: now, region: r).map { SeaEntry(date: $0, region: r) }, policy: .atEnd)
    }
    static func dates(from now: Date, region: Region, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        let days = (0...2).compactMap { calendar.date(byAdding: .day, value: $0, to: today) }
        let suns = days.flatMap { d in SeaNow(region: region, date: d.addingTimeInterval(43_200)).sun.map { [$0.rise, $0.set] } ?? [] }
        return [now] + Set(days + suns).filter { $0 > now }.sorted()
    }
    #if os(watchOS)
    func recommendations() -> [AppIntentRecommendation<ChooseRegion>] { [AppIntentRecommendation(intent: ChooseRegion(), description: "Same as the app")] }
    #endif
}

struct WidgetLook: ViewModifier {
    let family: WidgetFamily
    let habitat: Habitat
    func body(content: Content) -> some View {
        switch family {
        case .accessoryCircular, .accessoryRectangular, .accessoryInline: content.containerBackground(.clear, for: .widget)
        #if os(watchOS)
        case .accessoryCorner: content.containerBackground(.clear, for: .widget)
        #endif
        default: content.foregroundStyle(.white).containerBackground(for: .widget) { habitat.gradient }
        }
    }
}
