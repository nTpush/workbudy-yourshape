import Foundation
import SwiftUI
import PhotosUI

/// 全局业务状态：只负责跨页面共享的创作数据，不持有导航路由状态。
/// 关键约束：currentDraft 是独立工作副本，任何编辑都不会直接覆盖 projects 中的历史作品。
/// 采用 SwiftUI 原生 ObservableObject + @Published，简单稳定且无需编译器宏插件。
final class AppState: ObservableObject {
    /// 单件作品允许的照片张数范围。
    static let minPhotos = 6
    static let maxPhotos = 50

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
    @Published var currentDraft: Project {
        didSet {
            store.setActiveDraftIdentifiers(currentDraft.mediaFileIdentifiers)
        }
    }

    /// 已保存的本地作品列表（从 App 沙盒读取，重启后保留）。
    @Published var projects: [Project]

    /// 创作流程临时状态。
    @Published var creationFlow: CreationFlowState

    /// 当前界面语言（全 App 共享，首页可切换，重启后保留）。
    @Published var language: AppLanguage = AppPreferences.savedLanguage

    /// 是否处于「已删除作品，可撤销」的 5 秒窗口内。
    @Published private(set) var canUndoDelete = false

    /// 编辑撤销 / 重做可用状态。
    @Published private(set) var canUndo = false
    @Published private(set) var canRedo = false

    /// 全局处理中状态：导入照片、替换单张与保存作品时驱动全屏 loading 并阻止重复点击。
    @Published private(set) var isProcessing = false
    @Published private(set) var processingMessage: String?

    private let store: ProjectStoring
    private var pendingDeletion: PendingDeletion?
    private var undoStack: [EditorSnapshot] = []
    private var redoStack: [EditorSnapshot] = []
    private var processingCount = 0
    private var isImporting = false

    private struct PendingDeletion {
        let project: Project
        let index: Int
        let timer: Timer
    }

    private struct EditorSnapshot: Equatable {
        let shape: ShapeType
        let photos: [PhotoItem]
        let configuration: EditorConfiguration
    }

    var copy: AppCopy { AppCopy(language: language) }

    func setLanguage(_ language: AppLanguage) {
        self.language = language
        AppPreferences.savedLanguage = language
    }

    // MARK: - 全局 loading

    func beginProcessing(_ message: String? = nil) {
        runOnMain {
            self.processingCount += 1
            self.processingMessage = message ?? self.copy[.processing]
            self.isProcessing = true
        }
    }

    func endProcessing() {
        runOnMain {
            self.processingCount = max(0, self.processingCount - 1)
            if self.processingCount == 0 {
                self.isProcessing = false
                self.processingMessage = nil
            }
        }
    }

