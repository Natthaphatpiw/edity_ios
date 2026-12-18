import SwiftUI

/// What was said and what was done, in the order it happened, with the next step as its last word.
struct OrderChat: View {
    let desk: OrderDesk
    let d: OrderRoom

    private enum Line: Identifiable {
        case said(OrderMessage), done(Int, OrderEvent)
        var id: String { switch self { case .said(let m): "m-\(m.id)"; case .done(let i, _): "e-\(i)" } }
        var at: Date { Fmt.date(text) ?? .distantPast }
        private var text: String { switch self { case .said(let m): m.at; case .done(_, let e): e.at } }
    }
    private var lines: [Line] {
        let o = d.order
        // while older messages are not here yet, neither is what happened before the first one that is
        let from = desk.hasEarlier ? Fmt.date(o.messages.first?.at) ?? .distantPast : .distantPast
        // what happened at the same moment keeps its order: the step first, then what was said about it
        let all = o.events.enumerated().map { Line.done($0.offset, $0.element) }.filter { $0.at >= from } + o.messages.map { Line.said($0) }
        return all.enumerated().sorted { ($0.element.at, $0.offset) < ($1.element.at, $1.offset) }.map(\.element)
    }
    private var me: OrderParty { d.party == .creator || (desk.asCreator && d.actingAsDemoCreator) ? .creator : .buyer }

    var body: some View {
        ScrollViewReader { page in
            ScrollView {
                VStack(spacing: 12) {
                    if desk.hasEarlier { EarlierRow(desk: desk) } else { OrderSummary(d: d) }
                    if d.actingAsDemoCreator { Note("ครีเอเตอร์คนนี้เป็นโปรไฟล์ตัวอย่าง คุณกดแทนครีเอเตอร์ได้เพื่อลองดูทั้งเส้นทางของงาน ไม่มีการเก็บเงินจริง", .sky) }
                    ForEach(lines) { l in
                        switch l {
                        case .done(_, let e): OrderEventCard(e: e, sent: d.order.deliveries.first { $0.at == e.at }, mine: e.by == me, show: desk.show)
                        case .said(let m) where m.from == .system: Text(m.text.replacing(" · ", with: ", ")).font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center).padding(.horizontal, 24)
                        case .said(let m): Bubble(m: m, mine: m.from == me, name: m.from == .buyer ? d.order.buyerName : d.order.creatorName, flag: m.from == d.party || d.actingAsDemoCreator || m.removed ? nil : ReportFlag(what: .init(target: .message, id: m.id, orderId: d.order.id, name: m.text), label: "รายงานข้อความนี้", person: d.them) { await desk.look() })
                        }
                    }
                    if d.order.closed { ClosedChat(d: d) { await desk.look() } }
                    else if !desk.hasEarlier, d.order.messages.allSatisfy({ $0.from == .system }) { Text("ยังไม่มีข้อความ ทักไปคุยรายละเอียดได้เลย").font(.app(.small)).foregroundStyle(.ink2).padding(.vertical, 4) }
                    OrderStepCard(desk: desk, d: d).padding(.top, 4)
                    Color.clear.frame(height: 1).id("end")
                }
                .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 8).padding(.bottom, 12).frame(maxWidth: .infinity)
                .scrollTargetLayout()
                .background(alignment: .top) { HeldPlace(grewAbove: { desk.tookEarlier() }).frame(width: 1, height: 1).accessibilityHidden(true) }
            }
            .defaultScrollAnchor(.bottom).defaultScrollAnchor(.top, for: .alignment)
            .scrollDismissesKeyboard(.interactively)
            .refreshable { await desk.look() }
            .onScrollTargetVisibilityChange(idType: String.self, threshold: 0.2) { desk.top = $0.first }
            .onScrollGeometryChange(for: Bool.self) { $0.visibleRect.maxY > $0.contentSize.height - 60 } action: { _, now in desk.atEnd = now }
            .onAppear { if let place = desk.place { page.scrollTo(place, anchor: .top) } }
            .onChange(of: desk.said) { _, _ in withAnimation(.move) { page.scrollTo("end", anchor: .bottom) } }
        }
    }
}

/// Keeps what is in view where it is while older messages are put above it, also under a moving finger. SwiftUI lets go
/// of its anchor once somebody has scrolled, and a correction through `ScrollPosition` comes a frame late and fights the
/// finger. So the scroll view itself moves on by what its content grew, in the moment it grows.
private struct HeldPlace: UIViewRepresentable {
    /// true once for every page that was put above
    let grewAbove: @MainActor () -> Bool

    func makeUIView(context: Context) -> Watcher { Watcher() }
    func updateUIView(_ view: Watcher, context: Context) { view.grewAbove = grewAbove }

    final class Watcher: UIView {
        var grewAbove: @MainActor () -> Bool = { false }
        private var watch: NSKeyValueObservation?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            watch = nil
            var up = superview
            while let v = up, !(v is UIScrollView) { up = v.superview }
            guard window != nil, let scroll = up as? UIScrollView else { return }
            watch = scroll.observe(\.contentSize, options: [.old, .new]) { [weak self] scroll, change in
                MainActor.assumeIsolated {
                    guard let self, let old = change.oldValue?.height, let new = change.newValue?.height, new > old, self.grewAbove() else { return }
                    scroll.contentOffset.y += new - old
                }
            }
        }
    }
}

