import SwiftUI

/// 次级按钮：浅色卡片底 + 细分割线，用于辅助操作与入口。
struct SecondaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var lastTap = Date.distantPast

    var body: some View {
        Button {
            guard shouldFireButtonTap(lastTap: &lastTap) else { return }
            HapticFeedback.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.small) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 15, weight: .medium))
                }
                Text(title)
                    .font(AppTypography.button())
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(isDisabled ? AppColors.disabled.opacity(0.35) : AppColors.surface,
                        in: RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous)
                    .stroke(isDisabled ? AppColors.disabled : AppColors.divider, lineWidth: 1)
            }
            .foregroundStyle(isDisabled ? AppColors.secondaryText : AppColors.primaryText)
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle(isDisabled: isDisabled))
        .disabled(isDisabled)
    }
}
