import Foundation

enum ShapeKind: String, Codable, CaseIterable, Hashable {
    case basic
    case letter
    case number
    case decorative
}

enum ShapeCategory: String, Codable, CaseIterable, Hashable {
    case classic
    case alphabet
    case digits
    case decorative
}

/// 描述拼图形状。预留 customPathIdentifier，供第二阶段接入自定义形状路径。
struct ShapeType: Identifiable, Hashable, Codable {
    let id: String
    let name: String
    let kind: ShapeKind
    let category: ShapeCategory
    let templateIdentifier: String
    var customPathIdentifier: String?
    /// 对应的内置案例/占位图资源名（仅作第一阶段展示占位）。
    let previewAssetName: String?

    // MARK: - 基础形状

    static let circle = ShapeType(
        id: "circle", name: "圆形", kind: .basic, category: .classic,
        templateIdentifier: "tpl_circle", previewAssetName: "case_circle"
    )
    static let heart = ShapeType(
        id: "heart", name: "爱心", kind: .basic, category: .classic,
        templateIdentifier: "tpl_heart", previewAssetName: "case_heart"
    )
    static let star = ShapeType(
        id: "star", name: "星形", kind: .basic, category: .classic,
        templateIdentifier: "tpl_star", previewAssetName: "case_star"
    )
    static let square = ShapeType(
        id: "square", name: "方形", kind: .basic, category: .classic,
        templateIdentifier: "tpl_square", previewAssetName: nil
    )
    static let oval = ShapeType(
        id: "oval", name: "椭圆", kind: .basic, category: .classic,
        templateIdentifier: "tpl_oval", previewAssetName: nil
    )
    static let flower = ShapeType(
        id: "flower", name: "花朵", kind: .decorative, category: .decorative,
        templateIdentifier: "tpl_flower", previewAssetName: "case_flower"
    )

    // MARK: - 字母与数字

    static func letter(_ character: Character) -> ShapeType {
        let upper = String(character).uppercased()
        return ShapeType(
            id: "letter_\(upper)",
            name: upper,
            kind: .letter,
            category: .alphabet,
            templateIdentifier: "tpl_letter_\(upper)",
            previewAssetName: upper == "A" ? "case_letter" : nil
        )
    }

    static func digit(_ character: Character) -> ShapeType {
        let digit = String(character)
        return ShapeType(
            id: "digit_\(digit)",
            name: digit,
            kind: .number,
            category: .digits,
            templateIdentifier: "tpl_digit_\(digit)",
            previewAssetName: digit == "2" ? "case_number" : nil
        )
    }

    /// 创作页支持的基本形状。
    static let basicShapes: [ShapeType] = [.circle, .heart, .star, .square, .oval]
    /// 创作页支持的 A-Z 字母。
    static let letters: [ShapeType] = "ABCDEFGHIJKLMNOPQRSTUVWXYZ".map { letter($0) }
    /// 创作页支持的 0-9 数字。
    static let digits: [ShapeType] = "0123456789".map { digit($0) }
    /// 第一版创作页完整形状列表。
    static let supportedShapes: [ShapeType] = basicShapes + letters + digits
    /// 首页精选案例对应的形状模板（点击案例传递 ShapeType，而非案例图片）。
    static let showcaseTemplates: [ShapeType] = [.heart, .star, .circle, letter("A"), digit("2"), .flower]

    /// 界面展示用名称；模型内部 name 保持规范值，便于持久化与测试稳定。
    func localizedName(_ language: AppLanguage) -> String {
        let copy = AppCopy(language: language)
        switch kind {
        case .letter, .number: return name
        case .basic, .decorative:
            switch id {
            case "circle": return copy[.shapeCircle]
            case "heart": return copy[.shapeHeart]
            case "star": return copy[.shapeStar]
            case "square": return copy[.shapeSquare]
            case "oval": return copy[.shapeOval]
            case "flower": return copy[.shapeFlower]
            default: return name
            }
        }
    }
}
