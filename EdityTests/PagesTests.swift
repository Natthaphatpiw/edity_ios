import Foundation
import Testing
@testable import Edity

/// Lists that come a page at a time, and a conversation read backwards.
@MainActor struct PagesTests {
    private struct Thing: Codable, Identifiable, Sendable { var id: String }

    /// a server with numbered rows; the cursor is the last id that was sent
    @MainActor private final class Shelf {
        var ids: [String]
        var asked: [[String: String?]] = []
        var failing: APIError?
        /// runs while an answer is on its way
        var meanwhile: (() async -> Void)?
        init(_ n: Int) { ids = (1...max(1, n)).map { "r\($0)" }; if n == 0 { ids = [] } }

        func answer(_ q: [String: String?]) async throws -> Paged<Thing> {
            asked.append(q)
            let all = ids.filter { id in (q["q"] ?? nil).map { id.hasSuffix($0) } ?? true }
            if let m = meanwhile { meanwhile = nil; await m() }
            if let f = failing { throw f }
            let from = (q["cursor"] ?? nil).map { c in (all.firstIndex(of: c) ?? -1) + 1 } ?? 0
            // like the server: never more than 50 in one answer
            let to = min(all.count, from + min(50, Int((q["limit"] ?? nil) ?? "50")!))
            return Paged(all[from..<to].map { Thing(id: $0) }, PageInfo(nextCursor: to < all.count ? all[to - 1] : nil, total: Double(all.count)))
        }
    }
    private func pages(_ s: Shelf, size: Int = 10) -> Pages<Paged<Thing>> { Pages(size: size) { try await s.answer($0) } }

    @Test func readsToTheEndOnePageAfterTheOther() async {
        let s = Shelf(25), p = pages(s)
        await p.load()
        #expect(p.items.count == 10 && p.total == 25 && p.left)
        await p.more()
        await p.more()
        #expect(p.items.map(\.id) == s.ids && !p.left && p.tail == .rest)
        let n = s.asked.count
        await p.more()
        #expect(s.asked.count == n)
    }

    @Test func rowThatComesTwiceIsShownOnce() async {
        let s = Shelf(12), p = pages(s)
        await p.load()
        // r3 was touched and stands further down now
        s.ids.remove(at: 2)
        s.ids.append("r3")
        await p.more()
        #expect(p.items.count == 12 && Set(p.items.map(\.id)).count == 12)
    }

    @Test func pageThatFailsCanBeAskedAgain() async {
        let s = Shelf(15), p = pages(s)
        await p.load()
        s.failing = APIError(status: 0, message: "ติดต่อเซิร์ฟเวอร์ไม่ได้")
        await p.more()
        #expect(p.tail == .failed("ติดต่อเซิร์ฟเวอร์ไม่ได้") && p.items.count == 10)
        s.failing = nil
        await p.more()
        #expect(p.tail == .rest && p.items.count == 15)
    }

    @Test func cursorOfAnotherOrderStartsFromTheTop() async {
        let s = Shelf(30), p = pages(s)
        await p.load()
        await p.more()
        s.failing = APIError(status: 400, message: "รายการเปลี่ยนไปแล้ว", code: "cursor")
        s.meanwhile = { s.ids.insert("new", at: 0); s.meanwhile = { s.failing = nil } }
        await p.more()
        #expect(p.items.count == 10 && p.items.first?.id == "new" && p.total == 31 && p.tail == .rest)
    }

    @Test func freshLookKeepsAsManyRows() async {
        let s = Shelf(130), p = pages(s)
        await p.load()
        for _ in 0..<7 { await p.more() }
        #expect(p.items.count == 80)
        s.ids.insert("new", at: 0)
        await p.load()
        #expect(p.items.count == 80 && p.items.first?.id == "new" && p.total == 131)
    }

    @Test func pageOfAnOlderLookIsDropped() async {
        let s = Shelf(30), p = pages(s)
        await p.load()
        s.meanwhile = { s.ids.removeFirst(); await p.load() }
        await p.more()
        #expect(p.items.map(\.id) == Array(s.ids.prefix(10)) && p.tail == .rest)
    }

