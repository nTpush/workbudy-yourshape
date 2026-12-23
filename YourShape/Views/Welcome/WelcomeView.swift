import SwiftUI

/// 启动欢迎页：品牌名淡入 + 标语逐字打字动画，播放完成后轻柔进入首页；轻点可提前跳过。
struct WelcomeView: View {
    @EnvironmentObject private var appState: AppState
    @Binding var isPresented: Bool

    @State private var showsTitle = false
    @State private var visibleCount = 0
    @State private var showsAuthor = false

    private var copy: AppCopy { appState.copy }

    private var taglineCharacters: [Character] { Array(copy[.tagline]) }

    private var typedTagline: String {
        String(taglineCharacters.prefix(visibleCount))
    }

    var body: some View {
        ZStack {
            AppColors.background.ignoresSafeArea()

            VStack(spacing: AppSpacing.large) {
                Spacer()

                VStack(alignment: .leading, spacing: AppSpacing.normal) {
                    Text(copy[.welcomeTitle])
                        .font(AppTypography.brand())
                        .foregroundStyle(AppColors.primaryText)
                        .opacity(showsTitle ? 1 : 0)
                        .offset(y: showsTitle ? 0 : 8)

                    HStack(alignment: .center, spacing: 3) {
                        Text(typedTagline)
                            .font(AppTypography.pageSubtitle())
                            .foregroundStyle(AppColors.secondaryText)
                            .lineSpacing(3)
                            .fixedSize(horizontal: false, vertical: true)

                        if visibleCount < taglineCharacters.count {
                            Rectangle()
                                .fill(AppColors.accent)
                                .frame(width: 1.5, height: 17)
                                .opacity(0.85)
                        }
                    }
                    .frame(minHeight: 26, alignment: .topLeading)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Spacer()

                Text(copy[.welcomeAuthor])
                    .font(AppTypography.caption())
                    .foregroundStyle(AppColors.secondaryText)
                    .opacity(showsAuthor ? 1 : 0)
                    .padding(.bottom, AppSpacing.extraLarge)
            }
            .appPagePadding()
        }
        .contentShape(Rectangle())
        .onTapGesture { dismiss() }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(copy[.welcomeSkip])
        .task { await playAnimation() }
    }

    @MainActor
    private func playAnimation() async {
        withAnimation(.easeOut(duration: 0.45)) { showsTitle = true }
        try? await Task.sleep(nanoseconds: 350_000_000)

        let characters = taglineCharacters
        for index in 0..<characters.count {
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.05)) { visibleCount = index + 1 }
            try? await Task.sleep(nanoseconds: 55_000_000)
        }

        withAnimation(.easeOut(duration: 0.35)) { showsAuthor = true }
        try? await Task.sleep(nanoseconds: 1_100_000_000)
        guard !Task.isCancelled else { return }
        dismiss()
    }

    private func dismiss() {
        guard isPresented else { return }
        withAnimation(.easeInOut(duration: 0.35)) { isPresented = false }
    }
}
