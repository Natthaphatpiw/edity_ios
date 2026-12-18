import SwiftUI

/// Who this person blocked, and letting them back in.
struct BlockedScreen: View {
    @State private var list = Loader<[BlockedPerson]> { (try await API.get("/v1/safety/blocks") as Paged<BlockedPerson>).items }

    var body: some View {
        Screen("คนที่บล็อกไว้", refresh: { await list.load() }) {
            Text(Safety.blockMeans).font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 4)
            Load(list) { all in
                if all.isEmpty { Card { EmptyNote(.user, "ยังไม่ได้บล็อกใคร", "บล็อกได้จากเมนูจุดสามจุดบนโปรไฟล์ แชต ประกาศงาน และบริการ") } }
                else { Card(padding: 0) { Rows(all) { row($0) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) } }
            } skeleton: { Card { RowSkeleton(rows: 2) } }
        }
    }

    private func row(_ p: BlockedPerson) -> some View {
        Beside(spacing: 14) {
            Avatar(p.name, image: p.avatar)
            VStack(alignment: .leading, spacing: 2) {
                Text(p.name).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                FactLine(p.handle.map { "@\($0)" }, "บล็อกเมื่อ \(Fmt.thai(p.at))")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            ActionButton("เลิกบล็อก", style: .lineSmall) {
                try await Safety.unblock(p.id)
                Toast.show("เลิกบล็อก \(p.name) แล้ว")
                withAnimation(.move) { list.set((list.value ?? []).filter { $0.id != p.id }) }
            }
            .accessibilityLabel("เลิกบล็อก \(p.name)")
        }
        .padding(.vertical, 12)
    }
}

/// The place of the conversation once one side blocked the other. Only the one who did is told so.
struct ClosedChat: View {
    let d: OrderRoom
    let opened: () async -> Void

    var body: some View {
        let mine = d.order.blockId
        Card {
            CardHead(mine != nil ? "คุณบล็อก \(d.other) ไว้" : "แชตนี้ปิดแล้ว", sub: (mine != nil ? "ทั้งสองฝ่ายส่งข้อความหากันไม่ได้" : "ส่งข้อความในออเดอร์นี้ไม่ได้") + " งานที่จ่ายเงินแล้วยังส่ง ตรวจ และแจ้งปัญหาได้ตามเดิม")
            if let mine {
                Flow(spacing: 8) {
                    ActionButton("เลิกบล็อก", style: .line) {
                        try await Safety.unblock(mine)
                        Toast.show("เลิกบล็อก \(d.other) แล้ว")
                        await opened()
                    }
                    Button("ดูคนที่บล็อกไว้") { Router.shared.go(.accountBlocked) }.buttonStyle(.line)
                }
            }
        }
    }
}
