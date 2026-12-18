import Observation
import SwiftUI

/// Why a request to one of the smaller AI tools stopped.
enum ToolStop: Codable, Equatable {
    /// it cost nothing
    case failed(String)
    case credits
    /// the server let go of what was paid for: doing it again costs again
    case expired
    case offline, signIn

    init(_ e: Error) {
        let a = e.api
        self = a?.expired == true ? .expired : a?.needsSignIn == true ? .signIn : a?.outOfCredits == true ? .credits : a?.offline == true ? .offline : .failed(e.thai ?? "ทำรายการไม่สำเร็จ ลองใหม่อีกครั้ง")
    }
    /// no reason to ask the person: it goes on by itself the next time the tool opens
    var waits: Bool { self == .offline || self == .signIn }

    var title: String {
        switch self {
        case .failed(let why): why
        case .credits: "เครดิตไม่พอ"
        case .expired: "งานนี้หมดอายุแล้ว"
        case .offline: "ติดต่อเซิร์ฟเวอร์ไม่ได้"
        case .signIn: "เข้าสู่ระบบก่อนทำต่อ"
        }
    }
    @MainActor var line: String {
        switch self {
        case .failed: "ครั้งนี้ไม่คิดเครดิต"
        case .credits: AppConfig.shared.digitalSales ? "เติมเครดิตแล้วทำต่อได้เลย" : "มีเครดิตแล้วทำต่อได้เลย"
        case .expired: "ผลจาก AI เก็บไว้ 7 วัน เริ่มใหม่ได้ แต่ต้องใช้เครดิตอีกครั้ง"
        case .offline: "งานที่ค้างไว้ยังอยู่ ตรวจอินเทอร์เน็ตแล้วลองใหม่"
        case .signIn: "งานที่ค้างไว้ยังอยู่ เข้าสู่ระบบแล้วทำต่อได้"
        }
    }
    var action: String { switch self { case .failed, .offline: "ลองอีกครั้ง"; case .credits: "ทำต่อ"; case .expired: "เริ่มใหม่"; case .signIn: "เข้าสู่ระบบ" } }
}

/// Small files of the AI tools, beside the drafts of the account: requests under way, and answers nobody has used yet.
@MainActor
enum ToolShelf {
    static var folder: URL { URL.applicationSupportDirectory.appending(path: "drafts/\(Projects.shared.key)/tools") }
    private static func file(_ name: String, _ home: URL?) -> URL { (home ?? folder).appending(path: name.replacingOccurrences(of: "/", with: "_") + ".json") }

