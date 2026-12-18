import Observation
import SwiftUI

/// The open chat on its way between two places: a page of its own over the list in a narrow window, the right side of the list in
/// a wide one. `Router.paths[.chats]` is the same in both, only `Router.paired` says where its first room is drawn. The room's desk
/// goes along, so what was typed, read and chosen in it stays; and while a sheet is open, a message is being written or another page
/// lies over the room it stays where it is, because a view that moves would lose them.
@MainActor @Observable
final class RoomMove {
    static let shared = RoomMove()
    /// the desk of the room that was opened from the list
    fileprivate(set) var here: OrderDesk?
    @ObservationIgnored private(set) var moving: OrderDesk?
    /// words that were not sent before another chat was chosen at the left
    @ObservationIgnored private var left: [String: String] = [:]
    private var router: Router { .shared }

    private var held: Bool {
        guard let room = router.firstRoom else { return false }
        if router.paths[.chats]?.count != 1 { return true }
        guard let here, here.id == room else { return false }
        return here.sheet != nil || here.clip != nil || here.writing
    }
    /// where the room should be; a change of this asks for `follow()`
    var wants: Bool { held ? router.paired : router.wide }

    func follow() {
        guard !held, router.paired != router.wide else { return }
        moving = here?.id == router.firstRoom ? here : nil
        moving?.keepPlace()
        var now = Transaction()
        now.disablesAnimations = true
        withTransaction(now) { router.paired = router.wide }
    }

    /// the desk for a room that is about to be drawn: the one that is moving, or a new one
    func desk(_ id: String, pane: Bool) -> OrderDesk {
        if let moving, moving.id == id { return moving }
        let d = OrderDesk(id)
        if pane, let words = left[id] { d.words = words }
        return d
    }
    func came(_ d: OrderDesk) { here = d; if moving === d { moving = nil }; left[d.id] = nil }
    func went(_ d: OrderDesk, pane: Bool) {
        // another page over the room is not the end of it, and a room that moved is here again already
        guard moving !== d, router.firstRoom != d.id else { return }
        if pane, !d.words.isEmpty { left[d.id] = d.words }
        if here === d { here = nil }
    }
}

extension Router {
    /// the order the chats are open at, wherever it is drawn
    var firstRoom: String? { if case .order(let id)? = paths[.chats]?.first { id } else { nil } }
    /// the room that stands at the right of the list
    var room: String? { paired ? firstRoom : nil }
    /// a chat chosen in the list: beside it takes the place of the one before, on a phone it is a new page
    func openChat(_ id: String) { if paired { paths[.chats] = [.order(id)] } else { go(.order(id)) } }
}

/// The list of chats and, in a wide window, the room at its right.
struct ChatPanes<List: View>: View {
    /// there is something to choose
    let full: Bool
    @ViewBuilder var list: List
    @State private var router = Router.shared
    private static var width: CGFloat { 340 }

    var body: some View {
        let room = router.room, two = router.paired && (room != nil || full)
        // the window is narrow again and the room is still held here: it has the screen for itself, like the page it is about to be
        let alone = two && !router.wide && room != nil
        HStack(spacing: 0) {
            list.environment(\.barStands, two).frame(width: two ? Self.width : nil).frame(width: alone ? 0 : nil, alignment: .leading).opacity(alone ? 0 : 1).allowsHitTesting(!alone).accessibilityHidden(alone)
            if two {
                Group {
                    if let room { OrderScreen(id: room, pane: true).id(room) }
                    else { Text("เลือกแชททางซ้ายเพื่ออ่านและตอบ").font(.app(.body)).foregroundStyle(.ink2).multilineTextAlignment(.center).padding(24).frame(maxWidth: .infinity, maxHeight: .infinity)
                        // the ground of the list's bar goes on over this side
                        .safeAreaInset(edge: .top, spacing: 0) { Color.clear.frame(height: 60).background { TopFade(on: true) } }.background { SkyTop() } }
                }
                .onScreenClose { router.back() }
            }
        }
        .toolbarVisibility(.hidden, for: .navigationBar).navigationTitle("แชท")
    }
}
