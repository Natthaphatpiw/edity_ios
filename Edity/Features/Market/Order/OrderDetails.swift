import SwiftUI

/// The deal behind the conversation: the next step in words, the money, what was sent, what was agreed and everything that travels with it.
struct OrderDetails: View {
    let desk: OrderDesk
    let d: OrderRoom
    var step = true

    var body: some View {
        let o = d.order
        ScrollView {
            VStack(spacing: Metrics.gap) {
                if step { OrderStepCard(desk: desk, d: d) }
                OrderMoney(d: d)
                if !o.deliveries.isEmpty { Card { CardHead("งานที่ส่ง"); VStack(spacing: 0) { ForEach(Array(o.deliveries.reversed().enumerated()), id: \.offset) { i, x in if i > 0 { Hairline() }; delivery(x) } } } }
                scope(o)
                if o.status != .awaitingPayment {
                    ParcelCard(desk: desk, d: d)
                    SparkCard(desk: desk, d: d)
                    ProjectCard(desk: desk, d: d)
                    if o.termsOpen { terms(o) }
                }
                Card { CardHead("ดีลนี้", sub: "สร้างเมื่อ \(Fmt.thai(o.createdAt))"); if o.stage != nil { OrderPath(o: o).padding(.top, 4) }; OrderHistory(o: o) }
                OrderContact(d: d)
                if o.canDispute, d.isBuyer || d.canCreator { Button("มีปัญหากับออเดอร์นี้") { desk.sheet = .dispute }.buttonStyle(.lineLarge) }
            }
            .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 8).padding(.bottom, 24).frame(maxWidth: .infinity)
        }
        .refreshable { await desk.look() }
    }

    private func delivery(_ x: OrderDelivery) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) { Text(x.kind == "draft" ? "ร่างคลิป" : "โพสต์จริง").font(.app(.body, .medium)).foregroundStyle(.ink); Spacer(); Text(Fmt.thai(x.at, time: true)).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
            if !x.note.isEmpty { Text(x.note).font(.app(.small)).foregroundStyle(.ink2) }
            if x.reviewToken == nil, !x.isStored { Text(x.link).font(.app(.small)).foregroundStyle(.ink2).lineLimit(2).textSelection(.enabled) }
            Button(x.reviewToken != nil ? "เปิดห้องตรวจ" : x.isClip ? "เล่นคลิป" : x.isStored ? "เปิดไฟล์ที่แนบ" : "เปิดลิงก์") { desk.show(x) }.buttonStyle(.line)
        }
        .padding(.vertical, 14)
    }

    private func scope(_ o: Order) -> some View {
        Card {
            CardHead("ขอบเขตงาน", sub: "ส่งร่างใน \(Int(o.days)) วัน ขอแก้ได้ \(Int(o.revisionsAllowed)) ครั้ง ใช้ไป \(Int(o.revisionsUsed))")
            Points(o.deliverables.isEmpty ? [o.packageName.isEmpty ? o.title : o.packageName] : o.deliverables)
            if let b = d.brief, !b.isEmpty {
                Hairline().padding(.vertical, 4)
                CardHead("บรีฟ")
                if let t = b.body, !t.isEmpty { Text(t).font(.app(.body)).foregroundStyle(.ink).textSelection(.enabled) }
                BriefFacts(brief: b.structured, evergreen: b.evergreen == true, threeHooks: b.threeHooks == true)
            }
        }
    }

    private func terms(_ o: Order) -> some View {
        Card {
            CardHead("ข้อตกลงของงานนี้")
            Text(o.termsText ?? "").font(.app(.small)).foregroundStyle(.ink).lineSpacing(4).textSelection(.enabled).plate()
            signed("แบรนด์ (\(o.buyerName))", o.buyerAgreedAt)
            signed("ครีเอเตอร์ (\(o.creatorName))", o.creatorAgreedAt)
        }
    }
    private func signed(_ name: String, _ at: String?) -> some View {
        let done = !(at ?? "").isEmpty
        return HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: done ? "checkmark.circle.fill" : "clock").font(.system(size: 14)).foregroundStyle(done ? .good : .n400).accessibilityHidden(true)
            Text("\(name) \(Text(done ? "ตกลงเมื่อ \(Fmt.thai(at, time: true))" : "ยังไม่ได้กดตกลง").foregroundStyle(.ink2))").font(.app(.small)).foregroundStyle(.ink)
        }
    }
}

// MARK: money

private struct OrderMoney: View {
    let d: OrderRoom
    var body: some View {
        let o = d.order
        Card(.sky, spacing: 4) {
            OrderMoneyLines(d: d)
            HStack(alignment: .top, spacing: 10) {
                Duo(.shield, 22)
                VStack(alignment: .leading, spacing: 2) {
                    Text(d.freePay ? "รายการนี้ไม่มีการเก็บเงินจริง" : o.status == .completed ? "ปล่อยเงินให้ครีเอเตอร์แล้ว" : "Safe Pay พักเงินไว้จนงานเสร็จตามข้อตกลง")
                    if let n = o.taxInvoiceNo, !n.isEmpty { Text("ใบกำกับภาษีเลขที่ \(n)") }
                }
                .font(.app(.small)).foregroundStyle(.n700)
            }
            .padding(.top, 8)
        }
    }
}