    static func read<T: Decodable>(_ name: String, _ home: URL? = nil) -> T? { (try? Data(contentsOf: file(name, home))).flatMap { try? JSONDecoder().decode(T.self, from: $0) } }
    /// the phone may be locked while the AI works, so a file can be written then too
    static func write(_ v: some Encodable, _ name: String, _ home: URL? = nil) {
        try? FileManager.default.createDirectory(at: home ?? folder, withIntermediateDirectories: true)
        try? JSONEncoder().encode(v).write(to: file(name, home), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
    }
    static func drop(_ name: String, _ home: URL? = nil) { try? FileManager.default.removeItem(at: file(name, home)) }

    /// what it was asked for goes on under another name
    static func move(_ name: String, to new: String, _ home: URL) { try? FileManager.default.moveItem(at: file(name, home), to: file(new, home)) }

    private struct Request: Decodable { var run: AIRun.Kept }
    /// what a request was for is gone: it stops, and is not charged
    static func discard(_ name: String) {
        if let r: Request = read(name) { AIStage.letGo(r.run.id) }
        drop(name)
    }
    /// the newest of a kind, by name
    static func thin(_ kind: String, to most: Int) {
        let all = ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []).filter { $0.lastPathComponent.hasPrefix(kind) }
        func age(_ u: URL) -> Date { (try? u.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
        for u in all.sorted(by: { age($0) > age($1) }).dropFirst(most) { try? FileManager.default.removeItem(at: u) }
    }

    fileprivate static var live: [ObjectIdentifier: () -> Void] = [:]
    /// the account changes: what runs for it waits until it is back
    static func putAside() { for leave in Array(live.values) { leave() } }
}

/// One of the smaller AI tools: a picture, a template, the openings of a clip. Each request is written down on this phone before it is
/// sent, and goes on under the same run when the tool opens again: what was paid for comes back from the server and is not charged twice.
@MainActor @Observable
final class HeldTool<Ask: Codable & Equatable> {
    private struct Held: Codable { var run: AIRun.Kept; var ask: Ask; var stopped: ToolStop? }
    private var held: Held?
    /// when the work that is under way began
    private(set) var began: Date?
    private(set) var stopped: ToolStop?
    /// it was asked for before the app was closed
    private(set) var resumed = false
    /// what is being done now, when there is more than one thing
    var label: String?
    /// no credits for something that was asked for just now
    @ObservationIgnored var dry: () -> Void = {}

    @ObservationIgnored private let name: String
    @ObservationIgnored private let work: (Ask, AIRun) async throws -> Void
    /// whether the AI is asked the same thing; where the answer goes may have changed
    @ObservationIgnored private let same: (Ask, Ask) -> Bool
    @ObservationIgnored private var home = ToolShelf.folder
    @ObservationIgnored private var run: AIRun?
    @ObservationIgnored private var task: Task<Void, Never>?

    init(_ name: String, same: @escaping (Ask, Ask) -> Bool = { $0 == $1 }, _ work: @escaping (Ask, AIRun) async throws -> Void) { (self.name, self.same, self.work) = (name, same, work) }

    var busy: Bool { began != nil }
    /// what was asked for, while it is worked on and when it stopped
    var ask: Ask? { held?.ask }
    /// the request, when it needs telling: it is from an earlier time
    var recalled: Ask? { resumed ? ask : nil }

    /// A new request. The same question as one that stopped goes on with that one, in case the server has its answer after all.
    func begin(_ ask: Ask) {
        settle()
        guard !busy else { return }
        if var h = held, stopped != .expired, !old(h), same(h.ask, ask) { h.ask = ask; return go(h) }
        if let h = held { AIStage.letGo(h.run.id) }
        go(Held(run: .init(), ask: ask))
    }

    /// The tool was opened: what was under way goes on, what stopped is shown. Says whether there was any.
    @discardableResult func open() -> Bool { open(Session.shared.signedIn) }
    @discardableResult func open(_ signedIn: Bool) -> Bool {
        settle()
        guard signedIn else { return false }
        if busy { return true }
        if held == nil { held = ToolShelf.read(name, home); stopped = held?.stopped; resumed = held != nil }
        guard let h = held else { return false }
        if stopped?.waits ?? true { go(h, resumed: true) }
        return true
    }

    /// The person wants what stopped after all. One that expired is a new request, paid for again.
    func again() {
        guard !busy, let h = held else { return }
        if stopped == .signIn, !Session.shared.signedIn { return Router.shared.needAccount { [weak self] in self?.again() } }
        if stopped == .expired || old(h) { go(Held(run: .init(), ask: h.ask)) } else { go(h, resumed: resumed) }
    }

    /// stops what is under way, or puts away what stopped
    func giveUp() {
        if let h = held { AIStage.letGo(h.run.id) }
        ToolShelf.drop(name, home)
        rest()
    }

    /// the place it works for goes away: it waits for the next time
    func leave() { run?.leaving = true; rest() }

    private func rest() {
        task?.cancel()
        (task, run, held, began, stopped, resumed, label) = (nil, nil, nil, nil, nil, false, nil)
        ToolShelf.live[ObjectIdentifier(self)] = nil
    }
    /// another account is signed in now: it has requests of its own
    private func settle() { if home != ToolShelf.folder { leave(); home = ToolShelf.folder } }
    /// by its age alone: what it needed may have been asked for under a run of its own
    private func old(_ h: Held) -> Bool { Date.now.timeIntervalSince(h.run.since) > AIRun.week }
    private func save() { if let h = held { ToolShelf.write(h, name, home) } }

    private func go(_ h: Held, resumed: Bool = false) {
        let mine = AIRun(h.run)
        (held, run, began, stopped, label) = (h, mine, .now, nil, nil)
        held?.stopped = nil
        self.resumed = resumed
        mine.changed = { [weak self, weak mine] in
            guard let self, let mine, run === mine else { return }
            held?.run = mine.kept
            save()
        }
        ToolShelf.live[ObjectIdentifier(self)] = { [weak self] in self?.leave() }
        task = Task {
            let hold = UIApplication.shared.beginBackgroundTask(withName: name)
            defer { UIApplication.shared.endBackgroundTask(hold) }
            while true {
                let start = Date.now
                do {
                    await AI.shared.load()
                    let keeps = AI.shared.status?.resume == true
                    // a server that does not know it would do, and charge, all of it again
                    if resumed || mine.begun, !keeps { throw APIError(status: 0, message: "ติดต่อเซิร์ฟเวอร์ไม่ได้ ตรวจอินเทอร์เน็ตแล้วลองใหม่") }
                    if old(h) { throw APIError(status: 410, message: "ผลงานนี้เก็บไว้ครบ 7 วันแล้ว", code: "expired") }
                    if keeps, run === mine { save() }
                    try await work(h.ask, mine)
                    guard run === mine else { return }
                    ToolShelf.drop(name, home)
                    rest()
                    Haptic.done()
                    break
                } catch {
                    guard run === mine, !Task.isCancelled else { return }
                    // the phone cut the line while the app was away: go on as soon as it is back
                    if error.api?.offline == true, Cut.shared.leftAt > start {
                        while UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .milliseconds(500)) }
                        if Task.isCancelled { return }
                        continue
                    }
                    stop(ToolStop(error))
                    break
                }
            }
            await Session.shared.refresh()
        }
    }

