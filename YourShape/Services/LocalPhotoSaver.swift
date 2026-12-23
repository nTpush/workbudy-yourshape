import Foundation
import UIKit

/// 纯本地导出：把作品图片写入系统相册，不联网、不上传。
enum LocalPhotoSaver {
    private static let lock = NSLock()
    private static var pendingDelegates: [UUID: SaveDelegate] = [:]

    static func saveToPhotos(_ image: UIImage, completion: @escaping (Bool) -> Void) {
        let key = UUID()
        let delegate = SaveDelegate {
            lock.lock()
            pendingDelegates.removeValue(forKey: key)
            lock.unlock()
            completion($0)
        }
        lock.lock()
        pendingDelegates[key] = delegate
        lock.unlock()

        UIImageWriteToSavedPhotosAlbum(
            image,
            delegate,
            #selector(SaveDelegate.image(_:didFinishSavingWithError:contextInfo:)),
            nil
        )
    }

    private final class SaveDelegate: NSObject {
        private let completion: (Bool) -> Void

        init(completion: @escaping (Bool) -> Void) {
            self.completion = completion
        }

        @objc fileprivate func image(_ image: UIImage,
                                     didFinishSavingWithError error: Error?,
                                     contextInfo: UnsafeMutableRawPointer?) {
            completion(error == nil)
        }
    }
}
