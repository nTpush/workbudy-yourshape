import SwiftUI

/// 空状态占位视图，可附带行动按钮。
struct EmptyStateView: View {
    let symbol: String
    let title: String
    let message: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        VStack(spacing: AppSpacing.normal) {
            Image(systemName: symbol)
                .font(.system(size: 28, weight: .light))
                .foregroundStyle(AppColors.accent)
                .padding(AppSpacing.section)
                .background(AppColors.surface, in: Circle())

            Text(title)
                .font(AppTypography.cardTitle())
                .foregroundStyle(AppColors.primaryText)
                .padding(.horizontal, AppSpacing.cardInner)

            Text(message)
                .font(AppTypography.caption())
                .foregroundStyle(AppColors.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, AppSpacing.cardInner)

            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(AppTypography.button())
                        .foregroundStyle(AppColors.accent)
                        .padding(.horizontal, AppSpacing.section)
                        .padding(.vertical, AppSpacing.small)
                        .background(AppColors.surface, in: RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous)
                                .stroke(AppColors.divider, lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .padding(.top, AppSpacing.small)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppSpacing.extraLarge)
    }
}
