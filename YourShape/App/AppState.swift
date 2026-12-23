import Foundation
import SwiftUI

/// 全局业务状态：只负责跨页面共享的创作数据，不持有导航路由状态。
/// 关键约束：currentDraft 是独立工作副本，任何编辑都不会直接覆盖 projects 中的历史作品。
/// 采用 SwiftUI 原生 ObservableObject + @Published，简单稳定且无需编译器宏插件。
final class AppState: ObservableObject {
    enum CreationStep: String, Hashable {
        case create
        case editor
        case preview
    }

    struct CreationFlowState: Hashable {
        var hasStartedNewDraft: Bool = false
        var pendingShapeTemplate: ShapeType? = nil
        /// 当前正在编辑的工作副本 ID（可能与历史作品 ID 相同，但数据独立）。
        var activeWorkingProjectID: UUID? = nil
        /// 若由历史作品进入编辑，记录来源作品 ID；新建作品时为 nil。
        var editingSourceProjectID: UUID? = nil
        var lastStep: CreationStep = .create
    }

    /// 当前编辑中的作品工作副本（新建草稿或从历史作品加载的副本）。
    @Published var currentDraft: Project

    /// 已保存的本地作品列表（从 App 沙盒读取，重启后保留）。
    @Published var projects: [Project]

    /// 创作流程临时状态。
    @Published var creationFlow: CreationFlowState

    /// 当前界面语言（全 App 共享，首页可切换，重启后保留）。
    @Published var language: AppLanguage = AppPreferences.savedLanguage

    /// 是否处于「已删除作品，可撤销」的 5 秒窗口内。
    @Published private(set) var canUndoDelete = false

    private let store: ProjectStoring
    private var pendingDeletion: PendingDeletion?

    private struct PendingDeletion {
        let project: Project
        let index: Int
        let timer: Timer
    }

    var copy: AppCopy { AppCopy(language: language) }

    func setLanguage(_ language: AppLanguage) {
        self.language = language
        AppPreferences.savedLanguage = language
    }

    init(store: ProjectStoring = ProjectStore.shared) {
        self.store = store
        let draft = Project.makeDraft()
        self.currentDraft = draft
        self.projects = store.fetchProjects()
        self.creationFlow = CreationFlowState(
            hasStartedNewDraft: false,
            pendingShapeTemplate: nil,
            activeWorkingProjectID: draft.id,
            editingSourceProjectID: nil,
            lastStep: .create
        )
    }

    // MARK: - 便捷访问（全部指向 currentDraft，避免多份真值）

    var selectedPhotos: [PhotoItem] {
        get { currentDraft.photos }
        set {
            currentDraft.photos = newValue
            currentDraft.updatedAt = Date()
        }
    }

    var selectedShape: ShapeType {
        get { currentDraft.shape }
        set {
            currentDraft.shape = newValue
            currentDraft.updatedAt = Date()
        }
    }

    var editorConfiguration: EditorConfiguration {
        get { currentDraft.configuration }
        set {
            currentDraft.configuration = newValue
            currentDraft.updatedAt = Date()
        }
    }

    var isEditingSavedProject: Bool {
        creationFlow.editingSourceProjectID != nil
    }

    // MARK: - 创作流程

    /// 开始一份全新草稿：完全重置临时状态，不触碰历史作品。
    func startNewDraft(shape: ShapeType = .heart) {
        let draft = Project.makeDraft(shape: shape)
        currentDraft = draft
        creationFlow = CreationFlowState(
            hasStartedNewDraft: true,
            pendingShapeTemplate: shape,
            activeWorkingProjectID: draft.id,
            editingSourceProjectID: nil,
            lastStep: .create
        )
    }

    /// 创建路由携带的形状参数在 CreateView 出现时消费一次，避免返回时重置用户已选形状。
    func consumePendingShapeTemplate() -> ShapeType? {
        let template = creationFlow.pendingShapeTemplate
        creationFlow.pendingShapeTemplate = nil
        return template
    }

    /// 加载历史作品到独立工作副本。修改 currentDraft 不会影响 projects 中的原始作品。
    @discardableResult
    func loadProject(id: UUID) -> Project? {
        guard let saved = projects.first(where: { $0.id == id }) else { return nil }
        let workingCopy = saved
        currentDraft = workingCopy
        creationFlow = CreationFlowState(
            hasStartedNewDraft: false,
            pendingShapeTemplate: nil,
            activeWorkingProjectID: saved.id,
            editingSourceProjectID: saved.id,
            lastStep: .editor
        )
        return workingCopy
    }

    /// 按 ID 获取作品：优先返回工作副本，这样路由传递历史作品 ID 时读到的是当前编辑状态。
    func project(for id: UUID) -> Project? {
        if currentDraft.id == id { return currentDraft }
        return projects.first { $0.id == id }
    }

