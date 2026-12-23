import SwiftUI

@main
struct YourShapeApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var router = AppRouter()

    var body: some Scene {
        WindowGroup {
            AppRootView()
                .environmentObject(appState)
                .environmentObject(router)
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
