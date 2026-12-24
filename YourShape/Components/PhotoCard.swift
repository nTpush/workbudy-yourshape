import SwiftUI

/// 已选照片固定边长正方形缩略图卡片，带圆角，支持移除。
struct PhotoCard: View {
    @EnvironmentObject private var appState: AppState
    let photo: PhotoItem
    let side: CGFloat
    var onRemove: ((UUID) -> Void)? = nil

    /// 4 列网格下的统一正方形边长；与 CreateView 的 GridItem(.fixed) 保持一致。
    static func preferredSide() -> CGFloat {
        let available = UIScreen.main.bounds.width
            - AppSpacing.pageHorizontal * 2
            - AppSpacing.small * 3
        return max(48, floor(available / 4))
    }

    private var tone: Color {
        let tones = [
            AppColors.Placeholder.warmSand,
            AppColors.Placeholder.softClay,
            AppColors.Placeholder.paleBlush,
            AppColors.Placeholder.mutedSage
        ]
        return tones[abs(photo.id.hashValue) % tones.count]
    }

    private var thumbnail: UIImage? {
        LocalFileStore.shared.mediaImage(for: photo.thumbnailIdentifier, maxPixelSize: 160)
            ?? LocalFileStore.shared.mediaImage(for: photo.localFileIdentifier, maxPixelSize: 160)
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack {
                tone
                if let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                } else {
                    Text("\(photo.order + 1)")
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }
            }
            .frame(width: side, height: side)
            .clipped()
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))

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
        .frame(width: side, height: side)
        .contentShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
    }
}
