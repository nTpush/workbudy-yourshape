import SwiftUI

/// 03 拼图编辑：预览区与可交互的配置入口。
struct EditorView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    let projectID: UUID
    @State private var activeSheet: EditorSheet? = nil

    private enum EditorSheet: String, Identifiable {
        case spacing
        case scale
        var id: String { rawValue }
    }

    private var copy: AppCopy { appState.copy }
    private var fromGallery: Bool { router.selectedTab == .gallery }

    private var project: Project {
        appState.project(for: projectID) ?? appState.currentDraft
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                previewArea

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
                        appState.replacePhotosWithPlaceholders()
                    }
                    SecondaryButton(title: copy[.reorderPhotos], systemImage: "arrow.up.arrow.down") {
                        appState.reorderPhotos()
                    }
                    SecondaryButton(title: copy[.adjustSpacing], systemImage: "square.inset.filled") {
                        activeSheet = .spacing
                    }
                    SecondaryButton(title: copy[.overallSize], systemImage: "arrow.up.left.and.arrow.down.right") {
                        activeSheet = .scale
                    }
                }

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
                Button(copy[.done]) {
                    appState.setStep(.preview)
                    router.openPreview(projectID: projectID)
                }
                .font(AppTypography.button())
                .foregroundStyle(AppColors.accent)
            }
        }
        .sheet(item: $activeSheet) { sheet in
            sheetContent(for: sheet)
                .presentationDetents([.height(220)])
        }
        .onAppear { appState.setStep(.editor) }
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
        ZStack {
            RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                .fill(project.configuration.backgroundColor)
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
                .frame(height: 300)

            Image(localAsset: project.shape.previewAssetName ?? "preview_placeholder")
                .resizable()
                .scaledToFit()
                .padding(AppSpacing.section)
                .scaleEffect(project.configuration.overallScale)
                .frame(height: 300)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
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
        .appPagePadding(bottom: AppSpacing.section)
        .background(AppColors.background)
    }
}
