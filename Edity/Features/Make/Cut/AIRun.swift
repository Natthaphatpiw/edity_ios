import Foundation
import Observation

/// One request to น้อง Edity on the server: its id, and which job does which step of it. The server does and charges a step of
/// a run once and keeps its answer for a week, so a request that was cut short is asked again under the same id: what was paid
/// for comes back at no cost, and only the missing steps are done.
@MainActor
final class AIRun {
    struct Kept: Codable, Equatable {
        /// one id for all AI calls of a request: one line in the credit history
        var id = AI.newRun()
        var projectId = ""
        /// step → job; "" when it ran inside one long call and the job is not known
        var jobs: [String: String] = [:]
        var since = Date.now
        /// the server lets go of its answers after a week
        var old: Bool { !jobs.isEmpty && Date.now.timeIntervalSince(since) > AIRun.week }
    }
    private(set) var kept: Kept
    /// there is something new to write down
    var changed: () -> Void = {}
    /// the screen goes away and the work waits: a job that runs on the server is left to finish
    var leaving: Bool { get { left || parent?.leaving == true } set { left = newValue } }
    private var left = false
    /// the request this one is a part of
    weak var parent: AIRun?

    init(_ k: Kept) { kept = k }
    convenience init(projectId: String) { self.init(Kept(projectId: projectId)) }

    var id: String { kept.id }
    var begun: Bool { !kept.jobs.isEmpty }
    nonisolated static let week: TimeInterval = 7 * 86_400
    func job(_ step: String) -> String? { kept.jobs[step].flatMap { $0.isEmpty ? nil : $0 } }
    func started(_ step: String, _ job: String = "") { kept.jobs[step] = job; changed() }

    /// begun with the AI, so it goes on with the AI: a plain cut in its place would throw away what was paid for
    func check() throws { if begun, AI.shared.status?.resume != true || AI.shared.status?.configured != true { throw APIError(status: 0, message: "ติดต่อเซิร์ฟเวอร์ไม่ได้ ลองใหม่อีกครั้ง") } }
}

/// A request that is not finished, as it is kept on this phone beside the projects: enough to go on with it after the app was closed.
struct HeldCut: Codable {
    enum Job: Codable, Equatable { case cut, revise(String), render }
    enum Stop: Codable, Equatable { case failed(String), credits, expired }
    var run: AIRun.Kept
    /// what the person typed, and what the AI reads
    var words = "", prompt = ""
    var about: String?
    /// everything worked out so far; missing for a small change in the editor, which needs none of it
    var work: CutWork.Kept?
    var stopped: Stop?
    // the studio's clip
    var job = Job.cut
    /// the stored project it was made from or written to, see `Project.mark`
    var from: String?
    // a request in the editor's chat
    var whole = false
    var tier = CutOrder.Tier.pro
    var selection: [String] = []
    var time = 0.0

    var old: Bool { job != .render && run.old }
    /// what can be said without asking the server
    var state: HeldState {
        if old { return .expired }
        switch stopped { case .failed(let why): return .failed(why); case .credits: return .credits; case .expired: return .expired; case nil: return job == .render ? .ready : .going }
    }
}

/// How an unfinished request stands, in one wording for every place that shows it.
enum HeldState: Equatable {
    case going, ready, failed(String), credits, expired, lost, offline