    private func runOnMain(_ block: @escaping () -> Void) {
        if Thread.isMainThread { block() } else { DispatchQueue.main.async(execute: block) }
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
        store.setActiveDraftIdentifiers(draft.mediaFileIdentifiers)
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
        resetHistory()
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
        resetHistory()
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

    // MARK: - 草稿编辑

    func updateShape(_ shape: ShapeType) {
        guard shape != currentDraft.shape else { return }
        recordUndo()
        selectedShape = shape
        // 换形状后恢复默认配置，张数自动匹配新形状的最佳数量。
        currentDraft.configuration = .default
    }

    /// 进入拼图编辑前恢复默认状态：默认方案、自动最佳张数、无单块替换。
    func resetEditorConfigurationForNewMosaic() {
        currentDraft.configuration = .default
        currentDraft.updatedAt = Date()
    }

    func updateDensity(_ density: Double) {
        let next = min(1.0, max(0.2, density))
        guard next != currentDraft.configuration.density else { return }
        recordUndo()
        editorConfiguration.density = next
        currentDraft.configuration.slotPhotoOverrides.removeAll()
        currentDraft.updatedAt = Date()
    }

    func updateImageSpacing(_ spacing: CGFloat) {
        let next = min(16, max(0, spacing))
        guard next != currentDraft.configuration.imageSpacing else { return }
        recordUndo()
        editorConfiguration.imageSpacing = next
        currentDraft.configuration.slotPhotoOverrides.removeAll()
        currentDraft.updatedAt = Date()
    }

    func updateOverallScale(_ scale: CGFloat) {
        let next = min(1.4, max(0.6, scale))
        guard next != currentDraft.configuration.overallScale else { return }
        recordUndo()
        editorConfiguration.overallScale = next
        currentDraft.configuration.slotPhotoOverrides.removeAll()
        currentDraft.updatedAt = Date()
    }

    func updateBackgroundColorHex(_ hex: String) {
        guard hex != currentDraft.configuration.backgroundColorHex else { return }
        recordUndo()
        editorConfiguration.backgroundColorHex = hex
        currentDraft.updatedAt = Date()
    }

    func updatePhotoAssignmentMode(_ mode: PhotoAssignmentMode) {
        guard mode != currentDraft.configuration.photoAssignmentMode else { return }
        recordUndo()
        editorConfiguration.photoAssignmentMode = mode
        currentDraft.updatedAt = Date()
    }

    func updateMosaicScheme(_ scheme: MosaicScheme) {
        guard scheme != currentDraft.configuration.mosaicScheme else { return }
        recordUndo()
        editorConfiguration.mosaicScheme = scheme
        currentDraft.configuration.slotPhotoOverrides.removeAll()
        currentDraft.updatedAt = Date()
    }

    func updateTargetImageCount(_ count: Int) {
        let next = min(60, max(0, count))
        guard next != currentDraft.configuration.targetImageCount else { return }
        recordUndo()
        editorConfiguration.targetImageCount = next
        currentDraft.configuration.slotPhotoOverrides.removeAll()
        currentDraft.updatedAt = Date()
    }

    /// 从系统相册导入真实照片；replaceExisting 为 true 时替换当前草稿照片。
    func importPhotos(from results: [PHPickerResult],
                      replaceExisting: Bool = false,
                      completion: (() -> Void)? = nil) {
        // 正在导入时忽略重复触发，避免两次选图回调叠加造成内存翻倍。
        guard !isImporting else {
            completion?()
            return
        }
        let capacity = replaceExisting
            ? Self.maxPhotos
            : max(0, Self.maxPhotos - currentDraft.photos.count)
        let selected = Array(results.prefix(capacity))
        guard !selected.isEmpty else {
            completion?()
            return
        }

        isImporting = true
        beginProcessing(copy[.importingPhotos])

        let group = DispatchGroup()
        let lock = NSLock()
        // 按用户选择顺序占位，避免并发解码完成先后打乱照片顺序。
        var imported = [ImportedPhoto?](repeating: nil, count: selected.count)

        for (offset, result) in selected.enumerated() {
            group.enter()
            PhotoImportService.import(result) { item in
                if let item {
                    lock.lock()
                    imported[offset] = item
                    lock.unlock()
                }
                group.leave()
            }
        }

        group.notify(queue: .main) {
            self.isImporting = false
            let orderedImports = imported.compactMap { $0 }
            guard !orderedImports.isEmpty else {
                self.endProcessing()
                completion?()
                return
            }
            let start = replaceExisting ? 0 : self.currentDraft.photos.count
            let newPhotos = orderedImports.enumerated().map { offset, item in
                PhotoItem(
                    localFileIdentifier: item.localFileIdentifier,
                    thumbnailIdentifier: item.thumbnailIdentifier,
                    order: start + offset,
                    pixelSize: item.pixelSize
                )
            }
            self.recordUndo()
            if replaceExisting {
                self.currentDraft.photos = newPhotos
                self.currentDraft.configuration.slotPhotoOverrides.removeAll()
            } else {
                self.currentDraft.photos.append(contentsOf: newPhotos)
            }
            self.reindexPhotos()
            self.currentDraft.updatedAt = Date()
            HapticFeedback.success()
            self.endProcessing()
            completion?()
        }
    }

    func addPlaceholderPhotos(count: Int = 3) {
        recordUndo()
        let start = currentDraft.photos.count
        let newPhotos = (0..<count).map { PhotoItem.placeholder(order: start + $0) }
        currentDraft.photos.append(contentsOf: newPhotos)
        currentDraft.updatedAt = Date()
    }

    func removePhoto(id: UUID) {
        guard currentDraft.photos.contains(where: { $0.id == id }) else { return }
        recordUndo()
        currentDraft.photos.removeAll { $0.id == id }
        reindexPhotos()
        currentDraft.updatedAt = Date()
    }

    /// 为指定拼图块单独导入一张新照片，替代该块的重复照片。
    func replaceSlotPhoto(slotIndex: Int, from results: [PHPickerResult],
                          completion: (() -> Void)? = nil) {
        guard let result = results.first else {
            completion?()
            return
        }
        beginProcessing(copy[.replacingPhoto])
        PhotoImportService.import(result) { item in
            DispatchQueue.main.async {
                if let item {
                    self.recordUndo()
                    self.currentDraft.configuration.slotPhotoOverrides[slotIndex] = SlotPhotoOverride(
                        localFileIdentifier: item.localFileIdentifier,
                        thumbnailIdentifier: item.thumbnailIdentifier
                    )
                    self.currentDraft.updatedAt = Date()
                    HapticFeedback.success()
                }
                self.endProcessing()
                completion?()
            }
        }
    }

    /// 清除所有单块替换记录（形状或布局改变后槽位索引会变化）。
    func clearSlotPhotoOverrides() {
        guard !currentDraft.configuration.slotPhotoOverrides.isEmpty else { return }
        recordUndo()
        currentDraft.configuration.slotPhotoOverrides.removeAll()
    }

    // MARK: - 撤销与重做

    func undo() {
        guard let previous = undoStack.popLast() else { return }
        redoStack.append(currentSnapshot())
        apply(previous)
        syncHistoryFlags()
        HapticFeedback.selection()
    }

    func redo() {
        guard let next = redoStack.popLast() else { return }
        undoStack.append(currentSnapshot())
        apply(next)
        syncHistoryFlags()
        HapticFeedback.selection()
    }

    private func currentSnapshot() -> EditorSnapshot {
        EditorSnapshot(shape: currentDraft.shape,
                       photos: currentDraft.photos,
                       configuration: currentDraft.configuration)
    }

    private func recordUndo() {
        let snapshot = currentSnapshot()
        guard undoStack.last != snapshot else { return }
        undoStack.append(snapshot)
        if undoStack.count > 40 { undoStack.removeFirst() }
        redoStack.removeAll()
        syncHistoryFlags()
    }

    private func apply(_ snapshot: EditorSnapshot) {
        currentDraft.shape = snapshot.shape
        currentDraft.photos = snapshot.photos
        currentDraft.configuration = snapshot.configuration
        currentDraft.updatedAt = Date()
    }

    private func resetHistory() {
        undoStack.removeAll()
        redoStack.removeAll()
        syncHistoryFlags()
    }

    private func syncHistoryFlags() {
        canUndo = !undoStack.isEmpty
        canRedo = !redoStack.isEmpty
    }

    /// 将当前工作副本保存到本机沙盒（新建作品写入新记录，继续编辑则更新原记录）。
    @discardableResult
    func saveCurrentWork() -> Project {
        let work = currentDraft
        let preview = WorkPreviewRenderer.render(project: work)
        return commitSave(work: work, preview: preview)
    }

    /// 带全局 loading 的保存：合成预览图放到后台执行，完成后回主线程落盘并通知。
    func saveCurrentWork(completion: @escaping (Project) -> Void) {
        guard !isProcessing else { return }
        beginProcessing(copy[.savingWork])
        let work = currentDraft
        DispatchQueue.global(qos: .userInitiated).async {
            let preview = WorkPreviewRenderer.render(project: work)
            DispatchQueue.main.async {
                let saved = self.commitSave(work: work, preview: preview)
                completion(saved)
                self.endProcessing()
            }
        }
    }

    private func commitSave(work: Project, preview: UIImage?) -> Project {
        commitPendingDeletion()
        var work = work
        work.updatedAt = Date()
        let saved = store.saveProject(work, previewImage: preview)
        projects = store.fetchProjects()
        HapticFeedback.success()
        currentDraft = saved
        resetHistory()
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