/// Above the oldest message that is loaded: reads the ones before it as it comes into view.
private struct EarlierRow: View {
    let desk: OrderDesk
    @State private var near = false
    /// the room opens at its end; what is in view before it got there does not count
    @State private var settled = false

    var body: some View {
        Group {
            if case .failed(let text) = desk.earlier {
                VStack(spacing: 10) {
                    Text("โหลดข้อความก่อนหน้าไม่ได้ \(text)").font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center)
                    Button("ลองใหม่", action: read).buttonStyle(.line)
                }
            } else { HStack(spacing: 10) { ProgressView(); Text("กำลังโหลดข้อความก่อนหน้า").font(.app(.small)).foregroundStyle(.ink2) }.accessibilityElement(children: .combine) }
        }
        .padding(.vertical, 8).frame(maxWidth: .infinity, minHeight: 60)
        .overlay(alignment: .top) { Color.clear.frame(height: 500).onScrollVisibilityChange(threshold: 0.001) { near = $0; if $0 { soon() } }.allowsHitTesting(false).accessibilityHidden(true) }
        .task { try? await Task.sleep(for: .milliseconds(700)); settled = true; soon() }
        .onChange(of: desk.d?.order.messages.first?.id) { soon() }
    }

    /// a page that has just come pushes this out of view, which takes a moment to be noticed; see `MoreRows`
    private func soon() {
        Task {
            try? await Task.sleep(for: .milliseconds(120))
            if near, settled, desk.earlier == .rest { await desk.lookEarlier() }
        }
    }

    private func read() { Task { await desk.lookEarlier() } }
}

/// The deal in three lines, as the first thing in the conversation.
private struct OrderSummary: View {
    let d: OrderRoom
    var body: some View {
        let o = d.order
        VStack(alignment: .leading, spacing: 2) {
            Text(d.isBuyer ? "ยอดที่คุณจ่าย" : "ยอดที่คุณจะได้รับ").font(.app(.small)).foregroundStyle(.ink2)
            Text(Fmt.baht(d.isBuyer ? d.payable : d.creatorNet)).oneLine().font(.app(.title, .semibold)).monospacedDigit().foregroundStyle(.ink).padding(.bottom, 4)
            if !o.packageName.isEmpty { Pair("แพ็กเกจ", o.packageName) }
            if let due = o.dueAt, !due.isEmpty { Pair("ส่งร่าง", Fmt.thai(due)) } else { Pair("ส่งร่างใน", "\(Int(o.days)) วัน") }
            Pair("ขอแก้ได้", "\(Int(o.revisionsAllowed)) ครั้ง")
        }
        .padding(18).frame(maxWidth: 300, alignment: .leading).cardSurface().frame(maxWidth: .infinity, alignment: d.isBuyer ? .trailing : .leading)
    }
}

private struct Bubble: View {
    let m: OrderMessage
    let mine: Bool
    let name: String
    /// only on what the other side wrote
    let flag: ReportFlag?
    var body: some View {
        VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
            Text(m.text).font(.app(.body)).foregroundStyle(m.removed ? .ink2 : mine ? .white : .ink).textSelection(.enabled)
                .padding(.horizontal, 16).padding(.vertical, 11)
                .background(m.removed ? Color.n200 : mine ? Color.ink : .white, in: .rect(topLeadingRadius: mine ? 20 : 6, bottomLeadingRadius: 20, bottomTrailingRadius: 20, topTrailingRadius: mine ? 6 : 20, style: .continuous))
            if m.removed { Text(Labels.removedNotes[RemovableTarget.message]).font(.app(.tiny)).foregroundStyle(.bad).multilineTextAlignment(mine ? .trailing : .leading).padding(.horizontal, 4) }
            HStack(spacing: 0) {
                Text("\(name)  \(Fmt.thai(m.at, time: true))").font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2).padding(.horizontal, 4)
                // a full touch target that takes no more height than the line beside it
                if let flag { flag.padding(.vertical, -14) }
            }
        }
        .frame(maxWidth: 300, alignment: mine ? .trailing : .leading).frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
        .accessibilityElement(children: flag == nil ? .combine : .contain)
    }
}

/// One thing that happened to the order, told inside the conversation. A draft or a post opens from here.
private struct OrderEventCard: View {
    let e: OrderEvent
    let sent: OrderDelivery?
    let mine: Bool
    let show: (OrderDelivery) -> Void

    private var icon: DuoIcon {
        switch e.status { case .inProgress: .shield; case .draftSubmitted: .video; case .revisionRequested: .pen; case .draftApproved: .chatCheck; case .posted: .send; case .completed, .refunded: .wallet; case .disputed: .megaphone; default: .receipt }
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Duo(icon, 24)
            VStack(alignment: .leading, spacing: 3) {
                Beside(alignment: .firstTextBaseline, spacing: 8) {
                    Text(Labels.orderStatus[e.status]).font(.app(.label, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                    Text(Fmt.thai(e.at, time: true)).font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2).fixedSize()
                }
                if let n = e.note, !n.isEmpty { Text(n).font(.app(.small)).foregroundStyle(.ink2) }
                if let x = sent { Button(x.reviewToken != nil ? "เปิดห้องตรวจ" : x.kind == "draft" ? "เปิดดูร่าง" : "เปิดโพสต์") { show(x) }.buttonStyle(PillStyle(kind: .sky, small: true)).padding(.top, 6) }
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14).cardSurface()
    }
}
