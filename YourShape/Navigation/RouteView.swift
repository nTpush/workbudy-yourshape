import SwiftUI

/// 路由目的地统一解析入口，避免各页面自行构造导航逻辑。
struct RouteView: View {
    let route: AppRoute

    var body: some View {
        switch route {
        case .create(let shapeTemplate):
            CreateView(initialShape: shapeTemplate)
        case .editor(let projectID):
            EditorView(projectID: projectID)
        case .preview(let projectID):
            PreviewView(projectID: projectID)
        case .settings:
            SettingsView()
        }
    }
}
