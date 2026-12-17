import AVFoundation
import Photos
import SwiftUI
import UniformTypeIdentifiers

/// Finished clips on their way into the video library and out of it again.
enum ClipLibrary {
    private struct Answer: Decodable { let video: CreatorVideo; let projectSaved: Bool? }
    /// the server keeps at most this much project text
    private static let projectLimit = 3_500_000

    /// Sends a finished clip and its poster, and records it. The project goes along without the footage, which stays on this phone.
    static func save(_ file: MediaFile, title: String, project: Project? = nil, aspect: String? = nil, source: String = "edity", parent: String? = nil, label: String? = nil, progress: (@MainActor (Double) -> Void)? = nil) async throws -> CreatorVideo {
        let archive = project.flatMap(snapshot)
        if project != nil && archive == nil { throw APIError(status: 413, message: "โปรเจกต์ใหญ่เกิน 3.5 MB ลดจำนวนคลิปหรือแยกเป็นสองโปรเจกต์ก่อนบันทึก") }
        let sent = try await Upload.file(file.url, as: .video, name: file.name, progress: progress)
        var body: [String: JSONValue] = ["url": .string(sent.url), "duration": .number(file.duration), "width": .number(file.width), "height": .number(file.height), "source": .string(source)]
        let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
        body["title"] = .string(name.isEmpty ? "คลิปจาก Edity" : String(name.prefix(100)))
        // a clip without a poster still plays
        if let poster = await file.poster(), let t = try? await Upload.data(poster, as: .image, name: "poster.jpg", type: "image/jpeg") { body["thumb"] = .string(t.url) }
        body["aspectRatio"] = (aspect ?? project?.aspectRatio.rawValue).map { .string($0) }
        body["projectJson"] = archive
        body["parentVideoId"] = parent.map { .string($0) }
        body["variantLabel"] = label.map { .string($0) }
        let a: Answer = try await API.send("POST", "/v1/hub/videos", JSONValue.object(body), timeout: 60)
        if archive != nil && (a.projectSaved == false || a.video.hasProject != true) { throw APIError(status: 409, message: "บันทึกวิดีโอแล้ว แต่ยังเก็บไทม์ไลน์ไม่ได้ โปรดเก็บร่างและไฟล์ต้นฉบับในเครื่องไว้") }
        return a.video
    }

    static func snapshot(_ p: Project) -> JSONValue? {
        var p = p
        p.assets = p.assets.map { a in var a = a; a.thumbnail = nil; a.gemini = nil; if a.source == "upload" { a.url = "" }; return a }
        guard let d = try? JSONEncoder().encode(p), d.count <= projectLimit else { return nil }
        return try? JSONDecoder().decode(JSONValue.self, from: d)
    }

    /// the finished file of a clip, as a temporary file under its title
    static func file(_ v: CreatorVideo, progress: (@MainActor (Double) -> Void)? = nil) async throws -> URL {
        guard let url = Hosts.media(v.url) else { throw APIError(status: 400, message: "โหลดไฟล์คลิปไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่") }
        do {
            let (got, r) = try await API.session.download(from: url, delegate: progress.map(Arriving.init))
            guard (r as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
            let ext = r.mimeType == "video/webm" ? "webm" : r.mimeType == "video/quicktime" ? "mov" : "mp4"
            let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let name = v.title.map { "/\\:?%*|\"<>\n".contains($0) ? "-" : $0 }
            let to = folder.appending(path: String(String(name).prefix(60)) + "." + ext)
            try FileManager.default.moveItem(at: got, to: to)
            return to
        } catch {
            try Task.checkCancellation()
            throw APIError(status: 0, message: "โหลดไฟล์คลิปไม่สำเร็จ ตรวจอินเทอร์เน็ตแล้วลองใหม่")
        }
    }

    private final class Arriving: NSObject, URLSessionDownloadDelegate {
        let report: @MainActor (Double) -> Void
        init(_ report: @escaping @MainActor (Double) -> Void) { self.report = report }
        func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {}
        func urlSession(_ s: URLSession, downloadTask: URLSessionDownloadTask, didWriteData n: Int64, totalBytesWritten got: Int64, totalBytesExpectedToWrite all: Int64) {
            guard all > 0 else { return }
            let p = Double(got) / Double(all), report = report
            Task { @MainActor in report(p) }
        }
    }

    /// a video or a picture into the photo library, asking only for the right to add
    static func toPhotos(_ file: URL) async throws {
        let allowed = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
        guard allowed == .authorized || allowed == .limited else { throw APIError(status: 403, message: "เปิดสิทธิ์เพิ่มรูปให้ Edity ในการตั้งค่าของเครื่องก่อน แล้วลองใหม่") }
        let picture = UTType(filenameExtension: file.pathExtension)?.conforms(to: .image) == true
        do {
            try await PHPhotoLibrary.shared().performChanges {
                if picture { PHAssetChangeRequest.creationRequestForAssetFromImage(atFileURL: file) } else { PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: file) }
            }
        } catch { throw APIError(status: 0, message: "บันทึกลงรูปภาพไม่สำเร็จ ลองแชร์ไฟล์ไปเก็บที่อื่นแทน") }
    }
}

/// The cover of a library clip: its poster, or a frame read from the clip when it has none.
struct ClipCover: View {
    let video: CreatorVideo
    @State private var frame: UIImage?
    private static let kept = NSCache<NSString, UIImage>()
    init(_ video: CreatorVideo) { self.video = video; _frame = State(initialValue: Self.kept.object(forKey: video.id as NSString)) }

    var body: some View { face.accessibilityHidden(true) }

    @ViewBuilder private var face: some View {
        if let t = video.thumb, !t.isEmpty { Picture(t, fit: .fit) } else {
            Color.clear.overlay { if let frame { Image(uiImage: frame).resizable().scaledToFit() } }.task(id: video.id) {
                guard frame == nil, let url = Hosts.media(video.url) else { return }
                let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
                g.appliesPreferredTrackTransform = true
                g.maximumSize = CGSize(width: 540, height: 960)
                guard let got = try? await g.image(at: CMTime(seconds: min(0.5, video.duration / 4), preferredTimescale: 600)).image else { return }
                let picture = UIImage(cgImage: got)
                Self.kept.setObject(picture, forKey: video.id as NSString)
                withAnimation(.easeOut(duration: 0.15)) { frame = picture }
            }
        }
    }
}
