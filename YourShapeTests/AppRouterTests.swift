import XCTest
@testable import YourShape

final class AppRouterTests: XCTestCase {
    func testInitialTabIsHome() {
        let router = AppRouter()
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.count(for: .home), 0)
    }

    func testStartNewCreationPushesShapeRoute() {
        let router = AppRouter()
        router.startNewCreation(shape: .star)
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.count(for: .home), 1)
        XCTAssertEqual(router.routes(in: .home), [.create(shapeTemplate: .star)])
    }

    func testHomeToCreateToEditorToPreviewAndBackChain() {
        let router = AppRouter()
        let draftID = UUID()

        router.startNewCreation(shape: .heart)
        router.openEditor(projectID: draftID)
        router.openPreview(projectID: draftID)

        XCTAssertEqual(router.count(for: .home), 3)
        XCTAssertEqual(router.routes(in: .home), [
            .create(shapeTemplate: .heart),
            .editor(projectID: draftID),
            .preview(projectID: draftID)
        ])

        router.backToEditor()
        XCTAssertEqual(router.count(for: .home), 2)
        XCTAssertEqual(router.routes(in: .home), [
            .create(shapeTemplate: .heart),
            .editor(projectID: draftID)
        ])
        router.goBack()
        XCTAssertEqual(router.count(for: .home), 1)
        router.goBack()
        XCTAssertEqual(router.count(for: .home), 0)
    }

    func testGalleryToEditorPassesProjectID() {
        let router = AppRouter()
        let savedID = UUID(uuidString: "A1000000-0000-4000-8000-000000000001")!
        router.openGallery()
        router.openEditor(projectID: savedID, from: .gallery)

        XCTAssertEqual(router.selectedTab, .gallery)
        XCTAssertEqual(router.routes(in: .gallery), [.editor(projectID: savedID)])
        router.goBack()
        XCTAssertEqual(router.count(for: .gallery), 0)
    }

    func testSettingsRouteIsPushedOnHomeStack() {
        let router = AppRouter()
        router.openSettings()
        XCTAssertEqual(router.selectedTab, .home)
        XCTAssertEqual(router.routes(in: .home), [.settings])
        router.backToHomeRoot()
        XCTAssertEqual(router.count(for: .home), 0)
    }

    func testTabSwitchPreservesOtherStacks() {
        let router = AppRouter()
        router.openSettings()
        router.openGallery()
        let savedID = UUID()
        router.openEditor(projectID: savedID, from: .gallery)
        router.selectTab(.home)

        XCTAssertEqual(router.count(for: .home), 1)
        XCTAssertEqual(router.count(for: .gallery), 1)
        XCTAssertEqual(router.selectedTab, .home)
    }

    func testBackToCreateResetsCreateStackAndSwitchesTab() {
        let router = AppRouter()
        router.selectTab(.create)
        router.openEditor(projectID: UUID())
        router.openPreview(projectID: UUID())
        XCTAssertEqual(router.count(for: .create), 2)

        router.backToCreate()
        XCTAssertEqual(router.selectedTab, .create)
        XCTAssertEqual(router.count(for: .create), 0)
        XCTAssertTrue(router.routes(in: .create).isEmpty)
    }
}
