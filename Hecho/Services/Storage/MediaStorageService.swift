import Foundation
import UIKit

/// Stores user photos/videos and returns a URL to persist on the model.
///
/// Local implementation writes into Application Support and returns `hecho-media://<file>`
/// URLs (stable across app updates, unlike absolute container paths). A cloud implementation
/// would upload to the backend's signed-URL endpoint and return an `https://` URL.
protocol MediaStorageService: Sendable {
    func storeImage(_ data: Data) async throws -> URL
    func storeVideo(from fileURL: URL) async throws -> URL
    /// Converts a stored URL into something loadable (file or https URL).
    func resolve(_ url: URL) -> URL
}

enum MediaStorageError: LocalizedError {
    case unreadableImage
    var errorDescription: String? { "That photo couldn't be read. Try a different one." }
}

struct LocalMediaStore: MediaStorageService {
    static let scheme = "hecho-media"

    static var directory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent("Media", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    func storeImage(_ data: Data) async throws -> URL {
        // Re-encode as JPEG and cap size to keep the on-device library small.
        let jpeg = try await Task.detached(priority: .userInitiated) { () throws -> Data in
            guard let image = UIImage(data: data) else { throw MediaStorageError.unreadableImage }
            let resized = image.resized(maxDimension: 2048)
            guard let out = resized.jpegData(compressionQuality: 0.82) else { throw MediaStorageError.unreadableImage }
            return out
        }.value
        let name = UUID().uuidString + ".jpg"
        try jpeg.write(to: Self.directory.appendingPathComponent(name), options: .atomic)
        return URL(string: "\(Self.scheme)://\(name)")!
    }

    func storeVideo(from fileURL: URL) async throws -> URL {
        let name = UUID().uuidString + "." + (fileURL.pathExtension.isEmpty ? "mov" : fileURL.pathExtension)
        try FileManager.default.copyItem(at: fileURL, to: Self.directory.appendingPathComponent(name))
        return URL(string: "\(Self.scheme)://\(name)")!
    }

    func resolve(_ url: URL) -> URL { Self.resolveURL(url) }

    static func resolveURL(_ url: URL) -> URL {
        guard url.scheme == scheme, let name = url.host() else { return url }
        return directory.appendingPathComponent(name)
    }

    static func deleteFileIfLocal(_ url: URL) {
        guard url.scheme == scheme else { return }
        try? FileManager.default.removeItem(at: resolveURL(url))
    }
}

extension UIImage {
    func resized(maxDimension: CGFloat) -> UIImage {
        let largest = max(size.width, size.height)
        guard largest > maxDimension else { return self }
        let scale = maxDimension / largest
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
