import SwiftUI

/// 01 首页：品牌展示、中英切换、创作入口、本地精选案例与最近作品。
struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    private var copy: AppCopy { appState.copy }

    private let cases: [(titleKey: AppCopy.Key, shape: ShapeType, assetName: String)] = [
        (.caseHeart, .heart, "case_heart"),
        (.caseStar, .star, "case_star"),
        (.caseCircle, .circle, "case_circle"),
        (.caseLetter, ShapeType.letter("A"), "case_letter"),
        (.caseNumber, ShapeType.digit("2"), "case_number"),
        (.caseFlower, .flower, "case_flower")
    ]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                header
                PrimaryButton(title: copy[.startCreating], systemImage: "plus") {
                    startCreation(shape: .heart)
                }

                VStack(alignment: .leading, spacing: AppSpacing.cardInner) {
                    SectionHeader(title: copy[.featuredCases], subtitle: copy[.featuredCasesSubtitle])
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                             count: 2),
                              spacing: AppSpacing.section) {
                        ForEach(cases, id: \.titleKey) { item in
                            caseCard(title: copy[item.titleKey], assetName: item.assetName, shape: item.shape)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: AppSpacing.cardInner) {
                    SectionHeader(title: copy[.recentWorks], subtitle: copy[.recentWorksSubtitle],
                                  actionTitle: copy[.myWorks]) {
                        router.openGallery()
                    }
                    if appState.projects.isEmpty {
                        EmptyStateView(symbol: "square.grid.2x2", title: copy[.noWorksYet],
                                       message: copy[.noWorksMessage])
                    } else {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: AppSpacing.normal) {
                                ForEach(appState.projects.prefix(4)) { project in
                                    recentCard(project)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

                VStack(spacing: AppSpacing.normal) {
                    SecondaryButton(title: copy[.myWorks], systemImage: "square.grid.2x2") {
                        router.openGallery()
                    }
                    SecondaryButton(title: copy[.settingsAbout], systemImage: "gearshape") {
                        router.openSettings()
                    }
                }
            }
            .appPagePadding()
        }
        .background(AppColors.background)
        .navigationBarHidden(true)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: AppSpacing.normal) {
            HStack(alignment: .center, spacing: AppSpacing.normal) {
                Text(copy[.brandName])
                    .font(AppTypography.brand())
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: AppSpacing.small)

                languageToggle
                settingsButton
            }

            Text(copy[.tagline])
                .font(AppTypography.pageSubtitle())
                .foregroundStyle(AppColors.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, AppSpacing.normal)
    }

    private var languageToggle: some View {
        HStack(spacing: 2) {
            ForEach(AppLanguage.allCases) { language in
                let isSelected = appState.language == language
                Button {
                    appState.setLanguage(language)
                } label: {
                    Text(language.shortLabel)
                        .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                        .foregroundStyle(isSelected ? AppColors.primaryText : AppColors.secondaryText)
                        .frame(width: language == .zh ? 28 : 32, height: 28)
                        .background(isSelected ? AppColors.surface : Color.clear,
                                    in: RoundedRectangle(cornerRadius: AppRadius.tag - 2, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("language_\(language.rawValue)")
                .accessibilityLabel(language.accessibilityLabel)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(AppColors.surface.opacity(0.9),
                    in: RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
    }

    private var settingsButton: some View {
        Button {
            router.openSettings()
        } label: {
            Image(systemName: "gearshape")
                .font(.system(size: 16, weight: .regular))
                .foregroundStyle(AppColors.secondaryText)
                .frame(width: 34, height: 34)
                .background(AppColors.surface, in: Circle())
                .overlay {
                    Circle().stroke(AppColors.divider, lineWidth: 1)
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(copy[.settingsAccessibility])
    }

    private func caseCard(title: String, assetName: String, shape: ShapeType) -> some View {
        Button {
            startCreation(shape: shape)
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                Image(localAsset: assetName)
                    .resizable()
                    .scaledToFill()
                    .aspectRatio(4 / 5, contentMode: .fill)
                    .frame(maxWidth: .infinity)
                    .clipped()
                    .background(AppColors.Placeholder.warmSand,
                                in: RoundedRectangle(cornerRadius: AppRadius.imageCard,
                                                     style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))

                Text(title)
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.primaryText)
                    .padding(.horizontal, 2)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(copy.format(.caseAccessibility, title, shape.localizedName(appState.language)))
    }

    private func recentCard(_ project: Project) -> some View {
        Button {
            appState.loadProject(id: project.id)
            router.openEditor(projectID: project.id, from: .home)
        } label: {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                WorkPreviewImage(project: project, contentMode: .fill)
                    .frame(width: 118, height: 140)
                    .clipped()
                    .background(AppColors.Placeholder.warmSand,
                                in: RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))
                    .clipShape(RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous))

                Text(project.name)
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.primaryText)
                    .lineLimit(1)
                    .frame(width: 118, alignment: .leading)
            }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(copy.format(.recentAccessibility, project.name))
    }

    private func startCreation(shape: ShapeType) {
        appState.startNewDraft(shape: shape)
        router.startNewCreation(shape: shape)
    }
}
