import SwiftUI

/// 以严格 A4 竖版比例（210 × 297 mm）约束预览区域，
/// 避免预览卡片被拉成横版或正方形，与实际导出图片比例保持一致。
struct A4PreviewFrame<Content: View>: View {
    let maxHeight: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            // 先按可用宽度推导高度，再受 maxHeight 约束，窄屏下也不会破坏 A4 比例。
            let width = min(geometry.size.width, maxHeight / MosaicRenderer.a4AspectRatio)
            let height = width * MosaicRenderer.a4AspectRatio
            content()
                .frame(width: width, height: height)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: maxHeight)
    }
}

/// 按可用宽度严格锁定 A4 竖版比例的卡片缩略图容器。
/// 避免 `.aspectRatio(.fill)` + `.frame(maxWidth: .infinity)` 在自适应高度下溢出，
/// 导致角标压住下方标题。
struct A4ThumbnailFrame<Content: View>: View {
    @ViewBuilder let content: () -> Content

    var body: some View {
        ZStack {
            content()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1 / MosaicRenderer.a4AspectRatio, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .clipped()
    }
}
