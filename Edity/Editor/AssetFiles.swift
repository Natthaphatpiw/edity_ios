import Foundation
import os

/// Where the bytes of a project's media are on this phone. Files are found by asset id; the project itself never holds a path.
enum AssetFiles {
    private static let known = OSAllocatedUnfairLock(initialState: [String: URL]())

    static func url(_ a: MediaAsset) -> URL? {
        if let built = ShelfSound.bundled(a.libraryId) { return built }
        if let hit = known.withLock({ $0[a.id] }), FileManager.default.fileExists(atPath: hit.path) { return hit }
        guard let found = Projects.file(a.id) else { return nil }
        known.withLock { $0[a.id] = found }
        return found
    }

    static func data(_ a: MediaAsset) -> Data? { StillStore.inline(a.url) ?? url(a).flatMap { try? Data(contentsOf: $0, options: .mappedIfSafe) } }

    /// on the phone already, or a card that is drawn
    static func has(_ a: MediaAsset) -> Bool { a.isPlaceholder || a.url.hasPrefix("data:") || url(a) != nil }

    /// Brings a file with an address onto the phone, under the same asset id.
    static func fetch(_ a: MediaAsset) async -> Bool {
        if has(a) { return true }
        guard let from = address(a) else { return false }
        guard let (file, answer) = try? await URLSession.shared.download(from: from), (answer as? HTTPURLResponse)?.statusCode == 200 else { return false }
        let ext = from.pathExtension.isEmpty ? (a.isAudio ? "mp3" : a.isImage ? "jpg" : "mp4") : from.pathExtension.lowercased()
        let to = MediaFile.folder.appending(path: "\(a.id).\(ext)")
        try? FileManager.default.removeItem(at: to)
        return (try? FileManager.default.moveItem(at: file, to: to)) != nil
    }

    static func address(_ a: MediaAsset) -> URL? {
        if a.url.hasPrefix("http") { return URL(string: a.url) }
        return a.url.hasPrefix("/") ? Hosts.media(a.url) : nil
    }
}
