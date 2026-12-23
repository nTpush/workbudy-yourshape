import XCTest
import CoreGraphics
@testable import YourShape

final class AppStateTests: XCTestCase {
    /// 使用独立临时目录构造真实本地存储，避免影响 App 沙盒与其他测试。
    private func makeState(withSamples: Bool = false) -> AppState {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("YourShapeTests-\(UUID().uuidString)", isDirectory: true)
        let store = ProjectStore(fileStore: LocalFileStore(rootDirectory: directory))
        if withSamples {
            _ = store.saveProject(
                Project(
                    name: "夏日心动",
                    shape: .heart,
                    photos: (0..<6).map { PhotoItem.placeholder(order: $0) },
                    configuration: EditorConfiguration(
                        density: 0.65, imageSpacing: 4, overallScale: 1.0,
                        overallOffset: .zero, backgroundColorHex: "#F7F5F0",
                        photoAssignmentMode: .sequential
                    )
                ),
                previewImage: nil
            )
        }
        return AppState(store: store)
    }

    func testStartNewDraftDoesNotMutateSavedProjects() {
        let state = makeState(withSamples: true)
        let originalCount = state.projects.count
        let originalFirst = state.projects[0]

        state.startNewDraft(shape: .letter("M"))
        state.updateShape(.star)
        state.updateDensity(0.9)
        state.addPlaceholderPhotos(count: 3)

        XCTAssertEqual(state.selectedShape.id, "star")
        XCTAssertEqual(state.selectedPhotos.count, 3)
        XCTAssertFalse(state.isEditingSavedProject)
        XCTAssertEqual(state.projects.count, originalCount)
        XCTAssertEqual(state.projects[0], originalFirst)
    }

    func testShapeFromCaseFlowReachesDraft() {
        let state = makeState()
        let template = ShapeType.digit("7")

        state.startNewDraft(shape: template)
        let consumed = state.consumePendingShapeTemplate()

        XCTAssertEqual(consumed?.id, "digit_7")
        XCTAssertEqual(state.currentDraft.shape.id, template.id)
        XCTAssertNil(state.consumePendingShapeTemplate())
    }

    func testLoadingHistoricalProjectCreatesIsolatedWorkingCopy() {
        let state = makeState(withSamples: true)
        let saved = state.projects[0]
        let originalName = saved.name
        let originalDensity = saved.configuration.density
        let originalPhotoCount = saved.photos.count

        let loaded = state.loadProject(id: saved.id)
        XCTAssertNotNil(loaded)
        XCTAssertTrue(state.isEditingSavedProject)
        XCTAssertEqual(state.currentDraft.id, saved.id)

        state.updateDensity(0.25)
        state.addPlaceholderPhotos(count: 2)
        state.updateBackgroundColorHex("#FFFFFF")

        // 路由按作品 ID 取到的是当前工作副本
        XCTAssertEqual(state.project(for: saved.id)?.configuration.density, 0.25)
        // 未保存前，本地作品原件保持不变
        let stored = state.projects.first { $0.id == saved.id }!
        XCTAssertEqual(stored.name, originalName)
        XCTAssertEqual(stored.configuration.density, originalDensity)
        XCTAssertEqual(stored.photos.count, originalPhotoCount)
        XCTAssertEqual(stored.configuration.backgroundColorHex, "#F7F5F0")
    }

    func testSaveCurrentWorkPersistsToLocalStore() {
        let state = makeState()
        state.startNewDraft(shape: .star)
        state.addPlaceholderPhotos(count: 3)
        state.updateDensity(0.8)
        state.currentDraft.name = "星空"

        let saved = state.saveCurrentWork()
        XCTAssertEqual(state.projects.count, 1)
        XCTAssertEqual(state.projects[0].name, "星空")
        XCTAssertNotNil(state.projects[0].previewFileIdentifier)
        XCTAssertTrue(state.isEditingSavedProject)

        // 继续编辑后再次保存，应更新同一条记录而非新增
        state.updateDensity(0.4)
        state.saveCurrentWork()
        XCTAssertEqual(state.projects.count, 1)
        XCTAssertEqual(state.projects[0].configuration.density, 0.4)
        XCTAssertEqual(saved.id, state.projects[0].id)
    }

    func testStartingNewDraftAfterEditingHistoryClearsSource() {
        let state = makeState(withSamples: true)
        let saved = state.projects[0]
        state.loadProject(id: saved.id)
        XCTAssertTrue(state.isEditingSavedProject)

        state.startNewDraft(shape: .circle)
        XCTAssertFalse(state.isEditingSavedProject)
        XCTAssertNil(state.creationFlow.editingSourceProjectID)
        XCTAssertTrue(state.selectedPhotos.isEmpty)
        XCTAssertEqual(state.selectedShape.id, "circle")
        XCTAssertEqual(state.editorConfiguration, .default)
    }

    func testPhotoReorderAndRemoveMaintainOrderIndex() {
        let state = makeState()
        state.startNewDraft()
        state.addPlaceholderPhotos(count: 3)
        let firstID = state.selectedPhotos[0].id

        state.reorderPhotos()
        XCTAssertEqual(state.selectedPhotos[1].id, firstID)
        XCTAssertNotEqual(state.selectedPhotos.first?.id, firstID)
        XCTAssertEqual(state.selectedPhotos.map(\.order), [0, 1, 2])

        state.removePhoto(id: firstID)
        XCTAssertEqual(state.selectedPhotos.count, 2)
        XCTAssertEqual(state.selectedPhotos.map(\.order), [0, 1])
    }

    func testEditorConfigurationBounds() {
        let state = makeState()
        state.updateDensity(2.0)
        state.updateDensity(-1.0)
        XCTAssertEqual(state.editorConfiguration.density, 0.2)
        state.updateImageSpacing(40)
        XCTAssertEqual(state.editorConfiguration.imageSpacing, 16)
        state.updateOverallScale(0.1)
        XCTAssertEqual(state.editorConfiguration.overallScale, 0.6)
    }

    func testSaveKeepsOnlyFiveMostRecentWorks() {
        let directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("YourShapeLimit-\(UUID().uuidString)", isDirectory: true)
        let store = ProjectStore(fileStore: LocalFileStore(rootDirectory: directory))
        let state = AppState(store: store)
        var savedIDs: [UUID] = []

        for index in 0..<6 {
            state.startNewDraft(shape: .heart)
            state.currentDraft.name = "作品 \(index)"
            savedIDs.append(state.saveCurrentWork().id)
        }

        XCTAssertEqual(state.projects.count, 5)
        XCTAssertFalse(state.projects.contains { $0.id == savedIDs[0] })
        XCTAssertEqual(state.projects.first?.id, savedIDs[5])
        XCTAssertNil(store.previewImage(for: "\(savedIDs[0].uuidString).png"))
    }
}
