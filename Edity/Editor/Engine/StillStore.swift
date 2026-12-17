import CoreGraphics
import Foundation
import ImageIO
import Metal
import UIKit

/// Pictures of a project as textures: read at the size they are shown, turned the right way up, kept while they are used.
final class StillStore: @unchecked Sendable {
    private let kit: RenderKit
    private let kept = Keep<PictureSource>(bytes: PictureRoom.here.stills)
    private let lock = NSLock()
    /// the longest side a picture is read at
    var side: Int
    /// where an asset's bytes are: a file on the phone, or inside its address
    var find: (MediaAsset) -> Data?

    private var warning: (any NSObjectProtocol)?

    init(_ kit: RenderKit, side: Int = 2560, find: @escaping (MediaAsset) -> Data?) {
        (self.kit, self.side, self.find) = (kit, side, find)
        // the phone runs out of memory: pictures can be read again, a closed app loses the export
        warning = NotificationCenter.default.addObserver(forName: UIApplication.didReceiveMemoryWarningNotification, object: nil, queue: nil) { [weak self] _ in
            // a picture may just be being read, and the screen must not wait for it
            DispatchQueue.global(qos: .utility).async { self?.forget() }
        }
    }

    deinit { if let warning { NotificationCenter.default.removeObserver(warning) } }

    /// a new frame begins
    func next() {
        lock.lock()
        kept.next()
        lock.unlock()
    }

    func picture(_ a: MediaAsset) -> PictureSource? {
        var h = Hasher()
        h.combine(a.id)
        h.combine(a.url)
        h.combine(side)
        let key = h.finalize()
        lock.lock()
        defer { lock.unlock() }
        if let hit = kept[key] { return hit.planes.isEmpty ? nil : hit }
        guard let image = read(a), let b = Bitmap(width: image.width, height: image.height) else {
            kept.set(key, PictureSource(planes: [], size: .zero), bytes: 64)
            return nil
        }
        b.context.translateBy(x: 0, y: CGFloat(b.height))
        b.context.scaleBy(x: 1, y: -1)
        b.context.interpolationQuality = .high
        b.context.draw(image, in: CGRect(x: 0, y: 0, width: b.width, height: b.height))
        guard let t = kit.texture(b, levels: true) else { return nil }
        // the size of the file itself decides how a picture fits, not the size it was read at
        let made = PictureSource(planes: [t], size: a.pixels ?? CGSize(width: b.width, height: b.height), stamp: key)
        kept.set(key, made, bytes: b.width * b.height * 5)
        return made
    }

    private func read(_ a: MediaAsset) -> CGImage? {
        if a.isPlaceholder, let card = SlotCard.image(a) { return card }
        guard let data = find(a), let src = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary) else { return nil }
        return CGImageSourceCreateThumbnailAtIndex(src, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side, kCGImageSourceShouldCacheImmediately: true,
        ] as CFDictionary)
    }

    /// an asset whose file arrived or changed is read again
    func forget() {
        lock.lock()
        kept.empty()
        lock.unlock()
    }

    static func inline(_ url: String) -> Data? {
        guard url.hasPrefix("data:"), let comma = url.firstIndex(of: ",") else { return nil }
        return url[..<comma].contains(";base64") ? Data(base64Encoded: String(url[url.index(after: comma)...]), options: .ignoreUnknownCharacters) : nil
    }
}
