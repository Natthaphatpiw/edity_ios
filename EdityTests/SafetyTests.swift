import Testing
@testable import Edity
import Foundation

/// Report and block. The Android app has the same cases in `SafetyTest`, so both phones ask and tell the same.
@MainActor struct SafetyTests {
    private func order(_ status: String, _ more: String = "") throws -> Order {
        try JSONDecoder().decode(Order.self, from: Data(#"{"id":"o-\#(status)","buyerId":"u1","buyerName":"Glow Lab","creatorId":"c1","creatorName":"มิ้น","status":"\#(status)"\#(more)}"#.utf8))
    }
    private func room(_ o: String, party: String, demo: Bool = false) throws -> OrderRoom {
        try JSONDecoder().decode(OrderRoom.self, from: Data(#"{"order":\#(o),"party":"\#(party)","actingAsDemoCreator":\#(demo),"freePay":false,"payable":0,"creatorNet":0}"#.utf8))
    }
    private let closedByMe = #"{"id":"o1","buyerId":"u1","buyerName":"Glow Lab","creatorId":"c1","creatorName":"มิ้น","status":"awaiting_payment","chatClosed":true,"blockId":"blk_1"}"#
    private let closedByThem = #"{"id":"o1","buyerId":"u1","buyerName":"Glow Lab","creatorId":"c1","creatorName":"มิ้น","status":"awaiting_payment","chatClosed":true}"#

    @Test func aReportCarriesOnlyWhatWasSaid() throws {
        let message = Reportable(target: .message, id: "m1", orderId: "o1", name: "โอนตรงได้ไหม")
        let full = try JSONSerialization.jsonObject(with: JSONEncoder().encode(message.request(.scam, note: "  ชวนโอนนอกระบบ \n", block: true))) as! [String: AnyHashable]
        #expect(full == ["target": "message", "id": "m1", "orderId": "o1", "reason": "scam", "note": "ชวนโอนนอกระบบ", "block": true])
        let bare = try JSONSerialization.jsonObject(with: JSONEncoder().encode(Reportable(target: .job, id: "j1", name: "งาน").request(.spam, note: "  ", block: false))) as! [String: AnyHashable]
        #expect(bare == ["target": "job", "id": "j1", "reason": "spam"])
    }

    @Test func everyKindAndReasonHasItsWords() {
        #expect(Labels.reportTargets.items.map(\.id) == ["user", "message", "job", "service", "review", "template", "style_pack"])
        #expect(Labels.reportReasons.items.map(\.id) == ["scam", "harassment", "sexual", "danger", "fake", "copyright", "spam", "other"])
        let titles = Labels.reportTargets.items.map { Reportable(target: .init(rawValue: $0.id), id: "x", name: "x").title }
        #expect(titles == ["รายงานผู้ใช้", "รายงานข้อความ", "รายงานประกาศงาน", "รายงานบริการ", "รายงานรีวิว", "รายงานเทมเพลต", "รายงาน Style Pack"])
    }

    @Test func aNoticeSaysWhatHappenedAndWhy() {
        func notice(_ kind: String, _ target: String, _ reason: String? = nil) -> Notice { Notice(id: "n", at: "2026-12-18T09:00:00.000Z", kind: kind, target: .init(rawValue: target), title: "x", reason: reason.map { .init(rawValue: $0) }) }
        #expect(notice("takedown", "job", "spam").line == "ทีม Edity นำประกาศงานออก" && notice("takedown", "job", "spam").why == "สแปม หรือโพสต์ซ้ำ ๆ")
        // a name in Latin letters stands apart from the Thai around it
        #expect(notice("takedown", "style_pack").line == "ทีม Edity นำ Style Pack ออก" && notice("takedown", "style_pack").why == nil)
        #expect(notice("restore", "template", "spam").line == "ทีม Edity เอาเทมเพลตกลับมาแสดงแล้ว" && notice("restore", "template", "spam").why == nil)
    }

    @Test func theBellCountsTheNotices() throws {
        let w = Waiting()
        w.take(try JSONDecoder().decode(WaitingCounts.self, from: Data(#"{"hub":1,"employer":5,"employerOrders":2,"employerOffers":3,"invites":0,"inquiries":0,"notices":2}"#.utf8)))
        #expect(w.total == 8 && w.notices == 2 && w.orders == 3 && w.known)
        w.noticesLeft(1)
        #expect(w.total == 7)
        w.clear()
        #expect(w.total == 0 && !w.known)
    }

    @Test func whatWasTakenDownSaysSo() throws {
        let t = try JSONDecoder().decode(ClipTemplate.self, from: Data(#"{"id":"t","status":"published","removedAt":"2026-12-18T09:00:00.000Z"}"#.utf8)), p = try JSONDecoder().decode(StylePack.self, from: Data(#"{"id":"p"}"#.utf8))
        #expect(t.removed && !p.removed && Labels.removedNotes[RemovableTarget.template.rawValue].hasPrefix("ทีม Edity นำเทมเพลตนี้ออกแล้ว"))
    }

    @Test func theOtherSideIsTheOneToBlock() throws {
        #expect(try room(closedByThem, party: "creator").them == OtherPerson(id: "u1", name: "Glow Lab"))
        #expect(try room(closedByThem, party: "buyer").them == OtherPerson(id: "c1", name: "มิ้น"))
        // a sample creator can be reported, and has no account to block
        let sample = try room(closedByThem, party: "buyer", demo: true)
        #expect(sample.them.id == "c1")
        #expect(sample.blockable == nil)
    }

    @Test func aClosedChatLeavesTheListAndPaidWorkStays() throws {
        let closed = #","chatClosed":true"#
        let all = try [order("in_progress"), order("awaiting_payment", closed), order("draft_submitted", closed), order("completed", closed), order("cancelled", closed), order("disputed", closed)]
        #expect(all.chats.map(\.id) == ["o-in_progress"])
        #expect(all.withoutChat.map(\.id) == ["o-draft_submitted", "o-disputed"])
    }

    @MainActor @Test func anUnpaidOrderCannotGoOn() throws {
        let mine = OrderStep.of(try room(closedByMe, party: "buyer"), checking: nil, skipsParcel: false, now: .now)
        #expect(mine.title == "ออเดอร์นี้ไปต่อไม่ได้")
        #expect(mine.main == nil)
        #expect(mine.links.map(\.act) == [.open(.cancel)])
        #expect(mine.text?.contains("คุณบล็อก") == true)
        // the other side is not told that it was a block
        for party in ["buyer", "creator"] {
            let s = OrderStep.of(try room(closedByThem, party: party), checking: nil, skipsParcel: false, now: .now)
            #expect(s.title == mine.title)
            #expect(s.text?.contains("บล็อก") == false)
        }
        #expect(try order("awaiting_payment", #","chatClosed":true"#).employerNext.mine == false)
        #expect(try order("awaiting_payment").employerNext.mine == true)
    }

    @MainActor @Test func nobodyIsSentToAClosedChat() throws {
        let open = OrderStep.of(try room(#"{"id":"o1","status":"disputed"}"#, party: "buyer"), checking: nil, skipsParcel: false, now: .now)
        let shut = OrderStep.of(try room(#"{"id":"o1","status":"disputed","chatClosed":true}"#, party: "buyer"), checking: nil, skipsParcel: false, now: .now)
        #expect(open.text == "เงินยังพักไว้จนกว่าจะตัดสิน ส่งหลักฐานหรือเล่าเพิ่มในแชตของออเดอร์นี้ได้")
        #expect(shut.text == "เงินยังพักไว้จนกว่าจะตัดสิน")
    }

    // MARK: what an admin took down

    private func read<T: Decodable>(_ type: T.Type, _ json: String) throws -> T { try JSONDecoder().decode(type, from: Data(json.utf8)) }
    private let gone = #""removedAt":"2026-12-18T05:00:00.000Z""#

    @Test func onlyWhatHasATimeIsTakenDown() throws {
        #expect(try read(OrderMessage.self, #"{"id":"m1","from":"buyer","text":"x",\#(gone)}"#).removed)
        #expect(try read(OrderReview.self, #"{"id":"r1",\#(gone)}"#).removed)
        #expect(try read(ServiceCard.self, #"{"id":"s1",\#(gone)}"#).removed)
        #expect(try read(CreatorService.self, #"{"id":"s1",\#(gone)}"#).removed)
        // an answer from before the field, and one that was put back
        #expect(try !read(CreatorService.self, #"{"id":"s1"}"#).removed)
        #expect(try !read(OrderMessage.self, #"{"id":"m1","removedAt":null}"#).removed)
    }

    @Test func aPostTakenDownIsNotOpen() throws {
        #expect(try read(JobPost.self, #"{"id":"j1","status":"open"}"#).isOpen)
        #expect(try !read(JobPost.self, #"{"id":"j1","status":"open",\#(gone)}"#).isOpen)
    }

    @MainActor @Test func anOrderWhoseSourceWentCanOnlyBeCalledOff() throws {
        let service = #"{"id":"o1","status":"awaiting_payment","serviceId":"s1","sourceRemoved":true}"#, job = #"{"id":"o1","status":"awaiting_payment","jobId":"j1","sourceRemoved":true}"#
        for (json, word, why) in [(service, "บริการ", Labels.sourceRemoved["service"]), (job, "ประกาศงาน", Labels.sourceRemoved["job"])] {
            for party in ["buyer", "creator"] {
                let d = try room(json, party: party), s = OrderStep.of(d, checking: nil, skipsParcel: false, now: .now)
                #expect(s.title == "ออเดอร์นี้ไปต่อไม่ได้")
                #expect(s.text?.contains("ทีม Edity นำ\(word)ของออเดอร์นี้ออก") == true)
                #expect(s.main == nil)
                #expect(s.links.map(\.act) == [.open(.cancel)])
                #expect(d.order.employerNext.text == why)
                #expect(d.order.creatorNext.text == why)
                #expect(!d.order.employerNext.mine)
                // the chat itself is open
                #expect(!d.order.closed)
            }
        }
        // paid work goes on as it was
        let paid = try room(#"{"id":"o1","status":"in_progress","serviceId":"s1"}"#, party: "creator")
        #expect(!paid.order.stuck)
        #expect(paid.order.stuckText == nil)
    }

    @MainActor @Test func theBuyerSeesTheirReviewWasTakenDown() throws {
        func step(_ review: String) throws -> OrderStep { OrderStep.of(try room(#"{"id":"o1","status":"completed","review":{"id":"r1","rating":1,"text":"แย่"\#(review)}}"#, party: "buyer"), checking: nil, skipsParcel: false, now: .now) }
        #expect(try step("").removed == nil)
        #expect(try step("," + gone).removed == .review)
        #expect(try step("," + gone).main == nil)
    }

    @Test func theAddressOfTheBlockedListOpensIt() {
        #expect(Route.of(URL(string: "https://www.edityaicreate.com/account/settings/blocked")!)?.route == .accountBlocked)
        #expect(Route.of(URL(string: "https://www.edityaicreate.com/account/settings/security")!)?.route == .settings)
    }

    @Test func wordsFollowTheHouseRules() {
        let words = Labels.reportReasons.items.map(\.label) + Labels.reportTargets.items.map(\.label) + Safety.blockDetails + [Safety.received, RemovedTag.text] + Labels.removedNotes.items.map(\.label) + Labels.sourceRemoved.items.map(\.label)
        for w in words { #expect(!w.contains { "·—–".contains($0) || $0.unicodeScalars.contains { $0.properties.isEmojiPresentation } }, "\(w)") }
    }
}
