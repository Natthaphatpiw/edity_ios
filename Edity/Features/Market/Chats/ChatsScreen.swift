import SwiftUI

/// Every job with somebody at the other end, the creator's and the employer's in one list, newest first.
struct ChatsScreen: View {
    enum Side: Hashable { case all, waiting, take, hire }
    @State private var list = Loader<Paged<Order>> { try await API.get("/v1/market/orders") }
    @State private var side = Side.all
    @State private var session = Session.shared
    @State private var waiting = Waiting.shared
    @State private var router = Router.shared

    var body: some View {
        TabScreen("แชท", spacing: 14, refresh: { await load() }) {
            if session.signedIn {
                if session.creator != nil { invites }
                Load(list) { page in
                    let chats = page.items.chats, silent = page.items.withoutChat
                    if chats.isEmpty, silent.isEmpty { empty }
                    if !chats.isEmpty { rows(chats) }
                    if !silent.isEmpty { heading("งานที่แชตปิดอยู่"); group(silent.sorted { $0.lastAt > $1.lastAt }) }
                } skeleton: { Card { RowSkeleton(rows: 5) } }
            } else if session.ready {
                Card { EmptyNote(.chat, "เข้าสู่ระบบเพื่อดูแชทของคุณ", "ทุกงานคุยกันในออเดอร์ของงานนั้น ทั้งงานที่รับและงานที่จ้าง", button: "เข้าสู่ระบบ") { router.signIn() } }
            } else { Card { RowSkeleton(rows: 5) } }
        }
        .onChange(of: session.user?.id) { _, now in list.reset(); side = .all; if now != nil { Task { await load() } } }
        // coming back from an order or from another tab: somebody may have written
        .onChange(of: router.place == .chats && router.atRoot) { _, here in if here, session.signedIn { Task { await load() } } }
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

    @ViewBuilder private func rows(_ all: [Order]) -> some View {
        let sorted = all.sorted { $0.lastAt > $1.lastAt }, due = sorted.filter { next($0).mine }
        let both = sorted.contains(where: mine) && sorted.contains { !mine($0) }
        if both || !due.isEmpty {
            ChipRow {
                Chip("ทั้งหมด", on: side == .all) { side = .all }
                if !due.isEmpty { Chip("รอคุณ \(due.count)", on: side == .waiting) { side = .waiting } }
                if both { Chip("งานที่รับ", on: side == .take) { side = .take }; Chip("งานที่จ้าง", on: side == .hire) { side = .hire } }
            }
        }
        let shown = sorted.filter { o in switch side { case .all: true; case .waiting: next(o).mine; case .take: !mine(o); case .hire: mine(o) } }
        let live = shown.filter { !next($0).done }, over = shown.filter { next($0).done }
        if shown.isEmpty { Card { EmptyNote(.chat, "ไม่มีงานที่รอคุณ", button: "ดูทั้งหมด") { side = .all } } }
        if !live.isEmpty { group(live) }
        if !over.isEmpty { heading("จบแล้ว"); group(over) }
    }
    private func heading(_ t: String) -> some View { Text(t).font(.app(.lead, .semibold)).foregroundStyle(.ink).padding(.horizontal, 4).padding(.top, 6).accessibilityAddTraits(.isHeader) }
    private func group(_ l: [Order]) -> some View { Card(padding: 0) { Rows(l) { o in ChatRow(o: o, buyer: mine(o), next: next(o)) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) } }

    private var invites: some View {
        let n = waiting.invites + waiting.inquiries
        return Card(padding: 0) {
            Row(.deal, "คำเชิญและลิงก์ลูกค้า", sub: n > 0 ? "มี \(n) เรื่องใหม่จากแบรนด์" : "แบรนด์ที่ชวนคุณ และข้อเสนอที่คุณส่งให้ลูกค้าเอง", action: { router.go(.deals) }) { if n > 0 { Count(n) } }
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
    @State private var reads = ChatReads.shared

    var body: some View {
        let name = buyer ? o.creatorName : o.buyerName, unread = reads.unread(o, me: buyer ? .buyer : .creator)
        Button { Router.shared.go(.order(o.id)) } label: {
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
            .multilineTextAlignment(.leading).padding(.vertical, 14).contentShape(.rect)
        }
        .buttonStyle(RowPress())
        .accessibilityElement(children: .combine)
        .accessibilityValue([unread > 0 ? "ข้อความใหม่ \(unread)" : "", next.mine ? "รอคุณ" : ""].filter { !$0.isEmpty }.joined(separator: ", "))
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
