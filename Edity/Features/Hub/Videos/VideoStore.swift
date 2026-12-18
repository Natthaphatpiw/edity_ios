import SwiftUI

/// The video library and what hangs on it: the links clients check with, the plan's space. One copy, so a change on one screen shows on the next.
@MainActor @Observable
final class VideoStore {
    private static var kept: VideoStore?
    /// another account gets a fresh one
    static var shared: VideoStore {
        if let k = kept, k.owner == Session.shared.user?.id { return k }
        let k = VideoStore()
        kept = k
        return k
    }

    @ObservationIgnored private let owner = Session.shared.user?.id
    let clips = Pages<Paged<CreatorVideo>>("/v1/hub/videos")
    let links = Pages<Paged<ReviewLink>>("/v1/reviews/mine")
    /// the links of one clip, for the clips that were opened
    @ObservationIgnored private var ofClip: [String: Pages<Paged<ReviewLink>>] = [:]
    let plan = Loader<PlanState> { try await API.get("/v1/hub/plan") }
    let upload = ClipJob()

    var items: [CreatorVideo] { clips.items }
    func links(of id: String) -> Pages<Paged<ReviewLink>> {
        if let l = ofClip[id] { return l }
        let l = Pages<Paged<ReviewLink>>("/v1/reviews/mine", ["video": id])
        ofClip[id] = l
        return l
    }
    /// after a change to a link: every list of them that was read
    func loadLinks() async {
        for l in [links] + ofClip.values where l.value != nil { await l.load() }
    }
    func reload() async { async let a: Void = clips.load(); async let b: Void = links.load(); async let c: Void = plan.load(); _ = await (a, b, c) }

    func add(_ v: CreatorVideo) {
        clips.change { $0.removeAll { $0.id == v.id }; $0.insert(v, at: 0) }
        Task { await plan.load() }
    }
    func replace(_ v: CreatorVideo) { clips.change { if let i = $0.firstIndex(where: { $0.id == v.id }) { let had = $0[i].hasProject; $0[i] = v; $0[i].hasProject = v.hasProject ?? had } } }

    func rename(_ v: CreatorVideo, to title: String) async throws {
        let a: One = try await API.send("PATCH", "/v1/hub/videos/\(v.id)", ["title": title])
        replace(a.video)
    }
    func delete(_ v: CreatorVideo) async throws {
        try await API.tell("DELETE", "/v1/hub/videos/\(v.id)")
        clips.change { $0.removeAll { $0.id == v.id } }
        await plan.load()
    }
    /// a clip by its id, with its project
    func read(_ id: String) async throws -> CreatorVideo { let a: One = try await API.get("/v1/hub/videos/\(id)"); return a.video }

    func delete(_ l: ReviewLink) async throws {
        try await API.tell("DELETE", "/v1/reviews/\(l.id)")
        for p in [links] + ofClip.values { p.change { $0.removeAll { $0.id == l.id } } }
    }
    func release(_ l: ReviewLink, _ on: Bool) async throws {
        try await API.tell("POST", "/v1/reviews/\(l.id)/release", ["released": on])
        await loadLinks()
    }
    private struct One: Decodable { let video: CreatorVideo }

    /// sends a clip picked on this phone; says why not before any byte is sent
    func send(_ f: MediaFile) {
        upload.run("กำลังอัปโหลด") { [self] step in
            defer { try? FileManager.default.removeItem(at: f.url) }
            guard ["mp4", "m4v", "mov", "qt", "webm"].contains(f.url.pathExtension.lowercased()) else { throw APIError(status: 400, message: "ใช้ได้เฉพาะไฟล์ MP4 MOV หรือ WebM") }
            if let p = plan.value, let info = p.plans[p.plan.rawValue] {
                if f.bytes > info.maxVideoBytes { throw APIError(status: 400, message: "ไฟล์นี้ \(Fmt.bytes(f.bytes)) แพ็กเกจของคุณเก็บได้ไฟล์ละไม่เกิน \(Fmt.bytes(info.maxVideoBytes))") }
                if p.storage.usedBytes + f.bytes > p.storage.limitBytes { throw APIError(status: 400, message: "พื้นที่เหลือ \(Fmt.bytes(max(0, p.storage.limitBytes - p.storage.usedBytes))) ไม่พอสำหรับไฟล์นี้ ลบคลิปที่ไม่ใช้ก่อน") }
            }
            add(try await ClipLibrary.save(f, title: (f.name as NSString).deletingPathExtension, aspect: ClipShape.nearest(f.width, f.height), source: "upload") { step("กำลังอัปโหลด \(f.name)", $0) })
        }
    }
}

/// the frame shapes of the editor, and the one closest to a file's own
enum ClipShape {
    static let sizes: [(String, CGSize)] = [("9:16", .init(width: 1080, height: 1920)), ("3:4", .init(width: 1080, height: 1440)), ("1:1", .init(width: 1080, height: 1080)), ("4:5", .init(width: 1080, height: 1350)), ("16:9", .init(width: 1920, height: 1080))]
    static func nearest(_ w: Double, _ h: Double) -> String {
        guard w > 0, h > 0 else { return "9:16" }
        let want = log(w / h)
        return sizes.min { abs(log($0.1.width / $0.1.height) - want) < abs(log($1.1.width / $1.1.height) - want) }!.0
    }
    static func size(_ shape: String, scale: Double = 1) -> CGSize {
        let s = sizes.first { $0.0 == shape }?.1 ?? sizes[0].1
        return CGSize(width: max(2, (s.width * scale / 2).rounded() * 2), height: max(2, (s.height * scale / 2).rounded() * 2))
    }
}
