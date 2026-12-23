import SwiftUI

/// 统一底部导航：选中态强调色、未选中态弱化，自动遵循底部安全区域。
struct AppTabBar: View {
    @EnvironmentObject private var appState: AppState
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                let isSelected = selected == tab
                let title = tab.title(appState.language)
                Button {
                    selected = tab
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: tab.systemImage)
                            .font(.system(size: 20, weight: isSelected ? .medium : .regular))
                        Text(title)
                            .font(.system(size: 11, weight: isSelected ? .medium : .regular))
                    }
                    .foregroundStyle(isSelected ? AppColors.accent : AppColors.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title)
                .accessibilityAddTraits(isSelected ? [.isSelected] : [])
            }
        }
        .background(AppColors.surface)
        .overlay(alignment: .top) {
            Rectangle()
                .fill(AppColors.divider)
                .frame(height: 1)
        }
    }
}
