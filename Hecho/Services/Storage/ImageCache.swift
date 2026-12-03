import UIKit

/// Loads and caches images for local (`hecho-media://`) and remote URLs.
actor ImageLoader {
    static let shared = ImageLoader()
    private let cache = NSCache<NSURL, UIImage>()

    func image(for url: URL, maxPixel: CGFloat = 1200) async -> UIImage? {
        let resolved = LocalMediaStore.resolveURL(url)
        if let cached = cache.object(forKey: resolved as NSURL) { return cached }
        let data: Data?
        if resolved.isFileURL {
            data = try? Data(contentsOf: resolved)
        } else {
            data = try? await URLSession.shared.data(from: resolved).0
        }
        guard let data, let image = UIImage(data: data)?.resized(maxDimension: maxPixel) else { return nil }
        cache.setObject(image, forKey: resolved as NSURL)
        return image
    }
}
