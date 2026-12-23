import Foundation
import CoreGraphics

/// 描述一张参与拼图的照片。第一阶段仅承载数据结构与顺序，真实图片导入留待第二阶段。
struct PhotoItem: Identifiable, Hashable, Codable {
    let id: UUID
    /// 原始照片在 App 沙盒中的文件标识（第二阶段写入）。
    var localFileIdentifier: String?
    /// 缩略图文件标识；为空时界面显示占位色块。
    var thumbnailIdentifier: String?
    /// 照片在拼图中的顺序，从 0 开始。
    var order: Int
    /// 原始像素尺寸。
    var pixelSize: CGSize

    init(
        id: UUID = UUID(),
        localFileIdentifier: String? = nil,
        thumbnailIdentifier: String? = nil,
        order: Int = 0,
        pixelSize: CGSize = CGSize(width: 1080, height: 1080)
    ) {
        self.id = id
        self.localFileIdentifier = localFileIdentifier
        self.thumbnailIdentifier = thumbnailIdentifier
        self.order = order
        self.pixelSize = pixelSize
    }

    /// 第一阶段用于验证状态传递的占位照片，不含真实图片文件。
    static func placeholder(order: Int) -> PhotoItem {
        PhotoItem(order: order)
    }
}