    private func stop(_ why: ToolStop) {
        (run, task, began, label) = (nil, nil, nil, nil)
        ToolShelf.live[ObjectIdentifier(self)] = nil
        stopped = why
        held?.stopped = why.waits ? nil : why
        // a failure cost nothing and is on screen now: the next visit does not start with it
        if case .failed = why { ToolShelf.drop(name, home) } else if AI.shared.status?.resume == true || why.waits && !(held?.run.jobs.isEmpty ?? true) { save() }
        Haptic.failed()
        if why == .credits, !resumed { dry() }
    }
}

// MARK: what the screens say about it

/// under the progress of a request that is written down
struct MayClose: View {
    let what: String
    init(_ what: String) { self.what = what }
    var body: some View { if AI.shared.status?.resume == true { Note("ปิดแอปไปก่อนได้ กลับมาแล้ว\(what)จะรออยู่ที่นี่") } }
}

/// a request that stopped: what happened, and a way to go on or to leave it
struct ToolStopped<Ask: Codable & Equatable>: View {
    let tool: HeldTool<Ask>
    var asked: (Ask) -> String? = { _ in nil }
    /// a sheet opens the top-up its own way
    var topUp: () -> Void = { Router.shared.sheet = .topUp }

    var body: some View {
        if let s = tool.stopped {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.title).font(.app(.small, .medium)).foregroundStyle(bad(s) ? .bad : .ink)
                    if let t = tool.recalled.flatMap(asked), !t.isEmpty { Text("ที่ขอไว้: \(t)").font(.app(.small)).foregroundStyle(.ink2).lineLimit(2) }
                    Text(s.line).font(.app(.small)).foregroundStyle(bad(s) ? .bad : .ink2)
                }
                .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) {
                    if s == .credits, AppConfig.shared.digitalSales { Button("เติมเครดิต", action: topUp).buttonStyle(.lineSmall) }
                    Button(s.action) { tool.again() }.buttonStyle(.lineSmall)
                    Button("ไม่ทำต่อ") { withAnimation(.move) { tool.giveUp() } }.buttonStyle(QuietButton())
                }
                .environment(\.inCard, false)
            }
            .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(bad(s) ? Color.badTint : .n100, in: .rect(cornerRadius: 16, style: .continuous))
            .accessibilityElement(children: .contain)
        }
    }
    private func bad(_ s: ToolStop) -> Bool { if case .failed = s { true } else { false } }
}

/// a request that is under way, in one capsule
struct ToolWorking: View {
    let title: String
    var began: Date?
    let stop: () -> Void
    var body: some View {
        HStack(spacing: 12) {
            ProgressView().tint(.ink)
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                if let began { TimelineView(.periodic(from: .now, by: 1)) { t in Text("ผ่านไป \(Int(max(0, t.date.timeIntervalSince(began)))) วินาที").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) } }
            }
            Spacer(minLength: 8)
            Button("ยกเลิก", action: stop).buttonStyle(.lineSmall)
        }
        .padding(.leading, 18).padding(.trailing, 12).frame(minHeight: 60).background(.white, in: .capsule).lift()
    }
}
