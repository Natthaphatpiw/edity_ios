import SwiftUI

/// Clips paid for up front: buy a pack, write one brief, hire until the clips run out.
struct PacksScreen: View {
    @State private var list = Pages<PackShelf>("/v1/employer/packs")
    @State private var closed = false
    private var router: Router { .shared }

    var body: some View {
        EmployerGate {
            Screen("แพ็กคลิปเหมา", refresh: { await list.load() }) {
                Load(list) { v in content(v) } skeleton: { Card { RowSkeleton() } }
            }
            .task { if let c: PaymentCatalog = try? await API.get("/v1/payments/catalog") { closed = c.mode == "closed" } }
            .onPaid(.ugcPack) { await list.load() }
        }
    }

    @ViewBuilder private func content(_ v: PackShelf) -> some View {
        let waiting = v.items.filter { ($0.campaignId ?? "").isEmpty }, started = v.items.filter { !($0.campaignId ?? "").isEmpty }
        let name = { (o: UgcPackOrder) in v.pack(o)?.name ?? "แพ็กคลิป" }
        let shut = closed || !AppConfig.shared.payments
        Text("จ่ายครั้งเดียว ได้คลิปไปยิงแอดตามจำนวน เขียนบรีฟเดียวแล้วเลือกครีเอเตอร์เองทุกคลิป").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
        if !waiting.isEmpty {
            Card(.sky, spacing: 18) {
                ForEach(waiting) { o in
                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(name(o)) พร้อมใช้แล้ว").font(.app(.heading, .semibold)).foregroundStyle(.ink)
                            Text("เขียนบรีฟเพื่อเริ่มหาครีเอเตอร์ ซื้อเมื่อ \(Fmt.thai(o.createdAt))").font(.app(.small)).foregroundStyle(.n700)
                        }
                        Button("เขียนบรีฟ") { router.go(.campaignNew(pack: o.id)) }.buttonStyle(o.id == waiting.first?.id ? .ink : .line)
                    }
                }
                if started.isEmpty { MoreRows(list, taps: true) }
            }
        }
        if !started.isEmpty {
            Card {
                CardHead("แพ็กที่ใช้อยู่ \(Fmt.number(v.total - Double(waiting.count)))")
                Rows(started) { o in
                    Button { if let id = o.campaignId { router.go(.campaign(id)) } } label: {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(alignment: .firstTextBaseline) { Text(name(o)).font(.app(.body, .medium)).foregroundStyle(.ink); Spacer(); Text("ซื้อเมื่อ \(Fmt.thai(o.createdAt))").font(.app(.small)).foregroundStyle(.ink2) }
                            Text("ใช้ไป \(Int(o.clipsUsed)) จาก \(Int(o.clipsTotal)) คลิป").font(.app(.small)).foregroundStyle(.ink2).monospacedDigit()
                            Meter(o.clipsUsed / max(1, o.clipsTotal), height: 8)
                        }
                        .padding(.vertical, 13).contentShape(.rect)
                    }
                    .buttonStyle(RowPress()).accessibilityHint("เปิดแคมเปญ")
                }
                .padding(.vertical, -6)
                MoreRows(list, taps: true)
            }
        }
        ForEach(v.packs) { p in
            Card {
                Text(p.name).font(.app(.heading, .semibold)).foregroundStyle(.ink)
                Flow(spacing: 10) {
                    Text(Fmt.baht(p.priceThb)).oneLine().font(.app(.hero, .semibold)).foregroundStyle(.ink)
                    Text("ตกคลิปละ \(Fmt.baht(p.perClipThb))").font(.app(.body)).foregroundStyle(.ink2).padding(.top, 9)
                }
                .monospacedDigit()
                Hairline()
                Points(p.includes)
                Text("ครีเอเตอร์ได้รับข้อเสนอคลิปละ \(Fmt.baht(p.creatorThb))").font(.app(.small)).foregroundStyle(.ink2).monospacedDigit()
                if !shut { Button("ซื้อ \(Int(p.clips)) คลิป") { router.sheet = .checkout(.ugcPack, itemId: p.id.rawValue) }.buttonStyle(waiting.isEmpty && p.id == v.packs.first?.id ? .inkLarge : .lineLarge).padding(.top, 4) }
            }
        }
        VStack(alignment: .leading, spacing: 2) {
            Text(shut ? "ตอนนี้ยังไม่เปิดรับชำระเงิน ระหว่างนี้สร้างแคมเปญแบบปกติได้" : "ได้ไฟล์คลิปไปใช้เอง ไม่รวมการโพสต์ลงช่องของครีเอเตอร์ ราคานี้รวมค่าบริการแล้ว ไม่ใช่รายเดือน").font(.app(.small)).foregroundStyle(.ink2)
            if shut { TextLink("สร้างแคมเปญ") { router.go(.campaignNew(pack: nil)) } }
        }
        .padding(.horizontal, 4)
        Card {
            CardHead("ซื้อแล้วเกิดอะไรขึ้น")
            VStack(alignment: .leading, spacing: 10) {
                NumberedLine(number: 1, text: "เขียนบรีฟเดียว ใช้กับทุกคลิปในแพ็ก")
                NumberedLine(number: 2, text: "ชวนครีเอเตอร์ หรือเปิดรับสมัคร แล้วกดจ้างคนที่ชอบ ทีละคลิป")
                NumberedLine(number: 3, text: "ตรวจร่างทุกคลิปก่อนรับไฟล์ ถ้างานถูกยกเลิก คลิปนั้นกลับเข้าแพ็ก")
            }
        }
    }
}
