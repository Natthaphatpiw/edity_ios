import SwiftUI

// What travels with an order besides the clip: a parcel, an ad code, the project file. Each card is there only when the deal has it.

struct ParcelCard: View {
    let desk: OrderDesk
    let d: OrderRoom
    var body: some View {
        let o = d.order, working = [.inProgress, .revisionRequested].contains(o.status), tracked = !(o.trackingNo ?? "").isEmpty, received = !(o.productReceivedAt ?? "").isEmpty
        if o.sendsProduct == true || tracked || (d.isBuyer && working) {
            Card {
                CardHead("สินค้าที่ส่งให้ครีเอเตอร์")
                if tracked { ParcelNumber(o: o).background(.n100, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous)) }
                else { Text(o.sendsProduct == true ? "แบรนด์ยังไม่ได้ใส่เลขพัสดุ" : "งานนี้ไม่ได้ตกลงว่าจะส่งสินค้า ถ้าส่งไปด้วย ใส่เลขพัสดุไว้ให้ครีเอเตอร์ตามของได้").font(.app(.body)).foregroundStyle(.ink2) }
                if tracked || o.sendsProduct == true {
                    Text(received ? "ครีเอเตอร์ได้รับของแล้วเมื่อ \(Fmt.thai(o.productReceivedAt, time: true))" : "กำหนดส่งร่าง \(Int(o.days)) วัน เริ่มนับตอนครีเอเตอร์กดว่าได้รับของ").font(.app(.small)).foregroundStyle(.ink2)
                }
                if d.isBuyer, working, !received { Button(tracked ? "แก้เลขพัสดุ" : "ใส่เลขพัสดุ") { desk.sheet = .tracking }.buttonStyle(.line) }
            }
        }
    }
}

struct SparkCard: View {
    let desk: OrderDesk
    let d: OrderRoom
    @State private var how = false
    var body: some View {
        let o = d.order, open = [.draftApproved, .posted, .completed].contains(o.status)
        if o.needsSpark {
            Card {
                CardHead("รหัสยิงแอดใน TikTok (Spark Ads)", sub: adRights(o.sparkAdsDays))
                if let code = o.sparkCode, !code.isEmpty {
                    Text(code).font(.system(size: 14, design: .monospaced)).foregroundStyle(.ink).textSelection(.enabled).plate()
                    Button("คัดลอกรหัส", systemImage: "doc.on.doc") { copy(code, "คัดลอกรหัสแล้ว") }.buttonStyle(.line)
                    if d.isBuyer {
                        Folded("วิธีนำรหัสไปยิงแอด", open: $how) {
                            VStack(alignment: .leading, spacing: 10) {
                                Steps(["เปิด TikTok Ads Manager แล้วไปที่ Tools แล้วเลือก Creative library", "เปิดแท็บ Spark Ads posts แล้วกด Apply for authorization", "วางรหัสนี้ กดค้นหา แล้วยืนยันว่าเป็นคลิปที่ถูกต้อง", "ตอนสร้างโฆษณา เปิด Spark Ads แล้วเลือกคลิปนี้"])
                                Text("ชื่อเมนูอาจต่างไปเล็กน้อยตามรุ่นของ TikTok").font(.app(.small)).foregroundStyle(.ink2)
                            }
                        }
                    }
                } else if !open { note(d.canCreator && !d.isBuyer ? "ส่งรหัสได้หลังแบรนด์อนุมัติร่างและคุณลงโพสต์แล้ว" : "ครีเอเตอร์จะส่งรหัสให้หลังลงโพสต์จริง แล้วคุณยิงแอดจากโพสต์ของครีเอเตอร์ได้เลย") }
                else if !d.canCreator { note("รอครีเอเตอร์ส่งรหัส" + o.tip(" ถ้าจำเป็นต้องใช้ด่วน ทักในแชตของออเดอร์นี้ได้")) }
                if d.canCreator, open { Button(o.missesSpark ? "ใส่รหัสโฆษณา" : "ส่งรหัสใหม่") { desk.sheet = .spark }.buttonStyle(.line) }
            }
        }
    }
    private func note(_ t: String) -> some View { Text(t).font(.app(.body)).foregroundStyle(.ink2) }
}

/// numbered lines of a how-to
struct Steps: View {
    let lines: [String]
    init(_ lines: [String]) { self.lines = lines }
    var body: some View {
        VStack(alignment: .leading, spacing: 8) { ForEach(lines.indices, id: \.self) { NumberedLine(number: $0 + 1, text: lines[$0]) } }
    }
}

struct ProjectCard: View {
    let desk: OrderDesk
    let d: OrderRoom
    var body: some View {
        let o = d.order, attached = o.hasProject == true
        if o.editableHandoff == true || attached {
            Card {
                HStack(alignment: .top) { CardHead("ไฟล์โปรเจกต์ Edity"); if attached { Tag("แนบแล้ว", .good) } }
                Text(d.canCreator && !d.isBuyer ? "แบรนด์จ่ายเพิ่มเพื่อรับโปรเจกต์ไปแก้ข้อความ ราคา หรือช่วงเปิดคลิปเองได้ ฟุตเทจที่ใช้ในโปรเจกต์จะถูกส่งไปด้วย และแบรนด์เปิดได้หลังอนุมัติร่าง" : "เปิดใน Edity แล้วแก้ข้อความ ราคา หรือช่วงเปิดคลิปเองได้ โดยไม่ต้องถ่ายใหม่").font(.app(.small)).foregroundStyle(.ink2)
                if d.isBuyer { if let raw = o.editableProject { OpenProject(raw: raw) } else { Text(attached ? "ครีเอเตอร์แนบมาแล้ว เปิดได้หลังคุณอนุมัติร่าง" : "ครีเอเตอร์ยังไม่ได้แนบ").font(.app(.small)).foregroundStyle(.ink2) } }
                if d.canCreator, ![.awaitingPayment, .cancelled, .refunded, .disputed].contains(o.status) { Button(attached ? "แนบโปรเจกต์ใหม่แทน" : "แนบโปรเจกต์") { desk.sheet = .handoff }.buttonStyle(.line) }
            }
        }
    }
}
