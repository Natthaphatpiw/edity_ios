import AVFoundation
import os
import UIKit
import UniformTypeIdentifiers

/// A picked video, picture or sound, copied into the app's own storage so it cannot disappear from under a project.
struct MediaFile: Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable { case video, image, audio }
    let id: String
    let url: URL
    let kind: Kind
    /// the name the file had in the photo library or in Files
    let name: String
    /// seconds, 0 for a picture
    var duration = 0.0
    /// after the file's own rotation
    var width = 0.0
    var height = 0.0
    var hasAudio = false
    var bytes = 0.0

    private static let storage = OSAllocatedUnfairLock(initialState: directory("guest"))
    private static func directory(_ key: String) -> URL {
        let url = URL.applicationSupportDirectory.appending(path: "drafts/\(key)/media")
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }
    static func select(_ key: String) {
        let url = directory(key)
        storage.withLock { $0 = url }
    }
    static var folder: URL { storage.withLock { $0 } }
    static func newId(_ prefix: String) -> String { prefix + "_" + String(format: "%08x", UInt32.random(in: 0...UInt32.max)) }

    /// copies (or moves) a file in and measures it
    static func take(_ source: URL, name: String? = nil, id: String = newId("ast"), move: Bool = false) async throws -> MediaFile {
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        let ext = source.pathExtension.lowercased()
        let to = folder.appending(path: ext.isEmpty ? id : "\(id).\(ext)")
        if source != to {
            try? FileManager.default.removeItem(at: to)
            do { try move ? FileManager.default.moveItem(at: source, to: to) : FileManager.default.copyItem(at: source, to: to) }
            catch { throw APIError(status: 0, message: "เก็บไฟล์ไม่สำเร็จ พื้นที่ในเครื่องอาจเต็ม") }
        }
        return try await measure(to, id: id, name: name ?? source.lastPathComponent)
    }

    static func measure(_ url: URL, id: String, name: String) async throws -> MediaFile {
        let type = UTType(filenameExtension: url.pathExtension) ?? .data
        var f = MediaFile(id: id, url: url, kind: type.conforms(to: .image) ? .image : type.conforms(to: .audio) ? .audio : .video, name: name)
        f.bytes = Double((try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
        if f.kind == .image {
            guard let s = CGImageSourceCreateWithURL(url as CFURL, nil), let p = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any], let w = p[kCGImagePropertyPixelWidth] as? Double, let h = p[kCGImagePropertyPixelHeight] as? Double else { throw unreadable(name) }
            let turned = (p[kCGImagePropertyOrientation] as? Int ?? 1) > 4
            f.width = turned ? h : w; f.height = turned ? w : h
            return f
        }
        let a = AVURLAsset(url: url)
        guard let d = try? await a.load(.duration), d.seconds.isFinite, d.seconds > 0 else { throw unreadable(name) }
        f.duration = (d.seconds * 1_000_000).rounded() / 1_000_000
        f.hasAudio = !((try? await a.loadTracks(withMediaType: .audio)) ?? []).isEmpty
        if f.kind == .video {
            guard let t = try? await a.loadTracks(withMediaType: .video).first, let (size, turn) = try? await t.load(.naturalSize, .preferredTransform) else { throw unreadable(name) }
            let r = CGRect(origin: .zero, size: size).applying(turn)
            f.width = abs(r.width).rounded(); f.height = abs(r.height).rounded()
        }
        return f
    }

    private static func unreadable(_ name: String) -> APIError { APIError(status: 400, message: "อ่านไฟล์ \(name) ไม่ได้ ลองไฟล์อื่น") }

    /// one frame as a picture; `side` is the longest edge in pixels
    func frame(at time: Double, side: CGFloat) async -> UIImage? {
        if kind == .image { return CGImageSourceCreateWithURL(url as CFURL, nil).flatMap { CGImageSourceCreateThumbnailAtIndex($0, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary) }.map { UIImage(cgImage: $0) } }
        guard kind == .video else { return nil }
        let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        g.appliesPreferredTrackTransform = true
        g.maximumSize = CGSize(width: side, height: side)
        return (try? await g.image(at: CMTime(seconds: min(time, max(0, duration - 0.05)), preferredTimescale: 600)).image).map { UIImage(cgImage: $0) }
    }

    /// the cover a saved clip gets: a frame near the start, at most 720 px, JPEG
    func poster() async -> Data? { await frame(at: min(1, duration / 4), side: 720)?.jpegData(compressionQuality: 0.82) }
}

/// Written down by name only: the folder of an app moves when the app is updated.
extension MediaFile: Codable {
    private enum Key: String, CodingKey { case id, file, kind, name, duration, width, height, hasAudio, bytes }
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: Key.self)
        self.init(id: try c.decode(String.self, forKey: .id), url: Self.folder.appending(path: try c.decode(String.self, forKey: .file)), kind: try c.decode(Kind.self, forKey: .kind), name: try c.decode(String.self, forKey: .name))
        (duration, width, height) = (try c.decode(Double.self, forKey: .duration), try c.decode(Double.self, forKey: .width), try c.decode(Double.self, forKey: .height))
        (hasAudio, bytes) = (try c.decode(Bool.self, forKey: .hasAudio), try c.decode(Double.self, forKey: .bytes))
    }
    func encode(to e: Encoder) throws {
        var c = e.container(keyedBy: Key.self)
        try c.encode(id, forKey: .id); try c.encode(url.lastPathComponent, forKey: .file); try c.encode(kind, forKey: .kind); try c.encode(name, forKey: .name)
        try c.encode(duration, forKey: .duration); try c.encode(width, forKey: .width); try c.encode(height, forKey: .height)
        try c.encode(hasAudio, forKey: .hasAudio); try c.encode(bytes, forKey: .bytes)
    }
}
