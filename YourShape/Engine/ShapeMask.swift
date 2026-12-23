import Foundation
import CoreGraphics
import CoreText

/// 将任意形状（基础图形 / A-Z / 0-9）栅格化为二值掩码，供槽位采样判定。
/// 仅使用 CoreGraphics / CoreText，可在后台线程安全调用，不依赖 UIKit 绘图上下文。
struct ShapeMask {
    private let size: Int
    private let alpha: [UInt8]

    /// point 为形状外接矩形内的归一化坐标，原点在左上角（UIKit 坐标系）。
    func contains(_ point: CGPoint) -> Bool {
        let px = Int(point.x * CGFloat(size))
        let py = Int(point.y * CGFloat(size))
        guard px >= 0, px < size, py >= 0, py < size else { return false }
        // 上下文已做 y 翻转，像素数组按 UIKit 自上而下顺序存储，直接按行索引。
        return alpha[py * size + px] > 100
    }

    /// 估算形状在包围盒内的面积占比，供网格列数求解使用。
    func fillRatio() -> Double {
        let samples = 40
        var inside = 0
        for row in 0..<samples {
            for column in 0..<samples {
                let point = CGPoint(
                    x: (CGFloat(column) + 0.5) / CGFloat(samples),
                    y: (CGFloat(row) + 0.5) / CGFloat(samples)
                )
                if contains(point) { inside += 1 }
            }
        }
        return Double(inside) / Double(samples * samples)
    }

    private static let cacheLock = NSLock()
    private static var maskCache: [String: ShapeMask] = [:]

    static func make(for shape: ShapeType, pixelSize: Int = 240) -> ShapeMask {
        let key = "\(shape.id)|\(shape.name)|\(pixelSize)"
        cacheLock.lock()
        let cached = maskCache[key]
        cacheLock.unlock()
        if let cached { return cached }

        let side = CGFloat(pixelSize)
        let rect = CGRect(x: 0, y: 0, width: side, height: side)
        let empty = ShapeMask(size: pixelSize, alpha: [UInt8](repeating: 0, count: pixelSize * pixelSize))

        let bytesPerRow = pixelSize * 4
        guard let context = CGContext(
            data: nil,
            width: pixelSize,
            height: pixelSize,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return empty }

        guard let path = path(for: shape, in: rect) else { return empty }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        // 翻转坐标系，使 UIKit 自上而下的路径坐标正确映射到 CoreGraphics 位图。
        context.translateBy(x: 0, y: side)
        context.scaleBy(x: 1, y: -1)
        context.addPath(path)
        context.fillPath()

        guard let data = context.data else { return empty }
        let buffer = data.assumingMemoryBound(to: UInt8.self)
        var alpha = [UInt8](repeating: 0, count: pixelSize * pixelSize)
        for y in 0..<pixelSize {
            for x in 0..<pixelSize {
                alpha[y * pixelSize + x] = buffer[y * bytesPerRow + x * 4 + 3]
            }
        }
        let mask = ShapeMask(size: pixelSize, alpha: alpha)
        cacheLock.lock()
        maskCache[key] = mask
        cacheLock.unlock()
        return mask
    }

    /// 返回形状在指定矩形内的矢量路径（UIKit 自上而下坐标系），供裁剪拼图使用。
    static func path(for shape: ShapeType, in rect: CGRect) -> CGPath? {
        if let path = ShapePathBuilder.path(for: shape, in: rect) {
            return path
        }
        return glyphPath(for: shape.name, in: rect)
    }

    /// 用 CoreText 生成字母/数字字形路径，并转换为 UIKit 自上而下的坐标系。
    private static func glyphPath(for text: String, in rect: CGRect) -> CGPath? {
        guard let base = CTFontCreateUIFontForLanguage(.system, rect.height * 0.80, nil) else { return nil }
        let font = CTFontCreateCopyWithSymbolicTraits(base, 0, nil, .traitBold, .traitBold) ?? base
        let characters = Array(text.utf16)
        guard characters.count == 1 else { return nil }
        var glyph = CGGlyph(0)
        guard CTFontGetGlyphsForCharacters(font, characters, &glyph, 1), glyph != 0,
              let rawPath = CTFontCreatePathForGlyph(font, glyph, nil)
        else { return nil }

        let box = rawPath.boundingBox
        guard box.width > 0, box.height > 0 else { return nil }
        let scale: CGFloat = min(rect.width * 0.86 / box.width, rect.height * 0.80 / box.height)
        // 变换按「先居中、再缩放翻转、最后平移到目标矩形」的顺序组合。
        var transform = CGAffineTransform(translationX: -box.midX, y: -box.midY)
            .concatenating(CGAffineTransform(scaleX: scale, y: -scale))
            .concatenating(CGAffineTransform(translationX: rect.midX, y: rect.midY))
        return rawPath.copy(using: &transform)
    }

    private init(size: Int, alpha: [UInt8]) {
        self.size = size
        self.alpha = alpha
    }
}
