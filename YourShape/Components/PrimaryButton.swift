import SwiftUI

/// 统一按钮按压反馈：轻按缩放 + 透明度变化，不干扰 ScrollView 滚动。
struct PressableButtonStyle: ButtonStyle {
    var isDisabled: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed && !isDisabled ? 0.97 : 1)
            .opacity(configuration.isPressed && !isDisabled ? 0.82 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// 短时间内重复点击同一按钮时只执行一次，避免连续点按触发两次流程。
func shouldFireButtonTap(lastTap: inout Date) -> Bool {
    let now = Date()
    guard now.timeIntervalSince(lastTap) >= 0.3 else { return false }
    lastTap = now
    return true
}

/// 品牌主按钮：强调色填充、14pt 圆角，禁用态使用全局 Disabled 色。
struct PrimaryButton: View {
    let title: String
    var systemImage: String? = nil
    var isDisabled: Bool = false
    let action: () -> Void

    @State private var lastTap = Date.distantPast

    var body: some View {
        Button {
            guard shouldFireButtonTap(lastTap: &lastTap) else { return }
            HapticFeedback.light()
            action()
        } label: {
            HStack(spacing: AppSpacing.small) {
                Text(title)
                    .font(AppTypography.button())
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 16, weight: .medium))
                }
            }
            .frame(maxWidth: .infinity, minHeight: 48)
            .background(isDisabled ? AppColors.disabled : AppColors.accent,
                        in: RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
            .foregroundStyle(AppColors.surface)
            .contentShape(RoundedRectangle(cornerRadius: AppRadius.button, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle(isDisabled: isDisabled))
        .disabled(isDisabled)
    }
}
