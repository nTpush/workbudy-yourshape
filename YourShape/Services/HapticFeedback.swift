import UIKit

/// 纯本地触感反馈：只调用系统 Taptic Engine，不采集或上传任何数据。
/// 在不支持触感的设备或模拟器上，系统会自动忽略，不影响功能。
enum HapticFeedback {
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }

    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }
}
