import Testing
@testable import Edity

/// The chats beside the room in a wide window, and what goes along when the window crosses the width.
@MainActor @Suite(.serialized) struct BigScreenTests {
    private let router = Router.shared, move = RoomMove.shared

    /// the app's own router, put back afterwards; nothing here waits, so the running app sees none of it
    private func with(wide: Bool, _ path: [Route], _ work: () -> Void) {
        let was = (router.wide, router.paired, router.place, router.paths)
        (router.wide, router.paired, router.place, router.paths) = (wide, wide, .chats, [.chats: path])
        work()
        if let d = move.here { router.paths = [:]; (d.sheet, d.writing) = (nil, false); move.went(d, pane: false) }
        (router.wide, router.paired, router.place, router.paths) = was
    }

    @Test func aRoomBesideTheListIsNoPage() {
        with(wide: true, [.order("a")]) {
            #expect(router.room == "a")
            #expect(router.atRoot)
            #expect(router.path(.chats).wrappedValue.isEmpty)
            router.go(.creator("mint"))
            #expect(!router.atRoot)
            #expect(router.path(.chats).wrappedValue == [.creator("mint")])
            // the page goes, by its button or by the tab, and the room stays
            router.path(.chats).wrappedValue = []
            #expect(router.paths[.chats] == [.order("a")])
            router.go(.review(token: "t"))
            router.pick(.chats)
            #expect(router.paths[.chats] == [.order("a")])
            router.openChat("b")
            #expect(router.paths[.chats] == [.order("b")])
            router.back()
            #expect(router.room == nil && router.atRoot)
        }
    }

    @Test func onAPhoneARoomIsAPage() {
        with(wide: false, []) {
            router.openChat("a")
            #expect(router.room == nil && !router.atRoot)
            #expect(router.path(.chats).wrappedValue == [.order("a")])
            router.pick(.chats)
            #expect(router.atRoot)
        }
    }

    @Test func theDeskOfTheRoomGoesAlong() {
        with(wide: true, [.order("a")]) {
            let desk = move.desk("a", pane: true)
            move.came(desk)
            desk.words = "ส่งของแล้วครับ"
            (desk.top, desk.atEnd) = ("m-3", false)
            router.wide = false
            move.follow()
            #expect(!router.paired)
            #expect(router.path(.chats).wrappedValue == [.order("a")])
            let page = move.desk("a", pane: false)
            #expect(page === desk)
            #expect(page.place == "m-3")
            move.went(desk, pane: true)
            move.came(page)
            #expect(move.here === desk)
            // it has arrived: the same order opened from elsewhere gets a desk of its own
            #expect(move.desk("a", pane: false) !== desk)
        }
    }

    @Test func whatIsOpenInTheRoomHoldsItWhereItIs() {
        with(wide: true, [.order("a")]) {
            let desk = move.desk("a", pane: true)
            move.came(desk)
            desk.sheet = .revise
            router.wide = false
            move.follow()
            #expect(router.paired)
            // the room has the narrow screen for itself, with no tabs over its message line
            #expect(!router.atRoot)
            desk.sheet = nil
            desk.writing = true
            move.follow()
            #expect(router.paired)
            desk.writing = false
            router.go(.creator("mint"))
            move.follow()
            #expect(router.paired)
            router.path(.chats).wrappedValue = []
            move.follow()
            #expect(!router.paired)
        }
    }

    @Test func wordsWaitForTheirChat() {
        with(wide: true, [.order("a")]) {
            let a = move.desk("a", pane: true)
            move.came(a)
            a.words = "ขอเลื่อนเป็นพรุ่งนี้"
            router.openChat("b")
            let b = move.desk("b", pane: true)
            move.came(b)
            move.went(a, pane: true)
            #expect(b.words.isEmpty)
            #expect(move.here === b)
            router.openChat("a")
            #expect(move.desk("a", pane: true).words == "ขอเลื่อนเป็นพรุ่งนี้")
        }
    }

    @Test func coversPerRowFollowTheWidth() {
        #expect(TileGrid<Never>.across(1120, big: false) == 5)
        #expect(TileGrid<Never>.across(808, big: false) == 4)
        #expect(TileGrid<Never>.across(808, big: true) == 2)
        #expect(TileGrid<Never>.across(250, big: true) == 1)
    }
}
