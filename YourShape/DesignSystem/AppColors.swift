import SwiftUI

/// YourShape 全局色彩规范。所有页面与组件必须引用此处定义的颜色，禁止就地硬编码色值。
enum AppColors {
    static let background = Color(hex: "#F7F5F0")
    static let surface = Color(hex: "#FFFFFF")
    static let primaryText = Color(hex: "#292824")
    static let secondaryText = Color(hex: "#88857E")
    static let accent = Color(hex: "#B58B78")
    static let divider = Color(hex: "#EAE7E0")
    static let disabled = Color(hex: "#D8D4CC")

    /// 用于占位图片与示例拼图的柔和辅助色，均从品牌色系衍生。
    enum Placeholder {
        static let warmSand = Color(hex: "#EFE7DF")
        static let softClay = Color(hex: "#E5D5C8")
        static let mutedSage = Color(hex: "#DCE0D6")
        static let paleBlush = Color(hex: "#F2E4DE")
    }

    /// 预览背景可选色板（第二阶段用于真实导出，第一阶段用于背景设置交互）。
    static let previewBackgrounds: [(name: String, color: Color)] = [
        ("暖白", background),
        ("纯白", surface),
        ("浅沙", Placeholder.warmSand),
        ("陶土", Placeholder.softClay),
        ("雾绿", Placeholder.mutedSage),
        ("深墨", primaryText)
    ]

    static func color(forHex hex: String) -> Color {
        Color(hex: hex)
    }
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
