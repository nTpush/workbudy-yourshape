import SwiftUI

/// 形状选择卡片：统一展示形状轮廓、名称与选中态。
struct ShapeCard: View {
    let shape: ShapeType
    var name: String? = nil
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button {
            if !isSelected { HapticFeedback.selection() }
            action()
        } label: {
            VStack(spacing: AppSpacing.small) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                        .fill(isSelected ? AppColors.accent.opacity(0.14) : AppColors.surface)
                        .overlay {
                            RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                                .stroke(isSelected ? AppColors.accent : AppColors.divider,
                                        lineWidth: isSelected ? 1.5 : 1)
                        }
                        .frame(height: 70)

                    ShapeGlyphView(shape: shape)
                        .frame(width: 40, height: 40)
                        .foregroundStyle(isSelected ? AppColors.accent : AppColors.secondaryText)
                }

                Text(name ?? shape.name)
                    .font(AppTypography.caption())
                    .foregroundStyle(isSelected ? AppColors.primaryText : AppColors.secondaryText)
                    .lineLimit(1)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name ?? shape.name)
        .accessibilityAddTraits(isSelected ? [.isSelected] : [])
    }
}

/// 第一阶段仅用矢量轮廓示意形状；第二阶段由 ShapeLayoutEngine 提供真实路径。
struct ShapeGlyphView: View {
    let shape: ShapeType

    var body: some View {
        switch shape.kind {
        case .letter, .number:
            Text(shape.name)
                .font(.system(size: 26, weight: .semibold, design: .serif))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                        .stroke(style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                )
        case .basic, .decorative:
            ShapeSilhouette(shapeID: shape.id)
                .fill(style: FillStyle(eoFill: true, antialiased: true))
        }
    }
}

private struct ShapeSilhouette: Shape {
    let shapeID: String

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        switch shapeID {
        case "circle":
            path.addEllipse(in: rect)
        case "square":
            path.addRoundedRect(in: rect, cornerSize: CGSize(width: 6, height: 6))
        case "oval":
            path.addEllipse(in: rect.insetBy(dx: w * 0.12, dy: h * 0.02))
        case "heart":
            // SwiftUI 路径坐标 y 向下增大：minY 是上缘，maxY 是下缘。
            // 从底部尖点出发，先画左半侧，再画右半侧，保证爱心正向（双瓣在上、尖角在下）。
            let top = rect.minY, bottom = rect.maxY, cx = rect.midX
            path.move(to: CGPoint(x: cx, y: bottom))
            path.addCurve(to: CGPoint(x: rect.minX, y: top + h * 0.34),
                          control1: CGPoint(x: cx - w * 0.10, y: bottom - h * 0.22),
                          control2: CGPoint(x: rect.minX, y: top + h * 0.62))
            path.addCurve(to: CGPoint(x: cx, y: top + h * 0.28),
                          control1: CGPoint(x: rect.minX, y: top + h * 0.06),
                          control2: CGPoint(x: cx - w * 0.24, y: top + h * 0.02))
            path.addCurve(to: CGPoint(x: rect.maxX, y: top + h * 0.34),
                          control1: CGPoint(x: cx + w * 0.24, y: top + h * 0.02),
                          control2: CGPoint(x: rect.maxX, y: top + h * 0.06))
            path.addCurve(to: CGPoint(x: cx, y: bottom),
                          control1: CGPoint(x: rect.maxX, y: top + h * 0.62),
                          control2: CGPoint(x: cx + w * 0.10, y: bottom - h * 0.22))
            path.closeSubpath()
        case "star":
            let cx = rect.midX, cy = rect.midY
            let outer = min(w, h) / 2, inner = outer * 0.42
            for i in 0..<10 {
                let r = (i % 2 == 0) ? outer : inner
                let angle = -CGFloat.pi / 2 + CGFloat(i) * CGFloat.pi / 5
                let pt = CGPoint(x: cx + cos(angle) * r, y: cy + sin(angle) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
        case "flower":
            let cx = rect.midX, cy = rect.midY, outer = min(w, h) / 2
            let samples = 120
            for i in 0...samples {
                let t = CGFloat(i) / CGFloat(samples) * CGFloat.pi * 2
                let r = outer * (0.68 + 0.32 * abs(cos(3 * t)))
                let pt = CGPoint(x: cx + cos(t) * r, y: cy + sin(t) * r)
                if i == 0 { path.move(to: pt) } else { path.addLine(to: pt) }
            }
            path.closeSubpath()
        default:
            path.addEllipse(in: rect)
        }
        return path
    }
}
