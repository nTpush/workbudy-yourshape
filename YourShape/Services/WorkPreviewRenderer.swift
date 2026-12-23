import Foundation
import UIKit

/// 生成作品本地预览图（A4 比例 PNG）。
/// 优先使用真实拼图合成结果；无照片时回退到背景与形状轮廓示意，保证旧作品与空草稿也有图可展示。
enum WorkPreviewRenderer {
    static func render(project: Project) -> UIImage {
        if let mosaic = MosaicRenderer.render(project: project) {
            return mosaic
        }
        let width: CGFloat = 600
        let size = CGSize(width: width, height: round(width * MosaicRenderer.a4AspectRatio))
        let format = UIGraphicsImageRendererFormat()
        format.opaque = !project.configuration.isTransparentBackground
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { context in
            let rect = CGRect(origin: .zero, size: size)
            MosaicRenderer.drawBackground(project.configuration, in: rect, context: context)

            drawPhotoGrid(in: context, project: project, canvas: rect)
            drawShape(in: context, project: project, canvas: rect)
        }
    }

    private static func drawPhotoGrid(in context: UIGraphicsImageRendererContext,
                                      project: Project,
                                      canvas: CGRect) {
        let columns = max(3, Int(round(6 * project.configuration.density)))
        let rows = columns + 1
        let cell: CGFloat = 28
        let gap: CGFloat = CGFloat(project.configuration.imageSpacing) + 4
        let gridWidth = CGFloat(columns) * cell + CGFloat(columns - 1) * gap
        let gridHeight = CGFloat(rows) * cell + CGFloat(rows - 1) * gap
        let originX = (canvas.width - gridWidth) / 2
        let originY = (canvas.height - gridHeight) / 2

        let palette: [UIColor] = [
            UIColor(red: 0.71, green: 0.55, blue: 0.47, alpha: 0.85),
            UIColor(red: 0.86, green: 0.78, blue: 0.71, alpha: 0.90),
            UIColor(red: 0.93, green: 0.88, blue: 0.82, alpha: 0.95),
            UIColor(red: 0.62, green: 0.68, blue: 0.59, alpha: 0.80),
            UIColor(red: 0.82, green: 0.72, blue: 0.62, alpha: 0.90)
        ]

        for row in 0..<rows {
            for column in 0..<columns {
                let cellRect = CGRect(
                    x: originX + CGFloat(column) * (cell + gap),
                    y: originY + CGFloat(row) * (cell + gap),
                    width: cell,
                    height: cell
                )
                palette[(row * columns + column) % palette.count].setFill()
                UIBezierPath(roundedRect: cellRect, cornerRadius: 6).fill()
            }
        }
    }

    private static func drawShape(in context: UIGraphicsImageRendererContext,
                                  project: Project,
                                  canvas: CGRect) {
        let scale = project.configuration.overallScale
        let shapeSize: CGFloat = 360 * scale
        let shapeRect = CGRect(
            x: (canvas.width - shapeSize) / 2 + project.configuration.overallOffset.width,
            y: (canvas.height - shapeSize) / 2 + project.configuration.overallOffset.height,
            width: shapeSize,
            height: shapeSize
        )

        let path = shapePath(for: project.shape, in: shapeRect)
        UIColor(red: 0.71, green: 0.55, blue: 0.47, alpha: 0.28).setFill()
        path.fill()
        UIColor.white.withAlphaComponent(0.92).setStroke()
        path.lineWidth = 6
        path.lineJoinStyle = .round
        path.stroke()

        if project.shape.kind == .letter || project.shape.kind == .number {
            let attributes: [NSAttributedString.Key: Any] = [
                .font: UIFont.systemFont(ofSize: shapeSize * 0.52, weight: .semibold),
                .foregroundColor: UIColor(red: 0.71, green: 0.55, blue: 0.47, alpha: 0.95)
            ]
            let text = project.shape.name as NSString
            let textSize = text.size(withAttributes: attributes)
            let textRect = CGRect(
                x: shapeRect.midX - textSize.width / 2,
                y: shapeRect.midY - textSize.height / 2,
                width: textSize.width,
                height: textSize.height
            )
            text.draw(in: textRect, withAttributes: attributes)
        }
    }

    private static func shapePath(for shape: ShapeType, in rect: CGRect) -> UIBezierPath {
        let w = rect.width, h = rect.height, cx = rect.midX, cy = rect.midY
        let path = UIBezierPath()

        switch shape.id {
        case "circle":
            return UIBezierPath(ovalIn: rect)
        case "oval":
            return UIBezierPath(ovalIn: rect.insetBy(dx: w * 0.12, dy: h * 0.02))
        case "square":
            return UIBezierPath(roundedRect: rect, cornerRadius: 24)
        case "heart":
            let top = rect.minY, bottom = rect.maxY
            path.move(to: CGPoint(x: cx, y: bottom))
            path.addCurve(to: CGPoint(x: rect.minX, y: top + h * 0.34),
                          controlPoint1: CGPoint(x: cx - w * 0.10, y: bottom - h * 0.22),
                          controlPoint2: CGPoint(x: rect.minX, y: top + h * 0.62))
            path.addCurve(to: CGPoint(x: cx, y: top + h * 0.28),
                          controlPoint1: CGPoint(x: rect.minX, y: top + h * 0.06),
                          controlPoint2: CGPoint(x: cx - w * 0.24, y: top + h * 0.02))
            path.addCurve(to: CGPoint(x: rect.maxX, y: top + h * 0.34),
                          controlPoint1: CGPoint(x: cx + w * 0.24, y: top + h * 0.02),
                          controlPoint2: CGPoint(x: rect.maxX, y: top + h * 0.06))
            path.addCurve(to: CGPoint(x: cx, y: bottom),
                          controlPoint1: CGPoint(x: rect.maxX, y: top + h * 0.62),
                          controlPoint2: CGPoint(x: cx + w * 0.10, y: bottom - h * 0.22))
            path.close()
            return path
        case "star":
            let outer = min(w, h) / 2, inner = outer * 0.42
            for i in 0..<10 {
                let radius = (i % 2 == 0) ? outer : inner
                let angle = -CGFloat.pi / 2 + CGFloat(i) * CGFloat.pi / 5
                let point = CGPoint(x: cx + cos(angle) * radius, y: cy + sin(angle) * radius)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
            return path
        case "flower":
            let outer = min(w, h) / 2, samples = 120
            for i in 0...samples {
                let t = CGFloat(i) / CGFloat(samples) * CGFloat.pi * 2
                let radius = outer * (0.68 + 0.32 * abs(cos(3 * t)))
                let point = CGPoint(x: cx + cos(t) * radius, y: cy + sin(t) * radius)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
            return path
        default:
            return UIBezierPath(roundedRect: rect.insetBy(dx: w * 0.08, dy: h * 0.08), cornerRadius: 28)
        }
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
}
