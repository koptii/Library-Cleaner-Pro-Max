import XCTest

/// Requires the generated photo library, with a large photo on the busy day.

/// Leaves no pending decision behind.
@MainActor
final class SwipeReviewUITests: SimulatorUITestCase {
    private let app = XCUIApplication()

    func testBiggestFirstPutsTheBiggestCardOnTop() throws {
        let deck = try openTimeline()
        let newestFirstTop = deck.top.label
        let count = deck.remaining.label

        sort("Biggest first")

        XCTAssertTrue(waitUntil { deck.top.label != newestFirstTop }, "Biggest first did not change the top card")
        XCTAssertEqual(deck.remaining.label, count, "Sorting changed the number of cards")
        let topBytes = try bytes(in: deck.top.label)
        for card in app.descendants(matching: .any).matching(identifier: "deck.card.behind").allElementsBoundByIndex {
            XCTAssertGreaterThanOrEqual(topBytes, try bytes(in: card.label), "A card behind the top one is bigger: \(card.label)")
        }

        leaveExpectingNoPendingDecisions()
    }

    func testUndoAfterASortBringsTheCardBack() throws {
        let deck = try openTimeline()
        let swiped = deck.top.label
        let count = deck.remaining.label

        deck.top.swipeLeft()
        XCTAssertTrue(waitUntil { deck.remaining.label != count }, "Left swipe did not decide the card")
        sort("Biggest first")
        app.buttons["deck.undo"].tap()
        XCTAssertTrue(waitUntil { deck.remaining.label == count }, "Undo after a sort did not bring the card back")
        XCTAssertTrue(waitUntil { deck.top.label == swiped }, "The undone card is not on top: \(deck.top.label)")
        XCTAssertFalse(app.buttons["deck.done"].isEnabled, "Undo left a pending decision")

        leaveExpectingNoPendingDecisions()
    }

    func testVideosFilterChangesTimelineButNotHome() throws {
        app.launchToHome()
        let swipeTile = app.buttons["mode.swipe"]
        let homeSummary = swipeTile.label
        swipeTile.tap()
        let remaining = app.staticTexts["deck.remaining"]
        XCTAssertTrue(remaining.waitForExistence(timeout: 10))
        let allCount = remaining.label
        let kind = app.segmentedControls["deck.kind"]

        kind.buttons["Videos"].tap()
        XCTAssertTrue(waitUntil { remaining.label != allCount })

        app.buttons["deck.options"].tap()
        XCTAssertTrue(waitUntil { swipeTile.exists && swipeTile.label == homeSummary }, "Home's count followed the filter: \(swipeTile.label)")
        XCTAssertFalse(app.buttons["home.pendingBar"].exists, "The filter left a pending decision")

        swipeTile.tap()
        XCTAssertTrue(kind.buttons["Videos"].waitForExistence(timeout: 10))
        XCTAssertTrue(kind.buttons["Videos"].isSelected, "Swipe review forgot the filter")
        kind.buttons["All"].tap()
        XCTAssertTrue(waitUntil { remaining.label == allCount })
    }

    private func openTimeline() throws -> (top: XCUIElement, remaining: XCUIElement) {
        app.launchToHome()
        XCTAssertTrue(app.staticTexts["up to, on device"].waitForExistence(timeout: 30), "Sizes were still being measured")
        app.buttons["mode.swipe"].tap()

        let top = app.descendants(matching: .any).matching(identifier: "deck.card").firstMatch
        let remaining = app.staticTexts.matching(identifier: "deck.remaining").firstMatch
        XCTAssertTrue(top.waitForExistence(timeout: 10))
        XCTAssertTrue(waitUntil { size(in: top.label) != nil })
        return (top, remaining)
    }

    private func sort(_ order: String) {
        app.buttons["deck.sort"].tap()
        app.buttons[order].tap()
    }

    private func leaveExpectingNoPendingDecisions() {
        app.buttons["deck.options"].tap()
        XCTAssertTrue(app.staticTexts["home.libraryCount"].waitForExistence(timeout: 10), "Back did not return to Home")
        XCTAssertFalse(app.buttons["home.pendingBar"].exists, "The deck left a pending decision")
    }
}
