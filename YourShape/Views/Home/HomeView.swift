import SwiftUI

/// 01 首页：品牌展示、中英切换、创作入口、本地精选案例与最近作品。
struct HomeView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    @State private var hasAppeared = false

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
        ZStack {
            ambientBackground
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: AppSpacing.section) {
                    header
                    heroCard

                    VStack(alignment: .leading, spacing: AppSpacing.cardInner) {
                        SectionHeader(title: copy[.featuredCases])
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: AppSpacing.normal),
                                                 count: 2),
                                  spacing: AppSpacing.normal) {
                            ForEach(Array(cases.enumerated()), id: \.element.titleKey) { index, item in
                                caseCard(title: copy[item.titleKey], assetName: item.assetName, shape: item.shape)
                                    .opacity(hasAppeared ? 1 : 0)
                                    .offset(y: hasAppeared ? 0 : 14)
                                    .animation(.easeOut(duration: 0.45).delay(0.06 * Double(index)),
                                               value: hasAppeared)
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
                                .padding(.vertical, AppSpacing.tight)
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
        }
        .background(AppColors.background)
        .navigationBarHidden(true)
        .onAppear {
            guard !hasAppeared else { return }
            withAnimation(.easeOut(duration: 0.5)) { hasAppeared = true }
        }
    }

    /// 柔和的环境光晕与顶部细线，配合新案例图的暖沙色系营造杂志感。
    private var ambientBackground: some View {
        ZStack(alignment: .top) {
            AppColors.background

            RadialGradient(
                colors: [AppColors.Placeholder.softClay.opacity(0.55),
                         AppColors.Placeholder.softClay.opacity(0)],
                center: .init(x: 0.12, y: 0.04),
                startRadius: 10,
                endRadius: 260
            )

            RadialGradient(
                colors: [AppColors.accent.opacity(0.22),
                         AppColors.accent.opacity(0)],
                center: .init(x: 0.92, y: 0.16),
                startRadius: 10,
                endRadius: 220
            )

            LinearGradient(
                colors: [AppColors.accent.opacity(0.4), AppColors.accent.opacity(0)],
                startPoint: .leading,
                endPoint: .trailing
            )
            .frame(height: 1)
            .padding(.top, 2)
        }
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
                .font(.system(.subheadline, design: .serif))
                .foregroundStyle(AppColors.secondaryText)
                .lineSpacing(4)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: AppSpacing.small) {
                Rectangle()
                    .fill(AppColors.accent.opacity(0.7))
                    .frame(width: 28, height: 1)
                Rectangle()
                    .fill(AppColors.divider)
                    .frame(height: 1)
            }
        }
        .padding(.top, AppSpacing.normal)
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 10)
        .animation(.easeOut(duration: 0.5), value: hasAppeared)
    }

    /// 主视觉卡片：左侧品牌主张与开始创作入口，右侧展示精选爱心样张。
    private var heroCard: some View {
        HStack(spacing: 0) {
            VStack(alignment: .leading, spacing: AppSpacing.small) {
                Text(appState.language == .zh ? "聚 形  ·  A 4 形 状 拼 图" : "J U X I N G   ·   A 4   M O S A I C")
                    .font(.system(size: 9, weight: .semibold, design: .serif))
                    .foregroundStyle(AppColors.accent)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(copy[.chooseShape])
                    .font(AppTypography.cardTitle())
                    .foregroundStyle(AppColors.primaryText)

                Text(copy[.chooseShapeSubtitle])
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: AppSpacing.tight)

                PrimaryButton(title: copy[.startCreating], systemImage: "plus") {
                    startCreation(shape: .heart)
                }
            }
            .padding(AppSpacing.cardInner)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(localAsset: "case_heart")
                .resizable()
                .scaledToFill()
                .frame(width: 108, height: 208)
                .clipped()
                .overlay(alignment: .leading) {
                    LinearGradient(
                        colors: [AppColors.surface.opacity(0.75), AppColors.surface.opacity(0)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: 18)
                }
        }
        .frame(height: 208)
        .background(AppColors.surface,
                    in: RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                .stroke(AppColors.divider, lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
        .shadow(color: Color.black.opacity(0.06), radius: 18, y: 8)
        .opacity(hasAppeared ? 1 : 0)
        .offset(y: hasAppeared ? 0 : 14)
        .animation(.easeOut(duration: 0.5).delay(0.05), value: hasAppeared)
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
            A4ThumbnailFrame {
                ZStack(alignment: .bottomLeading) {
                    Image(localAsset: assetName)
                        .resizable()
                        .scaledToFill()

                    LinearGradient(
                        colors: [Color.black.opacity(0.34), Color.black.opacity(0)],
                        startPoint: .bottom,
                        endPoint: .center
                    )

                    Text(title)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.white)
                        .padding(.horizontal, AppSpacing.small)
                        .padding(.vertical, AppSpacing.tight)
                        .background(Color.black.opacity(0.38),
                                    in: Capsule())
                        .padding(AppSpacing.small)
                }
            }
            .background(AppColors.Placeholder.warmSand,
                        in: RoundedRectangle(cornerRadius: AppRadius.imageCard,
                                             style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: AppRadius.imageCard, style: .continuous)
                    .stroke(AppColors.divider, lineWidth: 1)
            }
            .shadow(color: Color.black.opacity(0.05), radius: 10, y: 4)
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
                    .overlay {
                        RoundedRectangle(cornerRadius: AppRadius.card, style: .continuous)
                            .stroke(AppColors.divider, lineWidth: 1)
                    }

                Text(copy.projectName(project.name))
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
