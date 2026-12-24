import SwiftUI
import PhotosUI

/// 系统照片选择器封装：多选图片，无需相册读取权限。
struct PhotoPicker: UIViewControllerRepresentable {
    let selectionLimit: Int
    let onPick: ([PHPickerResult]) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onPick: onPick)
    }

    func makeUIViewController(context: Context) -> PHPickerViewController {
        var configuration = PHPickerConfiguration()
        configuration.filter = .images
        configuration.selectionLimit = min(AppState.maxPhotos, max(1, selectionLimit))
        configuration.preferredAssetRepresentationMode = .current
        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: PHPickerViewController, context: Context) {
        // 避免复用 Coordinator 时持有旧的回调闭包与旧的槽位索引。
        context.coordinator.onPick = onPick
    }

    final class Coordinator: NSObject, PHPickerViewControllerDelegate {
        var onPick: ([PHPickerResult]) -> Void

        init(onPick: @escaping ([PHPickerResult]) -> Void) {
            self.onPick = onPick
        }

        func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
            picker.dismiss(animated: true)
            onPick(results)
        }
    }
}
