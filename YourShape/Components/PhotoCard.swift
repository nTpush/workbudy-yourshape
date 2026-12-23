import SwiftUI

/// 已选照片缩略图卡片。第一阶段无真实图片文件，使用柔和占位色块展示顺序与数量。
struct PhotoCard: View {
    @EnvironmentObject private var appState: AppState
    let photo: PhotoItem
    var onRemove: ((UUID) -> Void)? = nil

    private var tone: Color {
        let tones = [
            AppColors.Placeholder.warmSand,
            AppColors.Placeholder.softClay,
            AppColors.Placeholder.paleBlush,
            AppColors.Placeholder.mutedSage
        ]
        return tones[abs(photo.id.hashValue) % tones.count]
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                .fill(tone)
                .overlay {
                    // 第二阶段替换为真实缩略图；此处展示编号以验证排序状态。
                    Text("\(photo.order + 1)")
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }
                .aspectRatio(1, contentMode: .fit)

            if let onRemove {
                Button {
                    onRemove(photo.id)
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(AppColors.primaryText.opacity(0.65))
                        .background(AppColors.surface, in: Circle())
                }
                .buttonStyle(.plain)
                .padding(AppSpacing.small / 2)
                .accessibilityLabel(appState.copy.format(.removePhotoAccessibility, photo.order + 1))
            }
        }
    }
}
