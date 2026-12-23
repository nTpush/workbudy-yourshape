import SwiftUI

/// 统一背景呈现：固定 A4 海报底图 / 无背景棋盘格 / 兼容旧作品的纯色。
/// 预览、编辑与作品展示共用此组件，保证「爱心拼图 + 固定背景」所见即所得。
struct MosaicBackgroundView: View {
    let configuration: EditorConfiguration

    var body: some View {
        ZStack {
            if configuration.isTransparentBackground {
                TransparentCheckerboard()
            } else if let imageName = configuration.backgroundImageName {
                if let image = LocalImages.uiImage(named: imageName) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    AppColors.color(forHex: "#F7F5F0")
                }
            } else {
                configuration.backgroundColor
            }
        }
    }
}
