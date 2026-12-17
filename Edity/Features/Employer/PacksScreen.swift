import SwiftUI

/// Clips paid for up front: buy a pack, write one brief, hire until the clips run out.
struct PacksScreen: View {
    private struct Both { var shelf: PackShelf; var closed: Bool }
    @State private var both = Loader<Both> {
        async let catalog: PaymentCatalog? = try? API.get("/v1/payments/catalog")
        let shelf: PackShelf = try await API.get("/v1/employer/packs")
        return Both(shelf: shelf, closed: await catalog?.mode == "closed")
    }
    private var router: Router { .shared }

    var body: some View {
        EmployerGate {
            Screen("แพ็กคลิปเหมา", refresh: { await both.load() }) {
                Load(both) { v in content(v) } skeleton: { Card { RowSkeleton() } }
            }
            .onPaid(.ugcPack) { await both.load() }
        }
    }

    @ViewBuilder private func content(_ v: Both) -> some View {
        let waiting = v.shelf.orders.filter { ($0.campaignId ?? "").isEmpty }, started = v.shelf.orders.filter { !($0.campaignId ?? "").isEmpty }
        let name = { (o: UgcPackOrder) in v.shelf.pack(o)?.name ?? "แพ็กคลิป" }
        let shut = v.closed || !AppConfig.shared.payments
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
            }
        }
        if !started.isEmpty {
            Card {
                CardHead("แพ็กที่ใช้อยู่")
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
            }
        }
        ForEach(v.shelf.packs) { p in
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
                if !shut { Button("ซื้อ \(Int(p.clips)) คลิป") { router.sheet = .checkout(.ugcPack, itemId: p.id.rawValue) }.buttonStyle(waiting.isEmpty && p.id == v.shelf.packs.first?.id ? .inkLarge : .lineLarge).padding(.top, 4) }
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
