import SwiftUI

/// 以严格 A4 竖版比例（210 × 297 mm）约束预览区域，
/// 避免预览卡片被拉成横版或正方形，与实际导出图片比例保持一致。
struct A4PreviewFrame<Content: View>: View {
    let maxHeight: CGFloat
    @ViewBuilder let content: () -> Content

    var body: some View {
        GeometryReader { geometry in
            let height = min(geometry.size.height, maxHeight)
            let width = min(geometry.size.width, height / MosaicRenderer.a4AspectRatio)
            content()
                .frame(width: width, height: height)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: maxHeight)
    }
}
