import SwiftUI

/// A written script: pick the opening, change the words, swap risky claims, then read it while filming.
struct ScriptPage: View {
    let script: ScriptData
    let change: (ScriptData) -> Void
    let rewrite: () -> Void
    /// nil once it is kept
    let saveLabel: String?
    let save: () async throws -> Void
    let read: () -> Void
    let cut: () async throws -> Void
    @State private var checking = false

    private struct Check: Decodable { let flags: [ScriptComplianceFlag]; let safeScore: Double }

    var body: some View {
        Screen("สคริปต์ \(script.product)", closes: true) {
            if !script.compliance.isEmpty { risks }
            openings
            lines
            if !script.directorTips.isEmpty {
                Card {
                    CardHead("ก่อนกดถ่าย")
                    ForEach(script.directorTips, id: \.self) { t in HStack(alignment: .firstTextBaseline, spacing: 10) { Circle().fill(.n400).frame(width: 5, height: 5).offset(y: -3); Text(t).font(.app(.body)).foregroundStyle(.ink) } }
                }
            }
        } trailing: {
            Menu {
                Button("เขียนใหม่", systemImage: "arrow.clockwise", action: rewrite)
                Button("ถ่ายแล้ว ส่งไปตัด", systemImage: "scissors") { Task { do { try await cut() } catch { Problem.show(error) } } }
            } label: { RoundFace(symbol: "ellipsis") }.accessibilityLabel("เพิ่มเติม")
        } bottom: {
            if let saveLabel { ActionButton(saveLabel, busy: "กำลังเก็บ", style: .lineLarge, work: save) } else { ActionButton("ถ่ายแล้ว ส่งไปตัด", style: .lineLarge, work: cut) }
            Button("เปิดบทให้อ่านตอนถ่าย", action: read).buttonStyle(.inkLarge)
        }
    }

    private var risks: some View {
        Card {
            CardHead("มีคำที่ควรเปลี่ยน \(script.compliance.count) จุด")
            ForEach(script.compliance, id: \.phrase) { f in
                VStack(alignment: .leading, spacing: 8) {
                    (Text("“\(f.phrase)”").font(.app(.body, .medium)) + Text(" เปลี่ยนเป็น “\(f.safeAlternative)”").font(.app(.body))).foregroundStyle(.ink)
                    Text(f.reason).font(.app(.small)).foregroundStyle(.warn)
                    Button("เปลี่ยนให้") { swap(f) }.buttonStyle(.lineSmall)
                }
                .padding(14).frame(maxWidth: .infinity, alignment: .leading).background(.warnTint, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous))
            }
        }
    }

    private var openings: some View {
        Card {
            CardHead("เปิดเรื่องด้วยประโยคไหน")
            ForEach(Array(script.hooks.enumerated()), id: \.element) { i, h in
                // the chosen opening is the first one: every reader of the script starts there
                OptionBox(title: h.text, text: "\(h.angle) ภาพ: \(h.visualTip)", on: i == 0) { if i > 0 { var s = script; s.hooks.remove(at: i); s.hooks.insert(h, at: 0); withAnimation(.move) { change(s) } } }
            }
        }
    }

    private var lines: some View {
        Card(spacing: 16) {
            CardHead("บทพูด")
            ForEach(script.lines.indices, id: \.self) { i in
                let l = script.lines[i]
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(l.timeRange)  \(l.section)").font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.ink2)
                    TextField("", text: Binding { script.lines.indices.contains(i) ? script.lines[i].spoken : "" } set: { t in guard script.lines.indices.contains(i), script.lines[i].spoken != t else { return }; var s = script; s.lines[i].spoken = t; change(s) }, axis: .vertical).fieldBox().accessibilityLabel("บทพูดช่วง \(l.section)")
                    Text("ภาพ: \(l.visual)" + (l.onScreenText.flatMap { $0.isEmpty ? nil : " ขึ้นจอ: \($0)" } ?? "")).font(.app(.small)).foregroundStyle(.ink2)
                }
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("แก้บทเองได้ การตรวจคำเป็นตัวช่วยเตือน ไม่ใช่คำรับรองจาก อย. หรือ TikTok").font(.app(.small)).foregroundStyle(.ink2)
                Button(checking ? "กำลังตรวจคำ" : "ตรวจคำเสี่ยงอีกครั้ง", action: recheck).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch).buttonStyle(Press()).disabled(checking)
            }
        }
    }

    private func swap(_ f: ScriptComplianceFlag) {
        func fix(_ s: String) -> String { s.replacingOccurrences(of: f.phrase, with: f.safeAlternative) }
        var s = script
        s.hooks = s.hooks.map { var h = $0; h.text = fix(h.text); return h }
        s.lines = s.lines.map { var l = $0; l.spoken = fix(l.spoken); l.onScreenText = l.onScreenText.map(fix); return l }
        s.compliance.removeAll { $0.phrase == f.phrase }
        Haptic.tap()
        withAnimation(.move) { change(s) }
    }

    /// words were changed by hand: look for risky claims again (no AI, no credits)
    private func recheck() {
        checking = true
        let was = script
        Task {
            defer { checking = false }
            do {
                let text = (was.hooks.map(\.text) + was.lines.flatMap { [$0.spoken, $0.onScreenText ?? ""] }).joined(separator: "\n")
                let c: Check = try await API.send("POST", "/v1/ai-tools/compliance", ["text": String(text.prefix(5000))])
                var s = script
                guard s.compliance != c.flags || s.safeScore != c.safeScore else { Toast.show(c.flags.isEmpty ? "ไม่พบคำเสี่ยง" : "ยังมี \(c.flags.count) จุดที่ควรเปลี่ยน"); return }
                s.compliance = c.flags; s.safeScore = c.safeScore
                change(s)
                Toast.show(c.flags.isEmpty ? "ไม่พบคำเสี่ยง" : "พบ \(c.flags.count) จุดที่ควรเปลี่ยน")
            } catch { Problem.show(error) }
        }
    }
}