    @Test func anotherQuestionStartsWithOnePage() async {
        let s = Shelf(60), p = pages(s)
        await p.load()
        for _ in 0..<3 { await p.more() }
        p.ask(["q": "1"])
        #expect(p.stale && p.items.count == 40)
        // the old rows have no next page under the new question
        let n = s.asked.count
        await p.more()
        #expect(s.asked.count == n)
        await p.load()
        #expect(!p.stale && p.items.map(\.id) == ["r1", "r11", "r21", "r31", "r41", "r51"] && !p.left)
        p.ask(["q": "2"])
        s.failing = APIError(status: 500, message: "ไม่สำเร็จ")
        await p.load()
        // rows of another question are no answer to this one
        #expect(p.value == nil)
        guard case .failed = p.phase else { Issue.record("no error"); return }
    }

    @Test func changesOnTheSpotMoveTheCount() async {
        let s = Shelf(30), p = pages(s)
        await p.load()
        p.change { $0.removeAll { $0.id == "r2" } }
        #expect(p.total == 29 && p.items.count == 9 && p.left)
        p.change { $0.insert(Thing(id: "mine"), at: 0) }
        #expect(p.total == 30 && p.items.first?.id == "mine")
    }

    @Test func everyRowForAFile() async throws {
        let s = Shelf(170)
        #expect(try await pages(s).all().count == 170)
        let first = Pages(first: Paged([Thing(id: "r1"), Thing(id: "r2")], PageInfo(nextCursor: "r2", total: 170))) { try await s.answer($0) }
        #expect(try await first.all().map(\.id) == s.ids && first.items.count == 2)
    }

    // MARK: answers

