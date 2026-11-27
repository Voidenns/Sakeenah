import XCTest
import UIKit

final class FullScreenLayoutTests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
        XCUIDevice.shared.orientation = .portrait
    }

    func testEveryTabUsesTheFullPhoneDisplay() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(ar)", "-AppleLocale", "ar_SA"]
        app.launch()
        let later = app.buttons["لاحقًا"]
        if later.waitForExistence(timeout: 8) { later.tap() }

        let window = app.windows.firstMatch
        XCTAssertTrue(window.waitForExistence(timeout: 15))
        // UIScreen.main belongs to the XCTest runner, whose compatibility viewport
        // can be 320x480. SpringBoard supplies the real device coordinate space.
        let display = XCUIApplication(bundleIdentifier: "com.apple.springboard").frame
        XCTAssertGreaterThanOrEqual(display.width, 375)
        XCTAssertGreaterThanOrEqual(display.height, 667)
        let tabs = ["اليوم", "القرآن", "الأذكار", "القبلة", "الإعدادات"]
        for title in tabs {
            let tabBar = app.tabBars.firstMatch
            XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "Missing tab bar for \(title)")
            let button = tabBar.buttons[title]
            XCTAssertTrue(button.waitForExistence(timeout: 5), "Missing \(title) tab")
            button.tap()

            let frame = window.frame
            // A legacy 320x480 viewport must never pass as a full-screen app.
            XCTAssertEqual(frame.width, display.width, accuracy: 2, "Window is narrower than the physical display")
            XCTAssertEqual(frame.height, display.height, accuracy: 2, "Window is letterboxed vertically")
            XCTAssertLessThanOrEqual(abs(frame.minY), 2)
            XCTAssertGreaterThan(tabBar.frame.maxY, display.height - 75, "Tab bar is too far above the home indicator")
            XCTAssertLessThanOrEqual(tabBar.frame.maxY, display.height + 2)
            XCTAssertTrue(button.isHittable, "Bottom navigation is clipped")

            let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            shot.name = "\(Int(display.width))x\(Int(display.height))-\(title)"
            shot.lifetime = .keepAlways
            add(shot)
            print("LAYOUT_OK tab=\(title) screen=\(display) window=\(frame) tabBar=\(tabBar.frame)")
        }

        app.tabBars.buttons["القرآن"].tap()
        let fatiha = app.staticTexts["الفاتحة"].firstMatch
        XCTAssertTrue(fatiha.waitForExistence(timeout: 5))
        XCTAssertTrue(fatiha.isHittable, "The first Quran row is hidden under the navigation bar")
        fatiha.tap()
        let readingButton = app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "تابع من هنا")).firstMatch
        let readerReady = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in readingButton.isHittable }, object: nil)
        XCTAssertEqual(XCTWaiter.wait(for: [readerReady], timeout: 10), .completed, "Reader did not finish opening")
        let reader = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        reader.name = "\(Int(display.width))x\(Int(display.height))-reader"
        reader.lifetime = .keepAlways
        add(reader)
    }
}
