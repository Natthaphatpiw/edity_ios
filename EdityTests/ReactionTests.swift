import CoreGraphics
import Foundation
import Testing
@testable import Edity

/// The small reactions: holding, undoing, swiping, what a field says.
@MainActor @Suite(.serialized) struct ReactionTests {
    private func pause(_ s: Double) async throws { try await Task.sleep(for: .seconds(s)) }

    // MARK: hold to confirm
    @Test func aFullHoldRunsOnce() async throws {
        let hold = Hold()
        var runs = 0
        hold.press(for: 0.1) { runs += 1 }
        #expect(hold.full && hold.byFinger && runs == 0)
        try await pause(0.4)
        #expect(runs == 1 && !hold.full)
        // the finger is lifted later: that is not a second one
        hold.release()
        #expect(hold.byFinger)
        hold.lifted()
        try await pause(0.2)
        #expect(runs == 1 && !hold.byFinger)
    }

    @Test func lettingGoEarlyDoesNothing() async throws {
        let hold = Hold()
        var runs = 0
        hold.press(for: 0.3) { runs += 1 }
        try await pause(0.05)
        hold.release()
        #expect(!hold.full)
        try await pause(0.5)
        #expect(runs == 0)
        #expect(Hold.time == 0.9 && Hold.back == 0.15)
    }

    // MARK: undo
    @Test func undoSendsWhenTheTimeIsOver() async throws {
        let undo = Undo()
        var back = 0, sent = 0
        undo.offer("ลบแล้ว", for: 0.15) { back += 1 } send: { sent += 1 }
        #expect(sent == 0)
        try await pause(0.5)
        #expect(sent == 1 && back == 0)
        undo.takeBack()
        #expect(back == 0, "too late to take back")
    }

    @Test func undoTakenBackIsNeverSent() async throws {
        let undo = Undo()
        var back = 0, sent = 0
        undo.offer("ลบแล้ว", for: 0.15) { back += 1 } send: { sent += 1 }
        undo.takeBack()
        undo.takeBack()
        undo.now()
        try await pause(0.4)
        #expect(back == 1 && sent == 0)
    }

    @Test func leavingOrASecondUndoSendsTheFirstAtOnce() async throws {
        let undo = Undo()
        var sent: [String] = []
        undo.offer("ก", for: 30) {} send: { sent.append("a") }
        undo.offer("ข", for: 30) {} send: { sent.append("b") }
        try await pause(0.1)
        #expect(sent == ["a"])
        undo.now()
        try await pause(0.1)
        #expect(sent == ["a", "b"])
        undo.offer("ค", for: 30) {} send: { sent.append("c") }
        await undo.settle()
        #expect(sent == ["a", "b", "c"], "a page that is read again waits for the delete")
        await undo.settle()
        #expect(sent.count == 3)
    }

    // MARK: swipe
    @Test func aSwipeLeavesThePageAndTheWayBackAlone() {
        #expect(SwipeMath.begins(CGPoint(x: -300, y: 40), open: false))
        #expect(!SwipeMath.begins(CGPoint(x: -300, y: 260), open: false), "slanted: the page scrolls")
        #expect(!SwipeMath.begins(CGPoint(x: -20, y: 400), open: false))
        #expect(!SwipeMath.begins(CGPoint(x: 300, y: 0), open: false), "to the right: going back")
        #expect(SwipeMath.begins(CGPoint(x: 300, y: 0), open: true), "an open row is shut that way")
    }

    @Test func aSwipeStopsAtItsButtons() {
        let m = SwipeMath(width: 160)
        #expect(m.place(from: 0, moved: 50) == 0)
        #expect(m.place(from: 0, moved: -100) == 100)
        #expect(m.place(from: 0, moved: -260) == 180)
        #expect(m.place(from: 160, moved: 60) == 100)
        #expect(!m.opens(at: 79, speed: 0) && m.opens(at: 81, speed: 0))
        #expect(m.opens(at: 30, speed: -900) && !m.opens(at: 150, speed: 900))
        #expect(!m.opens(at: 4, speed: -900), "a twitch opens nothing")
    }

    // MARK: fields
    /// the levels are what the website's own function answers for the same words
    @Test(arguments: [
        ("abc", 1), ("aaaaaaaa", 1), ("aaaaaaaaaaaaaaaa", 1), ("abababababababab", 1), ("kettlewood", 1), ("kettlewoodbarn", 2), ("kettlewoodbarnlamp", 3),
        ("Kettle7wood", 2), ("Kettle7wood!", 4), ("Kettle7!", 3), ("abcd1234", 1), ("Abcd1234!", 2), ("qwertyuiop", 1), ("Poiu9876!x", 2), ("Kettle7wood!barn", 4),
        ("กขคงจฉชซ", 1), ("กขคงจฉชซ Aa1", 4), ("🦊🦊🦊🦊", 1), ("kettle wood 7", 3),
    ]) func passwordsReadAsOnTheWebsite(_ word: String, _ level: Int) {
        #expect(PasswordStrength(word)?.rawValue == level)
    }
    @Test func noPasswordNoMeter() { #expect(PasswordStrength("") == nil) }

    @Test func whatAFieldSays() {
        #expect(Check.emailProblem("") == nil && Check.emailProblem(" Name@Gmail.com ") == nil && Check.emailProblem("name@gmail") != nil)
        #expect(Check.phoneProblem("") == nil && Check.phoneProblem("081-234-5678") == nil && Check.phoneProblem("0812") != nil)
        #expect(Check.linkProblem("") == nil && Check.linkProblem("tiktok.com/@name") == nil && Check.linkProblem("https://example.com/a?b=1") == nil && Check.linkProblem("tiktok") != nil)
        #expect(Check.handleProblem("") == nil && Check.handleProblem("my.name_1") == nil && Check.handleProblem("ab") != nil && Check.handleProblem(".name") != nil && Check.handleProblem("ชื่อ") != nil)
    }
}
