import Foundation
import CoreGraphics
import UIKit

/// 把真实照片填充到槽位并合成最终作品图。
/// 照片按槽位等比居中填满；形状边缘不裁块，入选的每一个方块都完整保留。
enum MosaicRenderer {
    /// A4 比例（210 × 297 mm），所有预览、保存与导出共用同一画布比例。
    static let a4AspectRatio: CGFloat = 297.0 / 210.0
    /// A4 @150 DPI 高清导出尺寸，保证保存与分享的图片严格为 A4 比例。
    static let defaultCanvasSize = CGSize(width: 1240, height: 1754)

    static func render(project: Project,
                       canvasSize: CGSize = MosaicRenderer.defaultCanvasSize) -> UIImage? {
        let store = LocalFileStore.shared
        let photos = project.photos.compactMap {
            store.mediaImage(for: $0.localFileIdentifier) ?? store.mediaImage(for: $0.thumbnailIdentifier)
        }
        guard !photos.isEmpty else { return nil }

        let bounds = CGRect(origin: .zero, size: canvasSize)
        let slots = ShapeLayoutEngine.slots(for: project.shape,
                                            density: project.configuration.density,
                                            photoCount: project.photos.count,
                                            configuration: project.configuration,
                                            in: bounds,
                                            seed: project.id.uuidString)
        var slotImages: [Int: UIImage] = [:]
        for (slotIndex, override) in project.configuration.slotPhotoOverrides {
            if let image = store.mediaImage(for: override.localFileIdentifier)
                ?? store.mediaImage(for: override.thumbnailIdentifier) {
                slotImages[slotIndex] = image
            }
        }
        let clipPath: CGPath? = project.configuration.mosaicScheme == .clip
            ? ShapeMask.path(for: project.shape, in: ShapeLayoutEngine.shapeRect(for: project.configuration, in: bounds))
            : nil
        return render(photos: photos,
                      slots: slots,
                      configuration: project.configuration,
                      canvasSize: canvasSize,
                      mode: project.configuration.photoAssignmentMode,
                      seed: project.id.uuidString,
                      slotImages: slotImages,
                      clipPath: clipPath)
    }

    /// 统计当前形状所需块数、已选照片数与仍会重复的块数。
    static func repetitionInfo(for project: Project) -> (slots: Int, photos: Int, repeated: Int) {
        let slots = ShapeLayoutEngine.slots(for: project.shape,
                                            density: project.configuration.density,
                                            photoCount: project.photos.count,
                                            configuration: project.configuration,
                                            in: CGRect(origin: .zero, size: defaultCanvasSize),
                                            seed: project.id.uuidString)
        let validOverrides = project.configuration.slotPhotoOverrides.keys.filter {
            $0 >= 0 && $0 < slots.count
        }.count
        let unique = project.photos.count + validOverrides
        return (slots.count, project.photos.count, max(0, slots.count - unique))
    }

    /// 每个槽位实际使用的照片索引（-1 表示该槽位已由单块替换的独立照片）。
    private static func slotAssignments(for project: Project) -> [Int] {
        let slots = ShapeLayoutEngine.slots(for: project.shape,
                                            density: project.configuration.density,
                                            photoCount: project.photos.count,
                                            configuration: project.configuration,
                                            in: CGRect(origin: .zero, size: defaultCanvasSize),
                                            seed: project.id.uuidString)
        let count = project.photos.count
        guard count > 0 else { return Array(repeating: -1, count: slots.count) }
        let assignment = assignPhotos(count: count,
                                      to: slots.count,
                                      mode: project.configuration.photoAssignmentMode,
                                      seed: project.id.uuidString)
        return slots.enumerated().map { index, slot in
            project.configuration.slotPhotoOverrides[slot.index] == nil ? assignment[index] % count : -1
        }
    }

    /// 统计每张已选照片在最终拼图中被使用的次数（顺序与 project.photos 一致）。
    static func photoUsageCounts(for project: Project) -> [Int] {
        var counts = Array(repeating: 0, count: project.photos.count)
        for index in slotAssignments(for: project) where index >= 0 {
            counts[index] += 1
        }
        return counts
    }

    /// 标记每个槽位是否为同一张照片的第 2 次及以后出现，用于红色重复提示脚标。
    static func repeatedSlotFlags(for project: Project) -> [Bool] {
        var seen = Set<Int>()
        return slotAssignments(for: project).map { photoIndex in
            guard photoIndex >= 0 else { return false }
            return !seen.insert(photoIndex).inserted
        }
    }

