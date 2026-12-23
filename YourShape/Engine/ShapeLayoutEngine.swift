import Foundation
import CoreGraphics

/// 根据形状、密度与配置计算照片槽位布局。
/// - 默认方案：形状边缘不裁块，只保留完整正方形块，内部大块、轮廓附近自动细分成小块。
/// - 聚合方案：在形状内随机散布方形照片，带抖动与最小间距约束，彼此叠加摆出造型。
/// - 裁剪方案：均匀铺满网格，由渲染阶段按形状矢量路径裁切边缘。
enum ShapeLayoutEngine {
    struct Slot {
        let center: CGPoint
        let size: CGSize
        let index: Int
    }

    /// 间距与整体偏移按 300pt 参考画布记录，保证预览与高清导出视觉一致。
    private static let referenceCanvasWidth: CGFloat = 300

    static func shapeRect(for configuration: EditorConfiguration, in bounds: CGRect) -> CGRect {
        let factor = bounds.width / referenceCanvasWidth
        let side = min(bounds.width, bounds.height) * 0.86 * configuration.overallScale
        let offset = CGSize(
            width: configuration.overallOffset.width * factor,
            height: configuration.overallOffset.height * factor
        )
        return CGRect(
            x: bounds.midX - side / 2 + offset.width,
            y: bounds.midY - side / 2 + offset.height,
            width: side,
            height: side
        )
    }

    private static let optimalCountLock = NSLock()
    private static var optimalCountCache: [String: Int] = [:]
    private static let slotsLock = NSLock()
    private static var slotsCache: [String: [Slot]] = [:]
    private static let slotsCacheLimit = 120

    /// 最少图片数量下仍能还原轮廓细节的最佳张数。
    /// 从粗到细尝试「内部大块 + 轮廓细分」布局，按形状掩码统计交并比（IoU），
    /// 取第一个达到轮廓保真阈值的最小槽位数；结果按形状缓存。
    static func optimalImageCount(for shape: ShapeType) -> Int {
        optimalCountLock.lock()
        if let cached = optimalCountCache[shape.id] {
            optimalCountLock.unlock()
            return cached
        }
        optimalCountLock.unlock()

        let mask = ShapeMask.make(for: shape)
        let normalized = CGRect(x: 0, y: 0, width: 1, height: 1)
        let samples = 48
        var shapePixels = [Bool](repeating: false, count: samples * samples)
        var shapeArea = 0
        for row in 0..<samples {
            for column in 0..<samples {
                let inside = mask.contains(CGPoint(
                    x: (Double(column) + 0.5) / Double(samples),
                    y: (Double(row) + 0.5) / Double(samples)
                ))
                shapePixels[row * samples + column] = inside
                if inside { shapeArea += 1 }
            }
        }

        var minimum = 24
        if shapeArea > 0 {
            var candidates: [(count: Int, iou: Double)] = []
            for columns in 5...16 {
                let cell = normalized.width / CGFloat(columns)
                let slots = adaptiveSlots(columns: columns,
                                          cell: cell,
                                          spacing: 0,
                                          shapeRect: normalized,
                                          mask: mask)
                guard !slots.isEmpty else { continue }
                var covered = 0
                var intersection = 0
                for row in 0..<samples {
                    for column in 0..<samples {
                        let x = (Double(column) + 0.5) / Double(samples)
                        let y = (Double(row) + 0.5) / Double(samples)
                        var hit = false
                        for slot in slots {
                            if abs(x - Double(slot.center.x)) <= Double(slot.size.width) / 2 &&
                                abs(y - Double(slot.center.y)) <= Double(slot.size.height) / 2 {
                                hit = true
                                break
                            }
                        }
                        if hit {
                            covered += 1
                            if shapePixels[row * samples + column] { intersection += 1 }
                        }
                    }
                }
                let iou = Double(intersection) / Double(covered + shapeArea - intersection)
                candidates.append((slots.count, iou))
            }
            // 先找达到 0.82 保真度的最少张数；细长字形若难以达到，取「不超过 48 张时的最佳贴合度 - 0.03」作为拐点。
            let bestAchievable = candidates.filter { $0.count <= 48 }.map(\.iou).max() ?? 0
            let threshold = min(0.82, bestAchievable - 0.03)
            minimum = candidates.first(where: { $0.iou >= threshold })?.count ?? 30
        }
        minimum = max(8, min(60, minimum))
        optimalCountLock.lock()
        optimalCountCache[shape.id] = minimum
        optimalCountLock.unlock()
        return minimum
    }

