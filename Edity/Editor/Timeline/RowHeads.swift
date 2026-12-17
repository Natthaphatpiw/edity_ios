import SwiftUI

/// The buttons at the left of the rows: what a row holds, and muting, hiding and locking it.
struct RowHeads: View {
    let model: EditorModel
    let state: TimelineState

    var body: some View {
        let plan = TimelinePlan(model.project)
        VStack(spacing: 0) {
            Menu {
                Button("เพิ่มแถวภาพหรือวิดีโอซ้อน") { model.addRow(.overlay) }
                Button("เพิ่มแถวข้อความ") { model.addRow(.text) }
                Button("เพิ่มแถวเสียง") { model.addRow(.audio) }
                Button("เพิ่มแถวเอฟเฟกต์") { model.addRow(.effect) }
            } label: { Image(systemName: "plus").font(.fixed(14, .semibold)).foregroundStyle(.ink2).frame(width: TimelinePlan.heads, height: Metrics.touch).contentShape(.rect).padding(.top, TimelinePlan.ruler - Metrics.touch + 8).padding(.bottom, -8) }
                .accessibilityLabel("เพิ่มแถว")
            ZStack(alignment: .top) {
                ForEach(plan.rows) { r in head(r).frame(width: TimelinePlan.heads, height: r.height + TimelinePlan.gap).offset(y: r.y - TimelinePlan.gap / 2 - state.lift) }
            }
            .frame(width: TimelinePlan.heads).frame(maxHeight: .infinity, alignment: .top).clipped()
        }
        .background(alignment: .leading) { LinearGradient(stops: [.init(color: .white, location: 0.82), .init(color: .white.opacity(0), location: 1)], startPoint: .leading, endPoint: .trailing) }
    }

    private func head(_ r: TimelinePlan.Row) -> some View {
        let t = r.track
        return Menu {
            Section(t.name) {
                if !r.isEmpty, t.kind == .video || t.kind == .overlay || t.kind == .audio { Button(t.muted ? "เปิดเสียงแถวนี้" : "ปิดเสียงแถวนี้", systemImage: t.muted ? "speaker.wave.2" : "speaker.slash") { model.toggle(row: t.id, \.muted) } }
                if !r.isEmpty, t.kind != .audio { Button(t.hidden ? "แสดงแถวนี้" : "ซ่อนแถวนี้", systemImage: t.hidden ? "eye" : "eye.slash") { model.toggle(row: t.id, \.hidden) } }
                Button(t.locked ? "ปลดล็อกแถวนี้" : "ล็อกแถวนี้", systemImage: t.locked ? "lock.open" : "lock") { model.toggle(row: t.id, \.locked) }
                if r.isEmpty, t.kind != .video { Button("ลบแถวว่าง", systemImage: "trash", role: .destructive) { model.removeRow(t.id) } }
            }
        } label: {
            Group {
                if t.locked { sign("lock.fill") } else if t.hidden { sign("eye.slash.fill") } else if t.muted { sign("speaker.slash.fill") } else { Duo(icon(t.kind), 20) }
            }
            .frame(width: 34, height: 34).background(t.locked || t.hidden || t.muted ? .n200 : .clear, in: .circle).frame(width: TimelinePlan.heads, height: r.height + TimelinePlan.gap).contentShape(.rect)
        }
        .accessibilityLabel("แถว \(t.name)").accessibilityValue([t.muted ? "ปิดเสียงอยู่" : nil, t.hidden ? "ซ่อนอยู่" : nil, t.locked ? "ล็อกอยู่" : nil].compactMap { $0 }.joined(separator: " "))
    }

    private func sign(_ symbol: String) -> some View { Image(systemName: symbol).font(.fixed(13)).foregroundStyle(.ink) }
    private func icon(_ k: TrackKind) -> DuoIcon { switch k { case .video: .video; case .overlay: .overlay; case .text: .text; case .audio: .music; default: .effects } }
}
