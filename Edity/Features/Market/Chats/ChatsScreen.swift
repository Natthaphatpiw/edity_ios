import SwiftUI

/// Every job with somebody at the other end, the creator's and the employer's in one list, the latest word first.
struct ChatsScreen: View {
    enum Side: Hashable {
        case all, waiting, take, hire
        var query: [String: String?] {
            // conversations, and after them the paid work whose chat a block closed
            var q: [String: String?] = ["sort": "activity", "chats": "1"]
            switch self { case .all: break; case .waiting: q["state"] = "waiting"; case .take: q["side"] = "creator"; case .hire: q["side"] = "buyer" }
            return q
        }
    }
    @State private var list = Pages<OrdersPage>("/v1/market/orders", Side.all.query)
    /// for both sides together: the counts of one side do not know the other
    @State private var counts = OrderCounts()
    @State private var side = Side.all
    @State private var session = Session.shared
    @State private var waiting = Waiting.shared
    @State private var router = Router.shared
    @State private var room = RoomMove.shared

    /// the conversation at the right has moved on, so the line here is old
    private var said: String? { router.paired ? room.here?.d.map { "\($0.order.id) \($0.order.events.count) \($0.order.messages.count)" } : nil }

    var body: some View {
        ChatPanes(full: session.signedIn && counts.buying + counts.selling > 0) { chats }
            .onChange(of: said) { was, now in if let was, let now, was.prefix(while: { $0 != " " }) == now.prefix(while: { $0 != " " }) { Task { await load() } } }
    }

    private var chats: some View {
        TabScreen("แชท", spacing: 14, refresh: { await load() }) {
            if session.signedIn {
                if session.creator != nil { invites }
                parts
                Load(list) { page in
                    if counts.buying + counts.selling == 0, page.items.isEmpty { empty } else { rows(page.items.chats, silent: page.items.withoutChat) }
                } skeleton: { Card { RowSkeleton(rows: 5) } }
            } else if session.ready {
                Card { EmptyNote(.chat, "เข้าสู่ระบบเพื่อดูแชทของคุณ", "ทุกงานคุยกันในออเดอร์ของงานนั้น ทั้งงานที่รับและงานที่จ้าง", button: "เข้าสู่ระบบ") { router.signIn() } }
            } else { Card { RowSkeleton(rows: 5) } }
        }
        .onChange(of: session.user?.id) { _, now in side = .all; list.ask(side.query); list.reset(); counts = OrderCounts(); if now != nil { Task { await load() } } }
        .onChange(of: list.value?.counts, initial: true) { _, now in if let now, side == .all || side == .waiting { counts = now } }
        // coming back from an order or from another tab: somebody may have written
        .onChange(of: router.place == .chats && router.atRoot) { _, here in if here, session.signedIn { Task { await load() } } }
    }

    private func look(_ s: Side) {
        guard s != side else { return }
        side = s
        list.ask(s.query)
        list.reset()
        Task { await list.load() }
    }

    private func load() async {
        guard session.signedIn else { return }
        async let a: Void = list.load()
        async let b: Void = waiting.load(force: true)
        _ = await (a, b)
    }

    // MARK: the list

    private func mine(_ o: Order) -> Bool { o.buyerId == session.user?.id }
    private func next(_ o: Order) -> EmployerNext {
        if mine(o) { return o.employerNext }
        let n = o.creatorNext
        return .init(mine: n.mine, done: !n.mine && [.completed, .cancelled, .refunded].contains(o.status), text: n.text)
    }

    @ViewBuilder private func rows(_ shown: [Order], silent: [Order]) -> some View {
        // the server puts what is over after the rest, and closed chats after that, so each group stays whole while the list grows
        let live = shown.filter { !next($0).done }, over = shown.filter { next($0).done }
        if shown.isEmpty, silent.isEmpty { Card { EmptyNote(.chat, side == .waiting ? "ไม่มีงานที่รอคุณ" : "ยังไม่มีงานในกลุ่มนี้", button: "ดูทั้งหมด") { look(.all) } } }
        if !live.isEmpty { group(live) }
        if !over.isEmpty { heading("จบแล้ว"); group(over) }
        if !silent.isEmpty { heading("งานที่แชตปิดอยู่"); group(silent) }
        MoreRows(list)
    }

