import SwiftUI

/// 04 作品预览：作品预览、背景设置、本地保存与返回编辑。
struct PreviewView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    let projectID: UUID
    @State private var showsBackgroundSheet = false
    @State private var showsSavedAlert = false
    @State private var showsExportAlert = false
    @State private var exportAlertTitle = ""
    @State private var exportAlertMessage = ""

    private var copy: AppCopy { appState.copy }

    private var project: Project {
        appState.project(for: projectID) ?? appState.currentDraft
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                VStack(alignment: .leading, spacing: AppSpacing.small) {
                    Text(copy.projectName(project.name))
                        .font(AppTypography.pageTitle(26))
                        .foregroundStyle(AppColors.primaryText)
                    Text(copy.format(.previewSummary,
                                     project.shape.localizedName(appState.language),
                                     backgroundName))
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }

                ZStack {
                    RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                        .fill(project.configuration.backgroundColor)
                        .overlay {
                            RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                                .stroke(AppColors.divider, lineWidth: 1)
                        }
                        .frame(height: 340)

                    Image(localAsset: project.shape.previewAssetName ?? "preview_placeholder")
                        .resizable()
                        .scaledToFit()
                        .padding(AppSpacing.large)
                        .scaleEffect(project.configuration.overallScale)
                        .frame(height: 340)
                }
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))

                VStack(spacing: AppSpacing.cardInner) {
                    SecondaryButton(title: copy[.backgroundSettings], systemImage: "paintpalette") {
                        showsBackgroundSheet = true
                    }
                    PrimaryButton(title: copy[.saveWork], systemImage: "square.and.arrow.down") {
                        appState.saveCurrentWork()
                        showsSavedAlert = true
                    }
                    SecondaryButton(title: copy[.exportImage], systemImage: "photo") {
                        exportImage()
                    }
                    Text(copy[.exportNote])
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                    SecondaryButton(title: copy[.backToEditor], systemImage: "chevron.left") {
                        router.backToEditor()
                    }
                }
            }
            .appPagePadding()
        }
        .background(AppColors.background)
        .navigationTitle(copy[.previewTitle])
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    router.backToEditor()
                } label: {
                    HStack(spacing: 2) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 14, weight: .medium))
                        Text(copy[.backToEditor])
                            .font(AppTypography.caption())
                    }
                    .foregroundStyle(AppColors.accent)
                }
            }
        }
        .sheet(isPresented: $showsBackgroundSheet) {
            backgroundSheet
                .presentationDetents([.height(260)])
        }
        .alert(copy[.workSavedTitle], isPresented: $showsSavedAlert) {
            Button(copy[.viewWorks], action: {
                router.backToHomeRoot()
                router.openGallery()
            })
            Button(copy[.close], role: .cancel) {}
        } message: {
            Text(copy[.workSavedMessage])
        }
        .alert(exportAlertTitle, isPresented: $showsExportAlert) {
            Button(copy[.close], role: .cancel) {}
        } message: {
            Text(exportAlertMessage)
        }
        .onAppear { appState.setStep(.preview) }
    }

    private func exportImage() {
        let image = WorkImageResolver.uiImage(for: project) ?? WorkPreviewRenderer.render(project: project)
        let titleBinding = $exportAlertTitle
        let messageBinding = $exportAlertMessage
        let showsBinding = $showsExportAlert
        let successTitle = copy[.exportSuccessTitle]
        let successMessage = copy[.exportSuccessMessage]
        let failureTitle = copy[.exportFailureTitle]
        let failureMessage = copy[.exportFailureMessage]

        LocalPhotoSaver.saveToPhotos(image) { success in
            DispatchQueue.main.async {
                if success { HapticFeedback.success() } else { HapticFeedback.error() }
                titleBinding.wrappedValue = success ? successTitle : failureTitle
                messageBinding.wrappedValue = success ? successMessage : failureMessage
                showsBinding.wrappedValue = true
            }
        }
    }

    private var backgroundName: String {
        let raw = AppColors.previewBackgrounds.first {
            $0.color.hexString == project.configuration.backgroundColorHex
        }?.name ?? "自定义"
        return copy.backgroundName(raw)
    }

    private var backgroundSheet: some View {
        VStack(alignment: .leading, spacing: AppSpacing.section) {
            Text(copy[.backgroundSettings])
                .font(AppTypography.cardTitle())
                .foregroundStyle(AppColors.primaryText)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 3),
                      spacing: AppSpacing.normal) {
                ForEach(AppColors.previewBackgrounds, id: \.name) { item in
                    Button {
                        appState.updateBackgroundColorHex(item.color.hexString)
                    } label: {
                        VStack(spacing: AppSpacing.small) {
                            RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                                .fill(item.color)
                                .frame(height: 50)
                                .overlay {
                                    RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                                        .stroke(
                                            project.configuration.backgroundColorHex == item.color.hexString
                                                ? AppColors.accent : AppColors.divider,
                                            lineWidth: project.configuration.backgroundColorHex == item.color.hexString ? 2 : 1
                                        )
                                }
                            Text(copy.backgroundName(item.name))
                                .font(AppTypography.caption())
                                .foregroundStyle(AppColors.primaryText)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            Spacer()
            SecondaryButton(title: copy[.done]) { showsBackgroundSheet = false }
        }
        .appPagePadding(bottom: AppSpacing.section)
        .background(AppColors.background)
    }
}
