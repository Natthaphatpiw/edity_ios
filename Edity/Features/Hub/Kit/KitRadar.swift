import SwiftUI

/// Who came to the page and who wrote. Totals for everyone; which clips and which shops are part of Pro.
struct KitRadar: View {
    let desk: KitDesk

    var body: some View {
        Load(desk.asks) { page in
            if page.items.isEmpty {
                Card { EmptyNote(.chat, "ยังไม่มีข้อความ", "แปะลิงก์ไว้ในโปรไฟล์ TikTok และ Instagram เมื่อแบรนด์กดขอใบเสนอราคา ข้อความจะขึ้นที่นี่และเป็นงานใหม่ในแพลนเนอร์") }
            } else {
                Card { CardHead("ข้อความจากแบรนด์ \(Fmt.number(page.total))"); Rows(page.items) { q in InquiryRow(q: q) { desk.mark(q, $0) } }; MoreRows(desk.asks, taps: true) }
            }
        } skeleton: { Card { RowSkeleton(rows: 3) } }
        Load(desk.radar) { r in
            visits(r)
            if r.isPro { clips(r); log(r) } else {
                Card(.sky) {
                    CardHead("ดูว่าร้านไหนเข้ามา และคลิปไหนดึงคนได้", sub: "แพ็กเกจ Pro เห็นชื่อร้านที่เข้าสู่ระบบไว้ คลิปที่ถูกกดมากที่สุด และหน้าของคุณจะไม่มีชื่อ Edity ด้านล่าง")
                    Button("ดูแพ็กเกจ Pro") { Router.shared.go(.hubPlan) }.buttonStyle(.ink)
                }
            }
        } skeleton: { Card { RowSkeleton(rows: 3) } }
    }

    /// the visits lead; what those people then did follows
    private func visits(_ r: BrandViewRadar) -> some View {
        Card {
            CardHead("คนที่เข้ามาดู 30 วันล่าสุด")
            HStack(alignment: .lastTextBaseline, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) { Text("เปิดหน้า").font(.app(.label)).foregroundStyle(.ink); Text("7 วันล่าสุด \(Fmt.number(r.views7d))").font(.app(.small)).foregroundStyle(.ink2) }.frame(maxWidth: .infinity, alignment: .leading)
                Text(Fmt.number(r.views30d)).font(.app(.hero, .semibold)).foregroundStyle(.ink)
            }
            .monospacedDigit().accessibilityElement(children: .combine)
            Hairline()
            VStack(spacing: 0) { Pair("ดูเรตการ์ด", Fmt.number(r.rateCardClicks30d)); Pair("เล่นคลิป", Fmt.number(r.clipClicks30d)); Pair("ส่งข้อความ", Fmt.number(r.inquiries30d)) }
            Text("หนึ่งคนนับวันละครั้งต่อหนึ่งอย่าง ไม่นับตอนคุณเปิดดูหน้าตัวเอง").font(.app(.small)).foregroundStyle(.ink2)
        }
    }

    private func clips(_ r: BrandViewRadar) -> some View {
        Card {
            CardHead("คลิปที่ถูกกดดูมากที่สุด")
            if let l = r.topTargets, !l.isEmpty { VStack(spacing: 0) { ForEach(l, id: \.targetId) { t in if t.targetId != l.first?.targetId { Hairline() }; Pair(t.label, "\(Int(t.clicks)) ครั้ง").padding(.vertical, 5) } } }
            else { Text("ยังไม่มีคนกดดูคลิปใน 30 วันนี้").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }

    private static let did = ["view": "เปิดหน้า", "ratecard": "ดูเรตการ์ด", "clip": "ดูคลิป", "inquiry": "ส่งข้อความ"]
    private func log(_ r: BrandViewRadar) -> some View {
        func what(_ e: BrandViewRadarRecentEvent) -> String {
            let clip = e.action == "clip" ? r.topTargets?.first { $0.targetId == e.targetId }?.label : nil
            return (Self.did[e.action] ?? e.action) + (clip.map { " \($0)" } ?? "")
        }
        return Card {
            CardHead("ล่าสุด")
            if let l = r.recentEvents, !l.isEmpty {
                Rows(l) { e in
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(e.company.isEmpty ? "ไม่ทราบชื่อ" : e.company).font(.app(.body, .medium)).foregroundStyle(.ink)
                            FactLine(e.company.isEmpty ? nil : e.category, what(e))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.thai(e.at)).font(.app(.small)).foregroundStyle(.ink2)
                    }
                    .padding(.vertical, 10).accessibilityElement(children: .combine)
                }
            } else { Text("ยังไม่มีคนเข้ามาใน 30 วันนี้").font(.app(.small)).foregroundStyle(.ink2) }
            Text("ชื่อร้านขึ้นเฉพาะคนที่เข้าสู่ระบบด้วยบัญชีนายจ้างของ Edity").font(.app(.small)).foregroundStyle(.ink2)
        }
    }
}

/// a brand that wrote: what they want, where to answer, and how far it got
private struct InquiryRow: View {
    let q: MediaInquiry
    let mark: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(q.brandName).font(.app(.lead, .medium)).foregroundStyle(.ink)
                FactLine(Fmt.thai(q.createdAt), q.budget > 0 ? "งบ \(Fmt.baht(q.budget))" : nil)
            }
            if !q.message.isEmpty { Text(q.message).font(.app(.body)).foregroundStyle(.ink).plate() }
            Beside(spacing: 12) {
                VStack(alignment: .leading, spacing: 0) { Text("ติดต่อกลับ").font(.app(.small)).foregroundStyle(.ink2); Text(q.contact).font(.app(.body, .medium)).foregroundStyle(.ink).textSelection(.enabled) }.frame(maxWidth: .infinity, alignment: .leading)
                Button("คัดลอก") { copy(q.contact, "คัดลอกแล้ว") }.buttonStyle(.lineSmall).accessibilityLabel("คัดลอกช่องทางติดต่อของ \(q.brandName)")
            }
            ChipWrap { ForEach([("new", "ใหม่"), ("replied", "ตอบแล้ว"), ("converted", "ได้งานแล้ว")], id: \.0) { s in Chip(s.1, on: q.status == s.0) { mark(s.0) } } }
            if let id = q.plannerItemId, !id.isEmpty { TextLink("อยู่ในแพลนเนอร์แล้ว") { Router.shared.go(.plannerItem(id)) } }
        }
        .padding(.vertical, 14)
    }
}
