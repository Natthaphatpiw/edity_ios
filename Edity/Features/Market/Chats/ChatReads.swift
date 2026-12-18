import Foundation
import Observation

/// Until when each conversation was read on this phone. The server keeps no such mark, so what came before the app was first opened counts as read.
@MainActor @Observable
final class ChatReads {
    static let shared = ChatReads()
    private var seen: [String: Double]
    private let from: Double
    private static let key = "chat-reads", fromKey = "chat-reads-from"

    init() {
        let store = UserDefaults.standard
        seen = store.dictionary(forKey: Self.key) as? [String: Double] ?? [:]
        if store.object(forKey: Self.fromKey) == nil { store.set(Date.now.timeIntervalSince1970, forKey: Self.fromKey) }
        from = store.double(forKey: Self.fromKey)
    }

    func read(_ o: Order) {
        let last = o.messages.compactMap { Fmt.date($0.at)?.timeIntervalSince1970 }.max() ?? 0
        guard last > seen[o.id] ?? 0 else { return }
        seen[o.id] = last
        UserDefaults.standard.set(seen, forKey: Self.key)
    }

    /// a list carries only this many messages of an order, the newest
    static let most = 30

    /// messages of the other side that were not on screen yet
    func unread(_ o: Order, me: OrderParty) -> Int {
        let until = max(seen[o.id] ?? 0, from)
        return o.messages.count { $0.from != me && $0.from != .system && (Fmt.date($0.at)?.timeIntervalSince1970 ?? 0) > until }
    }
}
