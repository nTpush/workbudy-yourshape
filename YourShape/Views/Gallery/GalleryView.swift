import SwiftUI

/// 05 我的作品：本地已保存作品网格、作品预览、继续编辑与删除入口。
struct GalleryView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    @State private var previewing: PreviewTarget?

    private var copy: AppCopy { appState.copy }
    private var showsDemoWorks: Bool { appState.projects.isEmpty }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                VStack(alignment: .leading, spacing: AppSpacing.normal) {
                    Text(copy[.myWorks])
                        .font(AppTypography.pageTitle())
                        .foregroundStyle(AppColors.primaryText)
                    if !showsDemoWorks {
                        Text(copy.format(.gallerySummary, appState.projects.count))
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                }
                .padding(.top, AppSpacing.normal)

                if showsDemoWorks {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                             count: 2),
                              spacing: AppSpacing.section) {
                        ForEach(GalleryDemoWorks.items) { project in
                            projectCard(project, isDemo: true)
                        }
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                             count: 2),
                              spacing: AppSpacing.section) {
                        ForEach(appState.projects) { project in
                            projectCard(project, isDemo: false)
                        }
                    }
                }
            }
            .appPagePadding()
        }
        .background(AppColors.background)
        .navigationBarHidden(true)
        .safeAreaInset(edge: .bottom) {
            if appState.canUndoDelete {
                undoDeleteToast
                    .padding(.horizontal, AppSpacing.pageHorizontal)
                    .padding(.bottom, AppSpacing.small)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: appState.canUndoDelete)
        .fullScreenCover(item: $previewing) { target in
            WorkPreviewSheet(
                project: target.project,
                title: target.isDemo
                    ? target.project.shape.localizedName(appState.language)
                    : target.project.name
            )
        }
    }

    private var undoDeleteToast: some View {
        HStack(spacing: AppSpacing.normal) {
            Text(copy[.workDeleted])
                .font(AppTypography.body())
                .foregroundStyle(AppColors.primaryText)
            Spacer()
            Button {
                appState.undoDeleteProject()
            } label: {
                Text(copy[.undoDelete])
                    .font(AppTypography.button())
                    .foregroundStyle(AppColors.accent)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.tight)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("gallery_undoDelete")
        }
        .padding(AppSpacing.cardInner)
        .appCardStyle()
    }

    private func projectCard(_ project: Project, isDemo: Bool) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.normal) {
            Button {
                previewing = PreviewTarget(project: project, isDemo: isDemo)
            } label: {
                ZStack(alignment: .bottomLeading) {
                    WorkPreviewImage(project: project, contentMode: .fill)
                        .aspectRatio(4 / 5, contentMode: .fill)
                        .frame(maxWidth: .infinity)
                        .clipped()
                        .background(AppColors.Placeholder.warmSand,
                                    in: RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))

                    HStack(spacing: 4) {
                        Image(systemName: "eye")
                            .font(.system(size: 11, weight: .medium))
                        Text(copy[.previewWork])
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, AppSpacing.small)
                    .padding(.vertical, AppSpacing.tight)
                    .background(Color.black.opacity(0.45),
                                in: RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                    .padding(AppSpacing.small)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel(copy[.previewWork])

            Text(isDemo ? project.shape.localizedName(appState.language) : project.name)
                .font(AppTypography.cardTitle())
                .foregroundStyle(AppColors.primaryText)
                .lineLimit(1)

            Text(project.createdAt, style: .date)
                .font(AppTypography.caption())
                .foregroundStyle(AppColors.secondaryText)

            if !isDemo {
                HStack(spacing: AppSpacing.normal) {
                    Button {
                        // 载入到独立工作副本后，再携带作品 ID 进入编辑页。
                        appState.loadProject(id: project.id)
                        router.openEditor(projectID: project.id, from: .gallery)
                    } label: {
                        Text(copy[.continueEdit])
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.accent)
                            .padding(.horizontal, AppSpacing.small)
                            .frame(maxWidth: .infinity, minHeight: 38)
                            .background(AppColors.surface,
                                        in: RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                                    .stroke(AppColors.divider, lineWidth: 1)
                            }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    Button {
                        appState.requestDeleteProject(id: project.id)
                    } label: {
                        Image(systemName: "trash")
                            .font(.system(size: 13))
                            .foregroundStyle(AppColors.secondaryText)
                            .frame(width: 42, height: 38)
                            .background(AppColors.surface,
                                        in: RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                            .overlay {
                                RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                                    .stroke(AppColors.divider, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(copy.format(.deleteAccessibility, project.name))
                }
                .padding(.top, AppSpacing.tight)
            }
        }
        .padding(AppSpacing.cardInner)
        .appCardStyle(radius: AppRadius.imageCard)
    }
}

private struct PreviewTarget: Identifiable {
    let project: Project
    let isDemo: Bool
    var id: UUID { project.id }
}

/// 临时展示用作品数据：仅在尚无真实本地保存作品时用于体验「预览作品」，不写入沙盒、不占用 5 条保存额度。
private enum GalleryDemoWorks {
    static let items: [Project] = [
        project(id: "A1B2C3D4-0001-4000-8000-000000000001", name: "爱心", shape: .heart,
                dayOffset: -2, density: 0.6, spacing: 4),
        project(id: "A1B2C3D4-0001-4000-8000-000000000002", name: "星形", shape: .star,
                dayOffset: -5, density: 0.7, spacing: 3),
        project(id: "A1B2C3D4-0001-4000-8000-000000000003", name: "花朵", shape: .flower,
                dayOffset: -9, density: 0.55, spacing: 5)
    ]

    private static func project(id: String,
                                name: String,
                                shape: ShapeType,
                                dayOffset: Int,
                                density: Double,
                                spacing: CGFloat) -> Project {
        let date = Calendar.current.date(byAdding: .day, value: dayOffset, to: Date()) ?? Date()
        var config = EditorConfiguration.default
        config.density = density
        config.imageSpacing = spacing
        return Project(
            id: UUID(uuidString: id) ?? UUID(),
            name: name,
            createdAt: date,
            updatedAt: date,
            shape: shape,
            photos: [],
            configuration: config,
            previewFileIdentifier: nil,
            finalFileIdentifier: nil
        )
    }
}

/// 我的作品全屏预览：展示已保存作品的本地预览图，关闭后返回作品列表。
private struct WorkPreviewSheet: View {
    let project: Project
    var title: String? = nil

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var showsExportAlert = false
    @State private var exportAlertTitle = ""
    @State private var exportAlertMessage = ""

    private var copy: AppCopy { appState.copy }

    var body: some View {
        VStack(spacing: AppSpacing.section) {
            HStack(alignment: .center, spacing: AppSpacing.normal) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title ?? project.name)
                        .font(AppTypography.pageTitle(26))
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                    Text(project.createdAt, style: .date)
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }

                Spacer(minLength: AppSpacing.small)

                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(AppColors.primaryText)
                        .frame(width: 36, height: 36)
                        .background(AppColors.surface, in: Circle())
                        .overlay {
                            Circle().stroke(AppColors.divider, lineWidth: 1)
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(copy[.close])
            }

            ZStack {
                RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                    .fill(project.configuration.backgroundColor)
                    .overlay {
                        RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                            .stroke(AppColors.divider, lineWidth: 1)
                    }

                WorkPreviewImage(project: project, contentMode: .fit)
                    .padding(AppSpacing.cardInner)
            }
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
            .frame(maxHeight: .infinity)

            PrimaryButton(title: copy[.exportImage], systemImage: "square.and.arrow.down") {
                exportImage()
            }
            SecondaryButton(title: copy[.close]) { dismiss() }
        }
        .appPagePadding()
        .background(AppColors.background)
        .alert(exportAlertTitle, isPresented: $showsExportAlert) {
            Button(copy[.close], role: .cancel) {}
        } message: {
            Text(exportAlertMessage)
        }
    }

    private func exportImage() {
        guard let image = WorkImageResolver.uiImage(for: project) else {
            HapticFeedback.error()
            exportAlertTitle = copy[.exportFailureTitle]
            exportAlertMessage = copy[.exportFailureMessage]
            showsExportAlert = true
            return
        }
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
}
