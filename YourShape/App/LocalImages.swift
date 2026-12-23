import SwiftUI

/// 从 App 包内 Images 文件夹直接读取本地图片。
/// 后期只需替换 YourShape/Resources/Images/ 中的同名文件，无需修改 Assets.xcassets 或代码。
enum LocalImages {
    static let folder = "Images"
    private static let extensions = ["png", "jpg", "jpeg", "heic"]

    static func uiImage(named name: String) -> UIImage? {
        for ext in extensions {
            guard let path = Bundle.main.path(forResource: name, ofType: ext, inDirectory: folder),
                  let image = UIImage(contentsOfFile: path) else { continue }
            return image
        }
        return nil
    }
}

extension Image {
    /// 优先使用 Images 文件夹中的本地图片，缺失时回退到 Assets.xcassets 同名资源。
    init(localAsset name: String) {
        if let uiImage = LocalImages.uiImage(named: name) {
            self.init(uiImage: uiImage)
        } else {
            self.init(name)
        }
    }
}