    static func slots(for shape: ShapeType,
                      density: Double,
                      photoCount: Int,
                      configuration: EditorConfiguration,
                      in bounds: CGRect,
                      seed: String = "") -> [Slot] {
        _ = photoCount // 布局由形状与配置决定，照片张数不影响槽位计算。
        let clampedDensity = min(1.0, max(0.2, density))
        // 布局只依赖几何参数与随机种子，与照片数量、背景、单块替换无关；缓存可避免预览/提醒/导出重复求解。
        let key = "\(shape.id)|\(clampedDensity)|\(configuration.imageSpacing)|\(configuration.overallScale)|" +
            "\(configuration.overallOffset.width),\(configuration.overallOffset.height)|" +
            "\(configuration.mosaicScheme.rawValue)|\(configuration.targetImageCount)|" +
            "\(bounds.origin.x),\(bounds.origin.y),\(bounds.width),\(bounds.height)|\(seed)"
        slotsLock.lock()
        let cached = slotsCache[key]
        slotsLock.unlock()
        if let cached { return cached }

        let mask = ShapeMask.make(for: shape)
        let factor = bounds.width / referenceCanvasWidth
        let shapeRect = self.shapeRect(for: configuration, in: bounds)
        let spacing = max(0, configuration.imageSpacing * factor)
        // 自动模式以形状最佳张数为准；密度仅在此基础上小幅微调（默认 0.6 时恰好等于最佳值）。
        let densityFactor = 0.75 + clampedDensity * 0.42
        let targetSlots = configuration.targetImageCount > 0
            ? configuration.targetImageCount
            : max(12, Int(round(Double(optimalImageCount(for: shape)) * densityFactor)))
        let fill = max(0.18, mask.fillRatio())

        var random = ClusterRandom(seed: "\(configuration.mosaicScheme.rawValue)|\(shape.id)|\(seed)")
        let result: [Slot]
        switch configuration.mosaicScheme {
        case .default:
            result = defaultSlots(targetSlots: targetSlots,
                                  fill: fill,
                                  spacing: spacing,
                                  shapeRect: shapeRect,
                                  mask: mask,
                                  random: &random)
        case .clip:
            result = clipSlots(targetSlots: targetSlots,
                               fill: fill,
                               spacing: spacing,
                               shapeRect: shapeRect,
                               mask: mask,
                               random: &random)
        case .cluster:
            result = clusterSlots(targetSlots: targetSlots,
                                  fill: fill,
                                  shapeRect: shapeRect,
                                  mask: mask,
                                  seed: "\(shape.id)|\(seed)",
                                  random: &random)
        }
        let finalSlots = result.isEmpty ? [Slot(
            center: CGPoint(x: shapeRect.midX, y: shapeRect.midY),
            size: CGSize(width: shapeRect.width * 0.28, height: shapeRect.width * 0.28),
            index: 0
        )] : result
        slotsLock.lock()
        if slotsCache.count >= slotsCacheLimit { slotsCache.removeAll() }
        slotsCache[key] = finalSlots
        slotsLock.unlock()
        return finalSlots
    }

    /// 兼容按模板标识查询的调用方式。
    static func slots(for templateIdentifier: String, density: Double, in bounds: CGRect) -> [Slot] {
        let shape = ShapeType.supportedShapes.first { $0.templateIdentifier == templateIdentifier } ?? .heart
        return slots(for: shape,
                     density: density,
                     photoCount: 12,
                     configuration: .default,
                     in: bounds)
    }

