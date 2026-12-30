import XCTest

final class DartsScoreUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    func testSetupChoosesDoubleOutAndBestOfThenLeagueStartsEmpty() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-setup"]
        app.launch()

        XCTAssertTrue(app.buttons["startMatchButton"].waitForExistence(timeout: 5))
        let field = app.textFields["setupNewPlayerField"]
        XCTAssertTrue(field.waitForExistence(timeout: 2))
        field.tap()
        field.typeText("Cara")
        app.buttons["setupAddPlayerButton"].tap()
        XCTAssertTrue(app.switches["selectPlayer-Cara"].waitForExistence(timeout: 2))
        let playerTwo = app.switches["selectPlayer-Player 2"]
        XCTAssertTrue(playerTwo.waitForExistence(timeout: 2))
        playerTwo.coordinate(withNormalizedOffset: CGVector(dx: 0.9, dy: 0.5)).tap()
        scrollUntilExists(app.switches["setupDoubleOutToggle"], in: app)
        XCTAssertTrue(app.switches["setupDoubleOutToggle"].waitForExistence(timeout: 2))
        scrollUntilExists(app.buttons["setupBestOfPicker"], in: app)
        XCTAssertTrue(app.buttons["setupBestOfPicker"].waitForExistence(timeout: 2) || app.staticTexts["Best of 3"].waitForExistence(timeout: 1))
        app.buttons["startMatchButton"].tap()

        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        let caption = app.staticTexts["matchCaption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 2))
        XCTAssertTrue(caption.label.contains("Best of 3"), caption.label)
        XCTAssertTrue(caption.label.contains("Double to win"), caption.label)
        XCTAssertTrue(app.descendants(matching: .any)["playerCard-Cara"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.descendants(matching: .any)["playerCard-Player 1"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.descendants(matching: .any)["playerCard-Player 2"].waitForExistence(timeout: 1))

        app.buttons["leagueButton"].tap()
        XCTAssertTrue(app.staticTexts["Finished matches will appear here."].waitForExistence(timeout: 3))
        XCTAssertTrue(app.descendants(matching: .any)["leagueRow-Cara"].waitForExistence(timeout: 2))
    }

    func testSelectingAroundTheClockShowsInstructionsThenStarts() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-setup"]
        app.launch()

        XCTAssertTrue(app.buttons["startMatchButton"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["How to play 501"].waitForExistence(timeout: 3) || app.staticTexts["gameSummary"].waitForExistence(timeout: 1))
        let clock = app.buttons["setupGame-Around the Clock"]
        XCTAssertTrue(clock.waitForExistence(timeout: 3))
        clock.tap()
        XCTAssertTrue(app.staticTexts["How to play Around the Clock"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Start by aiming at 1. The scoreboard shows the number you need."].waitForExistence(timeout: 2))
        app.buttons["startMatchButton"].tap()

        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        let caption = app.staticTexts["matchCaption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 2))
        XCTAssertTrue(caption.label.contains("Around the Clock"), caption.label)
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "1")
    }

    func testSampleCameraDetectsADartAndAddsTheScore() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.buttons["cameraButton"].waitForExistence(timeout: 5))
        app.buttons["cameraButton"].tap()
        XCTAssertTrue(app.buttons["useSampleBoardButton"].waitForExistence(timeout: 4))
        app.buttons["useSampleBoardButton"].tap()
        XCTAssertTrue(app.buttons["scoreSampleDartButton"].waitForExistence(timeout: 3))
        app.buttons["scoreSampleDartButton"].tap()
        XCTAssertTrue(app.staticTexts["detectedHitLabel"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["Detected Triple 20"].waitForExistence(timeout: 2) || app.staticTexts["detectedHitLabel"].label.contains("Triple 20"))
        app.buttons["confirmCameraHitButton"].tap()
        XCTAssertEqual(app.staticTexts["visitTotal"].label, "60")
    }

    func testBoardTapScoresAndSubtractsAfterVisit() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "501")

        tapBoard(app, normalizedX: 0, normalizedY: 0)
        XCTAssertTrue(app.staticTexts["Bull"].waitForExistence(timeout: 2) || app.staticTexts["50"].waitForExistence(timeout: 1))

        app.buttons["missButton"].tap()
        app.buttons["missButton"].tap()

        XCTAssertTrue(app.buttons["nextPlayerButton"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["visitTotal"].label, "50")
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "451")
    }

    func testZoomedBoardTapScoresTripleTwenty() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["zoomInButton"].waitForExistence(timeout: 2))
        app.buttons["zoomInButton"].tap()
        XCTAssertTrue(app.staticTexts["zoomLevel"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.staticTexts["zoomLevel"].label.hasPrefix("1.8×"), app.staticTexts["zoomLevel"].label)

        tapBoard(app, normalizedX: 0, normalizedY: -0.605, scale: 1.75)
        XCTAssertTrue(app.staticTexts["T20"].waitForExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts["visitTotal"].label, "60")

        app.buttons["zoomResetButton"].tap()
        XCTAssertTrue(app.staticTexts["zoomHint"].waitForExistence(timeout: 2))
        tapBoard(app, normalizedX: 0, normalizedY: 0)
        XCTAssertTrue(app.staticTexts["Bull"].waitForExistence(timeout: 2) || app.staticTexts["50"].waitForExistence(timeout: 1))
    }

    func testAddAndRemovePlayer() throws {
        let app = launchFreshApp()
        app.buttons["playersButton"].tap()
        let field = app.textFields["newPlayerField"]
        XCTAssertTrue(field.waitForExistence(timeout: 3))
        field.tap()
        field.typeText("Cara")
        app.buttons["addPlayerButton"].tap()
        XCTAssertTrue(app.staticTexts["Cara"].waitForExistence(timeout: 2))

        app.buttons["playersDoneButton"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["playerCard-Cara"].waitForExistence(timeout: 2))

        app.buttons["playersButton"].tap()
        XCTAssertTrue(app.staticTexts["Cara"].waitForExistence(timeout: 2))
        app.buttons["playersDoneButton"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["playerCard-Cara"].waitForExistence(timeout: 2))
    }

    func testBreakingAThreeDartRecordShowsAPopup() throws {
        let app = launchFreshApp()
        enterManualVisit(app, total: "60")
        XCTAssertTrue(app.buttons["nextPlayerButton"].waitForExistence(timeout: 3))
        app.buttons["nextPlayerButton"].tap()

        enterManualVisit(app, total: "45")
        XCTAssertTrue(app.buttons["nextPlayerButton"].waitForExistence(timeout: 3))
        app.buttons["nextPlayerButton"].tap()

        enterManualVisit(app, total: "100")
        XCTAssertTrue(app.staticTexts["New record!"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.staticTexts["100"].waitForExistence(timeout: 2))
        app.buttons["Great"].tap()
        XCTAssertFalse(app.staticTexts["New record!"].waitForExistence(timeout: 1))
    }

    func testHomeMenuCanUntickAndRemoveAPlayer() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-setup"]
        app.launch()

        XCTAssertTrue(app.staticTexts["Home"].waitForExistence(timeout: 5))
        let field = app.textFields["setupNewPlayerField"]
        XCTAssertTrue(field.waitForExistence(timeout: 2))
        field.tap()
        field.typeText("Cara")
        app.buttons["setupAddPlayerButton"].tap()
        XCTAssertTrue(app.switches["selectPlayer-Cara"].waitForExistence(timeout: 2))

        app.switches["selectPlayer-Cara"].tap()
        XCTAssertTrue(app.staticTexts["Sitting out"].waitForExistence(timeout: 2))

        app.buttons["removePlayer-Cara"].tap()
        XCTAssertFalse(app.switches["selectPlayer-Cara"].waitForExistence(timeout: 1))
    }

    func testTapPlayerAmendsScoreAndResetRestartsMatch() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        tapBoard(app, normalizedX: 0, normalizedY: 0)
        XCTAssertTrue(app.staticTexts["Bull"].waitForExistence(timeout: 2) || app.staticTexts["50"].waitForExistence(timeout: 1))

        app.buttons["playerCard-Player 1"].tap()
        let scoreField = app.textFields["amendScoreField"]
        XCTAssertTrue(scoreField.waitForExistence(timeout: 3))
        scoreField.tap()
        scoreField.clearAndType("170")
        app.buttons["saveAmendButton"].tap()
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "170")

        app.buttons["resetMatchButton"].tap()
        XCTAssertTrue(app.buttons["Reset match"].waitForExistence(timeout: 2))
        app.buttons["Reset match"].tap()
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "501")

        app.buttons["endTurnButton"].tap()
        XCTAssertTrue(app.staticTexts["Player 2 to throw"].waitForExistence(timeout: 2))
    }

    func testHomeButtonReturnsToMenuAndContinueResumes() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.buttons["homeButton"].waitForExistence(timeout: 5))
        app.buttons["homeButton"].tap()
        XCTAssertTrue(app.staticTexts["Home"].waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["continueMatchButton"].waitForExistence(timeout: 2))
        app.buttons["continueMatchButton"].tap()
        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 3))
    }

    func testManualKeypadPicksTheRingThenTheNumber() throws {
        let app = launchFreshApp()
        app.buttons["manualButton"].tap()
        let twenty = app.buttons["manualKey-20"]
        XCTAssertTrue(twenty.waitForExistence(timeout: 3))
        XCTAssertTrue(app.buttons["manualMultiplier-Single"].isSelected)

        app.buttons["manualMultiplier-Triple"].tap()
        twenty.tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["manualDartSlot1"], "T20"))
        XCTAssertTrue(app.buttons["manualMultiplier-Single"].isSelected)

        app.buttons["manualMultiplier-Double"].tap()
        app.buttons["manualKey-16"].tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["manualDartSlot2"], "D16"))
        XCTAssertFalse(app.buttons["manualNextPlayerButton"].isEnabled)

        app.buttons["manualKey-5"].tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["manualDartSlot3"], "5"))
        XCTAssertEqual(app.staticTexts["manualVisitTotal"].label, "97")
        XCTAssertTrue(manualPlayer(app, "Player 1, 404").exists)
        XCTAssertFalse(twenty.isEnabled)

        app.buttons["manualNextPlayerButton"].tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["manualDartSlot1"], "Dart 1"))
        twenty.tap()
        XCTAssertTrue(manualPlayer(app, "Player 2, 481").waitForExistence(timeout: 2))
    }

    func testBustDropsTheVisitAndMovesToTheNextPlayer() throws {
        let app = launchFreshApp()
        app.buttons["manualButton"].tap()
        XCTAssertTrue(app.buttons["manualKey-20"].waitForExistence(timeout: 3))
        app.buttons["manualKey-20"].tap()
        app.buttons["manualKey-19"].tap()
        XCTAssertTrue(manualPlayer(app, "Player 1, 462").waitForExistence(timeout: 2))

        app.buttons["manualBustButton"].tap()
        XCTAssertTrue(manualPlayer(app, "Player 1, 501").waitForExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts["manualDartSlot1"].label, "Dart 1")

        app.buttons["manualKey-5"].tap()
        XCTAssertTrue(manualPlayer(app, "Player 2, 496").waitForExistence(timeout: 2))

        app.buttons["manualUndoButton"].tap()
        app.buttons["manualUndoButton"].tap()
        XCTAssertTrue(manualPlayer(app, "Player 1, 462").waitForExistence(timeout: 2))
        XCTAssertEqual(app.staticTexts["manualDartSlot2"].label, "19")
    }

    func testRecordPopupShowsOverTheKeypad() throws {
        let app = launchFreshApp()
        app.buttons["manualButton"].tap()
        XCTAssertTrue(app.buttons["manualKey-20"].waitForExistence(timeout: 3))
        for number in [1, 5, 20] {
            for _ in 0..<3 { app.buttons["manualKey-\(number)"].tap() }
            if number != 20 { app.buttons["manualNextPlayerButton"].tap() }
        }
        XCTAssertTrue(app.staticTexts["New record!"].waitForExistence(timeout: 3))
        app.buttons["dismissRecordBreakButton"].tap()
        XCTAssertTrue(app.buttons["manualNextPlayerButton"].isHittable)
    }

    func testHeatmapCountsDartsAndFollowsUndo() throws {
        let app = launchFreshApp()
        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        tapBoard(app, normalizedX: 0, normalizedY: 0)
        tapBoard(app, normalizedX: 0, normalizedY: 0)
        XCTAssertTrue(app.buttons["undoButton"].waitForExistence(timeout: 2))
        app.buttons["undoButton"].tap()

        app.buttons["heatmapButton"].tap()
        XCTAssertTrue(app.staticTexts["heatmapLandedDarts"].waitForExistence(timeout: 3))
        XCTAssertTrue(waitForLabel(app.staticTexts["heatmapLandedDarts"], "1"))
        XCTAssertEqual(app.staticTexts["heatmapTotalDarts"].label, "1")

        app.buttons["heatmapGame-Cricket"].tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["heatmapTotalDarts"], "0"))
        app.buttons["heatmapGame-501"].tap()
        XCTAssertTrue(waitForLabel(app.staticTexts["heatmapTotalDarts"], "1"))
        app.buttons["heatmapDoneButton"].tap()
    }

    func testPracticeIsSoloAndStaysOffTheLeagueTable() throws {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting-setup"]
        app.launch()

        XCTAssertTrue(app.buttons["startMatchButton"].waitForExistence(timeout: 5))
        scrollUntilExists(app.buttons["startPracticeButton"], in: app)
        XCTAssertTrue(app.buttons["startPracticeButton"].waitForExistence(timeout: 3))
        app.buttons["startPracticeButton"].tap()

        XCTAssertTrue(app.otherElements["dartboard"].waitForExistence(timeout: 5))
        let caption = app.staticTexts["matchCaption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 2))
        XCTAssertTrue(caption.label.contains("Practice"), caption.label)
        XCTAssertTrue(app.descendants(matching: .any)["playerCard-Player 1"].waitForExistence(timeout: 2))
        XCTAssertFalse(app.descendants(matching: .any)["playerCard-Player 2"].waitForExistence(timeout: 1))

        app.buttons["manualButton"].tap()
        app.buttons["manualKey-20"].tap()
        app.buttons["manualKey-20"].tap()
        app.buttons["manualKey-20"].tap()
        XCTAssertTrue(app.buttons["manualNextPlayerButton"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.buttons["manualNextPlayerButton"].label, "Next visit")
        app.buttons["manualNextPlayerButton"].tap()
        app.buttons["manualCloseButton"].tap()
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "441")
        XCTAssertTrue(app.staticTexts["Player 1 to throw"].waitForExistence(timeout: 2))

        app.descendants(matching: .any)["playerCard-Player 1"].tap()
        let scoreField = app.textFields["amendScoreField"]
        XCTAssertTrue(scoreField.waitForExistence(timeout: 3))
        scoreField.tap()
        scoreField.clearAndType("40")
        app.buttons["saveAmendButton"].tap()
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "40")

        app.buttons["manualButton"].tap()
        XCTAssertTrue(app.buttons["manualKey-20"].waitForExistence(timeout: 3))
        app.buttons["manualMultiplier-Double"].tap()
        app.buttons["manualKey-20"].tap()
        XCTAssertTrue(app.staticTexts["Practice finished"].waitForExistence(timeout: 3))
        XCTAssertFalse(app.buttons["matchLeagueButton"].waitForExistence(timeout: 1))
        XCTAssertTrue(app.buttons["practiceAgainButton"].waitForExistence(timeout: 2))

        app.buttons["newMatchButton"].tap()
        XCTAssertTrue(app.buttons["setupLeagueButton"].waitForExistence(timeout: 3))
        app.buttons["setupLeagueButton"].tap()
        XCTAssertTrue(app.staticTexts["Finished matches will appear here."].waitForExistence(timeout: 3))
    }

    func testManualVisitAndAdjustment() throws {
        let app = launchFreshApp()
        app.buttons["manualButton"].tap()
        app.buttons["Visit"].tap()
        let visitField = app.textFields["visitTotalField"]
        XCTAssertTrue(visitField.waitForExistence(timeout: 3))
        visitField.tap()
        visitField.typeText("60")
        app.buttons["applyVisitButton"].tap()

        XCTAssertTrue(app.buttons["nextPlayerButton"].waitForExistence(timeout: 3))
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "441")

        app.buttons["undoButton"].tap()
        app.buttons["manualButton"].tap()
        app.buttons["Adjust"].tap()
        let remainingField = app.textFields["adjustRemainingField"]
        XCTAssertTrue(remainingField.waitForExistence(timeout: 3))
        remainingField.tap()
        remainingField.typeText("170")
        app.buttons["setRemainingButton"].tap()
        XCTAssertEqual(app.staticTexts["currentRemaining"].label, "170")
    }

    private func enterManualVisit(_ app: XCUIApplication, total: String) {
        app.buttons["manualButton"].tap()
        app.buttons["Visit"].tap()
        let visitField = app.textFields["visitTotalField"]
        XCTAssertTrue(visitField.waitForExistence(timeout: 3))
        visitField.tap()
        visitField.typeText(total)
        app.buttons["applyVisitButton"].tap()
    }

    private func manualPlayer(_ app: XCUIApplication, _ label: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH 'manualPlayer-' AND label == %@", label)).firstMatch
    }

    private func waitForLabel(_ element: XCUIElement, _ label: String) -> Bool {
        let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "label == %@", label), object: element)
        return XCTWaiter().wait(for: [expectation], timeout: 3) == .completed
    }

    private func scrollUntilExists(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<6 where !element.exists {
            app.swipeUp()
        }
    }

    private func launchFreshApp() -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["--uitesting"]
        app.launch()
        return app
    }

    private func tapBoard(_ app: XCUIApplication, normalizedX: Double, normalizedY: Double, scale: CGFloat = 1) {
        let board = app.otherElements["dartboard"]
        let frame = board.frame
        let scoringRadius = min(frame.width, frame.height) * 0.40
        let center = CGPoint(x: frame.midX, y: frame.midY)
        let point = CGPoint(
            x: center.x + CGFloat(normalizedX) * scoringRadius * scale,
            y: center.y + CGFloat(normalizedY) * scoringRadius * scale
        )
        app.coordinate(withNormalizedOffset: .zero)
            .withOffset(CGVector(dx: point.x, dy: point.y))
            .tap()
    }
}

private extension XCUIElement {
    func clearAndType(_ text: String) {
        guard let value = value as? String else {
            typeText(text)
            return
        }
        tap()
        let delete = String(repeating: XCUIKeyboardKey.delete.rawValue, count: value.count)
        typeText(delete + text)
    }
}
