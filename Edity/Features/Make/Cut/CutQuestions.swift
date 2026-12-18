import Foundation
import Observation

/// What the AI asks before it cuts, and the answers so far. Every question starts on the recommended answer.
@MainActor @Observable
final class CutQuestions {
    enum Answer: Hashable { case level(Double), picks([String]); var first: String? { if case .picks(let p) = self { p.first } else { nil } }; var picks: [String] { if case .picks(let p) = self { p } else { [] } } }
    struct Reply: Codable { var answers: JSONObject = [:]; var custom: [String: String] = [:]; var note = ""; var products: [ConfirmProduct] = [] }
    static let own = "__custom__"

    let ask: ClarifyPayload
    let summary: String
    var products: [ConfirmProduct]
    private(set) var answers: [String: Answer]
    /// answers typed instead of picked (or on top of them, where several may be picked)
    var typed: [String: String] = [:]
    var note = ""

    init(_ ask: ClarifyPayload, summary: String = "", products: [ConfirmProduct] = []) {
        self.ask = ask
        self.summary = withoutPictographs(plainWords(summary))
        self.products = products
        answers = Self.start(ask.questions)
    }

    private static func start(_ questions: [ClarifyQuestion]) -> [String: Answer] {
        var out: [String: Answer] = [:]
        for q in questions {
            let options = q.options ?? []
            if q.inputType == .slider, let s = q.slider { out[q.id] = .level(s.defaultValue) }
            else if q.inputType == .multi { out[q.id] = .picks(options.filter(\.recommended).map(\.id)) }
            else { out[q.id] = .picks((options.first(where: \.recommended) ?? options.first).map { [$0.id] } ?? []) }
        }
        return out
    }

    // MARK: what is asked now

    private func holds(_ c: ClarifyCondition?, _ a: [String: Answer]) -> Bool {
        guard let c else { return true }
        let v = a[c.question]?.first
        if let need = c.in, !(v.map(need.contains) ?? false) { return false }
        if let not = c.notIn, let v, not.contains(v) { return false }
        return true
    }
    private func options(_ q: ClarifyQuestion, _ a: [String: Answer]) -> [ClarifyOption] { (q.options ?? []).filter { holds($0.showWhen, a) } }

    /// the answers with every single choice on an option that is still offered (twice: one condition may hang on another)
    var effective: [String: Answer] {
        var out = answers
        for _ in 0..<2 {
            for q in ask.questions where q.inputType != .slider && q.inputType != .multi {
                let offered = options(q, out), now = out[q.id]?.first
                if now == Self.own || offered.contains(where: { $0.id == now }) { continue }
                out[q.id] = .picks((offered.first(where: \.recommended) ?? offered.first { $0.id != "none" } ?? offered.first).map { [$0.id] } ?? [])
            }
        }
        return out
    }
    var shown: [ClarifyQuestion] { let a = effective; return ask.questions.filter { holds($0.showWhen, a) } }
    func offered(_ q: ClarifyQuestion) -> [ClarifyOption] { options(q, effective) }
    func answer(_ q: ClarifyQuestion) -> Answer? { effective[q.id] }
    func isOwn(_ q: ClarifyQuestion) -> Bool { effective[q.id]?.first == Self.own }
    func level(_ q: ClarifyQuestion) -> Double { if case .level(let v) = answers[q.id] { v } else { q.slider?.defaultValue ?? 0 } }
    func preview(_ q: ClarifyQuestion, _ o: ClarifyOption) -> String? { (q.previewFrom.flatMap { effective[$0]?.first }.flatMap { o.previews?[$0] }) ?? o.preview }

    // MARK: answering

    func pick(_ q: ClarifyQuestion, _ id: String) { answers[q.id] = .picks([id]) }
    func flip(_ q: ClarifyQuestion, _ id: String) { var p = answers[q.id]?.picks ?? []; if let i = p.firstIndex(of: id) { p.remove(at: i) } else { p.append(id) }; answers[q.id] = .picks(p) }
    func set(_ q: ClarifyQuestion, _ level: Double) { answers[q.id] = .level(level) }

    /// the answer in one line, for a question that is folded
    func said(_ q: ClarifyQuestion) -> String {
        if q.inputType == .slider, let s = q.slider { let v = level(q); return "\(s.text(v)) \(withoutPictographs(s.zone(v)?.label ?? ""))" }
        let words = own(q), offered = offered(q), picks = effective[q.id]?.picks ?? []
        if picks.first == Self.own, !words.isEmpty { return words }
        var names = offered.filter { picks.contains($0.id) }.map(\.label)
        if picks.first == Self.own, let o = offered.first(where: \.recommended) ?? offered.first { names.append(o.label) }
        if q.inputType == .multi, !words.isEmpty { names.append(words) }
        return names.isEmpty ? "ไม่เลือก" : withoutPictographs(names.joined(separator: ", "))
    }
    private func own(_ q: ClarifyQuestion) -> String { (typed[q.id] ?? "").trimmingCharacters(in: .whitespacesAndNewlines) }

