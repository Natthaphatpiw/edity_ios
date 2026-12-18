import Foundation

/// Someone who can be blocked: the id of their creator profile or of their account.
struct OtherPerson: Hashable { let id: String; let name: String }

/// What is being reported, in the reader's own words: a name, a title, the message itself.
struct Reportable: Hashable {
    let target: ReportTarget
    let id: String
    /// the order whose chat it is in: needed for a message, useful for a person met there
    var orderId: String? = nil
    let name: String

    var title: String {
        switch target {
        case .message: "รายงานข้อความ"
        case .job: "รายงานประกาศงาน"
        case .service: "รายงานบริการ"
        case .review: "รายงานรีวิว"
        case .template: "รายงานเทมเพลต"
        case .stylePack: "รายงาน Style Pack"
        default: "รายงานผู้ใช้"
        }
    }

    func request(_ reason: ReportReason, note: String, block: Bool) -> ReportRequest {
        let words = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return ReportRequest(target: target, id: id, orderId: orderId, reason: reason, note: words.isEmpty ? nil : words, block: block ? true : nil)
    }
}

/// Report and block, said the same way on the website and on both phones.
enum Safety {
    static let noteMax = 1000
    static let blockMeans = "คุณสองคนจะไม่เห็นโปรไฟล์ บริการ ประกาศงาน และข้อเสนอของกัน และทักแชตหากันไม่ได้"
    static let blockDetails = [blockMeans, "งานที่จ่ายเงินแล้วยังทำต่อจนจบได้ ส่งงานและแจ้งปัญหาได้ตามเดิม", "เราไม่แจ้งให้อีกฝ่ายรู้ และคุณเลิกบล็อกได้ในตั้งค่าบัญชี"]
    static let received = "ทีมงาน Edity จะตรวจเรื่องนี้ และไม่บอกอีกฝ่ายว่าใครเป็นคนรายงาน"

    static func report(_ r: ReportRequest) async throws -> ReportAnswer { try await API.send("POST", "/v1/safety/reports", r) }
    static func block(_ p: OtherPerson) async throws { try await API.tell("POST", "/v1/safety/blocks", ["id": p.id]) }
    /// `id` is the block's own: `BlockedPerson.id`, `Order.blockId`
    static func unblock(_ id: String) async throws { try await API.tell("DELETE", "/v1/safety/blocks/\(id)") }
}

extension OrderRoom {
    /// whoever really is at the other end, also while the buyer plays a sample creator's part
    var them: OtherPerson { party == .creator ? .init(id: order.buyerId, name: order.buyerName) : .init(id: order.creatorId, name: order.creatorName) }
    /// nobody to block behind a sample creator
    var blockable: OtherPerson? { actingAsDemoCreator ? nil : them }
}

extension Order {
    /// one side blocked the other: nobody can write, the paid work goes on
    var closed: Bool { chatClosed == true }
    /// blocked, or its service or job post taken down, before any money moved: the order can only be called off
    var stuck: Bool { (closed || sourceRemoved == true) && status == .awaitingPayment }
    /// why, for the lists, in place of "pay" or "wait for the money"
    var stuckText: String? {
        guard stuck else { return nil }
        return sourceRemoved == true ? Labels.sourceRemoved[(serviceId ?? "").isEmpty ? "job" : "service"] : "ไปต่อไม่ได้เพราะแชตปิดอยู่ ยกเลิกออเดอร์นี้ได้"
    }
    /// a tip that sends people to the chat, left out when there is none
    func tip(_ text: String) -> String { closed ? "" : text }
}

extension [Order] {
    /// conversations: an order whose chat is closed is not one
    var chats: [Order] { filter { !$0.closed } }
    /// paid work that goes on without a chat, so nobody misses their turn in it
    var withoutChat: [Order] { filter { $0.closed && $0.isLive && !$0.stuck } }
}
