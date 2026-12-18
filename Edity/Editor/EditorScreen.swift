import SwiftUI

/// The video editor: opens what it was asked to, then shows the room.
struct EditorScreen: View {
    let start: EditorStart
    @State private var model: EditorModel?
    @State private var trouble: String?
    @State private var part: Double?
    @State private var words: String?

    var body: some View {
        Group {
            if let model { EditorRoom(model: model, words: words) } else {
                VStack(spacing: 16) {
                    if let trouble { Trouble(text: trouble) { Task { await open() } } } else {
                        Image(.star).resizable().scaledToFit().frame(width: 84).accessibilityHidden(true)
                        Text(part.map { "กำลังโหลดคลิป \(Int($0 * 100))%" } ?? "กำลังเปิดห้องตัดต่อ…").font(.app(.body, .medium)).monospacedDigit().foregroundStyle(.ink)
                        ProgressView().tint(.ink)
                    }
                }
                .padding(Metrics.gutter).frame(maxWidth: .infinity, maxHeight: .infinity)
                .overlay(alignment: .topLeading) { RoundButton("xmark", "ปิด") { Router.shared.cover = nil }.clearOfWindowButtons().padding(.horizontal, Metrics.gutter).padding(.top, 6) }
                .background { SkyTop() }
                .task { await open() }
            }
        }
    }

    private func open() async {
        guard model == nil else { return }
        trouble = nil
        do {
            let shelf = Projects.shared
            // what another editor still has to write down comes first
            shelf.sync.screen?.saveNow()
            let p = try await EditorOpening.project(start) { part = $0 }
            try Task.checkCancellation()
            guard shelf === Projects.shared else { return }
            words = EditorWords.take()
            let m = EditorModel(p)
            m.keep()
            model = m
        } catch { if !Task.isCancelled { trouble = error.thai ?? "เปิดโปรเจกต์ไม่สำเร็จ ลองอีกครั้ง" } }
    }
}

/// Which project a way into the editor means.
@MainActor
enum EditorOpening {
    static func project(_ start: EditorStart, progress: @escaping @MainActor (Double) -> Void) async throws -> Project {
        switch start {
        case .blank: return TimelineOps.create()
        case .last: return Projects.shared.last.flatMap { Projects.shared.open($0.id) } ?? TimelineOps.create()
        case .project(let id):
            return try await Projects.shared.sync.project(id)
        case .template(let t): return TemplateProject.make(t.spec, name: t.title, templateId: t.id)
        case .video(let v): return try await clip(v, progress)
        }
    }

    private struct Answer: Decodable { let video: CreatorVideo }

    /// A library clip opens as the project it was made from while its footage is on this phone, else as one finished clip.
    private static func clip(_ v: CreatorVideo, _ progress: @escaping @MainActor (Double) -> Void) async throws -> Project {
        if v.hasProject == true || v.projectJson != nil {
            let full: Answer = try await API.get("/v1/hub/videos/\(v.id)")
            guard let raw = full.video.projectJson, var p = JSONValue.object(raw).decoded(Project.self), !p.clips.isEmpty else {
                throw APIError(status: 409, message: "เปิดไทม์ไลน์ไม่ได้ เก็บร่างต้นฉบับไว้แล้วลองอีกครั้ง")
            }
            // opened again, it is the same project again
            if p.id == Project.fresh { p.id = "prj_\(v.id)" }
            p = try await Projects.shared.sync.snapshot(p)
            if Projects.shared.card(p.id) != nil || p.assets.allSatisfy({ AssetFiles.has($0) || AssetFiles.address($0) != nil }) { return p }
        }
        let file = try await ClipLibrary.file(v, progress: progress)
        if v.hasProject == true { Toast.show("เครื่องนี้ไม่มีสื่อต้นฉบับ เปิดวิดีโอเป็นคลิปเดียว", .plain) }
        let f = try await MediaFile.take(file, name: v.title.isEmpty ? "คลิปจาก Edity" : v.title, move: true)
        var p = TimelineOps.create()
        if !v.title.isEmpty { p.name = String(v.title.prefix(80)) }
        if f.width > 0, f.height > 0 {
            let shape = f.width / f.height
            p.aspectRatio = AspectRatio.shapes.map(\.0).min { abs($0.frame.width / $0.frame.height - shape) < abs($1.frame.width / $1.frame.height - shape) } ?? .n916
        }
        return TimelineOps.append(p, f.asset)
    }
}
