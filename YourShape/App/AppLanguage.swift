import Foundation

/// 全局界面语言。默认中文，首页可随时切换。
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
        case welcomeTitle, welcomeAuthor, welcomeSkip
        case startCreating, myWorks, settingsAbout, back, done, close
        case rendering, processing, importingPhotos, replacingPhoto, savingWork, exportingImage
        case versionLine, infoSupport, backToHome
        case languageSwitchHint

        // 底部导航
        case tabHome, tabCreate, tabGallery

        // 首页
        case featuredCases
        case recentWorks, recentWorksSubtitle
        case noWorksYet, noWorksMessage
        case caseHeart, caseStar, caseCircle, caseLetter, caseNumber, caseFlower
        case caseAccessibility, recentAccessibility, settingsAccessibility

        // 形状名称
        case shapeCircle, shapeHeart, shapeStar, shapeSquare, shapeOval, shapeFlower

        // 创作设置
        case createTitle, currentShape
        case choosePhotos, selectedPhotos, photoCount, photoCountRule, photoCountWarning
        case noPhotoSelected, noPhotoMessage, removePhotoAccessibility
        case chooseShape, chooseShapeSubtitle
        case groupBasic, groupAlphabet, groupDigits
        case mosaicDensity, generateMosaic

        // 拼图编辑
        case editorTitle, backToCreate, backToWorks, unnamedProject
        case editorSummary
        case replacePhotos, replaceSingle, acceptRepetition, repetitionNotice, tapToReplace
        case adjustSpacing, overallSize, adjustSizeTitle
        case photoAssignment, assignmentSequential, assignmentShuffled, assignmentBalanced
        case mosaicScheme, schemeDefault, schemeCluster, schemeClip, imageCount, imageCountAuto, resetAuto
        case undo, redo

        // 作品预览
        case previewTitle, previewSummary
        case backgroundSettings, saveWork, workSavedTitle, workSavedMessage, viewWorks
        case exportNote, exportImage, exportSuccessTitle, exportSuccessMessage
        case exportFailureTitle, exportFailureMessage, backToEditor
        case backgroundCustom, backgroundTransparent, backgroundFixed
        case backgroundOne, backgroundTwo, backgroundThree, backgroundFour, backgroundFive
        case backgroundWarmWhite, backgroundPureWhite, backgroundSand
        case backgroundClay, backgroundMistGreen, backgroundInk

        // 我的作品
        case gallerySummary, noSavedWorks, noSavedMessage, goCreate
        case previewWork, continueEdit, deleteAccessibility, workDeleted, undoDelete

        // 设置与关于
        case privacy, terms, about
        case termsContent, aboutContent
        case contactAuthor, copyEmail, emailCopiedTitle, emailCopiedMessage
        case localStorage, savedWorksCount, clearWorks, clearWorksConfirmTitle, clearWorksConfirmMessage
        case photoPermission, photoPermissionContent, openSystemSettings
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

    /// 按界面语言格式化作品日期，避免中文界面出现英文日期。
    func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: language == .zh ? "zh_CN" : "en_US")
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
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
        case "固定背景": return self[.backgroundFixed]
        case "背景一": return self[.backgroundOne]
        case "背景二": return self[.backgroundTwo]
        case "背景三": return self[.backgroundThree]
        case "背景四": return self[.backgroundFour]
        case "背景五": return self[.backgroundFive]
        case "无背景": return self[.backgroundTransparent]
        default: return self[.backgroundCustom]
        }
    }

    private var zh: [Key: String] {
        [
            .brandName: "聚形",
            .rendering: "正在拼合照片…",
            .processing: "正在处理…",
            .importingPhotos: "正在导入照片…",
            .replacingPhoto: "正在替换照片…",
            .savingWork: "正在保存作品…",
            .exportingImage: "正在导出图片…",
            .tagline: "瞬间的集合，成为可被看见的形状。",
            .welcomeTitle: "聚形。",
            .welcomeAuthor: "春见",
            .welcomeSkip: "轻点进入聚形",
            .startCreating: "开始创作",
            .myWorks: "我的作品",
            .settingsAbout: "设置与关于",
            .back: "返回",
            .done: "完成",
            .close: "关闭",
            .versionLine: "版本 %@ (%@) · 本地离线版",
            .infoSupport: "信息与支持",
            .backToHome: "返回首页",
            .languageSwitchHint: "切换界面语言",

            .tabHome: "首页",
            .tabCreate: "创作",
            .tabGallery: "作品",

            .featuredCases: "精选案例",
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
            .currentShape: "当前形状：%@",
            .choosePhotos: "选择照片",
            .selectedPhotos: "已选照片",
            .photoCount: "%d 张",
            .photoCountRule: "请选择 %d–%d 张照片",
            .photoCountWarning: "至少需要 %d 张照片才能生成拼图。",
            .noPhotoSelected: "尚未选择照片",
            .noPhotoMessage: "点击上方入口添加照片。",
            .removePhotoAccessibility: "移除第 %d 张照片",
            .chooseShape: "选择形状",
            .chooseShapeSubtitle: "支持基础图形、A-Z 字母与 0-9 数字",
            .groupBasic: "常用",
            .groupAlphabet: "字母",
            .groupDigits: "数字",
            .mosaicDensity: "拼图密度",
            .generateMosaic: "生成拼图",

            .editorTitle: "拼图编辑",
            .backToCreate: "返回创作设置",
            .backToWorks: "返回作品",
            .unnamedProject: "未命名作品",
            .editorSummary: "形状：%@ · 照片 %d 张 · 密度 %d%%",
            .replacePhotos: "更换照片",
            .replaceSingle: "替换单张",
            .acceptRepetition: "接受重复",
            .repetitionNotice: "该图形需要 %d 张图片，已选 %d 张照片，其中 %d 张将重复使用。",
            .tapToReplace: "点「替换单张」或双击带红点的图片，可单独替换",
            .adjustSpacing: "调整间距",
            .overallSize: "整体大小",
            .adjustSizeTitle: "调整整体大小",
            .photoAssignment: "照片分配",
            .assignmentSequential: "顺序",
            .assignmentShuffled: "随机",
            .assignmentBalanced: "均衡",
            .mosaicScheme: "拼图方案",
            .schemeDefault: "默认",
            .schemeCluster: "聚合",
            .schemeClip: "裁剪",
            .imageCount: "图片张数",
            .imageCountAuto: "自动 · %d",
            .resetAuto: "恢复自动",
            .undo: "撤销",
            .redo: "重做",

            .previewTitle: "作品预览",
            .previewSummary: "形状：%@ · 背景：%@",
            .backgroundSettings: "背景设置",
            .saveWork: "保存作品",
            .workSavedTitle: "已保存到本机",
            .workSavedMessage: "作品与预览图已保存在 App 沙盒中，仅保留最近 5 件，超出时自动清理最早的记录。",
            .viewWorks: "查看我的作品",
            .exportNote: "作品仅保存在本机，仅当你主动导出时才写入相册，不会上传服务器。",
            .exportImage: "导出到相册",
            .exportSuccessTitle: "已保存到相册",
            .exportSuccessMessage: "图片已导出到本机相册。",
            .exportFailureTitle: "保存失败",
            .exportFailureMessage: "未能写入相册，请检查相册访问权限或稍后重试。",
            .backToEditor: "返回编辑",
            .backgroundCustom: "自定义",
            .backgroundTransparent: "无背景",
            .backgroundFixed: "固定背景",
            .backgroundOne: "背景一",
            .backgroundTwo: "背景二",
            .backgroundThree: "背景三",
            .backgroundFour: "背景四",
            .backgroundFive: "背景五",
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
            .previewWork: "预览作品",
            .continueEdit: "继续编辑",
            .deleteAccessibility: "删除 %@",
            .workDeleted: "已删除作品",
            .undoDelete: "撤销",

            .privacy: "隐私政策",
            .terms: "用户协议",
            .about: "关于聚形",
            .termsContent: "本应用仅供个人照片创作与本地保存使用。请确认你拥有所导入照片的合法使用权。所有作品仅保存在本机沙盒，不提供云端同步。",
            .aboutContent: "聚形（YourShape）——瞬间的集合，成为可被看见的形状。\n\n将多张照片组合成爱心、星形、圆形、字母、数字等独特形状。坚持纯本地架构：无账号、无服务器、无网络依赖。",
            .contactAuthor: "联系作者",
            .copyEmail: "复制邮箱",
            .emailCopiedTitle: "已复制邮箱",
            .emailCopiedMessage: "邮箱地址已复制。",
            .localStorage: "本地存储",
            .savedWorksCount: "已保存 %d / %d 件作品",
            .clearWorks: "清空本地作品",
            .clearWorksConfirmTitle: "清空本地作品？",
            .clearWorksConfirmMessage: "将删除本机保存的全部作品与预览图，此操作不可恢复。",
            .photoPermission: "相册权限说明",
            .photoPermissionContent: "导出作品图片时，App 仅请求「添加到相册」权限，用于把图片保存到你的本机相册；不会读取或上传你的原有照片。",
            .openSystemSettings: "前往系统设置"
        ]
    }

    private var en: [Key: String] {
        [
            .brandName: "YourShape",
            .rendering: "Assembling your mosaic…",
            .processing: "Processing…",
            .importingPhotos: "Importing photos…",
            .replacingPhoto: "Replacing photo…",
            .savingWork: "Saving work…",
            .exportingImage: "Exporting image…",
            .tagline: "A collection of moments, shaped to be seen.",
            .welcomeTitle: "YourShape.",
            .welcomeAuthor: "春见",
            .welcomeSkip: "Tap to enter YourShape",
            .startCreating: "Start Creating",
            .myWorks: "My Works",
            .settingsAbout: "Settings & About",
            .back: "Back",
            .done: "Done",
            .close: "Close",
            .versionLine: "Version %@ (%@) · Offline Edition",
            .infoSupport: "Information & Support",
            .backToHome: "Back to Home",
            .languageSwitchHint: "Switch interface language",

            .tabHome: "Home",
            .tabCreate: "Create",
            .tabGallery: "Works",

            .featuredCases: "Featured Cases",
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
            .currentShape: "Shape: %@",
            .choosePhotos: "Choose Photos",
            .selectedPhotos: "Selected Photos",
            .photoCount: "%d photos",
            .photoCountRule: "Select %d–%d photos",
            .photoCountWarning: "Select at least %d photos to generate a mosaic.",
            .noPhotoSelected: "No photos selected",
            .noPhotoMessage: "Tap above to add photos.",
            .removePhotoAccessibility: "Remove photo %d",
            .chooseShape: "Choose Shape",
            .chooseShapeSubtitle: "Basic shapes, A–Z letters and 0–9 digits",
            .groupBasic: "Basic",
            .groupAlphabet: "Letters",
            .groupDigits: "Numbers",
            .mosaicDensity: "Mosaic Density",
            .generateMosaic: "Generate Mosaic",

            .editorTitle: "Edit",
            .backToCreate: "Back to Create",
            .backToWorks: "Back to Works",
            .unnamedProject: "Untitled Work",
            .editorSummary: "Shape: %@ · %d photos · Density %d%%",
            .replacePhotos: "Replace Photos",
            .replaceSingle: "Replace One",
            .acceptRepetition: "Keep Repeats",
            .repetitionNotice: "This shape needs %d images from %d photos, so %d images will be repeated.",
            .tapToReplace: "Tap Replace One or double-tap an image with a red dot to replace it",
            .adjustSpacing: "Adjust Spacing",
            .overallSize: "Overall Size",
            .adjustSizeTitle: "Adjust Overall Size",
            .photoAssignment: "Photo Assignment",
            .assignmentSequential: "Orderly",
            .assignmentShuffled: "Random",
            .assignmentBalanced: "Balanced",
            .mosaicScheme: "Mosaic Style",
            .schemeDefault: "Classic",
            .schemeCluster: "Cluster",
            .schemeClip: "Clip",
            .imageCount: "Image Count",
            .imageCountAuto: "Auto · %d",
            .resetAuto: "Auto",
            .undo: "Undo",
            .redo: "Redo",

            .previewTitle: "Preview",
            .previewSummary: "Shape: %@ · Background: %@",
            .backgroundSettings: "Background",
            .saveWork: "Save Work",
            .workSavedTitle: "Saved on This Device",
            .workSavedMessage: "Saved in the app sandbox. Only the latest 5 works are kept; older ones are removed automatically.",
            .viewWorks: "View My Works",
            .exportNote: "Works stay on this device. Images are written to Photos only when you choose to export; nothing is uploaded.",
            .exportImage: "Save to Photos",
            .exportSuccessTitle: "Saved to Photos",
            .exportSuccessMessage: "The image was exported to your photo library.",
            .exportFailureTitle: "Save Failed",
            .exportFailureMessage: "Could not write to Photos. Check photo library permission and try again.",
            .backToEditor: "Back to Edit",
            .backgroundCustom: "Custom",
            .backgroundTransparent: "Transparent",
            .backgroundFixed: "Fixed Background",
            .backgroundOne: "Background 1",
            .backgroundTwo: "Background 2",
            .backgroundThree: "Background 3",
            .backgroundFour: "Background 4",
            .backgroundFive: "Background 5",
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
            .previewWork: "Preview Work",
            .continueEdit: "Continue Editing",
            .deleteAccessibility: "Delete %@",
            .workDeleted: "Work Deleted",
            .undoDelete: "Undo",

            .privacy: "Privacy Policy",
            .terms: "Terms of Use",
            .about: "About YourShape",
            .termsContent: "This app is intended for personal photo creation and local storage only. Please make sure you have the right to use any photos you import. All works stay in your device sandbox with no cloud sync.",
            .aboutContent: "YourShape (聚形) — A collection of moments, shaped to be seen.\n\nCombine multiple photos into hearts, stars, circles, letters, numbers and more. Completely local: no account, no server, no network dependency.",
            .contactAuthor: "Contact",
            .copyEmail: "Copy Email",
            .emailCopiedTitle: "Email Copied",
            .emailCopiedMessage: "The email address was copied.",
            .localStorage: "Local Storage",
            .savedWorksCount: "%d / %d works saved",
            .clearWorks: "Clear Saved Works",
            .clearWorksConfirmTitle: "Clear Saved Works?",
            .clearWorksConfirmMessage: "All works and previews saved on this device will be deleted. This cannot be undone.",
            .photoPermission: "Photo Library Permission",
            .photoPermissionContent: "When exporting a work, the app only requests permission to add photos to your library, so it can save the exported image. It does not read or upload your existing photos.",
            .openSystemSettings: "Open Settings"
        ]
    }
}
