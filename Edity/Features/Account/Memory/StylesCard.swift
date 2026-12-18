import SwiftUI

/// Styles kept from sample clips: rename, delete, and the one used when no sample is sent.
struct StylesCard: View {
    let styles: [StyleProfile]
    /// method, id, body
    let change: (String, String, JSONValue?) async -> Void
    @State private var renaming: StyleProfile?
    @State private var name = ""
    @State private var deleting: StyleProfile?

    var body: some View {
        Card {
            CardHead("สไตล์จากคลิปตัวอย่าง")
            if styles.isEmpty {
                Text("ยังไม่มีสไตล์ที่บันทึกไว้ ส่งคลิปต้นแบบในตัดคลิปด้วย AI แล้วกด “จำสไตล์นี้”").font(.app(.small)).foregroundStyle(.ink2)
                Button("ตัดคลิปด้วย AI") { Router.shared.go(to: .edity) }.buttonStyle(.line)
            } else { Rows(styles) { row($0) } }
        }
        .alert("ชื่อสไตล์", isPresented: Binding { renaming != nil } set: { if !$0 { renaming = nil } }, presenting: renaming) { s in
            TextField("ชื่อสไตล์", text: $name)
            Button("บันทึก") { let n = name.trimmingCharacters(in: .whitespaces); if !n.isEmpty { Task { await change("PATCH", s.id, ["name": .string(n)]) } } }
            Button("ยกเลิก", role: .cancel) {}
        }
        .confirmationDialog("ลบสไตล์ \(deleting?.name ?? "")?", isPresented: Binding { deleting != nil } set: { if !$0 { deleting = nil } }, titleVisibility: .visible, presenting: deleting) { s in
            Button("ลบสไตล์", role: .destructive) { Task { await change("DELETE", s.id, nil) } }
            Button("ไม่ลบ", role: .cancel) {}
        }
    }

    private func row(_ s: StyleProfile) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(s.name).font(.app(.body, .medium)).foregroundStyle(.ink)
                    Text("จาก \(s.sourceName) เมื่อ \(Fmt.thai(s.createdAt))").font(.app(.small)).foregroundStyle(.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Menu {
                    Button("เปลี่ยนชื่อ", systemImage: "pencil") { name = s.name; renaming = s }
                    Button("ลบสไตล์", systemImage: "trash", role: .destructive) { deleting = s }
                } label: { Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }
                    .accessibilityLabel("เพิ่มเติม \(s.name)")
            }
            if !s.dna.summary.isEmpty { Text(s.dna.summary).font(.app(.small)).foregroundStyle(.ink2) }
            Flow(spacing: 6) { ForEach(s.dna.highlights, id: \.self) { Tag($0) } }
            Button { if !s.isDefault { Haptic.pick(); Task { await change("PATCH", s.id, ["isDefault": true]) } } } label: {
                HStack(spacing: 10) {
                    if s.isDefault { Tick() } else { Circle().strokeBorder(.n300, lineWidth: 1.5).frame(width: 22, height: 22) }
                    Text(s.isDefault ? "สไตล์หลัก ใช้ทุกครั้งที่ไม่ได้ส่งคลิปตัวอย่าง" : "ตั้งเป็นสไตล์หลัก").font(.app(.small, .medium)).foregroundStyle(.ink)
                }
                .frame(minHeight: Metrics.touch).contentShape(.rect)
            }
            .buttonStyle(RowPress()).accessibilityAddTraits(s.isDefault ? .isSelected : [])
        }
        .padding(.vertical, 12)
    }
}