    /// which part of the list, each with how many there are; they stay while another part is read
    @ViewBuilder private var parts: some View {
        let buying = Int(counts.buying), selling = Int(counts.selling), due = Int(counts.waiting)
        if buying > 0 && selling > 0 || due > 0 {
            ChipRow {
                Chip("ทั้งหมด \(Fmt.number(Double(buying + selling)))", on: side == .all) { look(.all) }
                if due > 0 || side == .waiting { Chip("รอคุณ \(Fmt.number(Double(due)))", on: side == .waiting) { look(.waiting) } }
                if buying > 0 && selling > 0 {
                    Chip("งานที่รับ \(Fmt.number(Double(selling)))", on: side == .take) { look(.take) }
                    Chip("งานที่จ้าง \(Fmt.number(Double(buying)))", on: side == .hire) { look(.hire) }
                }
            }
        } else { HowMany(buying + selling, "งาน") }
    }
    private func heading(_ t: String) -> some View { Text(t).font(.app(.lead, .semibold)).foregroundStyle(.ink).padding(.horizontal, 4).padding(.top, 6).accessibilityAddTraits(.isHeader) }
    private func group(_ l: [Order]) -> some View { Card(padding: 0) { Rows(l) { o in ChatRow(o: o, buyer: mine(o), next: next(o), open: router.room == o.id) }.scrollTargetLayout().padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) } }

    private var invites: some View {
        // only what the next screen holds: messages from the media kit have their own line on "ฉัน"
        let n = waiting.invites
        return Card(padding: 0) {
            Row(.deal, "คำเชิญและลิงก์ลูกค้า", sub: n > 0 ? "มี \(n) คำชวนใหม่จากแบรนด์" : "แบรนด์ที่ชวนคุณ และข้อเสนอที่คุณส่งให้ลูกค้าเอง", action: { router.go(.deals) }) { Count(n, known: waiting.known) }
                .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 2)
        }
    }

    private var empty: some View {
        Card {
            EmptyNote(.chat, "ยังไม่มีออเดอร์", "จ้างครีเอเตอร์ หรือรับงานจากประกาศของแบรนด์ แล้วคุยกันได้ที่นี่", button: "ดูประกาศงาน") { router.workSide = .take; router.go(to: .work) }
            Button("หาครีเอเตอร์") { router.workSide = .hire; router.go(to: .work) }.buttonStyle(.lineLarge)
        }
    }
}

/// Who, about what, whose move it is, and how long ago something happened.
private struct ChatRow: View {
    let o: Order
    let buyer: Bool
    let next: EmployerNext
    /// it is the one at the right
    var open = false
    @State private var reads = ChatReads.shared

    var body: some View {
        let name = buyer ? o.creatorName : o.buyerName, unread = reads.unread(o, me: buyer ? .buyer : .creator)
        Button { Router.shared.openChat(o.id) } label: {
            HStack(alignment: .top, spacing: 14) {
                Avatar(name, size: 52)
                VStack(alignment: .leading, spacing: 4) {
                    Beside(alignment: .firstTextBaseline, spacing: 8) {
                        Text(name).font(.app(.body, .semibold)).foregroundStyle(.ink).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading)
                        Text(o.lastAt.briefly).font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2).fixedSize()
                    }
                    Text(o.title).font(.app(.small)).foregroundStyle(.ink2).lineLimit(1)
                    HStack(alignment: .top, spacing: 8) {
                        Text(preview).font(.app(.small, next.mine || unread > 0 ? .medium : .regular)).foregroundStyle(next.mine || unread > 0 ? .ink : .ink2).lineLimit(2).frame(maxWidth: .infinity, alignment: .leading)
                        if unread > 0 { Count(unread) } else if next.mine { Circle().fill(.alert).frame(width: 10, height: 10).padding(.top, 6).accessibilityHidden(true) }
                    }
                    Tag(Labels.orderStatus[o.status], o.tone).padding(.top, 2)
                }
            }
            .multilineTextAlignment(.leading).padding(.vertical, 14)
            .background { if open { RoundedRectangle(cornerRadius: Metrics.innerRadius, style: .continuous).fill(.n100).padding(.horizontal, -10).padding(.vertical, 4) } }
            .contentShape(.rect)
        }
        .buttonStyle(RowPress())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(open ? .isSelected : [])
        .accessibilityValue([unread > 0 ? "ข้อความใหม่ \(unread)\(unread >= ChatReads.most ? " ขึ้นไป" : "")" : "", next.mine ? "รอคุณ" : ""].filter { !$0.isEmpty }.joined(separator: ", "))
    }

    /// a message newer than the last step says more than the step; a job that waits for this person always says so
    private var preview: String {
        guard !next.mine, let m = o.messages.last(where: { $0.from != .system }), m.at >= o.events.last?.at ?? "" else { return next.text }
        return (m.from == (buyer ? .buyer : .creator) ? "คุณ: " : "") + m.text.replacing("\n", with: " ")
    }
}

private extension Order {
    var lastAt: Date { Fmt.date([events.last?.at, messages.last?.at, createdAt].compactMap { $0 }.max()) ?? .distantPast }
}

private extension Date {
    /// "10:24" today, "เมื่อวาน", else the day
    var briefly: String {
        if Fmt.calendar.isDateInToday(self) { return Fmt.calendar.dateComponents([.hour, .minute], from: self).clockText }
        return Fmt.calendar.isDateInYesterday(self) ? "เมื่อวาน" : Fmt.thai(self)
    }
}
private extension DateComponents { var clockText: String { String(format: "%02d:%02d", hour ?? 0, minute ?? 0) } }
