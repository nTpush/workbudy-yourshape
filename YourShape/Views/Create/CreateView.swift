import SwiftUI

/// 02 创作设置：照片入口、缩略图、形状选择、密度设置与生成入口。
struct CreateView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    /// 由案例路由传入的初始形状；为 nil 时表示底部导航的创作根页面。
    var initialShape: ShapeType? = nil

    private enum ShapeGroup: String, CaseIterable, Identifiable {
        case basic, alphabet, digits
        var id: String { rawValue }

        func title(_ copy: AppCopy) -> String {
            switch self {
            case .basic: return copy[.groupBasic]
            case .alphabet: return copy[.groupAlphabet]
            case .digits: return copy[.groupDigits]
            }
        }
    }

    @State private var shapeGroup: ShapeGroup = .basic
    @State private var showsPhotoPicker = false
    @State private var showsPhotoCountAlert = false

    private var copy: AppCopy { appState.copy }

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.section) {
                    VStack(alignment: .leading, spacing: AppSpacing.normal) {
                        Text(copy[.createTitle])
                            .font(AppTypography.pageTitle())
                            .foregroundStyle(AppColors.primaryText)
                        Text(copy.format(.currentShape,
                                         appState.selectedShape.localizedName(appState.language)))
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    .padding(.top, AppSpacing.normal)

                    // 照片选择入口
                    VStack(alignment: .leading, spacing: AppSpacing.cardInner) {
                        SecondaryButton(title: copy[.choosePhotos],
                                        systemImage: "photo.on.rectangle",
                                        isDisabled: appState.selectedPhotos.count >= AppState.maxPhotos) {
                            // UI 测试无法操作系统相册，注入演示照片以验证页面流转。
                            if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
                                appState.addPlaceholderPhotos(count: AppState.minPhotos)
                            } else {
                                showsPhotoPicker = true
                            }
                        }
                        Text(copy.format(.photoCountRule, AppState.minPhotos, AppState.maxPhotos))
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)

                        HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
                            Text(copy[.selectedPhotos])
                                .font(AppTypography.cardTitle())
                                .foregroundStyle(AppColors.primaryText)
                            Spacer()
                            Text(copy.format(.photoCount, appState.selectedPhotos.count))
                                .font(AppTypography.caption())
                                .foregroundStyle(AppColors.accent)
                        }

                        if appState.selectedPhotos.isEmpty {
                            EmptyStateView(symbol: "photo.stack", title: copy[.noPhotoSelected],
                                           message: copy[.noPhotoMessage])
                                .appCardStyle()
                        } else {
                            LazyVGrid(
                                columns: Array(repeating: GridItem(.fixed(PhotoCard.preferredSide()),
                                                                   spacing: AppSpacing.small),
                                               count: 4),
                                spacing: AppSpacing.small
                            ) {
                                ForEach(appState.selectedPhotos) { photo in
                                    PhotoCard(photo: photo, side: PhotoCard.preferredSide()) { id in
                                        appState.removePhoto(id: id)
                                    }
                                }
                            }
                        }
                    }

                    // 形状选择
                    VStack(alignment: .leading, spacing: AppSpacing.cardInner) {
                        SectionHeader(title: copy[.chooseShape], subtitle: copy[.chooseShapeSubtitle])
                        Picker(copy[.chooseShape], selection: $shapeGroup) {
                            ForEach(ShapeGroup.allCases) { Text($0.title(copy)).tag($0) }
                        }
                        .pickerStyle(.segmented)

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.small),
                                                 count: 4),
                                  spacing: AppSpacing.cardInner) {
                            ForEach(shapes(for: shapeGroup)) { shape in
                                ShapeCard(shape: shape,
                                          name: shape.localizedName(appState.language),
                                          isSelected: appState.selectedShape.id == shape.id) {
                                    appState.updateShape(shape)
                                }
                            }
                        }
                    }

                    // 拼图密度设置：卡片内留白与标题/滑块/说明的上下间距统一收紧
                    VStack(alignment: .leading, spacing: AppSpacing.small) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(copy[.mosaicDensity])
                                .font(AppTypography.cardTitle())
                                .foregroundStyle(AppColors.primaryText)
                            Spacer()
                            Text("\(Int((appState.editorConfiguration.density * 100).rounded()))%")
                                .font(AppTypography.body())
                                .foregroundStyle(AppColors.accent)
                        }
                        Slider(
                            value: Binding(
                                get: { appState.editorConfiguration.density },
                                set: { appState.updateDensity($0) }
                            ),
                            in: 0.2...1.0,
                            step: 0.05
                        )
                        .tint(AppColors.accent)
                        .padding(.horizontal, AppSpacing.tight)
                        .padding(.vertical, AppSpacing.tight)
                    }
                    .padding(AppSpacing.cardInner)
                    .appCardStyle()
                }
                .appPagePadding()
            }
            .frame(maxHeight: .infinity)
            footer
        }
        .background(AppColors.background)
        .navigationTitle(copy[.createTitle])
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showsPhotoPicker) {
            PhotoPicker(selectionLimit: AppState.maxPhotos - appState.selectedPhotos.count) { results in
                appState.importPhotos(from: results)
            }
        }
        .alert(copy.format(.photoCountWarning, AppState.minPhotos), isPresented: $showsPhotoCountAlert) {
            Button(copy[.close], role: .cancel) {}
        }
        .task(id: initialShape?.id) {
            // 仅消费一次路由携带的形状参数，返回本页时不会重置用户后续选择。
            if let initialShape, let template = appState.consumePendingShapeTemplate(),
               template.id == initialShape.id {
                appState.updateShape(template)
                shapeGroup = group(for: template)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(AppColors.divider)
                .frame(height: 1)
            PrimaryButton(title: copy[.generateMosaic]) {
                guard appState.selectedPhotos.count >= AppState.minPhotos else {
                    showsPhotoCountAlert = true
                    return
                }
                appState.resetEditorConfigurationForNewMosaic()
                appState.setStep(.editor)
                router.openEditor(projectID: appState.currentDraft.id)
            }
            .padding(.horizontal, AppSpacing.pageHorizontal)
            .padding(.vertical, AppSpacing.cardInner)
        }
        .background(AppColors.background)
    }

    private func shapes(for group: ShapeGroup) -> [ShapeType] {
        switch group {
        case .basic: return ShapeType.basicShapes + [.flower]
        case .alphabet: return ShapeType.letters
        case .digits: return ShapeType.digits
        }
    }

    private func group(for shape: ShapeType) -> ShapeGroup {
        switch shape.category {
        case .alphabet: return .alphabet
        case .digits: return .digits
        case .classic, .decorative: return .basic
        }
    }
}
