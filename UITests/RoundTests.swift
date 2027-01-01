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

    func testDailyRoundFromStartToSummary() {
        // Four cards keep the test short while still covering repeats of missed facts.
        app.launchArguments = ["-temporaryProgress", "-roundSize", "4"]
        app.launch()
        XCTAssertTrue(app.buttons["play"].waitForExistence(timeout: 15))
        snap("today")
        app.buttons["play"].tap()
        let finish = app.buttons["finishRound"], advance = app.buttons["advance"]
        let option = app.buttons.matching(identifier: "option").firstMatch
        var answered = 0, rightFirstTime = 0
        while !finish.exists, answered < 70 {
            // Pick an option when there is one, otherwise skip. Answers are shuffled,
            // so some are missed and come back in other formats.
            if option.exists { option.tap() }
            else if app.buttons["reveal"].exists { app.buttons["reveal"].tap(); app.buttons["skip"].tap() }
            else if app.buttons["skip"].exists { app.buttons["skip"].tap() }
            else { continue }
            XCTAssertTrue(advance.waitForExistence(timeout: 5))
            if answered == 0 { snap("feedback") }
            // "Guessed" is offered only for a right choice on the first try.
            if app.buttons["alternative"].exists, app.staticTexts["verdict"].label == "Correct" { rightFirstTime += 1 }
            advance.tap()
            answered += 1
            _ = advance.waitForNonExistence(timeout: 3)
        }
        XCTAssertGreaterThanOrEqual(answered, 4)
        XCTAssertTrue(finish.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["score"].label == "\(rightFirstTime) of 4 correct", "expected \(rightFirstTime)")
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
        app.staticTexts["Geography"].tap()
        app.staticTexts["Antarctica"].tap()
        let source = app.navigationBars.descendants(matching: .any)["Wikipedia"].firstMatch
        XCTAssertTrue(source.waitForExistence(timeout: 5))
        XCTAssertTrue(source.isHittable)
        snap("topic")
    }

    func testEveryAnswerFormat() {
        app.launchArguments = ["-temporaryProgress", "-gallery"]
        app.launch()
        for name in ["choice", "type", "list", "order", "sort", "number", "recall", "map"] {
            XCTAssertTrue(app.staticTexts["prompt"].waitForExistence(timeout: 15), name)
            if name == "type" { app.textFields["field"].tap(); app.textFields["field"].typeText("zzz") }
            if name == "recall" { XCTAssertTrue(app.buttons["reveal"].waitForExistence(timeout: 5)); app.buttons["reveal"].tap() }
            if name == "map" { sleep(3); app.maps.firstMatch.tap() }
            snap("format-\(name)")
            switch name {
            case "choice": app.buttons["Second-largest"].tap()
            case "type": app.buttons["Check"].tap()
            default: app.buttons["skip"].tap()
            }
            XCTAssertTrue(app.buttons["advance"].waitForExistence(timeout: 5), name)
            let verdict = app.staticTexts["verdict"].label
            XCTAssertEqual(verdict, name == "choice" ? "Correct" : name == "type" || name == "recall" ? "Incorrect" : "Answer")
            snap("answer-\(name)")
            app.buttons["advance"].tap()
            _ = app.buttons["advance"].waitForNonExistence(timeout: 3)
        }
        XCTAssertTrue(app.buttons["finishRound"].waitForExistence(timeout: 5))
        // Only the choice question was answered correctly.
        XCTAssertTrue(app.staticTexts["score"].label.hasPrefix("1 of"))
    }
}
