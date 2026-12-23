import SwiftUI

/// 05 我的作品：本地已保存作品网格、继续编辑与删除入口。
struct GalleryView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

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
                    EmptyStateView(symbol: "photo.on.rectangle.angled",
                                   title: copy[.noSavedWorks],
                                   message: copy[.noSavedMessage],
                                   actionTitle: copy[.goCreate]) {
                        appState.startNewDraft()
                        router.openCreateTab()
                    }
                } else {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                             count: 2),
                              spacing: AppSpacing.section) {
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
    }

    private func projectCard(_ project: Project) -> some View {
        VStack(alignment: .leading, spacing: AppSpacing.normal) {
            WorkPreviewImage(project: project, contentMode: .fill)
                .aspectRatio(4 / 5, contentMode: .fill)
                .frame(maxWidth: .infinity)
                .clipped()
                .background(AppColors.Placeholder.warmSand,
                            in: RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))

            Text(project.name)
                .font(AppTypography.cardTitle())
                .foregroundStyle(AppColors.primaryText)
                .lineLimit(1)

            Text(project.createdAt, style: .date)
                .font(AppTypography.caption())
                .foregroundStyle(AppColors.secondaryText)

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
                    appState.deleteSavedProject(id: project.id)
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
        .padding(AppSpacing.cardInner)
        .appCardStyle(radius: AppRadius.imageCard)
    }
}
