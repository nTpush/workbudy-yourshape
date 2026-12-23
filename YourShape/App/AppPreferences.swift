import Foundation

/// 纯本地偏好设置：仅使用 App 沙盒内的 UserDefaults，不联网、不与其它 App 共享。
/// 对应 PrivacyInfo.xcprivacy 中的 NSPrivacyAccessedAPICategoryUserDefaults / CA92.1。
enum AppPreferences {
    private static let languageKey = "yourshape.language"
    private static let welcomeShownKey = "yourshape.welcomeShown"

    /// UI 测试运行时不读取持久化偏好，保证每次测试从中文默认态开始。
    private static var isUITesting: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
            || ProcessInfo.processInfo.arguments.contains("-uiTesting")
    }

    static var savedLanguage: AppLanguage {
        get {
            guard !isUITesting,
                  let raw = UserDefaults.standard.string(forKey: languageKey),
                  let language = AppLanguage(rawValue: raw) else { return .zh }
            return language
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: languageKey) }
    }

    static var hasShownWelcome: Bool {
        get { isUITesting || UserDefaults.standard.bool(forKey: welcomeShownKey) }
        set { UserDefaults.standard.set(newValue, forKey: welcomeShownKey) }
    }
}
