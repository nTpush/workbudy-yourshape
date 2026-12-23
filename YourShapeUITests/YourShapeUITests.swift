import XCTest

final class YourShapeUITests: XCTestCase {
    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private func waitForText(_ text: String, in app: XCUIApplication, timeout: TimeInterval = 5) {
        XCTAssertTrue(app.staticTexts[text].waitForExistence(timeout: timeout), "未找到文本：\(text)")
    }

    private func waitForNavBar(_ title: String, in app: XCUIApplication, timeout: TimeInterval = 5) {
        XCTAssertTrue(app.navigationBars[title].waitForExistence(timeout: timeout), "未找到导航栏：\(title)")
    }

    func testFullCreationFlowAndBackNavigation() throws {
        let app = XCUIApplication()
        app.launch()

        waitForText("聚形", in: app)
        waitForText("瞬间的集合，成为可被看见的形状。", in: app)

        // 首页 → 创作设置（携带默认爱心形状）
        app.buttons["开始创作"].tap()
        waitForNavBar("创作设置", in: app)
        waitForText("当前形状：爱心", in: app)

        // 选择照片入口真正改变状态
        app.buttons["选择照片"].tap()
        waitForText("6 张", in: app)

        // 形状选择真正改变状态
        app.buttons["星形"].tap()
        waitForText("当前形状：星形", in: app)

        // 创作设置 → 拼图编辑 → 作品预览
        app.buttons["生成拼图"].tap()
        waitForNavBar("拼图编辑", in: app)
        waitForText("形状：星形 · 照片 6 张 · 密度 60%", in: app)

        app.buttons["完成"].tap()
        waitForNavBar("作品预览", in: app)
        waitForText("形状：星形 · 背景：暖白", in: app)

        // 预览 → 返回编辑 → 返回创作设置（临时状态不丢失）
        app.buttons["返回编辑"].firstMatch.tap()
        waitForNavBar("拼图编辑", in: app)

        app.buttons["返回创作设置"].firstMatch.tap()
        waitForNavBar("创作设置", in: app)
        waitForText("当前形状：星形", in: app)
        waitForText("6 张", in: app)
    }

    func testCaseTemplateAndLocalSaveFlow() throws {
        let app = XCUIApplication()
        app.launch()

        // 案例携带对应形状模板进入创作
        app.buttons["爱心拼图，使用爱心模板创作"].tap()
        waitForText("当前形状：爱心", in: app)
        app.buttons["选择照片"].tap()
        waitForText("6 张", in: app)

        app.buttons["生成拼图"].tap()
        waitForNavBar("拼图编辑", in: app)
        app.buttons["完成"].tap()
        waitForNavBar("作品预览", in: app)

        // 保存到本机沙盒并进入我的作品
        app.buttons["保存作品"].tap()
        waitForText("已保存到本机", in: app)
        app.buttons["查看我的作品"].tap()
        waitForText("我的作品", in: app)

        // 从本地作品继续编辑（正确传递作品 ID）
        app.buttons["继续编辑"].firstMatch.tap()
        waitForNavBar("拼图编辑", in: app)
        waitForText("形状：爱心 · 照片 6 张 · 密度 60%", in: app)
    }

    func testSettingsEntryAndDetailSheet() throws {
        let app = XCUIApplication()
        app.launch()

        app.buttons["设置与关于"].firstMatch.tap()
        waitForNavBar("设置与关于", in: app)
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "版本 1.0.0")).firstMatch
                .waitForExistence(timeout: 5)
        )

        app.staticTexts["用户协议"].tap()
        XCTAssertTrue(
            app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", "个人照片创作与本地保存使用")).firstMatch
                .waitForExistence(timeout: 5)
        )
    }

    func testLanguageToggleAppliesAcrossApp() throws {
        let app = XCUIApplication()
        app.launch()

        waitForText("聚形", in: app)
        app.buttons["language_en"].tap()

        waitForText("YourShape", in: app)
        waitForText("A collection of moments, shaped to be seen.", in: app)
        waitForText("Start Creating", in: app)
        waitForText("Featured Cases", in: app)

        app.buttons["Start Creating"].tap()
        waitForNavBar("Create", in: app)
        waitForText("Shape: Heart", in: app)

        app.buttons["Back"].firstMatch.tap()
        waitForText("A collection of moments, shaped to be seen.", in: app)
        app.buttons["language_zh"].tap()
        waitForText("聚形", in: app)
        waitForText("瞬间的集合，成为可被看见的形状。", in: app)
        waitForText("开始创作", in: app)
    }
}
