import SwiftUI

/// 03 拼图编辑：真实拼图预览、重复照片提醒与双击单块替换、可交互的配置入口。
struct EditorView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    let projectID: UUID
    @State private var activeSheet: EditorSheet? = nil
    @State private var showsPhotoPicker = false
    @State private var slotPickerRequest: SlotPickerRequest? = nil
    @State private var acceptedRepetition = false

    private enum EditorSheet: String, Identifiable {
        case spacing
        case scale
        var id: String { rawValue }
    }

    /// 每次双击拼图块都创建一个全新的请求，确保照片选择器拿到正确的槽位索引。
    private struct SlotPickerRequest: Identifiable {
        let id = UUID()
        let slotIndex: Int
    }

    private var copy: AppCopy { appState.copy }
    private var fromGallery: Bool { router.selectedTab == .gallery }

    private var project: Project {
        appState.project(for: projectID) ?? appState.currentDraft
    }

    private var repetition: (slots: Int, photos: Int, repeated: Int) {
        MosaicRenderer.repetitionInfo(for: project)
    }

    private var shouldShowRepetitionNotice: Bool {
        repetition.repeated > 0 && !acceptedRepetition
    }

    /// 「替换单张」入口默认定位到第一张带红点的重复图片。
    private var firstRepeatedSlotIndex: Int? {
        MosaicRenderer.repeatedSlotFlags(for: project).firstIndex(where: { $0 })
    }

    private var assignmentMode: Binding<PhotoAssignmentMode> {
        Binding(
            get: { project.configuration.photoAssignmentMode },
            set: { mode in
                HapticFeedback.selection()
                appState.updatePhotoAssignmentMode(mode)
            }
        )
    }

    private var schemeBinding: Binding<MosaicScheme> {
        Binding(
            get: { project.configuration.mosaicScheme },
            set: { scheme in
                HapticFeedback.selection()
                appState.updateMosaicScheme(scheme)
            }
        )
    }

    private var optimalImageCount: Int {
        ShapeLayoutEngine.optimalImageCount(for: project.shape)
    }

    private var effectiveImageCount: Int {
        project.configuration.targetImageCount > 0
            ? project.configuration.targetImageCount
            : optimalImageCount
    }

    private var imageCountBinding: Binding<Double> {
        Binding(
            get: { Double(effectiveImageCount) },
            set: { value in
                let count = Int(value.rounded())
                appState.updateTargetImageCount(count == optimalImageCount ? 0 : count)
            }
        )
    }

    private var imageCountLabel: String {
        project.configuration.targetImageCount > 0
            ? "\(project.configuration.targetImageCount)"
            : copy.format(.imageCountAuto, optimalImageCount)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                previewArea

                if shouldShowRepetitionNotice {
                    repetitionNotice
                }

                if !project.photos.isEmpty {
                    selectedPhotosStrip
                }

                VStack(alignment: .leading, spacing: AppSpacing.small) {
                    Text(copy.projectName(project.name))
                        .font(AppTypography.cardTitle())
                        .foregroundStyle(AppColors.primaryText)
                    Text(copy.format(.editorSummary,
                                     project.shape.localizedName(appState.language),
                                     project.photos.count,
                                     Int((project.configuration.density * 100).rounded())))
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())],
                          spacing: AppSpacing.cardInner) {
                    SecondaryButton(title: copy[.replacePhotos], systemImage: "photo") {
                        showsPhotoPicker = true
                    }
                    SecondaryButton(title: copy[.adjustSpacing], systemImage: "square.inset.filled") {
                        activeSheet = .spacing
                    }
                    SecondaryButton(title: copy[.overallSize], systemImage: "arrow.up.left.and.arrow.down.right") {
                        activeSheet = .scale
                    }
                }

                VStack(alignment: .leading, spacing: AppSpacing.normal) {
                    Text(copy[.mosaicScheme])
                        .font(AppTypography.cardTitle())
                        .foregroundStyle(AppColors.primaryText)
                    Picker(copy[.mosaicScheme], selection: schemeBinding) {
                        Text(copy[.schemeDefault]).tag(MosaicScheme.default)
                        Text(copy[.schemeCluster]).tag(MosaicScheme.cluster)
                        Text(copy[.schemeClip]).tag(MosaicScheme.clip)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .tint(AppColors.accent)

                    HStack(spacing: AppSpacing.small) {
                        Text(copy[.imageCount])
                            .font(AppTypography.cardTitle())
                            .foregroundStyle(AppColors.primaryText)
                        Spacer()
                        Text(imageCountLabel)
                            .font(AppTypography.body())
                            .foregroundStyle(AppColors.accent)
                        if project.configuration.targetImageCount > 0 {
                            Button(copy[.resetAuto]) {
                                HapticFeedback.selection()
                                appState.updateTargetImageCount(0)
                            }
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.accent)
                        }
                    }
                    Slider(value: imageCountBinding, in: 6...60, step: 1)
                        .tint(AppColors.accent)
                }
                .padding(AppSpacing.cardInner)
                .appCardStyle()

                VStack(alignment: .leading, spacing: AppSpacing.small) {
                    Text(copy[.photoAssignment])
                        .font(AppTypography.cardTitle())
                        .foregroundStyle(AppColors.primaryText)
                    Picker(copy[.photoAssignment], selection: assignmentMode) {
                        Text(copy[.assignmentSequential]).tag(PhotoAssignmentMode.sequential)
                        Text(copy[.assignmentShuffled]).tag(PhotoAssignmentMode.shuffled)
                        Text(copy[.assignmentBalanced]).tag(PhotoAssignmentMode.balanced)
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .tint(AppColors.accent)
                }
                .padding(AppSpacing.cardInner)
                .appCardStyle()

                if fromGallery {
                    SecondaryButton(title: copy[.backToCreate], systemImage: "plus.circle") {
                        router.backToCreate()
                    }
                }
            }
            .appPagePadding()
        }
        .background(AppColors.background)
        .navigationTitle(copy[.editorTitle])
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    if fromGallery {
                        router.goBack()
                    } else {
                        router.backToCreate()
                    }
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .medium))
                        Text(fromGallery ? copy[.backToWorks] : copy[.backToCreate])
                            .font(AppTypography.caption())
                    }
                    .foregroundStyle(AppColors.accent)
                }
            }
            ToolbarItem(placement: .navigationBarTrailing) {
                HStack(spacing: AppSpacing.small) {
                    Button {
                        appState.undo()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!appState.canUndo)
                    .accessibilityLabel(copy[.undo])

                    Button {
                        appState.redo()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!appState.canRedo)
                    .accessibilityLabel(copy[.redo])

                    Button(copy[.done]) {
                        appState.setStep(.preview)
                        router.openPreview(projectID: projectID)
                    }
                    .font(AppTypography.button())
                    .foregroundStyle(AppColors.accent)
                }
            }
        }
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
                .presentationDetents([.height(250)])
        }
        .sheet(isPresented: $showsPhotoPicker) {
            PhotoPicker(selectionLimit: AppState.maxPhotos) { results in
                appState.importPhotos(from: results, replaceExisting: true)
            }
        }
        .sheet(item: $slotPickerRequest) { request in
            PhotoPicker(selectionLimit: 1) { results in
                appState.replaceSlotPhoto(slotIndex: request.slotIndex, from: results) {
                    slotPickerRequest = nil
                }
            }
        }
        // 只有「接受重复」或不再存在重复才会结束提醒；重复消失后再次出现则重新提醒。
        .onChange(of: repetition.repeated) { _, newValue in
            if newValue == 0 { acceptedRepetition = false }
        }
        .onAppear {
            appState.setStep(.editor)
            acceptedRepetition = false
        }
    }

    private var repetitionNotice: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            Text(copy.format(.repetitionNotice, repetition.slots, repetition.photos, repetition.repeated))
                .font(AppTypography.body())
                .foregroundStyle(AppColors.primaryText)
            Text(copy[.tapToReplace])
                .font(AppTypography.caption())
                .foregroundStyle(AppColors.secondaryText)
            HStack(spacing: AppSpacing.small) {
                SecondaryButton(title: copy[.replaceSingle], systemImage: "photo.badge.plus") {
                    guard let index = firstRepeatedSlotIndex else { return }
                    HapticFeedback.selection()
                    slotPickerRequest = SlotPickerRequest(slotIndex: index)
                }
                SecondaryButton(title: copy[.acceptRepetition], systemImage: "checkmark") {
                    HapticFeedback.selection()
                    acceptedRepetition = true
                }
            }
        }
        .padding(AppSpacing.cardInner)
        .appCardStyle()
    }

    @ViewBuilder
    private func sheetContent(for sheet: EditorSheet) -> some View {
        switch sheet {
        case .spacing:
            configSheet(title: copy[.adjustSpacing],
                        value: Binding(
                            get: { Double(project.configuration.imageSpacing) },
                            set: { appState.updateImageSpacing(CGFloat($0)) }
                        ),
                        range: 0...16,
                        step: 1,
                        format: { "\(Int($0)) pt" })
        case .scale:
            configSheet(title: copy[.adjustSizeTitle],
                        value: Binding(
                            get: { Double(project.configuration.overallScale) },
                            set: { appState.updateOverallScale(CGFloat($0)) }
                        ),
                        range: 0.6...1.4,
                        step: 0.05,
                        format: { String(format: "%.2fx", $0) })
        }
    }

    private var previewArea: some View {
        A4PreviewFrame(maxHeight: 420) {
            ZStack {
                MosaicBackgroundView(configuration: project.configuration)
                MosaicPreview(
                    project: project,
                    pixelWidth: 900,
                    onSlotDoubleTap: { index in
                        HapticFeedback.selection()
                        slotPickerRequest = SlotPickerRequest(slotIndex: index)
                    },
                    showsRepetitionMarks: shouldShowRepetitionNotice
                )
            }
            .overlay {
                RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
        }
    }

    /// 直接展示已带入编辑页的真实照片缩略图，确认创作数据完整传递。
    private var selectedPhotosStrip: some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            HStack(alignment: .firstTextBaseline, spacing: AppSpacing.small) {
                Text(copy[.selectedPhotos])
                    .font(AppTypography.cardTitle())
                    .foregroundStyle(AppColors.primaryText)
                Spacer()
                Text(copy.format(.photoCount, project.photos.count))
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.accent)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppSpacing.small) {
                    ForEach(project.photos) { photo in
                        if let image = LocalFileStore.shared.mediaImage(for: photo.thumbnailIdentifier, maxPixelSize: 120)
                            ?? LocalFileStore.shared.mediaImage(for: photo.localFileIdentifier, maxPixelSize: 120) {
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 56, height: 56)
                                .clipped()
                                .clipShape(RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                        }
                    }
                }
            }
        }
    }

    private func configSheet(title: String,
                             value: Binding<Double>,
                             range: ClosedRange<Double>,
                             step: Double,
                             format: @escaping (Double) -> String) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.section) {
            HStack {
                Text(title)
                    .font(AppTypography.cardTitle())
                    .foregroundStyle(AppColors.primaryText)
                Spacer()
                Text(format(value.wrappedValue))
                    .font(AppTypography.body())
                    .foregroundStyle(AppColors.accent)
            }
            Slider(value: value, in: range, step: step)
                .tint(AppColors.accent)
            Spacer()
            SecondaryButton(title: copy[.done]) { activeSheet = nil }
        }
        .padding(.top, AppSpacing.section + 6)
        .appPagePadding(bottom: AppSpacing.section)
        .background(AppColors.background)
    }
}