    /// only what was really asked goes back
    var reply: Reply {
        var r = Reply(note: note.trimmingCharacters(in: .whitespacesAndNewlines), products: products)
        for q in shown {
            let words = own(q), now = effective[q.id]
            if now?.first == Self.own {
                if !words.isEmpty { r.answers[q.id] = [.string(Self.own)]; r.custom[q.id] = words }
                else if let o = offered(q).first(where: \.recommended) ?? offered(q).first { r.answers[q.id] = [.string(o.id)] }
            } else {
                switch now { case .level(let v): r.answers[q.id] = .number(v); case .picks(let p): r.answers[q.id] = .list(p.map { .string($0) }); case nil: break }
                if q.inputType == .multi, !words.isEmpty { r.custom[q.id] = words }
            }
        }
        return r
    }
    /// "ข้าม ใช้ค่าแนะนำ": the first answers, the names as they were read
    var skipped: Reply {
        var r = Reply()
        for (k, v) in Self.start(ask.questions) { switch v { case .level(let n): r.answers[k] = .number(n); case .picks(let p): r.answers[k] = .list(p.map { .string($0) }) } }
        return r
    }
}

extension ClarifySliderConfig {
    /// the part of the scale a value lies in, or the nearest one
    func zone(_ v: Double) -> ClarifySliderZone? { zones.first { v >= $0.min && v <= $0.max } ?? zones.min { Swift.min(abs(v - $0.min), abs(v - $0.max)) < Swift.min(abs(v - $1.min), abs(v - $1.max)) } }
    /// where a press on a zone's name puts the knob
    func anchor(_ i: Int) -> Double {
        if i == 0 { return min }
        if i == zones.count - 1 { return max }
        let z = zones[i]
        if defaultValue >= z.min, defaultValue <= z.max { return defaultValue }
        let by = step > 0 ? step : 1
        return Swift.max(z.min, Swift.min(z.max, (((z.min + z.max) / 2 - min) / by).rounded() * by + min))
    }
    func text(_ v: Double) -> String { (v == v.rounded() ? "\(Int(v))" : String(format: "%.1f", v)) + unit }
}

/// A Thai keyboard has no é: people type "senae'" for "senaé". Finds those spots, so one press can put the mark on its letter.
/// English contractions and quoted words are left alone. The same rules as the web's `lib/editor/accents.ts`.
enum TypedAccents {
    private static let marks: [Character: (mark: String, takes: String)] = ["'": ("\u{301}", "aeiouyAEIOUY"), "’": ("\u{301}", "aeiouyAEIOUY"), "`": ("\u{300}", "aeiouAEIOU"), "^": ("\u{302}", "aeiouAEIOU"), "~": ("\u{303}", "anoANO")]

    static func fix(_ text: String) -> (result: String, pairs: [(String, String)]) {
        let t = Array(text)
        var out = "", pairs: [(String, String)] = [], i = 0
        while i < t.count {
            let ch = t[i]
            guard i + 1 < t.count, let m = marks[t[i + 1]], m.takes.contains(ch), !contracted(t, i, m.mark), !quoted(t, i) else { out.append(ch); i += 1; continue }
            let letter = (String(ch) + m.mark).precomposedStringWithCanonicalMapping
            guard letter.unicodeScalars.count == 1 else { out.append(ch); i += 1; continue }
            pairs.append((String([ch, t[i + 1]]), letter))
            out += letter
            i += 2
        }
        return (out, pairs)
    }
    private static func contracted(_ t: [Character], _ i: Int, _ mark: String) -> Bool { mark == "\u{301}" && String(t[(i + 2)...].prefix(3)).lowercased().firstMatch(of: /^(?:re|ll|d|ve|s|m|t)(?!\p{L})/) != nil }
    private static func quoted(_ t: [Character], _ i: Int) -> Bool {
        var s = i
        while s > 0, t[s - 1].isLetter { s -= 1 }
        return s > 0 && "'‘`".contains(t[s - 1]) && !(i + 2 < t.count && t[i + 2].isLetter)
    }

    /// "e' เป็น é", at most three
    static func label(_ pairs: [(String, String)]) -> String {
        var seen = Set<String>()
        let parts = pairs.filter { seen.insert($0.0).inserted }.map { "\($0.0) เป็น \($0.1)" }
        return parts.prefix(3).joined(separator: ", ") + (parts.count > 3 ? " และอื่น ๆ" : "")
    }
}
