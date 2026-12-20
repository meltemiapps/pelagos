// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import SwiftUI
import WidgetKit

@main
struct PelagosWatchWidgetsBundle: WidgetBundle {
    var body: some Widget { FishWidget(); SeaWidget() }
}
