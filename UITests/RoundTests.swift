import XCTest

@MainActor
final class RoundTests: XCTestCase {
    private let app = XCUIApplication()

    override func setUp() async throws { continueAfterFailure = false }

    private func snap(_ name: String) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    /// Whether the middle of an image holds both light and dark pixels.
    private func hasInk(_ image: UIImage) -> Bool {
        var pixels = [UInt8](repeating: 0, count: 32 * 32)
        let context = CGContext(data: &pixels, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 32,
                                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)!
        context.draw(image.cgImage!, in: CGRect(x: 0, y: 0, width: 32, height: 32))
        let middle = (10..<22).flatMap { pixels[($0 * 32 + 10)..<($0 * 32 + 22)] }
        return Int(middle.max()!) - Int(middle.min()!) > 80
    }

    func testDailyRoundFromStartToSummary() {
        // Four cards keep the test short while still covering repeats of missed cards.
        app.launchArguments = ["-temporaryProgress", "-roundSize", "4"]
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 15))
        snap("today")
        app.buttons["play"].tap()
        let flip = app.buttons["flip"], finish = app.buttons["finishRound"]
        // Miss the first card, rate the others, then recall the first one when it returns.
        for (number, rating) in ["missed", "shaky", "knew", "instant", "knew"].enumerated() {
            XCTAssertTrue(flip.waitForExistence(timeout: 5), "card \(number)")
            if number == 0 { snap("front") }
            flip.tap()
            let button = app.buttons[rating]
            XCTAssertTrue(button.waitForExistence(timeout: 5), rating)
            XCTAssertEqual(app.buttons["shaky"].exists, number < 4, "a repeat has only two ratings")
            if number == 0 || number == 4 { sleep(1); snap("back-\(number)") }
            button.tap()
        }
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["score"].label, "3 of 4 remembered")
        snap("summary")
        finish.tap()
        let streak = app.descendants(matching: .any)["streak"].firstMatch
        XCTAssertTrue(streak.waitForExistence(timeout: 5))
        XCTAssertEqual(streak.label, "1 day")
        snap("today-after")
        app.tabBars.buttons["Progress"].tap()
        XCTAssertTrue(app.navigationBars["Progress"].waitForExistence(timeout: 5))
        snap("progress")
        app.tabBars.buttons["Explore"].tap()
        snap("explore")
    }

    func testTopicPages() {
        app.launchArguments = ["-temporaryProgress"]
        app.launch()
        XCTAssertTrue(app.tabBars.buttons["Explore"].waitForExistence(timeout: 15))
        app.tabBars.buttons["Explore"].tap()
        app.staticTexts["Geography"].tap()
        XCTAssertTrue(app.staticTexts["Antarctica"].waitForExistence(timeout: 5))
        snap("subject")
        app.staticTexts["Antarctica"].tap()
        XCTAssertTrue(app.staticTexts["Drake Passage"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["New"].exists)
        let source = app.navigationBars.descendants(matching: .any)["Wikipedia"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        XCTAssertTrue(source.isHittable)
        // The title is centred on the same line as the back arrow.
        let back = app.navigationBars.buttons.firstMatch, title = app.navigationBars.staticTexts["Antarctica"]
        XCTAssertEqual(title.frame.midY, back.frame.midY, accuracy: 4)
        XCTAssertEqual(title.frame.midX, app.frame.midX, accuracy: 4)
        sleep(1)
        XCTAssertTrue(hasInk(source.screenshot().image), "the icon is blank")
        snap("topic")
        // A fact that's been met also shows what it says.
        app.buttons["Practice"].tap()
        XCTAssertTrue(app.buttons["flip"].waitForExistence(timeout: 5))
        app.buttons["flip"].tap()
        app.buttons["knew"].tap()
        app.buttons["End round"].tap()
        XCTAssertTrue(app.staticTexts["in 2 days"].firstMatch.waitForExistence(timeout: 5))
        sleep(1)
        snap("topic-met")
        // A long title has to fit beside the Wikipedia button.
        back.tap()
        XCTAssertTrue(app.navigationBars["Geography"].waitForExistence(timeout: 5))
        back.tap()
        XCTAssertTrue(app.navigationBars["Explore"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.searchFields.firstMatch.waitForExistence(timeout: 5))
        app.searchFields.firstMatch.tap()
        app.searchFields.firstMatch.typeText("Time in the United")
        XCTAssertTrue(app.staticTexts["Time in the United States"].waitForExistence(timeout: 5))
        app.staticTexts["Time in the United States"].tap()
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        snap("topic-long")
    }

    func testCardsFlipAndSwipe() {
        app.launchArguments = ["-temporaryProgress", "-gallery"]
        app.launch()
        // A text card, a map card and the longest card.
        for name in ["text", "map", "long"] {
            XCTAssertTrue(app.buttons["flip"].waitForExistence(timeout: 15), name)
            if name == "map" { sleep(4) }
            snap("front-\(name)")
            app.staticTexts["front"].tap()
            let back = app.staticTexts["back"]
            XCTAssertTrue(back.waitForExistence(timeout: 5), name)
            XCTAssertTrue(app.descendants(matching: .any)["Wikipedia"].firstMatch.exists, name)
            sleep(1)
            snap("back-\(name)")
            // Tapping turns the card back and forth, and it can still be rated.
            back.tap()
            XCTAssertTrue(app.staticTexts["front"].waitForExistence(timeout: 5), name)
            XCTAssertFalse(back.exists, name)
            XCTAssertTrue(app.buttons["knew"].exists, name)
            sleep(1)
            snap("front-again-\(name)")
            app.staticTexts["front"].tap()
            XCTAssertTrue(back.waitForExistence(timeout: 5), name)
            sleep(1)
            // Swipe across the card, starting beside the answer.
            let start = app.coordinate(withNormalizedOffset: CGVector(dx: 0.2, dy: 0.5))
            start.press(forDuration: 0.05, thenDragTo: start.withOffset(CGVector(dx: 220, dy: 0)))
        }
        XCTAssertTrue(app.buttons["finishRound"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["score"].label, "3 of 3 remembered")
    }
}
