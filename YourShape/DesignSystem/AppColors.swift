import SwiftUI
import UIKit

/// 聚形全局色彩规范。所有页面与组件必须引用此处定义的颜色，禁止就地硬编码色值。
/// 界面色随系统深浅模式自动切换；作品背景色板为固定色值，不随外观变化。
enum AppColors {
    static let background = dynamicColor(light: "#F7F5F0", dark: "#1B1A18")
    static let surface = dynamicColor(light: "#FFFFFF", dark: "#262521")
    static let primaryText = dynamicColor(light: "#292824", dark: "#F2EFE9")
    static let secondaryText = dynamicColor(light: "#88857E", dark: "#A6A199")
    static let accent = dynamicColor(light: "#B58B78", dark: "#D2A994")
    static let divider = dynamicColor(light: "#EAE7E0", dark: "#3A3833")
    static let disabled = dynamicColor(light: "#D8D4CC", dark: "#57544E")

    /// 用于占位图片与示例拼图的柔和辅助色，均从品牌色系衍生。
    enum Placeholder {
        static let warmSand = dynamicColor(light: "#EFE7DF", dark: "#3A342E")
        static let softClay = dynamicColor(light: "#E5D5C8", dark: "#4A3B31")
        static let mutedSage = dynamicColor(light: "#DCE0D6", dark: "#343A31")
        static let paleBlush = dynamicColor(light: "#F2E4DE", dark: "#463631")
    }

    /// 预览背景可选色板：属于作品本身的一部分，固定色值，不随系统深浅模式切换。
    static let previewBackgrounds: [(name: String, color: Color)] = [
        ("暖白", Color(hex: "#F7F5F0")),
        ("纯白", Color(hex: "#FFFFFF")),
        ("浅沙", Color(hex: "#EFE7DF")),
        ("陶土", Color(hex: "#E5D5C8")),
        ("雾绿", Color(hex: "#DCE0D6")),
        ("深墨", Color(hex: "#292824"))
    ]

    static func color(forHex hex: String) -> Color {
        Color(hex: hex)
    }
}

private func dynamicColor(light: String, dark: String) -> Color {
    Color(uiColor: UIColor { traits in
        UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
    })
}

extension Color {
    /// 通过 #RRGGBB 字符串创建颜色；非法字符串回退到品牌强调色。
    init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        guard cleaned.count == 6, Scanner(string: cleaned).scanHexInt64(&value) else {
            self = Color(red: 0.71, green: 0.545, blue: 0.47)
            return
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b)
    }

    var hexString: String {
        guard let components = cgColor?.components, components.count >= 3 else { return "#B58B78" }
        let r = Int(clamping: Int((components[0] * 255).rounded()))
        let g = Int(clamping: Int((components[1] * 255).rounded()))
        let b = Int(clamping: Int((components[2] * 255).rounded()))
        return String(format: "#%02X%02X%02X", r, g, b)
    }
}

extension UIColor {
    convenience init(hex: String) {
        let cleaned = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var value: UInt64 = 0
        guard cleaned.count == 6, Scanner(string: cleaned).scanHexInt64(&value) else {
            self.init(red: 0.71, green: 0.545, blue: 0.47, alpha: 1)
            return
        }
        let r = Double((value >> 16) & 0xFF) / 255.0
        let g = Double((value >> 8) & 0xFF) / 255.0
        let b = Double(value & 0xFF) / 255.0
        self.init(red: r, green: g, blue: b, alpha: 1)
    }
}
