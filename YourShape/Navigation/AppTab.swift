import Foundation

/// 底部导航的三个入口。设置页不放入底部导航，由首页入口进入。
enum AppTab: String, Hashable, CaseIterable, Identifiable {
    case home
    case create
    case gallery

    var id: String { rawValue }

    var title: String { title(.zh) }

    func title(_ language: AppLanguage) -> String {
        let copy = AppCopy(language: language)
        switch self {
        case .home: return copy[.tabHome]
        case .create: return copy[.tabCreate]
        case .gallery: return copy[.tabGallery]
        }
    }

    var systemImage: String {
        switch self {
        case .home: return "house"
        case .create: return "plus.circle"
        case .gallery: return "square.grid.2x2"
        }
    }
}
