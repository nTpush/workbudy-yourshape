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
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        VStack(spacing: 0) {
            tabContent
            AppTabBar(selected: Binding(
                get: { router.selectedTab },
                set: { router.selectTab($0) }
            ))
            .background(AppColors.surface.ignoresSafeArea(edges: .bottom))
        }
        .background(AppColors.background.ignoresSafeArea())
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
        case .gallery:
            NavigationStack(path: router.path(for: .gallery)) {
                GalleryView()
                    .navigationDestination(for: AppRoute.self) { RouteView(route: $0) }
            }
        }
    }
}