    var title: String {
        switch self {
        case .going: "AI ทำค้างไว้"
        case .ready: "AI ทำเสร็จแล้ว"
        case .failed: "AI ทำไม่สำเร็จ"
        case .credits: "เครดิตหมดกลางทาง"
        case .expired: "ผลจาก AI หมดอายุแล้ว"
        case .lost: "ไม่พบไฟล์คลิป"
        case .offline: "พักไว้กลางทาง"
        }
    }
    /// what can be done about it, and what that costs
    var line: String {
        switch self {
        case .going: "ทำต่อจากเดิมได้ ขั้นที่เสร็จแล้วไม่คิดเครดิตซ้ำ"
        case .ready: "เหลือแค่ประกอบคลิป เปิดดูได้เลย"
        case .failed: "ลองอีกครั้งได้ ขั้นที่เสร็จแล้วไม่คิดเครดิตซ้ำ"
        case .credits: "เติมเครดิตแล้วทำต่อจากเดิมได้ ขั้นที่เสร็จแล้วไม่คิดซ้ำ"
        case .expired: "ผลจาก AI เก็บไว้ 7 วัน ทำต่อได้ แต่ขั้นที่ต้องทำใหม่ใช้เครดิตอีกครั้ง"
        case .lost: "ไฟล์ของคลิปนี้ไม่อยู่ในเครื่องแล้ว จึงทำต่อไม่ได้"
        case .offline: "งานที่ค้างไว้ยังอยู่ ตรวจอินเทอร์เน็ตแล้วลองใหม่"
        }
    }
    /// under a project's name: opening it goes on with the work, or shows what happened
    var inList: String {
        switch self {
        case .going: "AI ทำค้างไว้ เปิดเพื่อทำต่อ"
        case .ready: "AI ทำเสร็จแล้ว เปิดเพื่อดูผลงาน"
        case .failed, .credits, .expired: "\(title) เปิดเพื่อทำต่อ"
        case .lost, .offline: title
        }
    }
    var isTrouble: Bool { switch self { case .failed, .expired, .lost, .credits: true; default: false } }
    /// the button that goes on with it
    var action: String? {
        switch self {
        case .going, .credits: "ทำต่อ"
        case .ready: "ดูผลงาน"
        case .failed, .offline: "ลองอีกครั้ง"
        case .expired: "เริ่มใหม่"
        case .lost: nil
        }
    }
}

/// The unfinished requests of one account: one per project for the editor, and one for the studio's clip.
@MainActor @Observable
final class HeldCuts {
    static let studio = "studio"
    /// slot → how it stands; a project's slot is its id
    private(set) var states: [String: HeldState] = [:]
    @ObservationIgnored private let folder: URL

    init(_ folder: URL) {
        self.folder = folder
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        for f in (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [] where f.pathExtension == "json" {
            let slot = f.deletingPathExtension().lastPathComponent
            if let h = open(slot) { states[slot] = h.state }
        }
    }

    private func file(_ slot: String) -> URL { folder.appending(path: "\(slot).json") }
    func open(_ slot: String) -> HeldCut? { (try? Data(contentsOf: file(slot))).flatMap { try? JSONDecoder().decode(HeldCut.self, from: $0) } }

    /// The phone may be locked while the AI works, so the file can be written then too.
    func save(_ h: HeldCut, _ slot: String) {
        guard !slot.isEmpty, !slot.contains("/"), let d = try? JSONEncoder().encode(h) else { return }
        guard (try? d.write(to: file(slot), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])) != nil else { return }
        if states[slot] != h.state { states[slot] = h.state }
    }

    func mark(_ slot: String, _ s: HeldState) { states[slot] = s }
    func drop(_ slot: String) { states[slot] = nil; try? FileManager.default.removeItem(at: file(slot)) }

    /// the project goes on under another id, and so does what was asked for on it
    func move(_ slot: String, to new: String) {
        guard var h = open(slot) else { return }
        h.run.projectId = new
        save(h, new)
        drop(slot)
    }

    /// the person does not want it any more: what still runs for it stops using credits
    func discard(_ slot: String) {
        guard let h = open(slot) else { return drop(slot) }
        drop(slot)
        let desk = CutDesk.shared.order.files
        if slot == Self.studio { for f in h.work?.files ?? [] where !desk.contains(f) { MediaFile.discard(f) } }
        AIStage.letGo(h.run.id)
    }

    /// an unfinished request still needs this file
    func holds(_ fileId: String) -> Bool { states.keys.contains { open($0)?.work?.files.contains { $0.id == fileId } == true } }

    /// asks the server how the waiting ones stand
    func look() async {
        guard Session.shared.signedIn else { return }
        for (slot, state) in states where state == .going || state == .ready {
            guard let h = open(slot), h.job != .render, let l: AIJobList = try? await API.get("/v1/ai/jobs", ["run": h.run.id, "limit": "100"]) else { continue }
            let now = Self.state(of: h, l)
            if states[slot] != nil, states[slot] != now { states[slot] = now }
        }
    }
    /// A step it waits for that the server has let go of ended it. The hand-off of a clip costs nothing, so that one does not count.
    static func state(of h: HeldCut, _ l: AIJobList) -> HeldState {
        guard h.state == .going else { return h.state }
        if l.nextBefore == nil, h.run.jobs.contains(where: { step, id in !id.isEmpty && !step.hasPrefix("upload:") && !l.jobs.contains { $0.id == id } }) { return .expired }
        return l.jobs.first?.status == "done" && ["review", "review:repair", "revise"].contains(l.jobs.first?.step ?? "") ? .ready : .going
    }
}
