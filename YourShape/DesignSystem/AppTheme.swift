import SwiftUI

/// 公共主题修饰器：统一页面背景、左右边距与卡片外观。
enum AppTheme {
    static func pageBackground() -> some View {
        AppColors.background.ignoresSafeArea(edges: .vertical)
    }

    struct PagePadding: ViewModifier {
        var bottom: CGFloat = AppSpacing.large
        func body(content: Content) -> some View {
            content
                .padding(.horizontal, AppSpacing.pageHorizontal)
                .padding(.bottom, bottom)
        }
    }

    struct CardStyle: ViewModifier {
        var radius: CGFloat = AppRadius.card
        var showsBorder: Bool = true
        func body(content: Content) -> some View {
            content
                .background(AppColors.surface, in: RoundedRectangle(cornerRadius: radius, style: .continuous))
                .overlay {
                    if showsBorder {
                        RoundedRectangle(cornerRadius: radius, style: .continuous)
                            .stroke(AppColors.divider, lineWidth: 1)
                    }
                }
        }
    }
}

extension View {
    /// 统一页面左右留白。
    func appPagePadding(bottom: CGFloat = AppSpacing.large) -> some View {
        modifier(AppTheme.PagePadding(bottom: bottom))
    }

    /// 统一卡片外观（无夸张阴影，以背景层次与细分割线区分）。
    func appCardStyle(radius: CGFloat = AppRadius.card, showsBorder: Bool = true) -> some View {
        modifier(AppTheme.CardStyle(radius: radius, showsBorder: showsBorder))
    }
}
