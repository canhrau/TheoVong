import Foundation
import UIKit
import AVFoundation

final class MediaStorageManager {
    static let shared = MediaStorageManager()
    private init() {}

    private var mediaDirectory: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let dir = docs.appendingPathComponent("Media", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir
    }

    func url(for filename: String) -> URL {
        mediaDirectory.appendingPathComponent(filename)
    }

    func saveImageData(_ data: Data) -> MediaAttachment? {
        let filename = "\(UUID().uuidString).jpg"
        let dest = url(for: filename)
        if let img = UIImage(data: data), let jpeg = img.jpegData(compressionQuality: 0.85) {
            try? jpeg.write(to: dest, options: .atomic)
        } else {
            try? data.write(to: dest, options: .atomic)
        }
        return MediaAttachment(filename: filename, isVideo: false)
    }

    func saveVideoData(_ data: Data, fileExtension: String = "mov") -> MediaAttachment? {
        let ext = fileExtension.isEmpty ? "mov" : fileExtension
        let filename = "\(UUID().uuidString).\(ext)"
        let dest = url(for: filename)
        do {
            try data.write(to: dest, options: .atomic)
            return MediaAttachment(filename: filename, isVideo: true)
        } catch {
            return nil
        }
    }

    func deleteAttachment(_ attachment: MediaAttachment) {
        let target = url(for: attachment.filename)
        try? FileManager.default.removeItem(at: target)
    }

    func loadThumbnail(for attachment: MediaAttachment) -> UIImage? {
        let fileURL = url(for: attachment.filename)
        if !attachment.isVideo {
            return UIImage(contentsOfFile: fileURL.path)
        }
        let asset = AVAsset(url: fileURL)
        let generator = AVAssetImageGenerator(asset: asset)
        generator.appliesPreferredTrackTransform = true
        generator.maximumSize = CGSize(width: 400, height: 400)
        if let cgImage = try? generator.copyCGImage(at: CMTime(seconds: 0.2, preferredTimescale: 600), actualTime: nil) {
            return UIImage(cgImage: cgImage)
        }
        return nil
    }
}
