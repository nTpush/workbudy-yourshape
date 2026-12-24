import SwiftUI

@main
struct YourShapeApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var router = AppRouter()

    /// 启动欢迎页仅首次安装后展示一次；UI 测试运行时自动跳过。
    @State private var showsWelcome = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil
        && !AppPreferences.hasShownWelcome

    var body: some Scene {
        WindowGroup {
            ZStack {
                AppRootView()
                    .environmentObject(appState)
                    .environmentObject(router)

                if showsWelcome {
                    WelcomeView(isPresented: $showsWelcome)
                        .environmentObject(appState)
                        .transition(.opacity)
                }

                if appState.isProcessing {
                    GlobalLoadingOverlay()
                        .environmentObject(appState)
                        .zIndex(10)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: showsWelcome)
            .onChange(of: showsWelcome) { _, isShowing in
                if !isShowing { AppPreferences.hasShownWelcome = true }
            }
            .tint(AppColors.accent)
        }
    }
}

/// 应用根视图：统一承载三个 Tab 的 NavigationStack 与底部导航。
struct AppRootView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    /// 每次点击底部「创作」Tab 时刷新视图标识，确保连点同一 Tab 也是全新状态。
    @State private var createTabVersion = UUID()

    var body: some View {
        VStack(spacing: 0) {
            tabContent
            AppTabBar(selected: Binding(
                get: { router.selectedTab },
                set: { selectTab($0) }
            ))
            .background(AppColors.surface.ignoresSafeArea(edges: .bottom))
        }
        .background(AppColors.background.ignoresSafeArea())
    }

    private func selectTab(_ tab: AppTab) {
        guard !appState.isProcessing else { return }
        if tab == .create {
            // 从底部 Tab 进入创作界面：重置草稿与创作栈，不保留上一次的选图、形状与配置。
            appState.startNewDraft()
            router.openCreateTab()
            createTabVersion = UUID()
        } else {
            router.selectTab(tab)
        }
    }

    @ViewBuilder
    private var tabContent: some View {
        switch router.selectedTab {
        case .home:
            NavigationStack(path: router.path(for: .home)) {
                HomeView()
                    .navigationDestination(for: AppRoute.self) { RouteView(route: $0) }
            }
        case .create:
            NavigationStack(path: router.path(for: .create)) {
                CreateView()
                    .navigationDestination(for: AppRoute.self) { RouteView(route: $0) }
            }
            .id(createTabVersion)
        case .gallery:
            NavigationStack(path: router.path(for: .gallery)) {
                GalleryView()
                    .navigationDestination(for: AppRoute.self) { RouteView(route: $0) }
            }
        }
    }
}

/// 全局处理中遮罩：导入照片、替换单张与保存作品时显示，并拦截一切重复点击。
struct GlobalLoadingOverlay: View {
    @EnvironmentObject private var appState: AppState

    var body: some View {
        ZStack {
            Color.black.opacity(0.34)
                .ignoresSafeArea()

            VStack(spacing: AppSpacing.normal) {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: AppColors.accent))
                    .scaleEffect(1.2)
                Text(appState.processingMessage ?? appState.copy[.processing])
                    .font(AppTypography.body())
                    .foregroundStyle(AppColors.primaryText)
            }
            .padding(.horizontal, AppSpacing.section)
            .padding(.vertical, AppSpacing.section + 4)
            .background(AppColors.surface,
                        in: RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
            .shadow(color: Color.black.opacity(0.16), radius: 20, y: 8)
        }
        .allowsHitTesting(true)
        .transition(.opacity)
        .animation(.easeInOut(duration: 0.18), value: appState.isProcessing)
    }
}