    static func render(photos: [UIImage],
                       slots: [ShapeLayoutEngine.Slot],
                       configuration: EditorConfiguration,
                       canvasSize: CGSize,
                       mode: PhotoAssignmentMode = .sequential,
                       seed: String = "",
                       slotImages: [Int: UIImage] = [:],
                       clipPath: CGPath? = nil) -> UIImage? {
        guard !photos.isEmpty, !slots.isEmpty else { return nil }
        let isCluster = configuration.mosaicScheme == .cluster
        // 聚合为拍立得白边卡片，保留原始横竖构图，在卡内等比填满；其余方案先裁成方形。
        let cropped = isCluster
            ? photos.map { normalizeOrientation($0) }
            : photos.map { centerCroppedSquare(normalizeOrientation($0)) }
        let overrideImages = isCluster
            ? slotImages.mapValues { normalizeOrientation($0) }
            : slotImages.mapValues { centerCroppedSquare(normalizeOrientation($0)) }
        let assignment = assignPhotos(count: cropped.count, to: slots.count, mode: mode, seed: seed)

        let format = UIGraphicsImageRendererFormat()
        format.opaque = !configuration.isTransparentBackground
        let renderer = UIGraphicsImageRenderer(size: canvasSize, format: format)
        return renderer.image { context in
            drawBackground(configuration, in: CGRect(origin: .zero, size: canvasSize), context: context)

            if let clipPath {
                context.cgContext.saveGState()
                context.cgContext.addPath(clipPath)
                context.cgContext.clip()
            }

            for (index, slot) in slots.enumerated() {
                let photo = overrideImages[slot.index] ?? cropped[assignment[index] % cropped.count]
                let rect = CGRect(
                    x: slot.center.x - slot.size.width / 2,
                    y: slot.center.y - slot.size.height / 2,
                    width: slot.size.width,
                    height: slot.size.height
                )
                if isCluster {
                    let angle = clusterRotation(seed: seed, index: slot.index)
                    drawClusterTile(photo, in: rect, context: context, rotation: angle)
                } else {
                    photo.draw(in: rect)
                }
            }

            if clipPath != nil {
                context.cgContext.restoreGState()
            }
        }
    }

    /// 绘制 A4 画布背景：固定海报底图 / 纯色 / 透明（不绘制）。
    static func drawBackground(_ configuration: EditorConfiguration,
                               in rect: CGRect,
                               context: UIGraphicsImageRendererContext) {
        if configuration.isTransparentBackground { return }
        if let imageName = configuration.backgroundImageName {
            if let image = LocalImages.uiImage(named: imageName) {
                drawAspectFill(image, in: rect, context: context)
                return
            }
            UIColor(red: 0.969, green: 0.961, blue: 0.941, alpha: 1).setFill()
            context.fill(rect)
            return
        }
        uiColor(hex: configuration.backgroundColorHex).setFill()
        context.fill(rect)
    }

