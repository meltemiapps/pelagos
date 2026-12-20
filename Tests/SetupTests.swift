// SPDX-License-Identifier: GPL-3.0-or-later
import Foundation
import Testing

/// The simulator's data must sit inside the project's build folder on the SSD.
@Test func simulatorRunsFromTheSSD() {
    #expect(NSHomeDirectory().hasPrefix("/Volumes/P310-01/Developer/"), "\(NSHomeDirectory())")
}
