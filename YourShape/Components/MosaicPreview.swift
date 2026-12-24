import SwiftUI

/// 实时展示真实拼图合成结果；配置、形状或照片变化时统一显示 loading 直到拼接完成。
/// 支持双击某个拼图块替换该张图片；可在重复图片块右上角显示红色闪动脚标。
struct MosaicPreview: View {
    @EnvironmentObject private var appState: AppState

    let project: Project
    var pixelWidth: CGFloat = 900
    var onSlotDoubleTap: ((Int) -> Void)? = nil
    var showsRepetitionMarks: Bool = false

    @State private var rendered: UIImage?
    @State private var slots: [ShapeLayoutEngine.Slot] = []
    @State private var repeatedFlags: [Bool] = []
    @State private var renderedLayoutSignature = ""

    private var canvasSize: CGSize {
        CGSize(width: pixelWidth, height: pixelWidth * MosaicRenderer.a4AspectRatio)
    }

    /// 决定整体布局的签名；只有它变化时才需要显示 loading 并重新排版。
    private var layoutSignature: String {
        let config = project.configuration
        let photos = project.photos.map { "\($0.id.uuidString):\($0.localFileIdentifier ?? ""):\($0.thumbnailIdentifier ?? "")" }
            .joined(separator: "|")
        return "\(project.shape.id)|\(config.density)|\(config.imageSpacing)|" +
               "\(config.overallScale)|\(config.overallOffset.width)|\(config.overallOffset.height)|" +
               "\(config.backgroundColorHex)|\(config.photoAssignmentMode.rawValue)|" +
               "\(config.mosaicScheme.rawValue)|\(config.targetImageCount)|\(photos)"
    }

    private var overrideSignature: String {
        project.configuration.slotPhotoOverrides
            .map { "\($0.key):\($0.value.localFileIdentifier)" }
            .sorted()
            .joined(separator: "|")
    }

    private var signature: String {
        "\(layoutSignature)|\(overrideSignature)"
    }

    var body: some View {
        GeometryReader { geometry in
            let scale = min(geometry.size.width / canvasSize.width,
                            geometry.size.height / canvasSize.height)
            let drawWidth = canvasSize.width * scale
            let drawHeight = canvasSize.height * scale
            let originX = (geometry.size.width - drawWidth) / 2
            let originY = (geometry.size.height - drawHeight) / 2

            ZStack {
                if let rendered {
                    Image(uiImage: rendered)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                } else {
                    VStack(spacing: AppSpacing.small) {
                        ProgressView()
                            .tint(AppColors.accent)
                        Text(appState.copy[.rendering])
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                ForEach(slots, id: \.index) { slot in
                    let width = slot.size.width * scale
                    let height = slot.size.height * scale
                    let centerX = originX + slot.center.x * scale
                    let centerY = originY + slot.center.y * scale
                    let isRepeated = slot.index < repeatedFlags.count && repeatedFlags[slot.index]
                    let dotSize = min(11, max(6, width * 0.24))

                    ZStack(alignment: .topTrailing) {
                        if onSlotDoubleTap != nil {
                            Color.clear
                                .contentShape(Rectangle())
                                .onTapGesture(count: 2) {
                                    onSlotDoubleTap?(slot.index)
                                }
                        }

                        if showsRepetitionMarks && isRepeated {
                            RepeatedSlotDot(size: dotSize)
                                .offset(x: -2, y: 2)
                                .allowsHitTesting(false)
                        }
                    }
                    .frame(width: width, height: height)
                    .position(x: centerX, y: centerY)
                }
            }
        }
        .task(id: signature) {
            let snapshot = project
            let key = signature
            let layoutKey = layoutSignature
            let canvas = canvasSize
            // 仅单块替换时保留当前成品图，不闪 loading、不打断替换模式；布局变化才显示加载。
            let needsLoading = rendered == nil || renderedLayoutSignature != layoutKey
            if needsLoading { rendered = nil }
            // 让 loading 先完成一次布局，再执行合成，避免界面卡顿看不到加载状态。
            try? await Task.sleep(nanoseconds: needsLoading ? 30_000_000 : 0)
            let bounds = CGRect(origin: .zero, size: canvas)
            let layout = ShapeLayoutEngine.slots(for: snapshot.shape,
                                                 density: snapshot.configuration.density,
                                                 photoCount: snapshot.photos.count,
                                                 configuration: snapshot.configuration,
                                                 in: bounds,
                                                 seed: snapshot.id.uuidString)
            let flags = MosaicRenderer.repeatedSlotFlags(for: snapshot)
            let image = await Task.detached(priority: .userInitiated) {
                MosaicRenderer.render(project: snapshot, canvasSize: canvas)
            }.value
            if key == signature {
                slots = layout
                repeatedFlags = flags
                renderedLayoutSignature = layoutKey
                rendered = image
            }
        }
    }
}

/// 重复图片块右上角的红色闪动小脚标。
private struct RepeatedSlotDot: View {
    let size: CGFloat
    @State private var dimmed = false

    var body: some View {
        Circle()
            .fill(Color.red)
            .frame(width: size, height: size)
            .overlay {
                Circle()
                    .stroke(Color.white, lineWidth: 1.2)
            }
            .shadow(color: Color.black.opacity(0.18), radius: 1, y: 0.5)
            .opacity(dimmed ? 0.2 : 1)
            .scaleEffect(dimmed ? 0.78 : 1)
            .animation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true), value: dimmed)
            .onAppear { dimmed = true }
    }
}
