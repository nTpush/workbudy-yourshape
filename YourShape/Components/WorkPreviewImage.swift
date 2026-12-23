import SwiftUI

/// 作品缩略图：优先显示沙盒中保存的本地预览 PNG，缺失时回退到内置案例图。
struct WorkPreviewImage: View {
    let project: Project
    var contentMode: ContentMode = .fill

    var body: some View {
        if let image = ProjectStore.shared.previewImage(for: project.previewFileIdentifier) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            Image(localAsset: project.shape.previewAssetName ?? "preview_placeholder")
                .resizable()
                .aspectRatio(contentMode: contentMode)
        }
    }
}
