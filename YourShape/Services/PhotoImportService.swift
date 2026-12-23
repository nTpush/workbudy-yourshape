import Foundation
import PhotosUI
import UIKit
import UniformTypeIdentifiers

struct ImportedPhoto {
    let localFileIdentifier: String
    let thumbnailIdentifier: String
    let pixelSize: CGSize
}

/// 把系统相册选中的照片转为沙盒文件，返回可持久化的 PhotoItem 素材信息。
/// 使用 PHPicker，不读取整个相册，也不需要相册读取权限。
enum PhotoImportService {
    static func `import`(_ result: PHPickerResult,
                         completion: @escaping (ImportedPhoto?) -> Void) {
        let provider = result.itemProvider
        let typeID = UTType.image.identifier

        let finish: (UIImage?) -> Void = { image in
            guard let image else {
                DispatchQueue.main.async { completion(nil) }
                return
            }
            DispatchQueue.global(qos: .userInitiated).async {
                completion(persist(image: image))
            }
        }

        // 优先按系统图片数据加载；HDR / HEIC 等格式解码失败时回退到系统对象加载。
        if provider.hasItemConformingToTypeIdentifier(typeID) {
            provider.loadDataRepresentation(forTypeIdentifier: typeID) { data, _ in
                if let data, let image = UIImage(data: data) {
                    finish(image)
                } else {
                    provider.loadObject(ofClass: UIImage.self) { object, _ in
                        finish(object as? UIImage)
                    }
                }
            }
        } else {
            provider.loadObject(ofClass: UIImage.self) { object, _ in
                finish(object as? UIImage)
            }
        }
    }

    private static func persist(image: UIImage) -> ImportedPhoto? {
        let normalized = normalizeOrientation(image)
        let original = scaled(normalized, maxSide: 2048)
        let thumbnail = scaled(normalized, maxSide: 240)
        guard let originalData = original.jpegData(compressionQuality: 0.90),
              let thumbnailData = thumbnail.jpegData(compressionQuality: 0.75)
        else { return nil }

        let store = LocalFileStore.shared
        let originalID = "\(UUID().uuidString).jpg"
        let thumbnailID = "\(UUID().uuidString)_thumb.jpg"
        store.saveMediaData(originalData, for: originalID)
        store.saveMediaData(thumbnailData, for: thumbnailID)
        return ImportedPhoto(
            localFileIdentifier: originalID,
            thumbnailIdentifier: thumbnailID,
            pixelSize: original.size
        )
    }

    private static func normalizeOrientation(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    private static func scaled(_ image: UIImage, maxSide: CGFloat) -> UIImage {
        let longest = max(image.size.width, image.size.height)
        guard longest > maxSide, longest > 0 else { return image }
        let ratio = maxSide / longest
        let target = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
        let renderer = UIGraphicsImageRenderer(size: target)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