struct OrderMoneyLines: View {
    let d: OrderRoom
    @State private var fees = Fees.shared
    var body: some View {
        let o = d.order
        VStack(alignment: .leading, spacing: 2) {
            Text(d.isBuyer ? "ยอดที่คุณจ่าย" : "ยอดที่คุณจะได้รับ").font(.app(.small, .medium)).foregroundStyle(.n700)
            Text(Fmt.baht(d.isBuyer ? d.payable : d.creatorNet)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).padding(.bottom, 4)
            Pair("ราคางาน", Fmt.baht(o.price))
            if o.editableHandoff == true { Pair("ไฟล์โปรเจกต์ Edity", "+" + Fmt.baht(d.isBuyer ? fees.now.editableHandoffThb : fees.now.editableHandoffCreatorThb)) }
            if d.isBuyer { Pair("ค่าบริการ Safe Pay", o.buyerFee > 0 ? "+" + Fmt.baht(o.buyerFee) : "ไม่มี") }
            else { Pair(o.isByoc == true ? "ค่าบริการ ลูกค้าที่คุณพามา" : "ค่าบริการ Edity", "−" + Fmt.baht(o.creatorFee)) }
        }
    }
}

// MARK: the way from payment to the end

/// each step with the day it was reached
struct OrderPath: View {
    let o: Order
    var body: some View {
        let path = o.path, at = o.stage ?? -1
        VStack(alignment: .leading, spacing: 0) {
            ForEach(path.indices, id: \.self) { i in
                let done = i < at || o.status == .completed, here = i == at && !done
                HStack(alignment: .top, spacing: 12) {
                    VStack(spacing: 0) {
                        Circle().fill(done ? Color.ink : here ? .sky : .n300).frame(width: 14, height: 14).padding(.vertical, 5)
                        if i < path.count - 1 { Rectangle().fill(done ? Color.ink : .n200).frame(width: 2).frame(maxHeight: .infinity) }
                    }
                    Text(Labels.orderStatus[path[i]]).font(.app(.body, here ? .medium : .regular)).foregroundStyle(done || here ? .ink : .ink2).frame(maxWidth: .infinity, alignment: .leading).padding(.bottom, 14)
                    // a step is over when the next one began
                    if done, let when = o.events.last(where: { $0.status == (i + 1 < path.count ? path[i + 1] : path[i]) })?.at { Text(Fmt.thai(when)).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
                }
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityElement(children: .combine).accessibilityValue(done ? "ผ่านแล้ว" : here ? "ขั้นนี้" : "")
            }
        }
    }
}

private struct OrderHistory: View {
    let o: Order
    @State private var open = false
    private func by(_ p: OrderParty) -> String { switch p { case .buyer: "แบรนด์"; case .creator: "ครีเอเตอร์"; default: "ระบบ" } }
    var body: some View {
        Folded("ประวัติ", open: $open) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(o.events.reversed().enumerated()), id: \.offset) { _, e in
                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(Labels.orderStatus[e.status]) \(Text("โดย\(by(e.by)) \(e.note ?? "")").foregroundStyle(.ink2))").font(.app(.small, .medium)).foregroundStyle(.ink)
                        Text(Fmt.thai(e.at, time: true)).font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                    }
                }
            }
        }
    }
}

private struct OrderContact: View {
    let d: OrderRoom
    var body: some View {
        Card {
            CardHead("ช่องทางติดต่อ")
            if d.order.closed { Text("แชตของออเดอร์นี้ปิดอยู่ จึงไม่แสดงช่องทางติดต่อ").font(.app(.small)).foregroundStyle(.ink2) }
            else if let c = d.contact {
                if d.isBuyer {
                    VStack(spacing: 0) {
                        if let v = c.line, !v.isEmpty { way("LINE", v, nil) }
                        if let v = c.phone, !v.isEmpty { way("โทร", v, "tel:\(v.filter { $0.isNumber || $0 == "+" })") }
                        if let v = c.email, !v.isEmpty { way("อีเมล", v, "mailto:\(v)") }
                    }
                }
                Text("คุยกันนอกหน้านี้ได้ แต่ส่งงานและขอแก้ที่นี่ Safe Pay จะได้คุ้มครองทั้งสองฝ่าย").font(.app(.small)).foregroundStyle(.ink2)
            } else { Text("เปิดให้หลังชำระเงิน ก่อนหน้านั้นคุยในแชตของออเดอร์").font(.app(.small)).foregroundStyle(.ink2) }
        }
    }
    private func way(_ name: String, _ value: String, _ link: String?) -> some View {
        Row(value, sub: name, trailing: {
            Button { copy(value, "คัดลอกแล้ว") } label: { Image(systemName: "doc.on.doc").font(.system(size: 16, weight: .medium)).foregroundStyle(.ink).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).accessibilityLabel("คัดลอก\(name)")
            if let u = link.flatMap({ URL(string: $0) }) { Link(destination: u) { Image(systemName: name == "โทร" ? "phone.fill" : "envelope.fill").font(.system(size: 16, weight: .medium)).foregroundStyle(.ink).frame(width: 44, height: 44).contentShape(.rect) }.accessibilityLabel(name == "โทร" ? "โทรออก" : "เขียนอีเมล") }
        })
    }
}
