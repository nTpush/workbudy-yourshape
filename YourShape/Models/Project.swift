import Foundation

/// 描述一个完整作品（草稿与已保存作品共用结构，通过不同实例隔离）。
struct Project: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String
    var createdAt: Date
    var updatedAt: Date
    var shape: ShapeType
    var photos: [PhotoItem]
    var configuration: EditorConfiguration
    /// 预览图本地文件标识。
    var previewFileIdentifier: String?
    /// 最终作品本地文件标识。
    var finalFileIdentifier: String?

    init(
        id: UUID = UUID(),
        name: String = "未命名作品",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        shape: ShapeType = .heart,
        photos: [PhotoItem] = [],
        configuration: EditorConfiguration = .default,
        previewFileIdentifier: String? = nil,
        finalFileIdentifier: String? = nil
    ) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.shape = shape
        self.photos = photos
        self.configuration = configuration
        self.previewFileIdentifier = previewFileIdentifier
        self.finalFileIdentifier = finalFileIdentifier
    }

    /// 创建一份全新的临时草稿，不关联任何历史作品。
    static func makeDraft(shape: ShapeType = .heart) -> Project {
        Project(name: "未命名作品", shape: shape)
    }

    /// 当前作品引用的全部媒体文件标识（含已选照片与单块替换照片）。
    /// 删除作品时按引用计数判断，避免误删其他作品或当前草稿共用的照片。
    var mediaFileIdentifiers: Set<String> {
        var identifiers: Set<String> = []
        for photo in photos {
            if let local = photo.localFileIdentifier, !local.isEmpty { identifiers.insert(local) }
            if let thumbnail = photo.thumbnailIdentifier, !thumbnail.isEmpty { identifiers.insert(thumbnail) }
        }
        for override in configuration.slotPhotoOverrides.values {
            if !override.localFileIdentifier.isEmpty { identifiers.insert(override.localFileIdentifier) }
            if !override.thumbnailIdentifier.isEmpty { identifiers.insert(override.thumbnailIdentifier) }
        }
        return identifiers
    }
}
