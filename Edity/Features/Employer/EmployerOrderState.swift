import SwiftUI

/// What the employer does next with an order, and whose move it is.
struct EmployerNext {
    /// the order waits for the employer
    var mine = false
    var done = false
    let text: String
}

extension Order {
    /// what the employer pays in all
    @MainActor var employerTotal: Double { price + buyerFee + (editableHandoff == true ? Fees.shared.now.editableHandoffThb : 0) }

    /// a parcel, an ad-only clip or a finished review changes who moves next
    var employerNext: EmployerNext {
        if stuck { return .init(text: "ไปต่อไม่ได้เพราะแชตปิดอยู่ ยกเลิกออเดอร์นี้ได้") }
        if [.inProgress, .revisionRequested].contains(status), sendsProduct == true, (productReceivedAt ?? "").isEmpty {
            return (trackingNo ?? "").isEmpty ? .init(mine: true, text: "คุณต้องส่งสินค้าแล้วใส่เลขพัสดุ กำหนดส่งงานเริ่มนับตอนของถึง") : .init(text: "สินค้ากำลังเดินทาง รอครีเอเตอร์กดว่าได้รับของ")
        }
        if status == .draftSubmitted, needsPost == false { return .init(mine: true, text: "คุณต้องตรวจร่าง อนุมัติแล้วงานจบและ Safe Pay ปล่อยเงิน") }
        if status == .inProgress, let d = dueAt, !d.isEmpty { return .init(text: "รอครีเอเตอร์ส่งร่าง กำหนดวันที่ \(Fmt.thai(d))") }
        if status == .completed, review != nil { return .init(done: true, text: "งานจบแล้ว และคุณรีวิวแล้ว") }
        return switch status {
        case .awaitingPayment: .init(mine: true, text: "คุณต้องชำระเข้า Safe Pay ครีเอเตอร์จึงเริ่มงาน")
        case .inProgress: .init(text: "รอครีเอเตอร์ส่งร่าง คุณยังไม่ต้องทำอะไร")
        case .draftSubmitted: .init(mine: true, text: "คุณต้องตรวจร่าง แล้วอนุมัติหรือขอแก้")
        case .revisionRequested: .init(text: "รอครีเอเตอร์แก้ร่างตามที่คุณขอ")
        case .draftApproved: .init(text: "รอครีเอเตอร์ลงโพสต์จริงและแนบลิงก์")
        case .posted: .init(mine: true, text: "คุณต้องเปิดดูโพสต์แล้วยืนยัน Safe Pay จึงปล่อยเงินให้ครีเอเตอร์")
        case .completed: .init(done: true, text: "งานจบแล้ว เอาคลิปไปใช้ต่อและรีวิวครีเอเตอร์ได้ในออเดอร์")
        case .cancelled: .init(done: true, text: "ออเดอร์นี้ถูกยกเลิก")
        case .disputed: .init(text: "แจ้งปัญหาไว้แล้ว รอทีม Edity ตรวจสอบ")
        case .refunded: .init(done: true, text: "คืนเงินให้คุณแล้ว")
        default: .init(text: Labels.orderStatus[status])
        }
    }

    var employerTone: Tag.Tone { status == .completed ? .good : status == .disputed ? .bad : employerNext.mine ? .sky : .plain }
}

extension API {
    /// the same account can also be the creator of other orders; those live in Creator Hub
    static func ordersIBuy() async throws -> [Order] {
        let page: Paged<Order> = try await get("/v1/market/orders")
        let me = await Session.shared.user?.id
        return page.items.filter { $0.buyerId == me }
    }
}
