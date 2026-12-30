import XCTest

final class FakeNFTUITests: XCTestCase {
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
        tabs["Статистика"].tap()
        XCTAssertTrue(app.tables["statistics.ranking"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.navigationBars.buttons["Сортировка"].exists)
        tabs["Каталог"].tap()
        XCTAssertTrue(app.buttons["Открыть Nft"].waitForExistence(timeout: 3))
    }
}
