import Foundation
import CoreGraphics
import SwiftUI

enum PhotoAssignmentMode: String, Codable, CaseIterable, Hashable {
    case sequential = "顺序"
    case shuffled = "随机"
    case balanced = "均衡"

    var displayName: String { rawValue }
}

/// 描述拼图编辑参数。所有数值均为可恢复的纯数据，第二阶段由渲染引擎消费。
struct EditorConfiguration: Hashable, Codable {
    /// 拼图密度，范围 0.2 ~ 1.0，越大网格越密。
    var density: Double
    /// 图片间距（pt）。
    var imageSpacing: CGFloat
    /// 整体缩放比例。
    var overallScale: CGFloat
    /// 整体位置偏移（pt）。
    var overallOffset: CGSize
    /// 背景颜色 Hex 字符串，与 Design System 色值保持一致。
    var backgroundColorHex: String
    /// 图片分配模式。
    var photoAssignmentMode: PhotoAssignmentMode

    static let `default` = EditorConfiguration(
        density: 0.6,
        imageSpacing: 4,
        overallScale: 1.0,
        overallOffset: .zero,
        backgroundColorHex: "#F7F5F0",
        photoAssignmentMode: .sequential
    )

    var backgroundColor: Color {
        AppColors.color(forHex: backgroundColorHex)
    }
}
