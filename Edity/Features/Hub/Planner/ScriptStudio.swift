import SwiftUI

/// Before filming: three openings and a spoken script for one product, with risky claims marked and a safer wording one press away.
struct ScriptStudio: View {
    var saved: ScriptData?
    var product = ""
    var brief = ""
    let saveLabel: String
    let leave: Leave
    let keep: (ScriptData) async throws -> Void

    @State private var form = ScriptWish()
    @State private var script: ScriptData?
    @State private var writing = true
    @State private var kept = false
    @State private var reading = false
    @State private var asking = false
    @State private var ready = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if writing || script == nil {
                    ScriptWishScreen(form: $form, back: script == nil ? nil : { withAnimation(.move) { writing = false } }, leave: leave) { s in
                        script = s; kept = false
                        withAnimation(.move) { writing = false }
                    }
                } else if let script {
                    ScriptPage(script: script, change: { self.script = $0; kept = false }, rewrite: { withAnimation(.move) { writing = true } }, saveLabel: kept ? nil : saveLabel, save: { try await store(script); Toast.show("เก็บบทแล้ว") }, read: { reading = true }, cut: { try await cut(script) })
                }
            }
            .environment(\.onClose) { if unsaved { asking = true } else { dismiss() } }
        }
        .interactiveDismissDisabled(unsaved)
        .onAppear {
            guard !ready else { return }
            ready = true
            form = ScriptWish(product: saved?.product ?? product, points: brief, goal: saved.map(\.goal).flatMap { $0.isEmpty ? nil : $0 } ?? ScriptWish.goals[0].0)
            script = saved; writing = saved == nil; kept = saved != nil
        }
        .confirmationDialog("ปิดโดยไม่เก็บบทนี้ไหม", isPresented: $asking, titleVisibility: .visible) {
            Button("ทิ้งบทที่แก้ไว้", role: .destructive) { dismiss() }
            Button("กลับไปที่บท", role: .cancel) {}
        }
        .fullScreenCover(isPresented: $reading) { if let script { Teleprompter(text: script.spokenWords) } }
        .overlay(alignment: .top) { ToastView() }
    }

    private var unsaved: Bool { script != nil && !kept }
    private func store(_ s: ScriptData) async throws { try await keep(s); kept = true }

    /// on to the studio with the footage; the card keeps the words that were filmed
    private func cut(_ s: ScriptData) async throws {
        if saved != nil || !product.isEmpty, !kept { try await store(s) }
        leave { Router.shared.openStudio(.init(note: s.forStudio)) }
    }
}

extension ScriptData {
    /// the spoken words only, the chosen opening first
    var spokenWords: String { ([hooks.first?.text ?? ""] + lines.map(\.spoken)).filter { !$0.isEmpty }.joined(separator: "\n\n") }

    /// the script as instructions for the studio
    var forStudio: String {
        var l = ["สินค้า: \(product)"]
        if !goal.isEmpty { l.append("แนวคลิป: \(goal)") }
        if let h = hooks.first { l.append("เปิดเรื่องด้วย: \"\(h.text)\"") }
        l.append("บทที่พูดในคลิป:\n" + lines.map { "- \($0.section): \($0.spoken)" }.joined(separator: "\n"))
        let shown = lines.compactMap(\.onScreenText).filter { !$0.isEmpty }
        if !shown.isEmpty { l.append("ข้อความที่อยากให้ขึ้นจอ: \(shown.joined(separator: ", "))") }
        return String(l.joined(separator: "\n").prefix(2400))
    }
}
