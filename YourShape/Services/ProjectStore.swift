import Foundation
import UIKit

/// 本地作品持久化接口：元数据与预览图均保存在 App 沙盒，纯离线可用。
protocol ProjectStoring {
    func fetchProjects() -> [Project]
    @discardableResult
    func saveProject(_ project: Project, previewImage: UIImage?) -> Project
    func deleteProject(id: UUID)
    func previewImage(for identifier: String?) -> UIImage?
}

/// 基于沙盒 JSON + PNG 文件的真实本地存储实现。
/// 出于本地空间考虑，最多保留最近 5 件作品，保存新作品时自动清理最早的记录及其文件。
final class ProjectStore: ProjectStoring {
    static let shared = ProjectStore()
    static let maxSavedProjects = 5

    private let fileStore: LocalFileStore

    init(fileStore: LocalFileStore = .shared) {
        self.fileStore = fileStore
    }

    func fetchProjects() -> [Project] {
        fileStore.loadProjects()
    }

    @discardableResult
    func saveProject(_ project: Project, previewImage: UIImage?) -> Project {
        var saved = project
        var all = fileStore.loadProjects()
        // 保证刚保存的作品总是排在最新，避免极短时间内连续保存时排序不稳定。
        let latest = all.map(\.updatedAt).max() ?? Date.distantPast
        saved.updatedAt = max(Date(), latest.addingTimeInterval(0.001))

        if let index = all.firstIndex(where: { $0.id == saved.id }) {
            // 更新历史作品：保留原始创建时间，并清理被替换的旧预览图。
            let previous = all[index]
            saved.createdAt = previous.createdAt
            if let previewImage {
                let filename = fileStore.savePreviewImage(previewImage, for: saved.id.uuidString)
                saved.previewFileIdentifier = filename
                if previous.previewFileIdentifier != filename {
                    fileStore.deletePreviewImage(for: previous.previewFileIdentifier)
                }
            }
            all[index] = saved
        } else {
            if let previewImage {
                saved.previewFileIdentifier = fileStore.savePreviewImage(previewImage, for: saved.id.uuidString)
            }
            all.insert(saved, at: 0)
        }

        enforceLimit(on: &all)
        fileStore.saveProjects(all)
        return saved
    }

    func deleteProject(id: UUID) {
        var all = fileStore.loadProjects()
        guard let index = all.firstIndex(where: { $0.id == id }) else { return }
        let removed = all.remove(at: index)
        cleanupFiles(for: removed)
        fileStore.saveProjects(all)
    }

    func previewImage(for identifier: String?) -> UIImage? {
        fileStore.previewImage(for: identifier)
    }

    // MARK: - Private

    /// 只保留最近 5 件作品，超出部分连同预览图与照片文件一起删除。
    private func enforceLimit(on projects: inout [Project]) {
        projects.sort { $0.updatedAt > $1.updatedAt }
        guard projects.count > Self.maxSavedProjects else { return }
        let overflow = Array(projects.dropFirst(Self.maxSavedProjects))
        for removed in overflow {
            cleanupFiles(for: removed)
        }
        projects = Array(projects.prefix(Self.maxSavedProjects))
    }

    private func cleanupFiles(for project: Project) {
        fileStore.deletePreviewImage(for: project.previewFileIdentifier)
        for photo in project.photos {
            fileStore.deleteMediaFile(for: photo.localFileIdentifier)
            fileStore.deleteMediaFile(for: photo.thumbnailIdentifier)
        }
    }
}
