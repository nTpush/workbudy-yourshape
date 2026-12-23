import SwiftUI

/// 统一页面路由。所有页面跳转均通过此类完成，业务数据不在此处保存。
enum AppRoute: Hashable {
    /// 从首页/案例进入创作设置，携带所选形状模板。
    case create(shapeTemplate: ShapeType)
    /// 进入拼图编辑，携带作品 ID（新建草稿或历史作品）。
    case editor(projectID: UUID)
    /// 进入作品预览，携带作品 ID。
    case preview(projectID: UUID)
    /// 进入设置与关于。
    case settings
}

final class AppRouter: ObservableObject {
    @Published var selectedTab: AppTab = .home
    @Published var homePath = NavigationPath()
    @Published var createPath = NavigationPath()
    @Published var galleryPath = NavigationPath()

    /// 路由操作记录，与 NavigationPath 同步增删，便于调试与单元测试断言关联参数。
    private var routeLog: [AppTab: [AppRoute]] = [:]

    func routes(in tab: AppTab) -> [AppRoute] {
        routeLog[tab] ?? []
    }

    /// 每个 Tab 拥有独立导航栈，切换 Tab 不会清空其他栈中的流程。
    func path(for tab: AppTab) -> Binding<NavigationPath> {
        Binding(
            get: { [weak self] in
                guard let self else { return NavigationPath() }
                switch tab {
                case .home: return self.homePath
                case .create: return self.createPath
                case .gallery: return self.galleryPath
                }
            },
            set: { [weak self] newValue in
                guard let self else { return }
                switch tab {
                case .home: self.homePath = newValue
                case .create: self.createPath = newValue
                case .gallery: self.galleryPath = newValue
                }
            }
        )
    }

    func count(for tab: AppTab) -> Int {
        switch tab {
        case .home: return homePath.count
        case .create: return createPath.count
        case .gallery: return galleryPath.count
        }
    }

    // MARK: - 统一入口

    func selectTab(_ tab: AppTab) {
        selectedTab = tab
    }

    /// 从首页或案例进入创作设置：重置首页栈并压入带形状参数的 create 路由。
    func startNewCreation(shape: ShapeType) {
        selectedTab = .home
        resetPath(for: .home)
        append(.create(shapeTemplate: shape), to: .home)
    }

    /// 直接切换到底部导航的创作页（保持已有创作栈）。
    func openCreateTab() {
        selectedTab = .create
    }

    func openGallery() {
        selectedTab = .gallery
    }

    func openSettings() {
        selectedTab = .home
        append(.settings, to: .home)
    }

    func openEditor(projectID: UUID, from tab: AppTab? = nil) {
        if let tab { selectedTab = tab }
        append(.editor(projectID: projectID), to: selectedTab)
    }

    func openPreview(projectID: UUID) {
        append(.preview(projectID: projectID), to: selectedTab)
    }

    /// 返回上一跳（由当前 Tab 的导航栈处理）。
    func goBack() {
        switch selectedTab {
        case .home:
            guard !homePath.isEmpty else { return }
            homePath.removeLast()
            routeLog[.home]?.removeLast()
        case .create:
            guard !createPath.isEmpty else { return }
            createPath.removeLast()
            routeLog[.create]?.removeLast()
        case .gallery:
            guard !galleryPath.isEmpty else { return }
            galleryPath.removeLast()
            routeLog[.gallery]?.removeLast()
        }
    }

    /// 编辑页 → 创作设置：回到创作 Tab 的根页面，草稿数据由 AppState 保留。
    func backToCreate() {
        selectedTab = .create
        resetPath(for: .create)
    }

    /// 预览页 → 返回编辑：弹出预览路由。
    func backToEditor() {
        goBack()
    }

    /// 返回首页根页面。
    func backToHomeRoot() {
        selectedTab = .home
        resetPath(for: .home)
    }

    // MARK: - Private

    private func append(_ route: AppRoute, to tab: AppTab) {
        switch tab {
        case .home: homePath.append(route)
        case .create: createPath.append(route)
        case .gallery: galleryPath.append(route)
        }
        routeLog[tab, default: []].append(route)
    }

    private func resetPath(for tab: AppTab) {
        switch tab {
        case .home: homePath = NavigationPath()
        case .create: createPath = NavigationPath()
        case .gallery: galleryPath = NavigationPath()
        }
        routeLog[tab] = []
    }
}
