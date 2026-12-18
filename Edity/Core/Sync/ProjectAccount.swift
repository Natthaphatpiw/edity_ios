import Foundation
import ImageIO
import UIKit
import UniformTypeIdentifiers

/// The account's side of the projects, as `ProjectSync` asks for it. The tests put an account of their own in its place.
@MainActor
struct ProjectAccount {
    struct Detail { var project: CloudProject; var timeline: Data?; var files: [ProjectFile] }

    var signedIn: @MainActor () -> Bool
    /// footage may go over the line there is now
    var filesMayGo: @MainActor () -> Bool
    var list: @MainActor (_ cursor: String?) async throws -> CloudProjects
    /// one project; its timeline only when it is at another version than `have`
    var read: @MainActor (_ id: String, _ have: Int) async throws -> Detail
    var save: @MainActor (_ id: String, _ body: Data) async throws -> SavedProject
    /// `version`: the one this phone had. At another one nothing is deleted
    var delete: @MainActor (_ id: String, _ version: Int) async throws -> DeletedProject
    /// bytes left for files, and the largest file the plan takes
    var room: @MainActor () async throws -> (left: Double, largest: Double)
    /// puts a file of this phone in the account, under its asset id. `parts`: where what is done of it is written down
    var send: @MainActor (_ file: URL, _ asset: MediaAsset, _ parts: URL, _ progress: @escaping @MainActor (Double) -> Void) async throws -> Void
    /// brings a file of the account to `parts`, going on where it stopped, and says where the whole file is
    var fetch: @MainActor (_ file: ProjectFile, _ parts: URL, _ progress: @escaping @MainActor (Double) -> Void) async throws -> URL

    /// the account said that somebody else is signed in by now
    var whoIsIt: @MainActor () async -> Void

    private static func path(_ id: String) -> String { "/v1/projects/\(id.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_"))) ?? id)" }

    /// Every call names the account the projects belong to. Who is signed in may have changed since; then the server does nothing.
    static func live(for owner: String?) -> ProjectAccount {
        let whose = ["X-Edity-Account": owner ?? ""]
        return ProjectAccount(
            signedIn: { Keychain.read(.api) != nil },
            filesMayGo: { Net.shared.files },
            list: { try await API.get("/v1/projects", ["limit": "100", "cursor": $0], headers: whose) },
            read: { id, have in try await Task.detached { try await detail(API.bytes(path(id) + "?have=\(have)", headers: whose)) }.value },
            save: { try await API.send("PUT", path($0), API.Ready(json: $1), timeout: 60, headers: whose) },
            delete: { try await API.send("DELETE", path($0) + "?version=\($1)", headers: whose) },
            room: {
                let p: PlanState = try await API.get("/v1/hub/plan")
                return (p.storage.limitBytes - p.storage.usedBytes, p.plans[p.plan.rawValue]?.maxVideoBytes ?? .infinity)
            },
            send: { file, a, parts, progress in
                let (url, made) = try await Task.detached { try readable(file, a) }.value
                defer { if made { try? FileManager.default.removeItem(at: url) } }
                let name = URL(filePath: a.name).deletingPathExtension().lastPathComponent + "." + url.pathExtension
                let sent = try await Upload.file(url, as: .project(owner ?? ""), name: name, type: type(of: url, a), held: parts.appending(path: "\(a.id).sent.json"), progress: progress)
                try await API.tell("POST", "/v1/projects/files", KeepFileRequest(assetId: a.id, url: sent.url, name: a.name), headers: whose)
            },
            fetch: { try await FilePieces.fetch($0, into: $1, progress: $2) },
            whoIsIt: { await Session.shared.refresh() }
        )
    }

    /// Answered as bytes: the timeline is kept as it came, see `Unread`.
    nonisolated static func detail(_ d: Data) throws -> Detail {
        struct Facts: Decodable { var project: CloudProject; var files: [ProjectFile]? }
        guard let facts = try? JSONDecoder().decode(Facts.self, from: d), let all = try? JSONSerialization.jsonObject(with: d) as? [String: Any] else { throw APIError(status: 200, message: "อ่านคำตอบจากเซิร์ฟเวอร์ไม่ได้ ลองอัปเดตแอปแล้วเปิดใหม่") }
        return Detail(project: facts.project, timeline: (all["data"] as? [String: Any]).flatMap { try? JSONSerialization.data(withJSONObject: $0) }, files: facts.files ?? [])
    }

    private nonisolated static func type(of f: URL, _ a: MediaAsset) -> String {
        let t = UTType(filenameExtension: f.pathExtension)?.preferredMIMEType ?? ""
        return t.contains(/^(video|image|audio)\//) ? t : a.isVideo ? "video/mp4" : a.isAudio ? "audio/mpeg" : "image/jpeg"
    }

    /// A photo of an iPhone is a HEIC file, which no browser but Safari opens: the account gets it as JPEG, with the same pixels. True when a copy was made.
    private nonisolated static func readable(_ f: URL, _ a: MediaAsset) throws -> (URL, Bool) {
        guard a.isImage, ["heic", "heif"].contains(f.pathExtension.lowercased()), let s = CGImageSourceCreateWithURL(f as CFURL, nil) else { return (f, false) }
        let clear = (CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [CFString: Any])?[kCGImagePropertyHasAlpha] as? Bool == true
        let to = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).\(clear ? "png" : "jpg")")
        guard let d = CGImageDestinationCreateWithURL(to as CFURL, (clear ? UTType.png : .jpeg).identifier as CFString, 1, nil) else { return (f, false) }
        CGImageDestinationAddImageFromSource(d, s, 0, [kCGImageDestinationLossyCompressionQuality: 0.92] as CFDictionary)
        return CGImageDestinationFinalize(d) ? (to, true) : (f, false)
    }
}

/// The small picture of a project in the account's list, a data URL the server takes up to 60,000 characters of.
enum ProjectThumb {
    static func read(_ address: String) -> Data? {
        guard address.hasPrefix("data:image/"), let d = address.split(separator: ",", maxSplits: 1).last else { return nil }
        return Data(base64Encoded: String(d))
    }
    static func make(_ cover: Data?) -> String? {
        guard let cover, let s = CGImageSourceCreateWithData(cover as CFData, nil) else { return nil }
        for side in [320, 200] {
            let small = CGImageSourceCreateThumbnailAtIndex(s, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: side] as CFDictionary)
            if let d = small.flatMap({ UIImage(cgImage: $0).jpegData(compressionQuality: 0.7) }), d.count < 44_000 { return "data:image/jpeg;base64," + d.base64EncodedString() }
        }
        return nil
    }
}
