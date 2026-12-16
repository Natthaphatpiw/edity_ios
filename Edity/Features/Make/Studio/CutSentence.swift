import SwiftUI

/// The order as one sentence. The sky words are the choices of the studio; a press changes them.
struct CutSentence: View {
    @State private var desk = CutDesk.shared
    @State private var panel: Word?
    private enum Word: String, Identifiable { case vibe, tier; var id: String { rawValue } }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("แตะคำสีฟ้าเพื่อเปลี่ยน").font(.app(.small, .medium)).foregroundStyle(.ink2)
            Flow(spacing: 8) {
                if desk.order.follows { plain("ช่วยตัดคลิปตามต้นแบบ") } else {
                    plain("ช่วยตัดคลิปแนว")
                    Button { panel = .vibe } label: { SkyWord(CutOrder.vibes.first { $0.id == desk.order.vibe }?.label ?? "") }.buttonStyle(Press()).accessibilityLabel("แนวคลิป")
                }
                plain("ยาว")
                Menu { Picker("ความยาว", selection: $desk.order.length) { ForEach(CutOrder.lengths, id: \.0) { Text($0.1).tag($0.0) } } } label: { SkyWord(CutOrder.lengths.first { $0.0 == desk.order.length }?.1 ?? "") }.accessibilityLabel("ความยาว")
                plain("ลง")
                Menu { Picker("ลงที่", selection: $desk.order.platform) { ForEach(CutOrder.Platform.allCases, id: \.self) { Text($0.title).tag($0) } } } label: { SkyWord(desk.order.platform.title) }.accessibilityLabel("ลงที่")
                plain("โหมด")
                Button { panel = .tier } label: { SkyWord(desk.order.tier.title) }.buttonStyle(Press()).accessibilityLabel("โหมดตัดต่อ")
            }
        }
        .sheet(item: $panel) { w in
            switch w {
            case .vibe: VibePanel()
            case .tier: TierPanel()
            }
        }
    }

    private func plain(_ t: String) -> some View { Text(t).font(.app(.heading, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch) }
}

/// a word that can be changed: sky ground, dots below
struct SkyWord: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View {
        Text(text).font(.app(.heading, .semibold)).foregroundStyle(.ink).underline(pattern: .dot).multilineTextAlignment(.leading)
            .padding(.horizontal, 12).frame(minHeight: Metrics.touch).background(.noteSky, in: .rect(cornerRadius: 14, style: .continuous)).contentShape(.rect)
    }
}

private struct VibePanel: View {
    @State private var desk = CutDesk.shared
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel("แนวคลิป") {
            VStack(spacing: 8) {
                ForEach(CutOrder.vibes) { v in
                    OptionBox(title: v.label, text: Self.words(v), on: desk.order.vibe == v.id) {
                        desk.order.vibe = v.id
                        if v.id == "lemon8-minimal" { desk.order.platform = .lemon8 }
                        dismiss()
                    }
                }
            }
        }
    }
    /// the description after its own name
    private static func words(_ v: CutOrder.Vibe) -> String { let p = v.text.components(separatedBy: " — "); return p.count > 1 ? p.dropFirst().joined(separator: " ") : v.text }
}

private struct TierPanel: View {
    @State private var desk = CutDesk.shared
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let cost = CutCost(order: desk.order)
        Panel("โหมดตัดต่อ") {
            VStack(spacing: 8) {
                ForEach(CutOrder.Tier.allCases, id: \.self) { t in
                    OptionBox(title: t.title, text: t.text, foot: Session.shared.freeAI ? nil : cost.clip(t).map { "ประมาณ \($0) เครดิต" }, on: desk.order.tier == t) { desk.order.tier = t; dismiss() }
                }
            }
            if !Session.shared.freeAI, cost.pictures + cost.extras > 0, let total = cost.total {
                VStack(spacing: 0) {
                    if let c = cost.clip(desk.order.tier) { Pair("ตัดแบบ\(desk.order.tier.title)", "\(c) เครดิต") }
                    if cost.pictures > 0 { Pair("รูป \(desk.order.pictures.count) รูป", "บวกราว \(cost.pictures)") }
                    if cost.extras > 0 { Pair("คลิปรอง \(desk.order.extras.count) คลิป", "บวกราว \(cost.extras)") }
                    Hairline().padding(.vertical, 6)
                    Pair("ใช้ประมาณ", "\(total) เครดิต", strong: true)
                }
            }
        }
    }
}