    func setStep(_ step: CreationStep) {
        creationFlow.lastStep = step
    }

    // MARK: - 草稿编辑（第一阶段用于验证跨页面状态传递）

    func updateShape(_ shape: ShapeType) {
        selectedShape = shape
    }

    func updateDensity(_ density: Double) {
        editorConfiguration.density = min(1.0, max(0.2, density))
        currentDraft.updatedAt = Date()
    }

    func updateImageSpacing(_ spacing: CGFloat) {
        editorConfiguration.imageSpacing = min(16, max(0, spacing))
        currentDraft.updatedAt = Date()
    }

    func updateOverallScale(_ scale: CGFloat) {
        editorConfiguration.overallScale = min(1.4, max(0.6, scale))
        currentDraft.updatedAt = Date()
    }

    func updateBackgroundColorHex(_ hex: String) {
        editorConfiguration.backgroundColorHex = hex
        currentDraft.updatedAt = Date()
    }

    func updatePhotoAssignmentMode(_ mode: PhotoAssignmentMode) {
        editorConfiguration.photoAssignmentMode = mode
        currentDraft.updatedAt = Date()
    }

    func addPlaceholderPhotos(count: Int = 3) {
        let start = currentDraft.photos.count
        let newPhotos = (0..<count).map { PhotoItem.placeholder(order: start + $0) }
        currentDraft.photos.append(contentsOf: newPhotos)
        currentDraft.updatedAt = Date()
    }

    func removePhoto(id: UUID) {
        currentDraft.photos.removeAll { $0.id == id }
        reindexPhotos()
        currentDraft.updatedAt = Date()
    }

    func reorderPhotos() {
        guard currentDraft.photos.count > 1 else { return }
        let last = currentDraft.photos.removeLast()
        currentDraft.photos.insert(last, at: 0)
        reindexPhotos()
        currentDraft.updatedAt = Date()
    }

    func replacePhotosWithPlaceholders() {
        let count = max(3, currentDraft.photos.count)
        currentDraft.photos = (0..<count).map { PhotoItem.placeholder(order: $0) }
        currentDraft.updatedAt = Date()
    }

    /// 将当前工作副本保存到本机沙盒（新建作品写入新记录，继续编辑则更新原记录）。
    @discardableResult
    func saveCurrentWork() -> Project {
        commitPendingDeletion()
        var work = currentDraft
        work.updatedAt = Date()
        let preview = WorkPreviewRenderer.render(project: work)
        let saved = store.saveProject(work, previewImage: preview)
        projects = store.fetchProjects()
        HapticFeedback.success()
        currentDraft = saved
        creationFlow = CreationFlowState(
            hasStartedNewDraft: false,
            pendingShapeTemplate: nil,
            activeWorkingProjectID: saved.id,
            editingSourceProjectID: saved.id,
            lastStep: creationFlow.lastStep
        )
        return saved
    }

    /// 请求删除本地作品：先从列表移除并开启 5 秒撤销窗口，超时才真正清理沙盒文件。
    func requestDeleteProject(id: UUID) {
        commitPendingDeletion()
        guard let index = projects.firstIndex(where: { $0.id == id }) else { return }
        let project = projects.remove(at: index)
        canUndoDelete = true
        HapticFeedback.success()
        let timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
            self?.commitPendingDeletion()
        }
        pendingDeletion = PendingDeletion(project: project, index: index, timer: timer)
    }

    /// 撤销最近一次删除，恢复作品到原位置。
    func undoDeleteProject() {
        guard let pending = pendingDeletion else { return }
        pending.timer.invalidate()
        pendingDeletion = nil
        canUndoDelete = false
        let index = min(pending.index, projects.count)
        projects.insert(pending.project, at: index)
        HapticFeedback.success()
    }

    /// 删除本地作品及其沙盒预览图，不影响当前草稿。
    func deleteSavedProject(id: UUID) {
        commitPendingDeletion()
        store.deleteProject(id: id)
        projects = store.fetchProjects()
        HapticFeedback.success()
    }

    /// 清空本机保存的全部作品及关联文件，不影响当前草稿。
    func clearAllSavedProjects() {
        commitPendingDeletion()
        for project in projects {
            store.deleteProject(id: project.id)
        }
        projects = store.fetchProjects()
        HapticFeedback.success()
    }

    private func commitPendingDeletion() {
        guard let pending = pendingDeletion else { return }
        pending.timer.invalidate()
        pendingDeletion = nil
        canUndoDelete = false
        store.deleteProject(id: pending.project.id)
        projects = store.fetchProjects()
    }

    private func reindexPhotos() {
        for index in currentDraft.photos.indices {
            currentDraft.photos[index].order = index
        }
    }
}
