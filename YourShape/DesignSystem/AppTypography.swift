import SwiftUI

/// 全局字体规范：使用 iOS 系统语义字体样式，自动支持 Dynamic Type。
/// 字号与按钮高度保持约 1:3 的比例，避免按钮显得厚重、文字偏小。
enum AppTypography {
    static func pageTitle(_ size: CGFloat = 28) -> Font {
        size <= 26
            ? .system(.title2, weight: .semibold)
            : .system(.title, weight: .semibold)
    }

    static func pageSubtitle() -> Font {
        .system(.subheadline)
    }

    static func cardTitle() -> Font {
        .system(.headline)
    }

    static func body() -> Font {
        .system(.subheadline)
    }

    static func caption() -> Font {
        .system(.footnote)
    }

    static func button() -> Font {
        .system(.body, weight: .semibold)
    }

    static func brand() -> Font {
        .system(.title, design: .serif, weight: .semibold)
    }
}
