import Foundation
import UIKit
import ImageIO

/// App 沙盒文件读写层：作品元数据以 JSON 保存，预览图以 PNG 保存。
/// 完全本地、无网络、无账号；重启 App 后数据保留。
final class LocalFileStore {
    static let shared = LocalFileStore()

    private let fileManager = FileManager.default
    private let rootDirectory: URL
    /// 小尺寸解码缓存：避免 50 张照片在列表/编辑页反复读盘与解码。
    private let imageCache = NSCache<NSString, UIImage>()

    /// 可注入自定义目录，便于单元测试使用临时目录。
    init(rootDirectory: URL? = nil) {
        if let rootDirectory {
            self.rootDirectory = rootDirectory
        } else {
            let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.rootDirectory = documents.appendingPathComponent("YourShape", isDirectory: true)
        }
        createDirectoriesIfNeeded()
        imageCache.countLimit = 160
        imageCache.totalCostLimit = 48 * 1024 * 1024
    }

    private var projectsFileURL: URL {
        rootDirectory.appendingPathComponent("projects.json")
    }

    private var previewsDirectory: URL {
        rootDirectory.appendingPathComponent("Previews", isDirectory: true)
    }

    private var mediaDirectory: URL {
        rootDirectory.appendingPathComponent("Media", isDirectory: true)
    }

    private func createDirectoriesIfNeeded() {
        try? fileManager.createDirectory(at: rootDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: previewsDirectory, withIntermediateDirectories: true)
        try? fileManager.createDirectory(at: mediaDirectory, withIntermediateDirectories: true)
    }

    // MARK: - 作品元数据

    func loadProjects() -> [Project] {
        guard let data = try? Data(contentsOf: projectsFileURL),
              let projects = try? JSONDecoder().decode([Project].self, from: data)
        else { return [] }
        return projects.sorted { $0.updatedAt > $1.updatedAt }
    }

    func saveProjects(_ projects: [Project]) {
        guard let data = try? JSONEncoder().encode(projects) else { return }
        createDirectoriesIfNeeded()
        try? data.write(to: projectsFileURL, options: .atomic)
    }

    // MARK: - 预览图文件

    /// 保存预览图并返回文件标识（文件名），供 Project.previewFileIdentifier 记录。
    @discardableResult
    func savePreviewImage(_ image: UIImage, for identifier: String) -> String {
        let filename = fileName(for: identifier)
        let url = previewsDirectory.appendingPathComponent(filename)
        createDirectoriesIfNeeded()
        if let data = image.pngData() {
            try? data.write(to: url, options: .atomic)
        }
        return filename
    }

    func previewImage(for identifier: String?) -> UIImage? {
        guard let identifier, !identifier.isEmpty else { return nil }
        let url = previewsDirectory.appendingPathComponent(fileName(for: identifier))
        return UIImage(contentsOfFile: url.path)
    }

    func deletePreviewImage(for identifier: String?) {
        guard let identifier, !identifier.isEmpty else { return }
        let url = previewsDirectory.appendingPathComponent(fileName(for: identifier))
        try? fileManager.removeItem(at: url)
    }

    // MARK: - 照片文件（真实相册导入的原图与缩略图，淘汰作品时一并清理）

    @discardableResult
    func saveMediaData(_ data: Data, for identifier: String) -> String {
        let name = fileName(for: identifier)
        let url = mediaDirectory.appendingPathComponent(name)
        createDirectoriesIfNeeded()
        try? data.write(to: url, options: .atomic)
        return name
    }

    @discardableResult
    func saveMediaImage(_ image: UIImage, for identifier: String) -> String {
        let name = fileName(for: identifier)
        if let data = image.jpegData(compressionQuality: 0.92) {
            return saveMediaData(data, for: name)
        }
        return name
    }

    func mediaImage(for identifier: String?) -> UIImage? {
        guard let identifier, !identifier.isEmpty else { return nil }
        let name = fileName(for: identifier)
        let url = mediaDirectory.appendingPathComponent(name)
        return UIImage(contentsOfFile: url.path)
    }

    /// 按最大像素边从磁盘直接降采样读取，避免把 1600px 原图整张解码进内存。
    /// 解码结果进入带容量上限的缓存，缩略图列表不会反复读盘。
    func mediaImage(for identifier: String?, maxPixelSize: CGFloat) -> UIImage? {
        guard let identifier, !identifier.isEmpty else { return nil }
        let name = fileName(for: identifier)
        let cacheKey = "\(name)@\(Int(maxPixelSize))" as NSString
        if let cached = imageCache.object(forKey: cacheKey) { return cached }

        let url = mediaDirectory.appendingPathComponent(name)
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxPixelSize),
            kCGImageSourceShouldCacheImmediately: false
        ]
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary)
        else { return mediaImage(for: identifier) }

        let image = UIImage(cgImage: cgImage, scale: 1, orientation: .up)
        imageCache.setObject(image, forKey: cacheKey, cost: max(1, cgImage.bytesPerRow * cgImage.height))
        return image
    }

    func deleteMediaFile(for identifier: String?) {
        guard let identifier, !identifier.isEmpty else { return }
        let url = mediaDirectory.appendingPathComponent(fileName(for: identifier))
        try? fileManager.removeItem(at: url)
        imageCache.removeAllObjects()
    }

    private func fileName(for identifier: String) -> String {
        let safe = identifier.replacingOccurrences(of: "/", with: "_")
        return safe.hasSuffix(".png") ? safe : safe + ".png"
    }
}
