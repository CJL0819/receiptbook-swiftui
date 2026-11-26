// SPDX-License-Identifier: MIT
// Copyright (c) 2026
import XCTest

/// 发现页核心链路：
/// 1) 广场筛选、点「想去」后同步出现在「想去」清单；
/// 2) 写一条消费安利并发布，能在「我的安利」里看到；
/// 3) 进入推荐详情收起悬浮 Tab 栏，返回后恢复。
final class DiscoverUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    func testWantBookmarkAppearsInWishlistAndDetailHidesTabBar() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedSampleData", "-openDiscover"]
        app.launch()

        let wantButton = app.buttons["discover.want.sample-post-1"]
        XCTAssertTrue(wantButton.waitForExistence(timeout: 20), "发现广场应展示示例推荐")
        wantButton.tap()

        app.buttons["discover.segment.想去"].tap()
        XCTAssertTrue(app.staticTexts["老吉士酒家（天平路老店）"].firstMatch.waitForExistence(timeout: 5),
                      "点想去后应出现在想去清单中")

        app.buttons["discover.segment.广场"].tap()
        let firstCard = app.buttons["discover.card.sample-post-1"]
        XCTAssertTrue(firstCard.waitForExistence(timeout: 5))
        firstCard.tap()

        XCTAssertTrue(app.staticTexts["真实体验"].waitForExistence(timeout: 6), "应进入推荐详情页")
        XCTAssertFalse(app.buttons["记账"].exists, "推荐详情页应收起悬浮 Tab 栏")

        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.buttons["记账"].waitForExistence(timeout: 6), "返回广场后悬浮 Tab 栏应恢复")
    }

    func testComposeAndPublishRecommendation() {
        let app = XCUIApplication()
        app.launchArguments = ["-seedSampleData", "-openDiscover"]
        app.launch()

        let composeButton = app.buttons["discover.compose"]
        XCTAssertTrue(composeButton.waitForExistence(timeout: 20), "发现页右上角应有写安利入口")
        composeButton.tap()

        let titleField = app.textFields["discover.composer.title"]
        XCTAssertTrue(titleField.waitForExistence(timeout: 5))
        titleField.tap()
        titleField.typeText("测试宝藏小馆")

        let summaryField = app.textViews["discover.composer.summary"].firstMatch.exists
            ? app.textViews["discover.composer.summary"].firstMatch
            : app.textFields["discover.composer.summary"].firstMatch
        XCTAssertTrue(summaryField.waitForExistence(timeout: 5))
        summaryField.tap()
        summaryField.typeText("出品很稳，周末值得一去。")

        app.buttons["discover.composer.submit"].tap()

        app.buttons["discover.segment.我的安利"].tap()
        XCTAssertTrue(app.staticTexts["测试宝藏小馆"].firstMatch.waitForExistence(timeout: 6),
                      "发布后应在我的安利里展示")
    }
}
