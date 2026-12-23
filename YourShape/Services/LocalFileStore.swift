import Foundation
import UIKit

/// App 沙盒文件读写层：作品元数据以 JSON 保存，预览图以 PNG 保存。
/// 完全本地、无网络、无账号；重启 App 后数据保留。
final class LocalFileStore {
    static let shared = LocalFileStore()

    private let fileManager = FileManager.default
    private let rootDirectory: URL

    /// 可注入自定义目录，便于单元测试使用临时目录。
    init(rootDirectory: URL? = nil) {
        if let rootDirectory {
            self.rootDirectory = rootDirectory
        } else {
            let documents = fileManager.urls(for: .documentDirectory, in: .userDomainMask)[0]
            self.rootDirectory = documents.appendingPathComponent("YourShape", isDirectory: true)
        }
        createDirectoriesIfNeeded()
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
        let url = mediaDirectory.appendingPathComponent(fileName(for: identifier))
        return UIImage(contentsOfFile: url.path)
    }

    func deleteMediaFile(for identifier: String?) {
        guard let identifier, !identifier.isEmpty else { return }
        let url = mediaDirectory.appendingPathComponent(fileName(for: identifier))
        try? fileManager.removeItem(at: url)
    }

    private func fileName(for identifier: String) -> String {
        let safe = identifier.replacingOccurrences(of: "/", with: "_")
        return safe.hasSuffix(".png") ? safe : safe + ".png"
    }
}
