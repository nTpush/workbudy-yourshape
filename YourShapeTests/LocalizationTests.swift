import XCTest
@testable import YourShape

final class LocalizationTests: XCTestCase {
    func testBrandAndTaglineInBothLanguages() {
        XCTAssertEqual(AppCopy(language: .zh)[.brandName], "聚形")
        XCTAssertEqual(AppCopy(language: .zh)[.tagline], "瞬间的集合，成为可被看见的形状。")
        XCTAssertEqual(AppCopy(language: .en)[.brandName], "YourShape")
        XCTAssertEqual(AppCopy(language: .en)[.tagline], "A collection of moments, shaped to be seen.")
    }

    func testTabsAndShapesFollowLanguage() {
        XCTAssertEqual(AppTab.home.title(.zh), "首页")
        XCTAssertEqual(AppTab.home.title(.en), "Home")
        XCTAssertEqual(ShapeType.heart.localizedName(.zh), "爱心")
        XCTAssertEqual(ShapeType.heart.localizedName(.en), "Heart")
        XCTAssertEqual(ShapeType.letter("A").localizedName(.en), "A")
    }

    func testAppStateLanguageSwitch() {
        let state = AppState(store: ProjectStore.shared)
        XCTAssertEqual(state.language, .zh)
        state.setLanguage(.en)
        XCTAssertEqual(state.copy[.startCreating], "Start Creating")
    }

    func testLocalCaseImagesAreBundled() {
        for name in ["case_heart", "case_star", "case_circle", "case_letter", "case_number", "case_flower"] {
            XCTAssertNotNil(LocalImages.uiImage(named: name), "缺少本地图片 \(name)")
        }
    }
}