    // MARK: - 默认：完整方块，不裁边缘

    private static func defaultSlots(targetSlots: Int,
                                     fill: Double,
                                     spacing: CGFloat,
                                     shapeRect: CGRect,
                                     mask: ShapeMask,
                                     random: inout ClusterRandom) -> [Slot] {
        let centerColumns = Int(round(sqrt(Double(targetSlots) / fill)))
        let lower = max(3, centerColumns - 6)
        let upper = min(32, max(lower, centerColumns + 3))
        var best: [Slot] = []
        var bestScore = Double.infinity
        for columns in lower...upper {
            let cell = shapeRect.width / CGFloat(columns)
            let gap = min(spacing, cell * 0.10)
            let candidates = adaptiveSlots(columns: columns,
                                           cell: cell,
                                           spacing: gap,
                                           shapeRect: shapeRect,
                                           mask: mask)
            let overshoot = max(0, candidates.count - targetSlots)
            let score = Double(abs(candidates.count - targetSlots)) + Double(overshoot) * 0.6
            if score < bestScore || (score == bestScore && candidates.count > best.count) {
                bestScore = score
                best = candidates
            }
        }
        return best.map { slot in
            let side = max(1, slot.size.width * (0.78 + random.unit() * 0.30))
            return Slot(center: slot.center,
                        size: CGSize(width: side, height: side),
                        index: slot.index)
        }
    }

    /// 内部满格用大块，轮廓穿越的格子细分为 2×2 小块，保证爱心凹口、尖角等细节清晰。
    private static func adaptiveSlots(columns: Int,
                                      cell: CGFloat,
                                      spacing: CGFloat = 0,
                                      shapeRect: CGRect,
                                      mask: ShapeMask) -> [Slot] {
        var slots: [Slot] = []

        func addSlot(rect: CGRect, size: CGFloat) {
            let drawSize = max(0.001, size - spacing)
            slots.append(Slot(
                center: CGPoint(x: rect.midX, y: rect.midY),
                size: CGSize(width: drawSize, height: drawSize),
                index: slots.count
            ))
        }

        for row in 0..<columns {
            for column in 0..<columns {
                let cellRect = CGRect(
                    x: shapeRect.minX + CGFloat(column) * cell,
                    y: shapeRect.minY + CGFloat(row) * cell,
                    width: cell,
                    height: cell
                )
                let coverage = sampleCoverage(in: cellRect, shapeRect: shapeRect, mask: mask)
                if coverage == 0 { continue }
                if coverage == 9 {
                    addSlot(rect: cellRect, size: cell)
                    continue
                }
                let half = cell / 2
                for subRow in 0..<2 {
                    for subColumn in 0..<2 {
                        let subRect = CGRect(
                            x: cellRect.minX + CGFloat(subColumn) * half,
                            y: cellRect.minY + CGFloat(subRow) * half,
                            width: half,
                            height: half
                        )
                        if sampleCoverage(in: subRect, shapeRect: shapeRect, mask: mask) >= 5 {
                            addSlot(rect: subRect, size: half)
                        }
                    }
                }
            }
        }
        return slots
    }

    // MARK: - 裁剪：均匀网格，边缘由形状路径裁切

