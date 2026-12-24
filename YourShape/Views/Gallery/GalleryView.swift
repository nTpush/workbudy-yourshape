import SwiftUI

/// 05 我的作品：本地已保存作品网格、作品预览、继续编辑与删除入口。
struct GalleryView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    @State private var previewing: Project?

    private var copy: AppCopy { appState.copy }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                VStack(alignment: .leading, spacing: AppSpacing.normal) {
                    Text(copy[.myWorks])
                        .font(AppTypography.pageTitle())
                        .foregroundStyle(AppColors.primaryText)
                    Text(copy.format(.gallerySummary, appState.projects.count))
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                }
                .padding(.top, AppSpacing.normal)

                if appState.projects.isEmpty {
                    EmptyStateView(
                        symbol: "square.grid.2x2",
                        title: copy[.noSavedWorks],
                        message: copy[.noSavedMessage],
                        actionTitle: copy[.goCreate]
                    ) {
                        appState.startNewDraft()
                        router.backToCreate()
                    }
                    .appCardStyle()
                } else {
                    LazyVGrid(
                        columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                       count: 2),
                        spacing: AppSpacing.section
                    ) {
                        ForEach(appState.projects) { project in
                            projectCard(project)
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
        .fullScreenCover(item: $previewing) { project in
            WorkPreviewSheet(project: project)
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

    private func projectCard(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.small) {
            Button {
                previewing = project
            } label: {
                A4ThumbnailFrame {
                    ZStack(alignment: .bottomLeading) {
                        WorkPreviewImage(project: project, contentMode: .fill)

                        HStack(spacing: 4) {
                            Image(systemName: "eye")
                                .font(.system(size: 10, weight: .medium))
                            Text(copy[.previewWork])
                                .font(.system(size: 10, weight: .medium))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, AppSpacing.tight)
                        .background(Color.black.opacity(0.48),
                                    in: RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                        .padding(AppSpacing.small)
                    }
                }
                .background(AppColors.Placeholder.warmSand,
                            in: RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(copy[.previewWork]) \(copy.projectName(project.name))")

            VStack(alignment: .leading, spacing: 2) {
                Text(copy.projectName(project.name))
                    .font(AppTypography.cardTitle())
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)

                Text(copy.formattedDate(project.createdAt))
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.secondaryText)
            }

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
                .accessibilityLabel(copy.format(.deleteAccessibility, copy.projectName(project.name)))
            }
            .padding(.top, AppSpacing.tight)
        }
        .padding(AppSpacing.cardInner)
        .appCardStyle(radius: AppRadius.imageCard)
    }
}

/// 我的作品全屏预览：展示已保存作品的本地预览图，关闭后返回作品列表。
private struct WorkPreviewSheet: View {
    let project: Project

    @EnvironmentObject private var appState: AppState
    @Environment(\.dismiss) private var dismiss

    private var copy: AppCopy { appState.copy }

    var body: some View {
        VStack(spacing: AppSpacing.section) {
            HStack(alignment: .center, spacing: AppSpacing.normal) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(copy.projectName(project.name))
                        .font(AppTypography.pageTitle(26))
                        .foregroundStyle(AppColors.primaryText)
                        .lineLimit(1)
                    Text(copy.formattedDate(project.createdAt))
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

            A4PreviewFrame(maxHeight: 620) {
                ZStack {
                    MosaicBackgroundView(configuration: project.configuration)
                    WorkPreviewImage(project: project, contentMode: .fit)
                }
                .overlay {
                    RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                        .stroke(AppColors.divider, lineWidth: 1)
                }
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
            }

            SecondaryButton(title: copy[.close]) { dismiss() }
        }
        .appPagePadding()
        .background(AppColors.background)
    }
}
