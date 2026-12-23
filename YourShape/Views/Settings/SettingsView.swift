import SwiftUI

/// 06 设置与关于：第一阶段仅建立界面结构与本地说明内容。
struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter

    private enum Detail: String, CaseIterable, Identifiable {
        case privacy, terms, contact, rate, about

        var id: String { rawValue }

        var titleKey: AppCopy.Key {
            switch self {
            case .privacy: return .privacy
            case .terms: return .terms
            case .contact: return .contact
            case .rate: return .rate
            case .about: return .about
            }
        }

        var contentKey: AppCopy.Key {
            switch self {
            case .privacy: return .privacyContent
            case .terms: return .termsContent
            case .contact: return .contactContent
            case .rate: return .rateContent
            case .about: return .aboutContent
            }
        }

        var symbol: String {
            switch self {
            case .privacy: return "hand.raised"
            case .terms: return "doc.text"
            case .contact: return "envelope"
            case .rate: return "star"
            case .about: return "info.circle"
            }
        }
    }

    @State private var activeDetail: Detail? = nil

    private var copy: AppCopy { appState.copy }

    var body: some View {
        List {
            Section {
                HStack(spacing: AppSpacing.normal) {
                    Image(localAsset: "case_heart")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 50, height: 50)
                        .clipShape(RoundedRectangle(cornerRadius: AppRadius.tag, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(copy[.brandName])
                            .font(AppTypography.cardTitle())
                            .foregroundStyle(AppColors.primaryText)
                        Text(copy[.versionLine])
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                }
                .padding(.vertical, AppSpacing.small)
            }

            Section(copy[.infoSupport]) {
                ForEach(Detail.allCases) { detail in
                    Button {
                        activeDetail = detail
                    } label: {
                        HStack(spacing: AppSpacing.normal) {
                            Image(systemName: detail.symbol)
                                .font(.system(size: 16))
                                .foregroundStyle(AppColors.accent)
                                .frame(width: 24)
                            Text(copy[detail.titleKey])
                                .font(AppTypography.body())
                                .foregroundStyle(AppColors.primaryText)
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 12))
                                .foregroundStyle(AppColors.secondaryText)
                        }
                        .padding(.vertical, 4)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }

            Section {
                Button {
                    router.backToHomeRoot()
                } label: {
                    Text(copy[.backToHome])
                        .font(AppTypography.body())
                        .foregroundStyle(AppColors.accent)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(AppColors.background)
        .navigationTitle(copy[.settingsAbout])
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $activeDetail) { detail in
            VStack(alignment: .leading, spacing: AppSpacing.section) {
                Text(copy[detail.titleKey])
                    .font(AppTypography.pageTitle(26))
                    .foregroundStyle(AppColors.primaryText)
                    .padding(.top, AppSpacing.large)
                ScrollView {
                    Text(copy[detail.contentKey])
                        .font(AppTypography.body())
                        .foregroundStyle(AppColors.secondaryText)
                        .lineSpacing(6)
                }
                Spacer()
                SecondaryButton(title: copy[.close]) { activeDetail = nil }
            }
            .appPagePadding()
            .background(AppColors.background)
            .presentationDetents([.medium])
        }
    }
}
