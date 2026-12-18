import Foundation

/// The one thing to do next in an order, for whoever is looking at it.
struct OrderStep {
    enum Act: Hashable { case look, pay, terms, received, skipParcel, finance, open(OrderSheet), room(String), show(OrderDelivery) }
    struct Button: Hashable { let title: String; let act: Act; var off = false }

    var title: String
    var text: String?
    /// what the brand asked to change
    var quote: String?
    /// what is quoted was taken down by the Edity team
    var removed: RemovableTarget?
    /// the agreement is read here, right above the button that accepts it
    var terms: String?
    var warning: String?
    /// always in sight at the foot of the screen
    var main: Button?
    var beside: Button?
    /// smaller ways on, in the card itself
    var links: [Button] = []
    /// the main button is not urgent: white instead of ink
    var quiet = false

    @MainActor static func of(_ d: OrderRoom, checking: PaymentOrder?, skipsParcel: Bool, now: Date) -> OrderStep {
        let o = d.order, auto = (o.autoAt ?? "").isEmpty ? nil : Fmt.left(o.autoAt, now: now)
        if o.stuck {
            let source = (o.serviceId ?? "").isEmpty ? "ประกาศงาน" : "บริการ"
            return .init(title: "ออเดอร์นี้ไปต่อไม่ได้", text: o.sourceRemoved == true ? "ทีม Edity นำ\(source)ของออเดอร์นี้ออกก่อนจ่ายเงิน จึงจ่ายและเริ่มงานไม่ได้ ยกเลิกได้โดยไม่มีค่าใช้จ่าย" : o.blockId != nil ? "คุณบล็อกอีกฝ่ายไว้ก่อนจ่ายเงิน เลิกบล็อกเพื่อทำต่อ หรือยกเลิกออเดอร์" : "แชตปิดก่อนจ่ายเงิน จึงจ่ายและเริ่มงานไม่ได้ ยกเลิกได้โดยไม่มีค่าใช้จ่าย",
                         links: [.init(title: Labels.actionLabel[OrderAction.cancel], act: .open(.cancel))])
        }
        switch o.status {
        case .awaitingPayment: return d.isBuyer ? pay(d, checking) : waitForPayment(o)
        case .inProgress, .revisionRequested:
            // a sample creator's parcel and draft are the buyer's to play, after their own part
            if d.isBuyer, o.sendsProduct == true, (o.trackingNo ?? "").isEmpty, (o.productReceivedAt ?? "").isEmpty {
                return .init(title: "ส่งสินค้าให้ครีเอเตอร์ แล้วใส่เลขพัสดุ", text: "กำหนดส่งร่าง \(Int(o.days)) วันจะเริ่มนับตอนครีเอเตอร์กดว่าได้รับของ" + o.tip(" ที่อยู่จัดส่งคุยกันในแชตของออเดอร์นี้"), main: .init(title: "ใส่เลขพัสดุ", act: .open(.tracking)))
            }
            if d.canCreator { return make(d, skipsParcel) }
            let due = o.status == .inProgress && !(o.dueAt ?? "").isEmpty ? " กำหนดส่งวันที่ \(Fmt.thai(o.dueAt))" : ""
            return .init(title: o.status == .revisionRequested ? "ครีเอเตอร์กำลังแก้ตามที่คุณขอ" : "ครีเอเตอร์กำลังทำคลิป",
                         text: o.sendsProduct == true && (o.productReceivedAt ?? "").isEmpty ? "สินค้ากำลังเดินทาง ครีเอเตอร์จะกดยืนยันเมื่อของถึง" : "ร่างจะมาให้ตรวจที่หน้านี้\(due) ตอนนี้คุณยังไม่ต้องทำอะไร")
        case .draftSubmitted: return d.isBuyer ? review(o, auto) : .init(title: "ส่งร่างแล้ว รอแบรนด์ตรวจ", text: auto.map { "ถ้าแบรนด์ไม่ตอบ ระบบจะอนุมัติให้เอง \($0)" } ?? "แบรนด์จะอนุมัติหรือบอกจุดที่อยากให้แก้ในหน้านี้")
        case .draftApproved:
            guard d.canCreator else { return .init(title: "อนุมัติร่างแล้ว รอครีเอเตอร์ลงโพสต์", text: "ลิงก์โพสต์จริงจะมาที่หน้านี้ให้คุณยืนยัน") }
            return .init(title: "ร่างผ่านแล้ว ลงโพสต์จริงได้เลย", text: "ลงตามร่างที่อนุมัติ แล้ววางลิงก์โพสต์ที่นี่" + ((o.sparkAdsDays ?? 0) > 0 ? " ขั้นต่อไปคือส่งรหัสโฆษณาให้แบรนด์" : ""), main: .init(title: "ส่งลิงก์โพสต์", act: .open(.post)))
        case .posted:
            if d.isBuyer {
                return .init(title: "เปิดดูโพสต์ แล้วยืนยัน", text: "ยืนยันแล้ว Safe Pay จะปล่อยเงินให้ครีเอเตอร์" + (auto.map { " ถ้าไม่ตอบ ระบบจะยืนยันให้เอง \($0)" } ?? ""),
                             warning: o.owed.isEmpty ? nil : "ครีเอเตอร์ยังไม่ได้ส่ง\(o.owed)" + o.tip(" ทักขอในแชตก่อนยืนยันได้"),
                             main: .init(title: "โพสต์ถูกต้อง ปล่อยเงิน", act: .open(.release)), beside: o.post.map { .init(title: "เปิดโพสต์", act: .show($0)) })
            }
            if o.missesSpark, d.canCreator { return .init(title: "ส่งรหัสโฆษณาให้แบรนด์", text: "งานนี้รวมสิทธิ์ยิงแอด \(Int(o.sparkAdsDays ?? 0)) วัน แบรนด์ต้องใช้รหัสจาก TikTok ของคุณ", main: .init(title: "ใส่รหัสโฆษณา", act: .open(.spark))) }
            return .init(title: "ลงโพสต์แล้ว รอแบรนด์ยืนยัน", text: auto.map { "ถ้าแบรนด์ไม่ตอบ ระบบจะยืนยันให้เองและปล่อยเงิน \($0)" } ?? "แบรนด์ยืนยันแล้ว เงินจะถูกปล่อยให้คุณ")
        case .completed: return d.isBuyer ? afterBuyer(o) : afterCreator(d)
        case .disputed: return .init(title: "ทีม Edity กำลังดูเรื่องนี้", text: d.actingAsDemoCreator ? "นี่คืองานซ้อมกับครีเอเตอร์ตัวอย่าง จึงไม่มีทีมงานมาตัดสิน" : "เงินยังพักไว้จนกว่าจะตัดสิน" + o.tip(" ส่งหลักฐานหรือเล่าเพิ่มในแชตของออเดอร์นี้ได้"))
        default: return .init(title: Labels.orderStatus[o.status], text: o.events.last?.note)
        }
    }

