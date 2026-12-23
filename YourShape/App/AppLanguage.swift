import Foundation

/// 全局界面语言。第一阶段只保存于内存，默认中文，首页可随时切换。
enum AppLanguage: String, CaseIterable, Identifiable {
    case zh
    case en

    var id: String { rawValue }

    var shortLabel: String {
        switch self {
        case .zh: return "中"
        case .en: return "EN"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .zh: return "简体中文"
        case .en: return "English"
        }
    }
}

/// 全 App 统一文案表：新增文案时同时补齐中英两份，避免页面内硬编码。
struct AppCopy {
    enum Key: String {
        // 品牌与通用
        case brandName, tagline
        case startCreating, myWorks, settingsAbout, back, done, close
        case versionLine, infoSupport, backToHome
        case languageSwitchHint

        // 底部导航
        case tabHome, tabCreate, tabGallery

        // 首页
        case featuredCases, featuredCasesSubtitle
        case recentWorks, recentWorksSubtitle
        case noWorksYet, noWorksMessage
        case caseHeart, caseStar, caseCircle, caseLetter, caseNumber, caseFlower
        case caseAccessibility, recentAccessibility, settingsAccessibility

        // 形状名称
        case shapeCircle, shapeHeart, shapeStar, shapeSquare, shapeOval, shapeFlower

        // 创作设置
        case createTitle, currentShape
        case choosePhotos, placeholderNote, selectedPhotos, photoCount
        case noPhotoSelected, noPhotoMessage, removePhotoAccessibility
        case chooseShape, chooseShapeSubtitle
        case groupBasic, groupAlphabet, groupDigits
        case mosaicDensity, densityNote, generateMosaic

        // 拼图编辑
        case editorTitle, backToCreate, backToWorks, unnamedProject
        case editorSummary, placeholderPreview
        case replacePhotos, reorderPhotos, adjustSpacing, overallSize, undo, redo
        case undoNote, adjustSizeTitle

        // 作品预览
        case previewTitle, previewSummary
        case backgroundSettings, saveWork, workSavedTitle, workSavedMessage, viewWorks
        case saveToPhotos, shareWork, exportNote, backToEditor
        case backgroundCustom
        case backgroundWarmWhite, backgroundPureWhite, backgroundSand
        case backgroundClay, backgroundMistGreen, backgroundInk

        // 我的作品
        case gallerySummary, noSavedWorks, noSavedMessage, goCreate
        case continueEdit, deleteAccessibility

        // 设置与关于
        case privacy, terms, contact, rate, about
        case privacyContent, termsContent, contactContent, rateContent, aboutContent
    }

    let language: AppLanguage

    subscript(key: Key) -> String { text(key) }

    func text(_ key: Key) -> String {
        switch language {
        case .zh: return zh[key] ?? ""
        case .en: return en[key] ?? ""
        }
    }

    func format(_ key: Key, _ arguments: CVarArg...) -> String {
        String(format: text(key), arguments: arguments)
    }

    /// 默认草稿名称按语言显示，历史作品保留用户自定义名称。
    func projectName(_ name: String) -> String {
        name == "未命名作品" ? self[.unnamedProject] : name
    }

    /// 背景色板名称（与 AppColors.previewBackgrounds 顺序一致）。
    func backgroundName(_ chineseName: String) -> String {
        switch chineseName {
        case "暖白": return self[.backgroundWarmWhite]
        case "纯白": return self[.backgroundPureWhite]
        case "浅沙": return self[.backgroundSand]
        case "陶土": return self[.backgroundClay]
        case "雾绿": return self[.backgroundMistGreen]
        case "深墨": return self[.backgroundInk]
        default: return self[.backgroundCustom]
        }
    }

