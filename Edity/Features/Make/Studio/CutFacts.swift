import SwiftUI

/// what went into this cut, counted from the project itself, and where its pictures come from
struct CutFacts: View {
    let stats: CompileStats
    let credits: [ImageCredit]
    @State private var open = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("ในคลิปนี้").font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            ForEach(lines, id: \.self) { l in
                HStack(spacing: 10) { Image(systemName: "checkmark").font(.system(size: 12, weight: .bold)).foregroundStyle(.good).accessibilityHidden(true); Text(l).font(.app(.small)).monospacedDigit().foregroundStyle(.ink) }
            }
            if !credits.isEmpty {
                DisclosureGroup(isExpanded: $open) {
                    VStack(alignment: .leading, spacing: 8) {
                        if credits.contains(where: { $0.source == "openverse" || $0.source == "wikimedia" }) { Text("ภาพจากคลังฟรีต้องใส่เครดิตใต้โพสต์").font(.app(.small)).foregroundStyle(.ink2) }
                        ForEach(Array(credits.enumerated()), id: \.offset) { _, c in
                            if let p = c.pageUrl, let u = URL(string: p) { Link(destination: u) { Text(c.line).multilineTextAlignment(.leading) }.font(.app(.small)).foregroundStyle(.skyDeep) } else { Text(c.line).font(.app(.small)).foregroundStyle(.ink2) }
                        }
                        Button("คัดลอกเครดิต") { copy(credits.map(\.line).joined(separator: "\n"), "คัดลอกแล้ว") }.buttonStyle(.lineSmall)
                        if credits.contains(where: { $0.source == "openverse" }) { Text("ค้นภาพผ่าน Openverse ซึ่งไม่ได้รับรองหรือเกี่ยวข้องกับ Edity").font(.app(.tiny)).foregroundStyle(.ink2) }
                    }
                    .padding(.top, 8).frame(maxWidth: .infinity, alignment: .leading)
                } label: { Text("ที่มาของภาพประกอบ \(credits.count) ภาพ").font(.app(.small, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch) }
                .tint(.ink2)
            }
        }
    }

    private var lines: [String] {
        func some(_ n: Double, _ t: String) -> String? { n > 0 ? "\(t) \(Int(n))" : nil }
        let cut = stats.originalDuration - stats.finalDuration
        return [
            cut > 0.5 ? "ตัดช่วงไม่จำเป็นออก \(String(format: "%.1f", cut)) วิ" : nil, "ยาว \(Int(stats.finalDuration.rounded())) วิ", stats.captions > 0 ? "ซับ \(Int(stats.captions)) บรรทัด" : nil, some(stats.texts, "ข้อความ/เฮดไลน์"),
            stats.music > 0 ? "เพลงประกอบ" : nil, some(stats.sfx, "เสียงเอฟเฟกต์"), some(stats.zooms, "ซูมเน้น"), some(stats.stickers + stats.effects, "สติกเกอร์/เอฟเฟกต์"), some(stats.images ?? 0, "ภาพประกอบ"), some(stats.overlays ?? 0, "คลิปรอง/ซ้อนภาพ"),
        ].compactMap { $0 }
    }
}

extension ImageCredit {
    /// the line that belongs under the post
    var line: String {
        if source == "gemini" || source == "openai" { return "ภาพประกอบสร้างด้วย AI (\(creator))" }
        return "“\(title)” โดย \(creator) (\(license)) \(source == "openverse" ? "ผ่าน Openverse" : "จาก Wikimedia Commons")"
    }
}

/// keep the style that was just read, so the next cut needs no reference clip
struct KeepStyle: View {
    let dna: StyleDNA
    let source: String
    @State var kept: Bool
    @State private var main = true
    @State private var wall: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("สไตล์ที่ Edity อ่านจากคลิปของคุณ").font(.app(.lead, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Text(plainWords(dna.summary)).font(.app(.small)).foregroundStyle(.ink2)
            }
            ForEach(dna.highlights, id: \.self) { Note($0) }
            if kept {
                HStack(spacing: 8) { Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.good); Text("Edity จำสไตล์นี้แล้ว").font(.app(.small)).foregroundStyle(.ink); Spacer(); TextLink("สิ่งที่ AI จำเกี่ยวกับคุณ", action: memory) }
            } else {
                SwitchRow("ใช้เป็นสไตล์หลักเวลาไม่ได้ส่งคลิปตัวอย่าง", on: $main)
                ActionButton("จำสไตล์นี้ไว้ใช้ครั้งหน้า", busy: "กำลังบันทึก", style: .skyPill) {
                    do {
                        try await API.tell("POST", "/v1/me/memory/styles", JSONValue.object(["dna": JSONValue(encoding: dna) ?? .null, "sourceName": .string(source), "makeDefault": .bool(main)]))
                        withAnimation(.move) { kept = true }
                        Haptic.done()
                        await CutDesk.shared.loadMemory()
                    } catch where error.api?.needsPlan == true { wall = "แผนฟรีจำได้ 1 สไตล์ และใช้ไปแล้ว" }
                }
                if wall != nil { HStack(spacing: 14) { Text("แผนฟรีจำได้ 1 สไตล์ และใช้ไปแล้ว").font(.app(.small)).foregroundStyle(.ink2); TextLink("ลบสไตล์เดิม", action: memory) } }
            }
        }
        .planWall($wall, .hubPlan)
    }
    private func memory() { Router.shared.cover = nil; Router.shared.go(to: .me, .memory) }
}
