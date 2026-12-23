import SwiftUI

/// 区块标题，可附带副标题与右侧操作入口。
struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .lastTextBaseline, spacing: AppSpacing.normal) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(AppTypography.cardTitle())
                    .foregroundStyle(AppColors.primaryText)
                if let subtitle {
                    Text(subtitle)
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }
            }
            Spacer(minLength: AppSpacing.small)
            if let actionTitle, let action {
                Button(action: action) {
                    HStack(spacing: 2) {
                        Text(actionTitle)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.accent)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