    private var zh: [Key: String] {
        [
            .brandName: "聚形",
            .tagline: "瞬间的集合，成为可被看见的形状。",
            .startCreating: "开始创作",
            .myWorks: "我的作品",
            .settingsAbout: "设置与关于",
            .back: "返回",
            .done: "完成",
            .close: "关闭",
            .versionLine: "版本 1.0.0 · 本地离线版",
            .infoSupport: "信息与支持",
            .backToHome: "返回首页",
            .languageSwitchHint: "切换界面语言",

            .tabHome: "首页",
            .tabCreate: "创作",
            .tabGallery: "作品",

            .featuredCases: "精选案例",
            .featuredCasesSubtitle: "轻点案例，携带对应形状进入创作",
            .recentWorks: "最近作品",
            .recentWorksSubtitle: "本地创作记录",
            .noWorksYet: "还没有作品",
            .noWorksMessage: "开始创作你的第一张形状拼图吧。",
            .caseHeart: "爱心拼图",
            .caseStar: "星形拼图",
            .caseCircle: "圆形拼图",
            .caseLetter: "字母拼图",
            .caseNumber: "数字拼图",
            .caseFlower: "花朵拼图",
            .caseAccessibility: "%@，使用%@模板创作",
            .recentAccessibility: "继续编辑 %@",
            .settingsAccessibility: "设置与关于",

            .shapeCircle: "圆形",
            .shapeHeart: "爱心",
            .shapeStar: "星形",
            .shapeSquare: "方形",
            .shapeOval: "椭圆",
            .shapeFlower: "花朵",

            .createTitle: "创作设置",
            .currentShape: "当前形状：%@ · 模板 %@",
            .choosePhotos: "选择照片",
            .placeholderNote: "第一阶段点击将插入演示占位照片，用于验证跨页面状态传递；真实相册选择将在第二阶段接入。",
            .selectedPhotos: "已选照片",
            .photoCount: "%d 张",
            .noPhotoSelected: "尚未选择照片",
            .noPhotoMessage: "点击上方入口添加演示照片，或等待第二阶段接入系统相册。",
            .removePhotoAccessibility: "移除第 %d 张照片",
            .chooseShape: "选择形状",
            .chooseShapeSubtitle: "支持基础图形、A-Z 字母与 0-9 数字",
            .groupBasic: "常用",
            .groupAlphabet: "字母",
            .groupDigits: "数字",
            .mosaicDensity: "拼图密度",
            .densityNote: "密度仅记录到编辑配置，真实槽位计算将在第二阶段实现。",
            .generateMosaic: "生成拼图",

            .editorTitle: "拼图编辑",
            .backToCreate: "返回创作设置",
            .backToWorks: "返回作品",
            .unnamedProject: "未命名作品",
            .editorSummary: "形状：%@ · 照片 %d 张 · 密度 %d%%",
            .placeholderPreview: "占位预览：真实拼图渲染、裁剪与合成将在第二阶段实现。",
            .replacePhotos: "更换照片",
            .reorderPhotos: "照片排序",
            .adjustSpacing: "调整间距",
            .overallSize: "整体大小",
            .undo: "撤销",
            .redo: "重做",
            .undoNote: "撤销与重做入口已预留，第二阶段接入编辑历史栈后开放。",
            .adjustSizeTitle: "调整整体大小",

            .previewTitle: "作品预览",
            .previewSummary: "形状：%@ · 背景：%@",
            .backgroundSettings: "背景设置",
            .saveWork: "保存作品",
            .workSavedTitle: "已保存到本机",
            .workSavedMessage: "作品与预览图已保存在 App 沙盒中，仅保留最近 5 件，超出时自动清理最早的记录。",
            .viewWorks: "查看我的作品",
            .saveToPhotos: "保存到相册",
            .shareWork: "分享作品",
            .exportNote: "作品仅保存在本机，不会上传服务器；高清导出与保存到相册将在后续接入。",
            .backToEditor: "返回编辑",
            .backgroundCustom: "自定义",
            .backgroundWarmWhite: "暖白",
            .backgroundPureWhite: "纯白",
            .backgroundSand: "浅沙",
            .backgroundClay: "陶土",
            .backgroundMistGreen: "雾绿",
            .backgroundInk: "深墨",

            .gallerySummary: "共 %d 件作品 · 仅保留最近 5 件 · 保存在本机",
            .noSavedWorks: "还没有保存的作品",
            .noSavedMessage: "开始创作，你的作品会展示在这里。",
            .goCreate: "去创作",
            .continueEdit: "继续编辑",
            .deleteAccessibility: "删除 %@",

            .privacy: "隐私政策",
            .terms: "用户协议",
            .contact: "联系开发者",
            .rate: "评价 App",
            .about: "关于聚形",
            .privacyContent: "聚形是一款纯本地离线创作工具。你的照片不会上传至任何服务器，App 不接入网络 API、不收集个人数据、不需要注册登录。所有作品与编辑记录均保存在本机沙盒中。",
            .termsContent: "本应用仅供个人照片创作与本地保存使用。请确认你拥有所导入照片的合法使用权。所有作品仅保存在本机沙盒，不提供云端同步。",
            .contactContent: "当前为第一阶段本地开发版本，尚未接入邮件或在线反馈渠道。应用上架后可在 App Store 页面联系开发者。",
            .rateContent: "评价入口将在 App Store 上架后开放。当前版本用于验证页面架构、路由与状态传递。",
            .aboutContent: "聚形（YourShape）——瞬间的集合，成为可被看见的形状。\n\n将多张照片组合成爱心、星形、圆形、字母、数字等独特形状。第一版坚持纯本地架构：无账号、无服务器、无网络依赖。"
        ]
    }

