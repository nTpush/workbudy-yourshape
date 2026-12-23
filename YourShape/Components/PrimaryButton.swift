import SwiftUI

/// 品牌主按钮：强调色填充、14pt 圆角，禁用态使用全局 Disabled 色。
struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    var body: some View {
        Button {
            HapticFeedback.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.small) {
                Text(title)
                    .font(AppTypography.button())
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .medium))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isDisabled ? AppColors.disabled : AppColors.accent,
                        in: RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
            .foregroundStyle(AppColors.surface)
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        }
        .buttonStyle(.plain)
        .disabled(isDisabled)
    }
}
