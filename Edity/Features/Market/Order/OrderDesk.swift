import Observation
import SwiftUI

/// What is open over the order room.
enum OrderSheet: String, Identifiable { case approve, release, revise, cancel, tracking, draft, post, spark, handoff, rate, dispute; var id: String { rawValue } }

/// The order room at work: reads the order, presses its buttons, keeps looking while it is on screen.
@MainActor @Observable
final class OrderDesk {
    let id: String
    let room: Loader<OrderRoom>
    var sheet: OrderSheet?
    /// a clip playing over the screen
    var clip: PlayClip?
    /// the newest look failed, so what is shown may be old
    private(set) var stale: String?
    /// a slip for this order that a person is checking
    private(set) var checking: PaymentOrder?
    /// a creator who already owns the product does not have to wait for the parcel
    var skipsParcel = false
    /// a message being written; it survives a visit to the details
    var words = ""
    /// the line for it is in use
    var writing = false
    /// the deal is shown in place of the conversation
    var details = false
    /// the line at the top of the conversation, nil at its end; a room that moves to another place opens there, see `RoomMove`
    @ObservationIgnored var top: String?
    @ObservationIgnored var atEnd = true
    @ObservationIgnored private(set) var place: String?
    /// with a sample creator the buyer may also write as them
    var asCreator = false
    /// counts up when the conversation should jump to its end
    private(set) var said = 0
    /// reading the messages before the oldest one on screen
    private(set) var earlier = Pages<Paged<OrderMessage>>.Tail.rest
    @ObservationIgnored private var log = ChatLog()
    @ObservationIgnored private var putAbove = false
    @ObservationIgnored private var turn = 0
    @ObservationIgnored private var after: (@MainActor () -> Void)?


    /// the same rows as `items`, under the name every server has
    private struct Payments: Decodable { var payments: [PaymentOrder]; var nextCursor: String? }

    init(_ id: String) {
        self.id = id
        room = Loader { throw CancellationError() }
        room.fetch = { [weak self] in
            guard let self else { throw CancellationError() }
            return merged(try await API.get("/v1/market/orders/\(id)\(Self.newest)"))
        }
    }

    var d: OrderRoom? { room.value }
    /// there is more before the first message on screen
    var hasEarlier: Bool { _ = room.value; return log.older != nil }

    /// the room and every answer to a button bring only the newest messages
    private static let newest = "?messages=\(ChatLog.page)"
    private func merged(_ r: OrderRoom) -> OrderRoom {
        var r = r
        log.newest(r.order.messages, r.messagesPage)
        r.order.messages = log.messages
        return r
    }

    func keepPlace() { place = atEnd ? nil : top }

    /// whether the conversation has just grown at its beginning; true once for every page
    func tookEarlier() -> Bool { defer { putAbove = false }; return putAbove }

    /// the page of messages before the ones on screen
    func lookEarlier() async {
        guard let cursor = log.older, earlier != .busy else { return }
        earlier = .busy
        do {
            let p: Paged<OrderMessage> = try await API.get("/v1/market/orders/\(id)/messages", ["limit": String(ChatLog.page), "cursor": cursor])
            earlier = .rest
            guard log.older == cursor, var r = room.value else { return }
            log.earlier(p)
            r.order.messages = log.messages
            putAbove = true
            room.set(r)
        } catch { earlier = error.thai.map { .failed($0) } ?? .rest }
    }

    /// the other side works in this room too: a quiet look that never overwrites something pressed meanwhile
    func look() async {
        let mine = turn
        do {
            let r: OrderRoom = try await API.get("/v1/market/orders/\(id)\(Self.newest)")
            guard mine == turn else { return }
            take(r)
        } catch { if mine == turn, let t = error.thai { stale = t } }
        await lookAtSlip()
    }

    func lookAtSlip() async {
        guard let d, d.isBuyer, !d.freePay, d.order.status == .awaitingPayment else { checking = nil; return }
        var cursor: String?
        repeat {
            guard let p: Payments = try? await API.get("/v1/payments", ["cursor": cursor]) else { return }
            if let slip = p.payments.first(where: { $0.kind == .order && $0.itemId == id && $0.status == .review }) { checking = slip; return }
            // the newest stand first, and nobody pays for an order before there is one
            cursor = (p.payments.last?.createdAt ?? "") < d.order.createdAt ? nil : p.nextCursor
        } while cursor != nil
        checking = nil
    }

    /// looks again every 45 seconds while there is something to wait for
    func watch() async {
        while !Task.isCancelled {
            try? await Task.sleep(for: .seconds(45))
            guard !Task.isCancelled else { return }
            if d?.order.isLive == true, UIApplication.shared.applicationState == .active { await look() }
        }
    }

    func act(_ action: OrderAction, _ body: [String: JSONValue] = [:]) async throws {
        var b = body
        b["action"] = .string(action.rawValue)
        try await send("/actions", .object(b))
        Haptic.done()
        sheet = nil
        await Waiting.shared.load(force: true)
    }

    func say(_ text: String) async throws {
        var b: [String: JSONValue] = ["text": .string(text)]
        if asCreator, d?.actingAsDemoCreator == true { b["as"] = "creator" }
        try await send("/messages", .object(b))
    }

    func rate(_ body: JSONValue) async throws { try await send("/review", body); Haptic.done(); sheet = nil }

    private func send(_ path: String, _ body: JSONValue) async throws {
        turn += 1
        let r: OrderRoom = try await API.send("POST", "/v1/market/orders/\(id)\(path)\(Self.newest)", body)
        turn += 1
        take(r)
        said += 1
    }

    private func take(_ r: OrderRoom) {
        stale = nil
        withAnimation(.move) { room.set(merged(r)) }
    }

    // MARK: leaving a sheet

    /// closes the sheet first: a screen or another sheet cannot open while it is still there
    func leave(_ next: @escaping @MainActor () -> Void) { if sheet == nil { next() } else { after = next; sheet = nil } }
    func sheetClosed() { let next = after; after = nil; next?() }

    // MARK: the buttons of a step

    func press(_ what: OrderStep.Act) async throws {
        switch what {
        case .look: await look()
        case .pay: try await pay()
        case .terms: try await act(.acceptTerms)
        case .received: try await act(.confirmReceived)
        case .skipParcel: withAnimation(.move) { skipsParcel = true }
        case .finance: Router.shared.go(.finance)
        case .open(let s): sheet = s
        case .room(let token): Router.shared.go(.review(token: token))
        case .show(let x): show(x)
        }
    }

    /// a draft in its review room, a clip in the player, anything else where it lives
    func show(_ x: OrderDelivery) {
        if let t = x.reviewToken { Router.shared.go(.review(token: t)) }
        else if x.isClip { clip = PlayClip(x.link) }
        else if let u = x.isStored ? Hosts.media(x.link) : safeLink(x.link) { UIApplication.shared.open(u) }
    }

    /// the buyer's way into Safe Pay
    private func pay() async throws {
        guard let d else { return }
        if d.order.termsOpen, (d.order.buyerAgreedAt ?? "").isEmpty { try await act(.acceptTerms) }
        if d.freePay { try await act(.pay) } else { Router.shared.sheet = .checkout(.order, itemId: id) }
    }
}
