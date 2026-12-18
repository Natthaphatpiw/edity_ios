import CoreGraphics
import Foundation
import SwiftUI
import Testing
import UIKit
@testable import Edity

/// The small reactions: holding, undoing, swiping, what a field says.
@MainActor @Suite(.serialized) struct ReactionTests {
    private func pause(_ s: Double) async throws { try await Task.sleep(for: .seconds(s)) }

    // MARK: hold to confirm
    /// A touch can only hold. What is left to prove is the other way in, for VoiceOver, Switch Control and a keyboard: one press, one delete.
    @Test func whoCannotHoldPressesOnce() async throws {
        ScreenTour.tellAccessibility()
        var runs = 0
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first), window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: HoldButton(title: "กดค้างเพื่อลบคลิป", spoken: "ลบคลิป") { runs += 1; try await Task.sleep(for: .seconds(0.3)) })
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await pause(0.3)
        let button = try #require(Self.element("ลบคลิป", in: window))
        #expect(button.accessibilityTraits.contains(.button))
        #expect(runs == 0)
        #expect(button.accessibilityActivate())
        _ = button.accessibilityActivate()
        try await pause(0.1)
        #expect(runs == 1, "a second press while it works does nothing")
        #expect(HoldButton.time == 0.9 && HoldButton.back == 0.15)
    }

    /// what VoiceOver says and does at a stepper
    @Test func aStepperSaysItsCount() async throws {
        ScreenTour.tellAccessibility()
        let box = Count7()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first), window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: StepPage(box: box))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await pause(0.3)
        let stepper = try #require(Self.element("ส่งงานภายใน", in: window, adjustable: true))
        #expect(stepper.accessibilityValue == "7 วัน")
        stepper.accessibilityIncrement(); stepper.accessibilityIncrement()
        try await pause(0.2)
        #expect(box.n == 8, "it stops at the most")
        #expect(Self.element("ส่งงานภายใน", in: window, adjustable: true)?.accessibilityValue == "8 วัน")
        stepper.accessibilityDecrement()
        #expect(box.n == 7)
    }

    private static func element(_ label: String, in o: NSObject, adjustable: Bool = false, _ depth: Int = 0) -> NSObject? {
        if depth > 40 { return nil }
        if o.isAccessibilityElement { return o.accessibilityLabel == label && (!adjustable || o.accessibilityTraits.contains(.adjustable)) ? o : nil }
        let n = o.accessibilityElementCount()
        let inside = n > 0 && n != NSNotFound ? (0..<n).compactMap { o.accessibilityElement(at: $0) as? NSObject } : (o as? UIView)?.subviews ?? []
        for i in inside { if let e = element(label, in: i, adjustable: adjustable, depth + 1) { return e } }
        return nil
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

    /// today's numbers are deleted and typed again at once: saving waits until the deletion was answered, or it would take the new ones with it
    @Test func whatIsWrittenAgainWaitsForTheDeletion() async throws {
        let undo = Undo()
        var server: [String] = []
        undo.offer("ลบตัวเลขวันนี้แล้ว", for: 30) {} send: { try? await Task.sleep(for: .milliseconds(150)); server.append("delete") }
        undo.now()
        #expect(server.isEmpty)
        await undo.settle()
        server.append("save")
        #expect(server == ["delete", "save"])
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

@MainActor @Observable private final class Count7 { var n = 7.0 }
private struct StepPage: View { @Bindable var box: Count7; var body: some View { StepInput("ส่งงานภายใน", value: $box.n, in: 1...8, unit: "วัน") } }
