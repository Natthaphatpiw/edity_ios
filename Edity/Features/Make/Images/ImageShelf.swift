import UIKit

/// A picture made, changed, found or brought in, and what made it.
struct ShelfImage: Codable, Identifiable, Hashable {
    var id = ""
    /// the file's name in the shelf's folder
    var file = ""
    var prompt = ""
    /// the words the AI really drew from, when they were rewritten
    var enhanced: String?
    var style = "", aspect = "1:1"
    /// gemini, openai, upload, library
    var maker = "gemini"
    var transparent = false
    var width = 0.0, height = 0.0
    var made = Date.now
    var editedFrom: String?
    var credit: ImageCredit?

    var url: URL { ImageShelf.folder.appending(path: file) }
    var drawn: Bool { maker == "gemini" || maker == "openai" }
}

/// The pictures of one account, kept on this phone: the newest forty.
enum ImageShelf {
    static let limit = 40
    static let folder: URL = { let u = URL.applicationSupportDirectory.appending(path: "images"); try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u }()
    private static func list(_ owner: String) -> URL { folder.appending(path: "\(owner).json") }

    static func load(_ owner: String) -> [ShelfImage] {
        guard !owner.isEmpty, let d = try? Data(contentsOf: list(owner)), let all = try? JSONDecoder().decode([ShelfImage].self, from: d) else { return [] }
        return all.filter { FileManager.default.fileExists(atPath: $0.url.path(percentEncoded: false)) }
    }
    /// what stays; false when the phone refused to keep the list
    static func save(_ all: [ShelfImage], _ owner: String) -> (kept: [ShelfImage], ok: Bool) {
        let newest = Array(all.prefix(limit))
        all.dropFirst(limit).forEach(drop)
        guard !owner.isEmpty else { return (newest, true) }
        do { try JSONEncoder().encode(newest).write(to: list(owner), options: .atomic); return (newest, true) } catch { return (newest, false) }
    }
    static func drop(_ i: ShelfImage) { try? FileManager.default.removeItem(at: i.url) }
}

/// Pictures in and out of the AI. The sizes and the white edge are the web's (`lib/ai/images.ts`).
enum PictureWork {
    struct Ready: Sendable { let data: Data, ext: String, size: CGSize }

    /// at most `side` px, the white around it cut away when the AI could only draw on white
    static func prepare(_ raw: Data, cutout: Bool, side: CGFloat = 1400) async -> Ready? {
        guard let s = CGImageSourceCreateWithData(raw as CFData, nil),
              let small = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary) else { return nil }
        let image = cutout ? cutWhite(small) ?? small : small
        let clear = ![.none, .noneSkipLast, .noneSkipFirst].contains(image.alphaInfo), ui = UIImage(cgImage: image)
        guard let d = clear ? ui.pngData() : ui.jpegData(compressionQuality: 0.9) else { return nil }
        return Ready(data: d, ext: clear ? "png" : "jpg", size: CGSize(width: image.width, height: image.height))
    }

    /// a picture to be changed, as the server takes it: at most 1280 px and 4,000,000 characters
    static func source(_ url: URL) async -> JSONValue? {
        guard let raw = try? Data(contentsOf: url), let r = await prepare(raw, cutout: false, side: 1280) else { return nil }
        var data = r.data, type = r.ext == "png" ? "image/png" : "image/jpeg"
        if data.count > 2_900_000, let flat = UIImage(data: data)?.onWhite.jpegData(compressionQuality: 0.85) { data = flat; type = "image/jpeg" }
        return .object(["data": .string(data.base64EncodedString()), "mimeType": .string(type)])
    }

    /// near-white points joined to the border become clear
    static func cutWhite(_ i: CGImage) -> CGImage? {
        let w = i.width, h = i.height
        guard w > 0, h > 0, let c = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue), let p = c.data?.bindMemory(to: UInt8.self, capacity: w * h * 4) else { return nil }
        c.draw(i, in: CGRect(x: 0, y: 0, width: w, height: h))
        var seen = [Bool](repeating: false, count: w * h), stack: [Int] = []
        for x in 0..<w { stack += [x, (h - 1) * w + x] }
        for y in 0..<h { stack += [y * w, y * w + w - 1] }
        while let at = stack.popLast() {
            let o = at * 4
            if seen[at] || p[o] <= 236 || p[o + 1] <= 236 || p[o + 2] <= 236 { continue }
            seen[at] = true
            p[o] = 0; p[o + 1] = 0; p[o + 2] = 0; p[o + 3] = 0
            let x = at % w
            if x > 0 { stack.append(at - 1) }
            if x < w - 1 { stack.append(at + 1) }
            if at >= w { stack.append(at - w) }
            if at < (h - 1) * w { stack.append(at + w) }
        }
        return c.makeImage()
    }
}