    private var en: [Key: String] {
        [
            .brandName: "YourShape",
            .tagline: "A collection of moments, shaped to be seen.",
            .startCreating: "Start Creating",
            .myWorks: "My Works",
            .settingsAbout: "Settings & About",
            .back: "Back",
            .done: "Done",
            .close: "Close",
            .versionLine: "Version 1.0.0 · Offline Edition",
            .infoSupport: "Information & Support",
            .backToHome: "Back to Home",
            .languageSwitchHint: "Switch interface language",

            .tabHome: "Home",
            .tabCreate: "Create",
            .tabGallery: "Works",

            .featuredCases: "Featured Cases",
            .featuredCasesSubtitle: "Tap a case to begin with its shape",
            .recentWorks: "Recent Works",
            .recentWorksSubtitle: "Saved on this device",
            .noWorksYet: "No works yet",
            .noWorksMessage: "Start your first shape collage.",
            .caseHeart: "Heart",
            .caseStar: "Star",
            .caseCircle: "Circle",
            .caseLetter: "Letter",
            .caseNumber: "Number",
            .caseFlower: "Flower",
            .caseAccessibility: "%@, create with %@ template",
            .recentAccessibility: "Continue editing %@",
            .settingsAccessibility: "Settings & About",

            .shapeCircle: "Circle",
            .shapeHeart: "Heart",
            .shapeStar: "Star",
            .shapeSquare: "Square",
            .shapeOval: "Oval",
            .shapeFlower: "Flower",

            .createTitle: "Create",
            .currentShape: "Shape: %@ · Template %@",
            .choosePhotos: "Choose Photos",
            .placeholderNote: "Phase 1 inserts demo placeholder photos to verify state passing. Real photo picking arrives in Phase 2.",
            .selectedPhotos: "Selected Photos",
            .photoCount: "%d photos",
            .noPhotoSelected: "No photos selected",
            .noPhotoMessage: "Tap above to add demo photos; the system photo picker arrives in Phase 2.",
            .removePhotoAccessibility: "Remove photo %d",
            .chooseShape: "Choose Shape",
            .chooseShapeSubtitle: "Basic shapes, A–Z letters and 0–9 digits",
            .groupBasic: "Basic",
            .groupAlphabet: "Letters",
            .groupDigits: "Numbers",
            .mosaicDensity: "Mosaic Density",
            .densityNote: "Density is saved to the editor config; real slot calculation arrives in Phase 2.",
            .generateMosaic: "Generate Mosaic",

            .editorTitle: "Edit",
            .backToCreate: "Back to Create",
            .backToWorks: "Back to Works",
            .unnamedProject: "Untitled Work",
            .editorSummary: "Shape: %@ · %d photos · Density %d%%",
            .placeholderPreview: "Placeholder preview. Real rendering, cropping and compositing arrive in Phase 2.",
            .replacePhotos: "Replace Photos",
            .reorderPhotos: "Reorder Photos",
            .adjustSpacing: "Adjust Spacing",
            .overallSize: "Overall Size",
            .undo: "Undo",
            .redo: "Redo",
            .undoNote: "Undo and redo are reserved for Phase 2 editing history.",
            .adjustSizeTitle: "Adjust Overall Size",

            .previewTitle: "Preview",
            .previewSummary: "Shape: %@ · Background: %@",
            .backgroundSettings: "Background",
            .saveWork: "Save Work",
            .workSavedTitle: "Saved on This Device",
            .workSavedMessage: "Saved in the app sandbox. Only the latest 5 works are kept; older ones are removed automatically.",
            .viewWorks: "View My Works",
            .saveToPhotos: "Save to Photos",
            .shareWork: "Share Work",
            .exportNote: "Works stay on this device and are never uploaded. HD export and Save to Photos arrive later.",
            .backToEditor: "Back to Edit",
            .backgroundCustom: "Custom",
            .backgroundWarmWhite: "Warm White",
            .backgroundPureWhite: "Pure White",
            .backgroundSand: "Light Sand",
            .backgroundClay: "Soft Clay",
            .backgroundMistGreen: "Mist Green",
            .backgroundInk: "Deep Ink",

            .gallerySummary: "%d works · Latest 5 kept · Saved on this device",
            .noSavedWorks: "No saved works",
            .noSavedMessage: "Start creating and your works will appear here.",
            .goCreate: "Start Creating",
            .continueEdit: "Continue Editing",
            .deleteAccessibility: "Delete %@",

            .privacy: "Privacy Policy",
            .terms: "Terms of Use",
            .contact: "Contact Developer",
            .rate: "Rate the App",
            .about: "About YourShape",
            .privacyContent: "YourShape is a fully offline local creation tool. Your photos are never uploaded to any server. The app uses no network APIs, collects no personal data, and requires no account. All works and editing records stay in your device sandbox.",
            .termsContent: "This app is intended for personal photo creation and local storage only. Please make sure you have the right to use any photos you import. All works stay in your device sandbox with no cloud sync.",
            .contactContent: "This is the Phase 1 local development build. Email and online feedback channels are not connected yet. You can reach the developer on the App Store page after release.",
            .rateContent: "Rating will be available after the App Store release. This build verifies the page structure, routing and state passing.",
            .aboutContent: "YourShape (聚形) — A collection of moments, shaped to be seen.\n\nCombine multiple photos into hearts, stars, circles, letters, numbers and more. The first version is completely local: no account, no server, no network dependency."
        ]
    }
}