    // MARK: money

    @MainActor private static func pay(_ d: OrderRoom, _ checking: PaymentOrder?) -> OrderStep {
        let o = d.order
        if let c = checking { return .init(title: "ส่งสลิปแล้ว กำลังตรวจ", text: "ยอด \(Fmt.baht(c.amountThb)) ตรวจผ่านแล้วงานจะเริ่มเอง ไม่ต้องโอนซ้ำ", main: .init(title: "ดูสถานะล่าสุด", act: .look), quiet: true) }
        let first = o.termsOpen && (o.buyerAgreedAt ?? "").isEmpty ? "ตกลงตามนี้ และ" : ""
        return .init(title: d.freePay ? "ซ้อมจ่าย แล้วเริ่มงาน" : "ชำระ \(Fmt.baht(d.payable)) เพื่อเริ่มงาน", text: d.freePay ? "รายการนี้ไม่มีการเก็บเงินจริง ใช้ลองดูว่างานเดินยังไง" : "เงินพักไว้ที่ Safe Pay ครีเอเตอร์ได้รับเมื่องานเสร็จตามข้อตกลงนี้",
                     terms: o.termsText, main: .init(title: first + (d.freePay ? "ซ้อมจ่าย" : "ชำระเงิน"), act: .pay), links: [.init(title: Labels.actionLabel[OrderAction.cancel], act: .open(.cancel))])
    }

    @MainActor private static func waitForPayment(_ o: Order) -> OrderStep {
        let agree = o.termsOpen && (o.creatorAgreedAt ?? "").isEmpty
        return .init(title: agree ? "อ่านข้อตกลง แล้วกดตกลงไว้ก่อน" : "รอแบรนด์ชำระเงิน", text: "ยังไม่ต้องเริ่มทำงาน เงินเข้า Safe Pay แล้วหน้านี้จะบอกให้เริ่ม",
                     terms: agree ? o.termsText : nil, main: agree ? .init(title: Labels.actionLabel[OrderAction.acceptTerms], act: .terms) : nil, links: [.init(title: "ไม่รับงานนี้", act: .open(.cancel))])
    }

    // MARK: the clip