    private static func clipSlots(targetSlots: Int,
                                  fill: Double,
                                  spacing: CGFloat,
                                  shapeRect: CGRect,
                                  mask: ShapeMask,
                                  random: inout ClusterRandom) -> [Slot] {
        let centerColumns = Int(round(sqrt(Double(targetSlots) / fill)))
        let lower = max(3, centerColumns - 3)
        let upper = min(32, max(lower, centerColumns + 3))
        var best: [Slot] = []
        var bestScore = Int.max
        for columns in lower...upper {
            let cell = shapeRect.width / CGFloat(columns)
            let gap = min(spacing, cell * 0.12)
            var slots: [Slot] = []
            for row in 0..<columns {
                for column in 0..<columns {
                    let nx = (Double(column) + 0.5) / Double(columns)
                    let ny = (Double(row) + 0.5) / Double(columns)
                    // 覆盖形状外一圈，确保裁剪后边缘不留空白。
                    let point = CGPoint(x: nx, y: ny)
                    let margin = 0.6 / Double(columns)
                    guard nx >= -margin, nx <= 1 + margin, ny >= -margin, ny <= 1 + margin else { continue }
                    if !mask.contains(point) && !nearShape(point, mask: mask, radius: margin) { continue }
                    let center = CGPoint(x: shapeRect.minX + CGFloat(nx) * shapeRect.width,
                                         y: shapeRect.minY + CGFloat(ny) * shapeRect.height)
                    let side = max(1, cell - gap)
                    slots.append(Slot(center: center,
                                      size: CGSize(width: side, height: side),
                                      index: slots.count))
                }
            }
            let score = abs(slots.count - targetSlots)
            if score < bestScore || (score == bestScore && slots.count > best.count) {
                bestScore = score
                best = slots
            }
        }
        return best.map { slot in
            let side = max(1, slot.size.width * (0.80 + random.unit() * 0.26))
            return Slot(center: slot.center,
                        size: CGSize(width: side, height: side),
                        index: slot.index)
        }
    }

    /// 判断点是否在形状附近（用于裁剪模式包含边缘一圈的格子）。
    private static func nearShape(_ point: CGPoint, mask: ShapeMask, radius: Double) -> Bool {
        let steps = [-1, 0, 1]
        for dy in steps {
            for dx in steps {
                let sample = CGPoint(x: point.x + CGFloat(dx) * radius,
                                     y: point.y + CGFloat(dy) * radius)
                if mask.contains(sample) { return true }
            }
        }
        return false
    }

    // MARK: - 聚合：拍立得卡片沿形状均匀叠加，轮廓贴合

    private struct ClusterCandidate {
        let point: CGPoint
        /// 到形状外的最小归一化距离，用于凹口与尖角处自动缩小卡片。
        let clearance: Double
        let noise: Double
    }