    /// 等比填满画布，避免底图被拉伸或出现留白。
    private static func drawAspectFill(_ image: UIImage,
                                       in rect: CGRect,
                                       context: UIGraphicsImageRendererContext) {
        let imageRatio = image.size.width / max(1, image.size.height)
        let targetRatio = rect.width / max(1, rect.height)
        var drawRect = rect
        if imageRatio > targetRatio {
            let width = rect.height * imageRatio
            drawRect = CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
        } else {
            let height = rect.width / max(1, imageRatio)
            drawRect = CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        context.cgContext.saveGState()
        context.cgContext.addRect(rect)
        context.cgContext.clip()
        image.draw(in: drawRect)
        context.cgContext.restoreGState()
    }

    /// 聚合方案：拍立得白边卡片，带轻微旋转与柔和投影，层层叠加摆出形状。
    private static func drawClusterTile(_ photo: UIImage,
                                        in rect: CGRect,
                                        context: UIGraphicsImageRendererContext,
                                        rotation: CGFloat) {
        let cg = context.cgContext
        cg.saveGState()
        cg.translateBy(x: rect.midX, y: rect.midY)
        cg.rotate(by: rotation)
        let card = CGRect(x: -rect.width / 2, y: -rect.height / 2,
                          width: rect.width, height: rect.height)

        // 柔和投影，让叠放层次更清晰。
        cg.saveGState()
        cg.setShadow(offset: CGSize(width: 0, height: max(1, rect.height * 0.012)),
                     blur: max(3, rect.width * 0.04),
                     color: UIColor.black.withAlphaComponent(0.16).cgColor)
        UIColor.white.setFill()
        cg.fill(card)
        cg.restoreGState()

        UIColor.black.withAlphaComponent(0.07).setStroke()
        cg.setLineWidth(max(0.5, rect.width * 0.003))
        cg.addRect(card)
        cg.strokePath()

        // 上/左/右窄白边，下方留宽白边，形成拍立得相纸比例。
        let sidePad = rect.width * 0.055
        let topPad = rect.height * 0.045
        let bottomPad = rect.height * 0.175
        let photoRect = CGRect(x: card.minX + sidePad,
                               y: card.minY + topPad,
                               width: card.width - sidePad * 2,
                               height: card.height - topPad - bottomPad)
        drawAspectFill(photo, in: photoRect, context: context)
        cg.restoreGState()
    }

    /// 按作品种子与卡片序号生成固定小角度旋转（±3.7°），保证预览与导出一致。
    private static func clusterRotation(seed: String, index: Int) -> CGFloat {
        var random = SeededRandom(seed: "\(seed)|polaroid|\(index)")
        return CGFloat(random.unit() * 0.13 - 0.065)
    }

    // MARK: - 照片与槽位分配

    private static func assignPhotos(count: Int,
                                     to slotCount: Int,
                                     mode: PhotoAssignmentMode,
                                     seed: String) -> [Int] {
        guard count > 0 else { return [] }
        var random = SeededRandom(seed: seed.isEmpty ? "YourShape" : seed)

        switch mode {
        case .sequential:
            return (0..<slotCount).map { $0 % count }
        case .shuffled:
            var order = Array(0..<count)
            random.shuffle(&order)
            return (0..<slotCount).map { order[$0 % count] }
        case .balanced:
            var result: [Int] = []
            var order = Array(0..<count)
            random.shuffle(&order)
            while result.count < slotCount {
                result.append(contentsOf: order)
                random.shuffle(&order)
            }
            return deduplicateAdjacent(Array(result.prefix(slotCount)), count: count)
        }
    }

    /// 照片允许重复，但尽量避免相邻两块出现同一张，画面更自然。
    private static func deduplicateAdjacent(_ indices: [Int], count: Int) -> [Int] {
        guard count > 1 else { return indices }
        var result = indices
        for i in 1..<result.count {
            guard result[i] == result[i - 1] else { continue }
            let next = i + 1 < result.count ? result[i + 1] : -1
            if let swap = (i + 1..<result.count).first(where: {
                result[$0] != result[i - 1] && result[$0] != next
            }) {
                result.swapAt(i, swap)
            }
        }
        return result
    }

    private static func normalizeOrientation(_ image: UIImage) -> UIImage {
        guard image.imageOrientation != .up else { return image }
        let renderer = UIGraphicsImageRenderer(size: image.size)
        return renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: image.size))
        }
    }

    /// 等比居中裁成正方形，不做形状轮廓裁切。
    private static func centerCroppedSquare(_ image: UIImage) -> UIImage {
        let width = image.size.width, height = image.size.height
        let side = min(width, height)
        guard side > 0 else { return image }
        let crop = CGRect(x: (width - side) / 2, y: (height - side) / 2,
                          width: side, height: side)
        guard let cgImage = image.cgImage?.cropping(to: crop) else { return image }
        return UIImage(cgImage: cgImage)
    }

    private static func uiColor(hex: String) -> UIColor {
        let cleaned = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        var value: UInt64 = 0
        Scanner(string: cleaned).scanHexInt64(&value)
        if cleaned.count == 6 {
            return UIColor(
                red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        }
        return UIColor(red: 0.969, green: 0.961, blue: 0.941, alpha: 1)
    }

    /// 固定种子的轻量伪随机数，保证同一作品在预览、保存、导出时画面一致。
    private struct SeededRandom {
        private var state: UInt64

        init(seed: String) {
            var hash: UInt64 = 14695981039346656037
            for byte in seed.utf8 {
                hash ^= UInt64(byte)
                hash = hash &* 1099511628211
            }
            state = hash == 0 ? 1 : hash
        }

        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state >> 33
        }

        mutating func unit() -> Double {
            Double(next() % 1_000_000) / 1_000_000.0
        }

        mutating func shuffle<T>(_ array: inout [T]) {
            guard array.count > 1 else { return }
            for i in stride(from: array.count - 1, through: 1, by: -1) {
                let j = Int(next() % UInt64(i + 1))
                array.swapAt(i, j)
            }
        }
    }
}
