import SwiftUI

/// Projects kept on this phone: open one, delete one, or start a new one.
struct ProjectList: View {
    let model: EditorModel
    @State private var projects = Projects.shared
    @State private var dropping: Projects.Card?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Screen("โปรเจกต์ของฉัน", sub: "เก็บอยู่ในเครื่องนี้", closes: true) {
            let cards = projects.cards.sorted { $0.changed > $1.changed }
            if cards.isEmpty { EmptyNote(.folder, "ยังไม่มีโปรเจกต์", "งานที่ตัดในห้องนี้จะเก็บไว้ให้เองที่นี่") } else {
                Card(padding: 8, spacing: 0) {
                    ForEach(cards) { c in
                        row(c)
                        if c.id != cards.last?.id { Hairline() }
                    }
                }
            }
        } bottom: {
            Button("เริ่มโปรเจกต์ใหม่") {
                model.open(TimelineOps.create())
                dismiss()
            }
            .buttonStyle(.inkLarge)
        }
        .onAppear { model.picture() }
        .task { await projects.held.look() }
        .confirmationDialog("ลบ “\(dropping?.name ?? "")” ไหม", isPresented: Binding { dropping != nil } set: { if !$0 { dropping = nil } }, titleVisibility: .visible, presenting: dropping) { c in
            Button("ลบโปรเจกต์", role: .destructive) { drop(c) }
            Button("เก็บไว้", role: .cancel) {}
        } message: { _ in Text("คลิปและรูปที่ใช้ในโปรเจกต์นี้อย่างเดียวจะถูกลบออกจากแอปด้วย ลบแล้วเอากลับมาไม่ได้") }
    }

    private func row(_ c: Projects.Card) -> some View {
        let here = c.id == model.project.id
        return HStack(spacing: 0) {
            Button {
                if !here, let p = projects.open(c.id) { model.open(p) }
                dismiss()
            } label: {
                HStack(spacing: 12) {
                    Color.n100.overlay { if let d = c.cover, let i = UIImage(data: d) { Image(uiImage: i).resizable().scaledToFill() } else { Duo(.scissors, 22).opacity(0.5) } }.frame(width: 52, height: 68).clipShape(.rect(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(c.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2).multilineTextAlignment(.leading)
                        Text("ยาว \(TimeScale.clock(c.duration))").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                        if let h = projects.held.states[c.id] { Text(h.inList).font(.app(.small, .medium)).foregroundStyle(h.isTrouble ? .bad : .skyDeep) }
                        Text(here ? "เปิดอยู่" : "แก้ล่าสุด \(Fmt.thai(c.changed))").font(.app(.small)).foregroundStyle(here ? .skyDeep : .ink2)
                    }
                    Spacer(minLength: 0)
                }
                .padding(8).contentShape(.rect)
            }
            .buttonStyle(Press())
            Button { dropping = c } label: { Image(systemName: "trash").font(.fixed(16)).foregroundStyle(.bad).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("ลบ \(c.name)")
        }
    }

    private func drop(_ c: Projects.Card) {
        // the open one closes first, so that it is not saved again
        if c.id == model.project.id { model.forget() }
        projects.delete(c.id)
    }
}