    private static func clusterSlots(targetSlots: Int,
                                     fill: Double,
                                     shapeRect: CGRect,
                                     mask: ShapeMask,
                                     seed: String,
                                     random: inout ClusterRandom) -> [Slot] {
        let columns = max(4, min(34, Int(round(sqrt(Double(targetSlots) / max(0.15, fill)))) + 2))
        let cell = shapeRect.width / CGFloat(columns)
        let grid = max(36, columns * 3)
        let step = 1.0 / Double(grid)

        // 1. 在形状内密采样候选点，并计算每个点到轮廓的安全距离。
        var candidates: [ClusterCandidate] = []
        for row in 0..<grid {
            for column in 0..<grid {
                let nx = (Double(column) + 0.5 + (random.unit() - 0.5) * 0.85) * step
                let ny = (Double(row) + 0.5 + (random.unit() - 0.5) * 0.85) * step
                guard nx >= 0, nx <= 1, ny >= 0, ny <= 1 else { continue }
                let point = CGPoint(x: nx, y: ny)
                guard mask.contains(point) else { continue }
                candidates.append(ClusterCandidate(point: point,
                                                   clearance: boundaryClearance(of: point, mask: mask),
                                                   noise: random.unit()))
            }
        }
        guard !candidates.isEmpty else { return [] }

        // 2. 最远点采样：均匀覆盖双弧、凹口两侧与底部尖角，带随机扰动避免机械感。
        var picked: [ClusterCandidate] = [candidates.remove(at: Int(random.unit() * Double(candidates.count)) % candidates.count)]
        let minDistance = cell * 0.62 / shapeRect.width
        while picked.count < targetSlots && !candidates.isEmpty {
            var bestIndex = -1
            var bestScore = -Double.infinity
            for (index, candidate) in candidates.enumerated() {
                var nearest = Double.infinity
                for chosen in picked {
                    let distance = hypot(candidate.point.x - chosen.point.x,
                                         candidate.point.y - chosen.point.y)
                    if distance < nearest { nearest = distance }
                }
                if nearest < minDistance * 0.55 { continue }
                // 略微偏好离轮廓不太近的点，避免大卡片把凹口填平。
                let edgeWeight = 0.72 + 0.55 * min(1.0, candidate.clearance / 0.07)
                let score = nearest * edgeWeight + candidate.noise * step * 0.8
                if score > bestScore {
                    bestScore = score
                    bestIndex = index
                }
            }
            if bestIndex < 0 { break }
            picked.append(candidates.remove(at: bestIndex))
        }
        while picked.count < targetSlots && !candidates.isEmpty {
            let index = Int(random.unit() * Double(candidates.count)) % candidates.count
            picked.append(candidates.remove(at: index))
        }

        // 3. 按安全距离决定卡片尺寸：凹口/尖角缩小，内部可大块叠加。
        let baseSide = cell * 1.58
        var slots = picked.map { candidate -> Slot in
            let desired = baseSide * (0.86 + random.unit() * 0.30)
            let maxSide = candidate.clearance * shapeRect.width * 2.1 + cell * 0.52
            let side = max(cell * 0.55, min(desired, maxSide))
            return Slot(center: CGPoint(x: shapeRect.minX + candidate.point.x * shapeRect.width,
                                        y: shapeRect.minY + candidate.point.y * shapeRect.height),
                        size: CGSize(width: side * 0.82, height: side),
                        index: 0)
        }
        // 大卡片（内部）先画，小卡片（轮廓）后画，让凹口和尖角保持清晰。
        slots.sort {
            $0.size.width * $0.size.height > $1.size.width * $1.size.height
        }
        return slots.enumerated().map { offset, slot in
            Slot(center: slot.center, size: slot.size, index: offset)
        }
    }

    /// 沿八个方向步进采样，估算点到形状轮廓的最小归一化距离。
    private static func boundaryClearance(of point: CGPoint, mask: ShapeMask) -> Double {
        let directions: [(Double, Double)] = [
            (1, 0), (-1, 0), (0, 1), (0, -1),
            (0.707, 0.707), (-0.707, 0.707), (0.707, -0.707), (-0.707, -0.707)
        ]
        let step = 0.012
        var minimum = 0.25
        for (dx, dy) in directions {
            for index in 1...20 {
                let x = point.x + CGFloat(dx * step * Double(index))
                let y = point.y + CGFloat(dy * step * Double(index))
                if x < 0 || x > 1 || y < 0 || y > 1 || !mask.contains(CGPoint(x: x, y: y)) {
                    minimum = min(minimum, step * Double(index))
                    break
                }
            }
        }
        return minimum
    }

    /// 固定种子的轻量伪随机数，保证同一作品在预览、重复提醒与导出时分布一致。
    private struct ClusterRandom {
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
            return state >> 11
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

    // MARK: - 采样

    /// 对矩形做 3×3 采样，返回落在形状内的采样点数（0~9）。
    private static func sampleCoverage(in rect: CGRect, shapeRect: CGRect, mask: ShapeMask) -> Int {
        let side = shapeRect.width
        guard side > 0 else { return 0 }
        var hits = 0
        for row in 0..<3 {
            for column in 0..<3 {
                let point = CGPoint(
                    x: (rect.minX + rect.width * (CGFloat(column) + 0.5) / 3 - shapeRect.minX) / side,
                    y: (rect.minY + rect.height * (CGFloat(row) + 0.5) / 3 - shapeRect.minY) / side
                )
                if mask.contains(point) { hits += 1 }
            }
        }
        return hits
    }
}
