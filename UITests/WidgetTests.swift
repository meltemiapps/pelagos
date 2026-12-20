// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Meltemi Apps Ltd
import XCTest

/// Looks at the widgets in the system's own gallery.
@MainActor
final class WidgetTests: XCTestCase {
    private let board = XCUIApplication(bundleIdentifier: "com.apple.springboard")
    override func setUp() async throws { continueAfterFailure = false }
    private func shot(_ name: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = name; a.lifetime = .keepAlways; add(a) }

    func testWidgetsAreInTheGallery() throws {
        XCUIApplication().launch()                      // a first launch registers the widgets
        XCUIDevice.shared.press(.home); sleep(1); XCUIDevice.shared.press(.home); sleep(1)
        board.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.72)).press(forDuration: 2.5)
        let edit = board.buttons["Edit"].firstMatch
        if !edit.waitForExistence(timeout: 5) { shot("no-edit"); XCTFail("The Home Screen did not enter editing"); return }
        edit.tap(); let add = board.buttons["Add Widget"].firstMatch; XCTAssertTrue(add.waitForExistence(timeout: 5)); add.tap()
        let search = board.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10)); search.tap(); search.typeText("Pelagos"); sleep(2); shot("gallery")
        let row = board.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH 'Pelagos' AND elementType != %d", XCUIElement.ElementType.searchField.rawValue)).allElementsBoundByIndex.last { $0.isHittable }
        try XCTUnwrap(row).tap(); sleep(5)
        for n in 1...6 { shot("widget-\(n)"); board.swipeLeft(); sleep(2) }
        XCUIDevice.shared.press(.home)
    }
}
