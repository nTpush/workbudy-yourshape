import SwiftUI

/// 作品缩略图：优先显示沙盒中保存的本地预览 PNG，缺失时回退到内置案例图。
struct WorkPreviewImage: View {
    let project: Project
    var contentMode: ContentMode = .fill

    var body: some View {
        if let image = WorkImageResolver.uiImage(for: project) {
            Image(uiImage: image)
                .resizable()
                .aspectRatio(contentMode: contentMode)
        } else {
            Image(localAsset: "preview_placeholder")
                .resizable()
                .aspectRatio(contentMode: contentMode)
        }
    }
}

/// 统一解析作品对应的本地 UIImage，供页面展示与导出保存共用。
enum WorkImageResolver {
    static func uiImage(for project: Project) -> UIImage? {
        if let image = ProjectStore.shared.previewImage(for: project.previewFileIdentifier) {
            return image
        }
        guard let assetName = project.shape.previewAssetName else { return nil }
        return LocalImages.uiImage(named: assetName) ?? UIImage(named: assetName)
    }
}
