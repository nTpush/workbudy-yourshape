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
    /// 预览图本地文件标识（第二阶段写入沙盒）。
    var previewFileIdentifier: String?
    /// 最终作品本地文件标识（第二阶段写入沙盒）。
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
}
