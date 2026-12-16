import SwiftUI

extension DealInvite {
    var address: URL { siteLink("/deal/\(token)") }
    /// a message the creator can paste into LINE as it is
    var message: String { ["สรุปงาน \"\(title)\"", "ราคา \(Fmt.baht(price)) ส่งร่างแรกใน \(Int(days)) วัน แก้ได้ \(Int(revisions)) ครั้ง", "อ่านรายละเอียดและกดรับงานได้ที่ลิงก์นี้ เงินพักไว้กับ Edity จนงานเสร็จ", address.absoluteString].joined(separator: "\n") }
}

/// a link for a client of the creator's own, and where it stands
struct DealLinkRow: View {
    let d: DealInvite
    let cancel: () -> Void

    private var expired: Bool { d.status == "cancelled" && (Fmt.date(d.expiresAt).map { $0 < .now } ?? false) }
    private var state: (String, Tag.Tone) { d.status == "accepted" ? ("ลูกค้ากดรับแล้ว", .good) : d.status == "open" ? ("รอลูกค้ากดรับ", .sky) : (expired ? "ลิงก์หมดอายุแล้ว" : "ยกเลิกแล้ว", .plain) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(d.title).font(.app(.body, .medium)).foregroundStyle(d.status == "cancelled" ? .ink2 : .ink)
                    FactLine(d.clientName, Fmt.baht(d.price), d.status == "open" ? "ใช้ได้ถึง \(Fmt.thai(d.expiresAt))" : nil)
                    Tag(state.0, state.1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if d.status == "open" {
                    Menu {
                        Button("คัดลอกลิงก์", systemImage: "link") { copy(d.address.absoluteString) }
                        Button("คัดลอกพร้อมข้อความ", systemImage: "doc.on.doc") { copy(d.message, "คัดลอกแล้ว") }
                        Button("ยกเลิกลิงก์", systemImage: "xmark.circle", role: .destructive, action: cancel)
                    } label: { Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }
                    .accessibilityLabel("ตัวเลือกของลิงก์ \(d.title)")
                }
            }
            if d.status == "open" { ShareLink(item: d.message) { Text("ส่งให้ลูกค้า") }.buttonStyle(.lineSmall) }
            if d.status == "accepted", let id = d.orderId, !id.isEmpty { Button("เปิดงาน") { Router.shared.go(.order(id)) }.buttonStyle(.lineSmall) }
        }
        .padding(.vertical, 12)
    }
}
