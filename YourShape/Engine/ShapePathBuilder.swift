import Foundation
import CoreGraphics
import UIKit

/// 统一构建基础形状路径，供槽位掩码与预览图共用。
/// 字母与数字由字体字形直接栅格化，不走矢量路径。
enum ShapePathBuilder {
    static func path(for shape: ShapeType, in rect: CGRect) -> CGPath? {
        let w = rect.width, h = rect.height, cx = rect.midX, cy = rect.midY
        let path = UIBezierPath()

        switch shape.id {
        case "circle":
            return UIBezierPath(ovalIn: rect).cgPath
        case "oval":
            return UIBezierPath(ovalIn: rect.insetBy(dx: w * 0.12, dy: h * 0.02)).cgPath
        case "square":
            return UIBezierPath(roundedRect: rect, cornerRadius: min(w, h) * 0.07).cgPath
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
            return path.cgPath
        case "star":
            let outer = min(w, h) / 2, inner = outer * 0.42
            for i in 0..<10 {
                let radius = (i % 2 == 0) ? outer : inner
                let angle = -CGFloat.pi / 2 + CGFloat(i) * CGFloat.pi / 5
                let point = CGPoint(x: cx + cos(angle) * radius, y: cy + sin(angle) * radius)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
            return path.cgPath
        case "flower":
            let outer = min(w, h) / 2, samples = 120
            for i in 0...samples {
                let t = CGFloat(i) / CGFloat(samples) * CGFloat.pi * 2
                let radius = outer * (0.68 + 0.32 * abs(cos(3 * t)))
                let point = CGPoint(x: cx + cos(t) * radius, y: cy + sin(t) * radius)
                if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
            }
            path.close()
            return path.cgPath
        default:
            return nil
        }
    }
}