    @MainActor private static func make(_ d: OrderRoom, _ skipsParcel: Bool) -> OrderStep {
        let o = d.order, revising = o.status == .revisionRequested, tracked = !(o.trackingNo ?? "").isEmpty
        if o.termsOpen, (o.creatorAgreedAt ?? "").isEmpty { return .init(title: "ตกลงเงื่อนไขก่อนเริ่มงาน", text: "แบรนด์ชำระเงินเข้า Safe Pay แล้ว อ่านข้อตกลงให้ครบก่อนกด", terms: o.termsText, main: .init(title: Labels.actionLabel[OrderAction.acceptTerms], act: .terms)) }
        if o.sendsProduct == true, (o.productReceivedAt ?? "").isEmpty, !revising, !skipsParcel {
            return .init(title: tracked ? "ได้ของแล้วกดยืนยัน" : "รอแบรนด์ส่งสินค้า", text: "กำหนดส่งร่าง \(Int(o.days)) วัน เริ่มนับตอนคุณกดว่าได้รับของ ระหว่างรอ วางสคริปต์ไว้ก่อนได้",
                         main: .init(title: "ได้รับของแล้ว", act: .received), links: [.init(title: "มีของอยู่แล้ว ส่งร่างเลย", act: .skipParcel)], quiet: !tracked)
        }
        if revising { return .init(title: "แก้ร่าง แล้วส่งใหม่", quote: o.events.last { $0.status == .revisionRequested }?.note, main: .init(title: "ส่งร่างใหม่", act: .open(.draft)), links: (o.reviewToken ?? "").isEmpty ? [] : [.init(title: "ดูจุดที่แบรนด์ปักไว้บนคลิป", act: .room(o.reviewToken!))]) }
        return .init(title: "ทำคลิป แล้วส่งให้แบรนด์ตรวจ", text: ((o.dueAt ?? "").isEmpty ? "ส่งร่างแรกภายใน \(Int(o.days)) วัน" : "ส่งร่างแรกภายในวันที่ \(Fmt.thai(o.dueAt))") + " ส่งให้ตรวจก่อน อย่าเพิ่งลงโพสต์จริง", main: .init(title: Labels.actionLabel[OrderAction.submitDraft], act: .open(.draft)))
    }

    @MainActor private static func review(_ o: Order, _ auto: String?) -> OrderStep {
        let left = Int(max(0, o.revisionsAllowed - o.revisionsUsed))
        var s = OrderStep(title: "ดูร่าง แล้วอนุมัติหรือขอแก้",
                          text: (o.needsPost == false ? "งานนี้ไม่ต้องลงโพสต์ อนุมัติแล้วถือว่าจบงาน และเงินจะถูกปล่อยให้ครีเอเตอร์" : "อนุมัติแล้วครีเอเตอร์จะลงโพสต์จริง") + (auto.map { " ถ้าไม่ตอบ ระบบจะอนุมัติให้เอง \($0)" } ?? "")
                              + "\n" + (left > 0 ? "ขอแก้ได้อีก \(left) ครั้ง" : "ขอแก้ครบตามที่ตกลงแล้ว" + o.tip(" ถ้าอยากเพิ่ม คุยกับครีเอเตอร์ในแชต")),
                          main: .init(title: Labels.actionLabel[OrderAction.approveDraft], act: .open(.approve)), beside: .init(title: "ขอแก้", act: .open(.revise), off: left == 0))
        if let x = o.draft {
            s.links = [.init(title: x.reviewToken == nil ? "เปิดดูร่าง" : "เปิดดูและปักความเห็นบนคลิป", act: .show(x))]
        }
        return s
    }

    // MARK: after it is done

    @MainActor private static func afterBuyer(_ o: Order) -> OrderStep {
        .init(title: "งานเสร็จแล้ว", text: "เอาคลิปไปใช้ต่อได้ตามที่ตกลงกัน", quote: o.review.map { "คุณให้ \(String(format: "%.1f", $0.rating)) ดาว: “\($0.text)”" }, removed: o.review?.removed == true ? .review : nil, main: o.review == nil ? .init(title: "ให้คะแนน \(o.creatorName)", act: .open(.rate)) : nil)
    }
    @MainActor private static func afterCreator(_ d: OrderRoom) -> OrderStep {
        let o = d.order, owes = o.owed, finance = Button(title: "ดูรายรับและการโอน", act: .finance)
        return .init(title: owes.isEmpty ? "งานเสร็จแล้ว" : "เหลือส่ง\(owes)ให้แบรนด์", text: "ยอดของคุณคือ \(Fmt.baht(d.creatorNet))" + (owes.isEmpty ? "" : " แบรนด์จ่ายค่า\(owes)ไปแล้ว ส่งได้ในหน้านี้"),
                     quote: o.review.map { "แบรนด์ให้ \(String(format: "%.1f", $0.rating)) ดาว: “\($0.text)”" },
                     main: owes.isEmpty ? finance : o.missesSpark ? .init(title: "ใส่รหัสโฆษณา", act: .open(.spark)) : .init(title: "แนบโปรเจกต์", act: .open(.handoff)),
                     links: owes.isEmpty ? [] : [finance], quiet: owes.isEmpty)
    }
}
