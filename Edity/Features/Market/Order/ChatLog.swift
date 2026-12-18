import Foundation

/// The part of a conversation that is loaded: always its newest end, growing backwards a page at a time.
struct ChatLog {
    /// what the room opens with, and how many older ones come at a time
    static let page = 40
    private(set) var messages: [OrderMessage] = []
    /// where the messages before these start; nil when the conversation is here from its first word
    private(set) var older: String?

    /// a fresh look brings the newest ones: older ones that were loaded stay in front of them
    mutating func newest(_ now: [OrderMessage], _ page: PageInfo?) {
        if let first = now.first, let at = messages.firstIndex(where: { $0.id == first.id }), at > 0 {
            messages = Array(messages[..<at]) + now
        } else {
            messages = now
            older = page?.nextCursor
        }
    }

    /// the page before what is here
    mutating func earlier(_ p: Paged<OrderMessage>) {
        let have = Set(messages.map(\.id))
        messages = p.items.filter { !have.contains($0.id) } + messages
        older = p.nextCursor
    }
}
