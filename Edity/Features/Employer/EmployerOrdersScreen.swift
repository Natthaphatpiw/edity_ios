import SwiftUI

/// Orders this account pays for, grouped by whose move it is.
struct EmployerOrdersScreen: View {
    @State private var list = Loader<[Order]> { try await API.ordersIBuy() }

    var body: some View {
        EmployerGate {
            Screen("ออเดอร์", refresh: { await list.load() }) {
                Load(list) { orders in
                    if orders.isEmpty {
                        Card { EmptyNote(.receipt, "ยังไม่มีออเดอร์", "ออเดอร์เกิดขึ้นเมื่อคุณรับข้อเสนอจากประกาศงาน หรือจ้างแพ็กเกจจากหน้าโปรไฟล์ครีเอเตอร์", button: "หาครีเอเตอร์") { Router.shared.go(.employerFind) } }
                    } else {
                        Text("งานที่คุณจ้างครีเอเตอร์ เงินพักไว้ที่ Safe Pay จนงานเสร็จตามที่ตกลง").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
                        let mine = orders.filter { $0.employerNext.mine }
                        Card {
                            HStack(spacing: 8) { Text("รอคุณอยู่").font(.app(.heading, .semibold)).foregroundStyle(.ink); if !mine.isEmpty { Count(mine.count) } }.accessibilityElement(children: .ignore).accessibilityLabel("รอคุณอยู่ \(mine.count) ออเดอร์").accessibilityAddTraits(.isHeader)
                            if mine.isEmpty { Text("ไม่มีออเดอร์ที่รอคุณ").font(.app(.body)).foregroundStyle(.ink2) } else { rows(mine) }
                        }
                        group("กำลังเดินงาน", orders.filter { !$0.employerNext.mine && !$0.employerNext.done })
                        group("จบแล้ว", orders.filter { $0.employerNext.done })
                    }
                } skeleton: { Card { RowSkeleton() } }
            }
            .task { await Fees.shared.load() }
        }
    }

    @ViewBuilder private func group(_ title: String, _ orders: [Order]) -> some View {
        if !orders.isEmpty { Card { CardHead("\(title) \(orders.count)"); rows(orders) } }
    }
    private func rows(_ orders: [Order]) -> some View { Rows(orders) { EmployerOrderLine(order: $0) }.padding(.vertical, -4) }
}

/// One order: what it is, where it stands and whose move it is, what it costs.
private struct EmployerOrderLine: View {
    let order: Order
    var body: some View {
        let o = order, next = o.employerNext
        Button { Router.shared.go(.order(o.id)) } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(o.title).font(.app(.body, .medium)).foregroundStyle(.ink)
                        FactLine("จ้าง \(o.creatorName)", "สั่งเมื่อ \(Fmt.thai(o.createdAt))")
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    VStack(alignment: .trailing, spacing: 0) {
                        Text(Fmt.baht(o.employerTotal)).font(.app(.body, .semibold)).foregroundStyle(.ink).monospacedDigit()
                        Text("รวมค่าบริการ").font(.app(.tiny)).foregroundStyle(.ink2)
                    }
                    .fixedSize()
                }
                Tag(Labels.orderStatus[o.status], o.employerTone)
                Text(next.text).font(.app(.small)).foregroundStyle(next.mine ? .ink : .ink2)
            }
            .multilineTextAlignment(.leading).padding(.vertical, 14).frame(maxWidth: .infinity, alignment: .leading).contentShape(.rect)
        }
        .buttonStyle(RowPress())
    }
}
