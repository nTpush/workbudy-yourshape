import SwiftUI
import UIKit

/// 06 设置与关于：版本信息、本地存储管理、相册权限说明、联系作者与本地说明内容。
struct SettingsView: View {
    @EnvironmentObject private var appState: AppState
    @EnvironmentObject private var router: AppRouter
    @Environment(\.openURL) private var openURL

    private enum Detail: String, CaseIterable, Identifiable {
        case terms, about

        var id: String { rawValue }

        var titleKey: AppCopy.Key {
            switch self {
            case .terms: return .terms
            case .about: return .about
            }
        }

        var contentKey: AppCopy.Key {
            switch self {
            case .terms: return .termsContent
            case .about: return .aboutContent
            }
        }

        var symbol: String {
            switch self {
            case .terms: return "doc.text"
            case .about: return "info.circle"
            }
        }
    }

    @State private var activeDetail: Detail? = nil
    @State private var showsCopyAlert = false
    @State private var showsClearConfirm = false

    private var copy: AppCopy { appState.copy }

    private var versionLine: String {
        let info = Bundle.main.infoDictionary
        let shortVersion = info?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let buildNumber = info?["CFBundleVersion"] as? String ?? "1"
        return copy.format(.versionLine, shortVersion, buildNumber)
    }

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
                        Text(versionLine)
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                }
                .padding(.vertical, AppSpacing.small)
            }

            Section(copy[.localStorage]) {
                HStack(spacing: AppSpacing.normal) {
                    Image(systemName: "internaldrive")
                        .font(.system(size: 16))
                        .foregroundStyle(AppColors.accent)
                        .frame(width: 24)
                    Text(copy.format(.savedWorksCount,
                                     appState.projects.count,
                                     ProjectStore.maxSavedProjects))
                        .font(AppTypography.body())
                        .foregroundStyle(AppColors.primaryText)
                }
                .padding(.vertical, 4)

                Button(copy[.clearWorks], role: .destructive) {
                    showsClearConfirm = true
                }
                .font(AppTypography.body())
                .disabled(appState.projects.isEmpty)
            }

            Section(copy[.photoPermission]) {
                VStack(alignment: .leading, spacing: AppSpacing.small) {
                    Text(copy[.photoPermissionContent])
                        .font(AppTypography.caption())
                        .foregroundStyle(AppColors.secondaryText)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) {
                            openURL(url)
                        }
                    } label: {
                        HStack(spacing: AppSpacing.tight) {
                            Text(copy[.openSystemSettings])
                                .font(AppTypography.body())
                                .foregroundStyle(AppColors.accent)
                            Image(systemName: "arrow.up.right.square")
                                .font(.system(size: 13))
                                .foregroundStyle(AppColors.accent)
                        }
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)
            }

            Section(copy[.infoSupport]) {
                HStack(spacing: AppSpacing.normal) {
                    Image(systemName: "envelope")
                        .font(.system(size: 16))
                        .foregroundStyle(AppColors.accent)
                        .frame(width: 24)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(copy[.contactAuthor])
                            .font(AppTypography.body())
                            .foregroundStyle(AppColors.primaryText)
                        Text(AppAuthorInfo.contactEmail)
                            .font(AppTypography.caption())
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    Spacer(minLength: AppSpacing.small)
                    Button {
                        UIPasteboard.general.string = AppAuthorInfo.contactEmail
                        HapticFeedback.success()
                        showsCopyAlert = true
                    } label: {
                        Image(systemName: "doc.on.doc")
                            .font(.system(size: 15))
                            .foregroundStyle(AppColors.accent)
                            .frame(width: 32, height: 32)
                            .background(AppColors.surface, in: Circle())
                            .overlay {
                                Circle().stroke(AppColors.divider, lineWidth: 1)
                            }
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings_copyEmail")
                    .accessibilityLabel(copy[.copyEmail])
                }
                .padding(.vertical, 4)

                Button {
                    openURL(AppLinks.privacyPolicyURL)
                } label: {
                    HStack(spacing: AppSpacing.normal) {
                        Image(systemName: "hand.raised")
                            .font(.system(size: 16))
                            .foregroundStyle(AppColors.accent)
                            .frame(width: 24)
                        Text(copy[.privacy])
                            .font(AppTypography.body())
                            .foregroundStyle(AppColors.primaryText)
                        Spacer()
                        Image(systemName: "arrow.up.right.square")
                            .font(.system(size: 12))
                            .foregroundStyle(AppColors.secondaryText)
                    }
                    .padding(.vertical, 4)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings_privacy")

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
                    .accessibilityIdentifier("settings_\(detail.rawValue)")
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
            detailSheet(detail)
        }
        .alert(copy[.emailCopiedTitle], isPresented: $showsCopyAlert) {
            Button(copy[.done], role: .cancel) {}
        } message: {
            Text(copy[.emailCopiedMessage])
        }
        .alert(copy[.clearWorksConfirmTitle], isPresented: $showsClearConfirm) {
            Button(copy[.clearWorks], role: .destructive) {
                appState.clearAllSavedProjects()
            }
            Button(copy[.close], role: .cancel) {}
        } message: {
            Text(copy[.clearWorksConfirmMessage])
        }
    }

    private func detailSheet(_ detail: Detail) -> some View {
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
