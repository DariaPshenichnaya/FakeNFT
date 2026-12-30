import XCTest

final class FakeNFTUITests: XCTestCase {
    func testDarkRankingLayout() {
        checkRankingLayout(dark: true)
    }

    func testLightRankingLayout() {
        checkRankingLayout(dark: false)
    }

    private func checkRankingLayout(dark: Bool) {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = [
            "-FakeNFTMock", "-statistics.sort", "rating,desc",
            "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"
        ]
        if dark { app.launchArguments.append("-MockDark") }
        app.launch()
        let rankingTable = app.tables["statistics.ranking"]
        let firstCell = rankingTable.cells.firstMatch
        XCTAssertTrue(firstCell.waitForExistence(timeout: 5))
        let sortButton = app.navigationBars.buttons["Сортировка"]
        XCTAssertTrue(firstCell.staticTexts["Alex"].waitForExistence(timeout: 5))
        XCTAssertTrue(firstCell.staticTexts["112"].exists)
        XCTAssertEqual(firstCell.frame.height, 88, accuracy: 1)
        let theme = dark ? "dark" : "light"
        XCTAssertTrue(sortButton.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        XCTAssertTrue(sortButton.wait(for: \.isHittable, toEqual: true, timeout: 5))
        capture(theme + "-ranking")
        sortButton.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(app.buttons["По имени"].waitForExistence(timeout: 4))
        XCTAssertTrue(app.buttons["По рейтингу"].isHittable)
        capture(theme + "-sort")
        let closeButton = app.buttons["Закрыть"]
        closeButton.press(forDuration: 0.15)
        XCTAssertTrue(closeButton.waitForNonExistence(timeout: 4))
        XCTAssertTrue(sortButton.isHittable)
        app.terminate()
    }

    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    func testMockRetrySortingAndPagination() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-FakeNFTMock", "-FakeNFTMockFailOnce", "-AppleLanguages", "(ru)", "-AppleLocale", "ru_RU"]
        app.launch()
        let retry = app.alerts.buttons["Повторить"]
        XCTAssertTrue(retry.waitForExistence(timeout: 5))
        retry.tap()
        XCTAssertTrue(app.tables.cells.firstMatch.waitForExistence(timeout: 5))
        let sortButton = app.navigationBars.buttons["Сортировка"]
        XCTAssertTrue(sortButton.wait(for: \.isEnabled, toEqual: true, timeout: 5))
        sortButton.tap()
        let byName = app.buttons["По имени"]
        XCTAssertTrue(byName.waitForExistence(timeout: 5))
        byName.tap()
        XCTAssertTrue(app.tables.cells.firstMatch.staticTexts["Ada"].waitForExistence(timeout: 4))
        for _ in 0..<6 {
            if app.tables.staticTexts["Zoe"].exists { break }
            app.tables.firstMatch.swipeUp()
        }
        XCTAssertTrue(app.tables.staticTexts["Zoe"].waitForExistence(timeout: 4))
    }

    func testStatisticsTabAndReturnToCatalog() {
        let app = XCUIApplication()
        app.launch()
        let tabs = app.tabBars.buttons
        XCTAssertTrue(tabs["Статистика"].waitForExistence(timeout: 5))
        tabs["Статистика"].press(forDuration: 0.15)
        XCTAssertTrue(tabs["Статистика"].wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertTrue(app.tables["statistics.ranking"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars.buttons["Сортировка"].exists)
        tabs["Каталог"].tap()
        XCTAssertTrue(app.buttons["Открыть Nft"].waitForExistence(timeout: 3))
    }
}
