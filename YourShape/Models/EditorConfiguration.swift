import Foundation
import CoreGraphics
import SwiftUI

enum PhotoAssignmentMode: String, Codable, CaseIterable, Hashable {
    case sequential = "顺序"
    case shuffled = "随机"
    case balanced = "均衡"

    var displayName: String { rawValue }
}

/// 拼图方案：默认完整方块、聚合叠加摆造型、裁剪贴合轮廓。
enum MosaicScheme: String, Codable, CaseIterable, Hashable {
    case `default` = "默认"
    case cluster = "聚合"
    case clip = "裁剪"

    var displayName: String { rawValue }
}

/// 单个拼图块独立替换的照片文件标识，用于消除重复照片。
struct SlotPhotoOverride: Hashable, Codable {
    let localFileIdentifier: String
    let thumbnailIdentifier: String
}

/// 描述拼图编辑参数，所有数值均为可恢复的纯数据，由渲染引擎消费。
struct EditorConfiguration: Hashable, Codable {
    /// 拼图密度，范围 0.2 ~ 1.0，越大网格越密。
    var density: Double
    /// 图片间距（pt）。
    var imageSpacing: CGFloat
    /// 整体缩放比例。
    var overallScale: CGFloat
    /// 整体位置偏移（pt）。
    var overallOffset: CGSize
    /// 背景颜色 Hex 字符串，与 Design System 色值保持一致；透明背景使用 `transparentBackgroundHex`。
    var backgroundColorHex: String
    /// 图片分配模式。
    var photoAssignmentMode: PhotoAssignmentMode
    /// 按拼图块索引单独替换的照片；空字典表示全部按分配模式复用照片。
    var slotPhotoOverrides: [Int: SlotPhotoOverride] = [:]
    /// 拼图方案，默认沿用完整方块的经典拼图。
    var mosaicScheme: MosaicScheme = .default
    /// 目标图片张数；0 表示按密度与已选照片数自动决定。
    var targetImageCount: Int = 0

    /// 无背景（透明 PNG）配置标记。
    static let transparentBackgroundHex = "transparent"
    /// 默认固定背景标记（兼容已有作品与草稿）。
    static let fixedBackgroundIdentifier = "fixed_background"
    /// 扩展图片背景的配置前缀：`image:<图片名>`。
    static let imageBackgroundPrefix = "image:"
    static let fixedBackgroundImageName = "bg_fixed"

    /// 可选图片背景清单：默认固定背景 + 5 个可扩展槽位。
    /// 把同名图片放进 `YourShape/Resources/Images/`（支持 png/jpg/jpeg/heic）即自动出现在背景设置中。
    static let imageBackgrounds: [(imageName: String, chineseName: String)] = [
        (fixedBackgroundImageName, "固定背景"),
        ("bg_1", "背景一"),
        ("bg_2", "背景二"),
        ("bg_3", "背景三"),
        ("bg_4", "背景四"),
        ("bg_5", "背景五")
    ]

    static func backgroundIdentifier(forImageName name: String) -> String {
        name == fixedBackgroundImageName
            ? fixedBackgroundIdentifier
            : "\(imageBackgroundPrefix)\(name)"
    }

    /// 当前使用的图片背景文件名；nil 表示透明或纯色背景。
    var backgroundImageName: String? {
        if backgroundColorHex == Self.fixedBackgroundIdentifier {
            return Self.fixedBackgroundImageName
        }
        guard backgroundColorHex.hasPrefix(Self.imageBackgroundPrefix) else { return nil }
        let name = String(backgroundColorHex.dropFirst(Self.imageBackgroundPrefix.count))
        return name.isEmpty ? nil : name
    }

    var isTransparentBackground: Bool { backgroundColorHex == Self.transparentBackgroundHex }
    var usesImageBackground: Bool { backgroundImageName != nil }

    static let `default` = EditorConfiguration(
        density: 0.6,
        imageSpacing: 4,
        overallScale: 1.0,
        overallOffset: .zero,
        backgroundColorHex: Self.fixedBackgroundIdentifier,
        photoAssignmentMode: .balanced
    )

    var backgroundColor: Color {
        isTransparentBackground || usesImageBackground
            ? .clear
            : AppColors.color(forHex: backgroundColorHex)
    }

    init(density: Double,
         imageSpacing: CGFloat,
         overallScale: CGFloat,
         overallOffset: CGSize,
         backgroundColorHex: String,
         photoAssignmentMode: PhotoAssignmentMode,
         slotPhotoOverrides: [Int: SlotPhotoOverride] = [:],
         mosaicScheme: MosaicScheme = .default,
         targetImageCount: Int = 0) {
        self.density = density
        self.imageSpacing = imageSpacing
        self.overallScale = overallScale
        self.overallOffset = overallOffset
        self.backgroundColorHex = backgroundColorHex
        self.photoAssignmentMode = photoAssignmentMode
        self.slotPhotoOverrides = slotPhotoOverrides
        self.mosaicScheme = mosaicScheme
        self.targetImageCount = targetImageCount
    }

    private enum CodingKeys: String, CodingKey {
        case density, imageSpacing, overallScale, overallOffset
        case backgroundColorHex, photoAssignmentMode, slotPhotoOverrides
        case mosaicScheme, targetImageCount
    }

    /// 兼容旧版本保存的作品：新增字段缺失时回退到默认值。
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        density = try container.decode(Double.self, forKey: .density)
        imageSpacing = try container.decode(CGFloat.self, forKey: .imageSpacing)
        overallScale = try container.decode(CGFloat.self, forKey: .overallScale)
        overallOffset = try container.decode(CGSize.self, forKey: .overallOffset)
        backgroundColorHex = try container.decode(String.self, forKey: .backgroundColorHex)
        photoAssignmentMode = try container.decode(PhotoAssignmentMode.self, forKey: .photoAssignmentMode)
        slotPhotoOverrides = try container.decodeIfPresent([Int: SlotPhotoOverride].self,
                                                           forKey: .slotPhotoOverrides) ?? [:]
        mosaicScheme = try container.decodeIfPresent(MosaicScheme.self, forKey: .mosaicScheme) ?? .default
        targetImageCount = try container.decodeIfPresent(Int.self, forKey: .targetImageCount) ?? 0
    }
}
