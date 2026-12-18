import Foundation

/// A stage of a cut as it is reported while it runs. Weights and words are the web studio's.
struct CutStep: Hashable, Identifiable {
    enum Name: String, CaseIterable, Codable { case signals, style, refine, analyze, clarify, plan, review, apply, revise }
    enum State { case waiting, running, done }
    let name: Name
    var state = State.waiting
    /// how much of it is done, when it can be counted
    var part: Double?
    var id: String { name.rawValue }

    var weight: Double { switch name { case .signals: 5; case .style: 18; case .refine: 8; case .analyze: 34; case .clarify: 10; case .plan: 14; case .review: 12; case .apply: 4; case .revise: 60 } }
    var share: Double { switch state { case .waiting: 0; case .done: 1; case .running: part.map { 0.1 + 0.9 * $0 } ?? 0.35 } }
}

/// The lines a person reads while waiting: what is really being done, several stages to a line.
struct CutLine: Identifiable {
    enum State { case waiting, running, done }
    let title: String
    let state: State
    var id: String { title }

    static func all(_ steps: [CutStep], rendering: Bool) -> [CutLine] {
        func line(_ title: String, _ names: [CutStep.Name]) -> CutLine? {
            let mine = steps.filter { names.contains($0.name) }
            guard !mine.isEmpty else { return nil }
            return CutLine(title: title, state: mine.allSatisfy { $0.state == .done } ? .done : mine.contains { $0.state != .waiting } ? .running : .waiting)
        }
        let made = rendering || steps.contains { $0.name == .apply && $0.state != .waiting }
        return [line("ฟังเสียง หาช่วงเงียบ", [.signals]), line("อ่านสไตล์จากคลิปตัวอย่าง", [.style]), line("ดูคลิปทีละช่วง ถอดเสียงพูด", [.refine, .analyze]), line("วางแผนการตัดต่อ", [.clarify, .plan]), line("ตรวจงาน เช็กคำต้องห้าม", [.review]), line("อ่านคำขอ หาจุดที่ต้องแก้", [.revise]), CutLine(title: "ประกอบคลิป สร้างไฟล์วิดีโอ", state: made ? .running : .waiting)].compactMap { $0 }
    }
}

/// Progress that arrives in jumps, shown as one that creeps: it eases to the real value, never steps back, and stays short of the end until the clip is there.
struct EasedProgress {
    private(set) var shown = 0.0
    private var last = Date.now
    mutating func tick(to real: Double, moving: Bool, at now: Date = .now) {
        let dt = min(5, max(0, now.timeIntervalSince(last)))
        last = now
        guard moving else { return }
        let target = min(0.99, max(0, real)), ceiling = min(0.97, target + 0.18)
        var v = shown
        if target > v { v += (target - v) * (1 - exp(-dt / 1.2)) + 0.005 * dt } else if ceiling > v { v += (ceiling - v) * (1 - exp(-dt / 50)) }
        shown = min(0.99, max(shown, v))
    }
}
