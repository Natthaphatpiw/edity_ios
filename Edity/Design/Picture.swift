import CryptoKit
import SwiftUI

/// A picture from the server, kept on disk. Takes a full address, `/brand/…`, or a data address. Fills its frame.
struct Picture: View {
    let address: String?
    var fit = ContentMode.fill
    @State private var image: UIImage?
    @State private var failed = false
    init(_ address: String?, fit: ContentMode = .fill) { self.address = address; self.fit = fit; _image = State(initialValue: address.flatMap { Pictures.shared.ready($0) }) }

    var body: some View {
        Color.clear
            .overlay {
                if let image { Image(uiImage: image).resizable().aspectRatio(contentMode: fit).transition(.opacity) }
                else if failed || (address ?? "").isEmpty { Duo(.image, 26).opacity(0.35) }
            }
            .clipped()
            .contentShape(.rect)
            .task(id: address) {
                guard let address, !address.isEmpty else { return }
                if let hit = Pictures.shared.ready(address) { image = hit; return }
                let got = await Pictures.shared.load(address)
                failed = got == nil
                withAnimation(.easeOut(duration: 0.15)) { image = got }
            }
    }
}

final class Pictures: @unchecked Sendable {
    static let shared = Pictures()
    private let memory: NSCache<NSString, UIImage> = { let c = NSCache<NSString, UIImage>(); c.totalCostLimit = 90 << 20; return c }()
    private let folder: URL = { let u = URL.cachesDirectory.appending(path: "pictures"); try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u }()
    private let lock = NSLock()
    private var running: [String: Task<UIImage?, Never>] = [:]

    func ready(_ address: String) -> UIImage? { memory.object(forKey: address as NSString) }

    func load(_ address: String) async -> UIImage? {
        if let hit = ready(address) { return hit }
        let task = lock.withLock {
            if let t = running[address] { return t }
            let t = Task.detached(priority: .userInitiated) { [self] () -> UIImage? in
                let image = await fetch(address)
                if let image { memory.setObject(image, forKey: address as NSString, cost: Int(image.size.width * image.size.height * image.scale * image.scale * 4)) }
                return image
            }
            running[address] = t
            return t
        }
        let image = await task.value
        lock.withLock { running[address] = nil }
        return image
    }

    private func fetch(_ address: String) async -> UIImage? {
        if address.hasPrefix("data:") { return address.split(separator: ",", maxSplits: 1).last.flatMap { Data(base64Encoded: String($0), options: .ignoreUnknownCharacters) }.flatMap(thumbnail) }
        guard let url = Hosts.media(address) else { return nil }
        // a signed address changes its tail on every read: the path names the file
        let name = SHA256.hash(data: Data(((url.host() ?? "") + url.path()).utf8)).prefix(16).map { String(format: "%02x", $0) }.joined()
        let file = folder.appending(path: name)
        if let d = try? Data(contentsOf: file), let i = thumbnail(d) { return i }
        guard let (d, r) = try? await API.session.data(from: url), (r as? HTTPURLResponse)?.statusCode == 200, let i = thumbnail(d) else { return nil }
        try? d.write(to: file)
        return i
    }

    /// never decodes a picture larger than a screen needs
    private func thumbnail(_ d: Data) -> UIImage? {
        guard let s = CGImageSourceCreateWithData(d as CFData, nil) else { return nil }
        // Prepare small covers with UIKit, which handles the original EXIF orientation.
        // Larger images still need ImageIO's bounded transform.
        let limit = 1400
        if let props = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any],
           let width = props[kCGImagePropertyPixelWidth] as? Int,
           let height = props[kCGImagePropertyPixelHeight] as? Int,
           max(width, height) <= limit, let image = UIImage(data: d) {
            return image.preparingForDisplay() ?? image
        }
        let o: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceShouldCacheImmediately: true, kCGImageSourceThumbnailMaxPixelSize: limit]
        return CGImageSourceCreateThumbnailAtIndex(s, 0, o as CFDictionary).map { UIImage(cgImage: $0) }
    }
}