    @Test func answerOfAnOlderServerIsTheWholeList() throws {
        let p = try JSONDecoder().decode(Paged<Thing>.self, from: Data(#"{"items":[{"id":"a"},{"id":"b"}]}"#.utf8))
        #expect(p.nextCursor == nil && p.total == 2)
        let o = try JSONDecoder().decode(OrdersPage.self, from: Data(#"{"items":[{"id":"o"}],"nextCursor":"c","total":7,"counts":{"waiting":2,"moving":4,"done":1,"buying":3,"selling":4}}"#.utf8))
        #expect(o.items.count == 1 && o.nextCursor == "c" && o.total == 7 && o.counts.selling == 4)
    }

    // MARK: chat

    private func say(_ r: ClosedRange<Int>) -> [OrderMessage] { r.map { OrderMessage(id: "m\($0)", at: "", from: "buyer", text: "\($0)") } }

    @Test func conversationGrowsBackwards() {
        var log = ChatLog()
        log.newest(say(91...130), PageInfo(nextCursor: "a", total: 130))
        #expect(log.messages.count == 40 && log.older == "a")
        log.earlier(Paged(say(51...90), PageInfo(nextCursor: "b", total: 130)))
        #expect(log.messages.map(\.text) == (51...130).map(String.init) && log.older == "b")
        // somebody wrote: the newest page moved on by two, the older ones stay
        log.newest(say(93...132), PageInfo(nextCursor: "c", total: 132))
        #expect(log.messages.map(\.text) == (51...132).map(String.init) && log.older == "b")
        log.earlier(Paged(say(1...50), PageInfo(nextCursor: nil, total: 132)))
        #expect(log.messages.count == 132 && log.older == nil)
    }

    @Test func conversationWithAGapStartsOver() {
        var log = ChatLog()
        log.newest(say(1...40), PageInfo(nextCursor: nil, total: 40))
        // more was written while the phone slept than one page holds
        log.newest(say(61...100), PageInfo(nextCursor: "a", total: 100))
        #expect(log.messages.first?.text == "61" && log.messages.count == 40 && log.older == "a")
    }

    @Test func conversationOfAnOlderServerIsWhole() {
        var log = ChatLog()
        log.newest(say(1...70), nil)
        #expect(log.messages.count == 70 && log.older == nil)
    }

    @Test func templatesOnScreenStayWhenMoreCome() throws {
        let rows = (0..<50).map { i in "{\"id\":\"t\(i)\",\"cover\":\"\(i % 3 == 0 ? "/tpl/meme.jpg" : "/c.jpg")\"}" }
        let all = try JSONDecoder().decode([ShelfTemplate].self, from: Data("[\(rows.joined(separator: ","))]".utf8))
        let one = ShelfTemplate.mixed(Array(all.prefix(24)), by: 24), two = ShelfTemplate.mixed(all, by: 24)
        #expect(one.map(\.id) != all.prefix(24).map(\.id))
        #expect(two.prefix(24).map(\.id) == one.map(\.id) && Set(two.map(\.id)).count == 50)
    }
}

// inside the other suite: both answer in the server's place, so they must not run at the same time
extension MediaFolder.HeldCutTests {
@Suite @MainActor
struct WholeLists {
    @Test func thePlannerHasEveryOrder() async throws {
        var asked: [String] = []
        API.stand = { r in
            asked.append(r.url!.path() + "?" + (r.url!.query() ?? ""))
            if r.url!.path() == "/v1/hub/planner" { return (200, #"{"items":[{"id":"p1"}],"orders":[{"id":"o1"},{"id":"o2"}],"ordersPage":{"nextCursor":"c1","total":4}}"#) }
            // a row that moved down while the list was read comes twice
            return (200, r.url!.query()!.contains("c1") ? #"{"items":[{"id":"o2"},{"id":"o3"}],"nextCursor":"c2","total":4}"# : #"{"items":[{"id":"o4"}],"nextCursor":null,"total":4}"#)
        }
        defer { API.stand = nil }
        let d = try await PlannerStore.read()
        #expect(d.orders.map(\.id) == ["o1", "o2", "o3", "o4"] && d.items.map(\.id) == ["p1"])
        #expect(asked.count == 3 && asked[0].hasPrefix("/v1/hub/planner?") && asked.dropFirst().allSatisfy { $0.hasPrefix("/v1/hub/planner/orders?") })
    }

    @Test func aShortPlannerIsAskedForOnce() async throws {
        var n = 0
        API.stand = { _ in n += 1; return (200, #"{"items":[],"orders":[{"id":"o1"}],"ordersPage":{"nextCursor":null,"total":1}}"#) }
        defer { API.stand = nil }
        let orders = try await PlannerStore.read().orders
        #expect(orders.count == 1 && n == 1)
    }

    /// the slip of an order may stand behind a page of newer payments; payments older than the order are not read
    @Test func aSlipIsFoundOnALaterPage() async throws {
        let pages = ["": #"{"payments":[{"id":"p1","kind":"order","itemId":"ord_x","status":"paid","createdAt":"2026-12-18T09:00:00.000Z"}],"nextCursor":"c1"}"#,
                     "c1": #"{"payments":[{"id":"p2","kind":"order","itemId":"ord_1","status":"review","createdAt":"2026-12-17T09:00:00.000Z"}],"nextCursor":"c2"}"#,
                     "c2": #"{"payments":[{"id":"p3","kind":"order","itemId":"ord_2","status":"review","createdAt":"2026-12-01T09:00:00.000Z"}],"nextCursor":"c3"}"#]
        var asked: [String] = []
        API.stand = { r in
            let c = URLComponents(url: r.url!, resolvingAgainstBaseURL: false)?.queryItems?.first { $0.name == "cursor" }?.value ?? ""
            asked.append(c)
            return (200, pages[c] ?? #"{"payments":[]}"#)
        }
        defer { API.stand = nil }
        func desk(_ id: String) throws -> OrderDesk {
            let d = OrderDesk(id)
            d.room.set(try JSONDecoder().decode(OrderRoom.self, from: Data(#"{"party":"buyer","actingAsDemoCreator":false,"freePay":false,"payable":0,"creatorNet":0,"order":{"id":"\#(id)","status":"awaiting_payment","createdAt":"2026-12-10T09:00:00.000Z"}}"#.utf8)))
            return d
        }
        let one = try desk("ord_1")
        await one.lookAtSlip()
        #expect(one.checking?.id == "p2" && asked == ["", "c1"])
        // none of this order: it stops at the first page that ends before the order began
        asked = []
        let none = try desk("ord_9")
        await none.lookAtSlip()
        #expect(none.checking == nil && asked == ["", "c1", "c2"])
    }
}
}
