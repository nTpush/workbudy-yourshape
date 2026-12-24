import Foundation
import PhotosUI
import UIKit
import UniformTypeIdentifiers
import ImageIO

struct ImportedPhoto {
    let localFileIdentifier: String
    let thumbnailIdentifier: String
    let pixelSize: CGSize
}

/// 把系统相册选中的照片转为沙盒文件，返回可持久化的 PhotoItem 素材信息。
/// 使用 PHPicker，不读取整个相册，也不需要相册读取权限。
enum PhotoImportService {
    /// 原图长边上限：A4 画布上单个图块远小于 1600px，足够清晰且大幅降低内存峰值。
    private static let originalMaxSide: CGFloat = 1600
    private static let thumbnailMaxSide: CGFloat = 240

    /// 严格限制同时解码的照片数量：一次最多 2 张，避免多选 50 张时并发解码数十张高像素原图触发 OOM 闪退。
    private static let importQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.name = "com.yourshape.photo-import"
        queue.maxConcurrentOperationCount = 2
        queue.qualityOfService = .userInitiated
        return queue
    }()

    static func `import`(_ result: PHPickerResult,
                         completion: @escaping (ImportedPhoto?) -> Void) {
        importQueue.addOperation {
            let semaphore = DispatchSemaphore(value: 0)
            let provider = result.itemProvider
            let typeID = UTType.image.identifier
            var imported: ImportedPhoto?

            let finish: (Data?) -> Void = { data in
                if let data {
                    imported = persist(imageData: data)
                    semaphore.signal()
                } else {
                    // HEIC / iCloud 未下载等场景：回退到系统对象加载。
                    provider.loadObject(ofClass: UIImage.self) { object, _ in
                        if let image = object as? UIImage {
                            imported = persist(image: image)
                        }
                        semaphore.signal()
                    }
                }
            }

            if provider.hasItemConformingToTypeIdentifier(typeID) {
                provider.loadDataRepresentation(forTypeIdentifier: typeID) { data, _ in
                    finish(data)
                }
            } else {
                finish(nil)
            }
            // 超时兜底：iCloud 未下载等异常时不会永久占住导入队列与全局 loading。
            guard semaphore.wait(timeout: .now() + 30) == .success else {
                completion(nil)
                return
            }
            completion(imported)
        }
    }

    /// 直接由 ImageIO 按目标像素降采样，避免整张 48MP 原图解码成位图。
    private static func persist(imageData data: Data) -> ImportedPhoto? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let original = downsample(source: source, maxPixelSize: originalMaxSide),
              let thumbnail = downsample(source: source, maxPixelSize: thumbnailMaxSide)
        else { return nil }
        return write(original: original, thumbnail: thumbnail)
    }

    private static func persist(image: UIImage) -> ImportedPhoto? {
        let normalized = normalizeOrientation(image)
        let original = scaled(normalized, maxSide: originalMaxSide)
        let thumbnail = scaled(normalized, maxSide: thumbnailMaxSide)
        return write(original: original, thumbnail: thumbnail)
    }

    private static func write(original: UIImage, thumbnail: UIImage) -> ImportedPhoto? {
        autoreleasepool {
            guard let originalData = original.jpegData(compressionQuality: 0.85),
                  let thumbnailData = thumbnail.jpegData(compressionQuality: 0.72)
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
    }

    private static func downsample(source: CGImageSource, maxPixelSize: CGFloat) -> UIImage? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelSize),
            kCGImageSourceShouldCacheImmediately: false
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return nil }
        return UIImage(cgImage: cgImage, scale: 1, orientation: .up)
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
