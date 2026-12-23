import SwiftUI

/// 透明背景的棋盘格示意，仅用于界面预览，不会写入导出图片。
struct TransparentCheckerboard: View {
    var tile: CGFloat = 8

    var body: some View {
        Canvas { context, size in
            let columns = Int(ceil(size.width / tile))
            let rows = Int(ceil(size.height / tile))
            for row in 0..<rows {
                for column in 0..<columns where (row + column) % 2 == 0 {
                    let rect = CGRect(x: CGFloat(column) * tile,
                                      y: CGFloat(row) * tile,
                                      width: tile,
                                      height: tile)
                    context.fill(Path(rect), with: .color(AppColors.divider.opacity(0.55)))
                }
            }
        }
        .background(AppColors.surface)
    }
}
