import CoreGraphics
import Testing
@testable import Edity

/// น้อง Edity's walks on the home screen: how long, how far, and that her feet stay where they stand.
struct WalkTests {
    /// the same dice every time
    private struct Dice: RandomNumberGenerator { var s: UInt64; mutating func next() -> UInt64 { s &+= 0x9e37_79b9_7f4a_7c15; var z = s; z = (z ^ (z >> 30)) &* 0xbf58_476d_1ce4_e5b9; z = (z ^ (z >> 27)) &* 0x94d0_49bb_1331_11eb; return z ^ (z >> 31) } }
    private static let scale: CGFloat = 108 / 520

    @Test(arguments: [250, 180, 110, 700] as [CGFloat]) func sheStaysOnTheCard(_ room: CGFloat) throws {
        var dice = Dice(s: UInt64(room)), plan = WalkPlan(scale: Self.scale)
        plan.fit(room)
        var wentLeft = 0, wentRight = 0
        for _ in 0..<400 {
            let rest = plan.rest(&dice)
            #expect(WalkPlan.rests.contains(rest))
            let before = plan.left, at = plan.x, next = plan.next(&dice), s = try #require(next)
            #expect(s.walking >= 2 - 1e-6 && s.walking <= 5 + 1e-6)
            #expect(s.turns == (s.left != before) && s.x(0) == at)
            for i in 0...40 { let x = s.x(s.time * Double(i) / 40); #expect(x >= -0.01 && x <= room + 0.01) }
            if s.left { wentLeft += 1 } else { wentRight += 1 }
            plan.did(s)
            #expect(abs(plan.x - s.end) < 0.02 && plan.left == s.left)
        }
        #expect(wentLeft > 50 && wentRight > 50)
    }

    @Test func noRoomNoWalk() {
        var dice = Dice(s: 1), plan = WalkPlan(scale: Self.scale)
        let unknown = plan.next(&dice)
        plan.fit(40)
        let narrow = plan.next(&dice)
        #expect(unknown == nil && narrow == nil && !plan.canWalk)
        plan.fit(-20)
        #expect(plan.x == 0 && plan.room == 0)
    }

    @Test func aNewWidthKeepsHerOnIt() {
        var plan = WalkPlan(scale: Self.scale)
        plan.fit(300)
        #expect(plan.x == 300)
        plan.fit(200)
        #expect(plan.x == 200)
        plan.fit(600)
        #expect(plan.x == 200)
    }

    @Test func sheSetsOffStopsAndTurnsWithoutAJump() {
        let s = Stroll(from: 200, left: true, turns: true, speed: 35, walking: 3)
        #expect(s.time == 3 + Stroll.turning && s.x(0) == 200 && s.x(Stroll.turning) == 200)
        #expect(s.pose(0).side == 1 && s.pose(Stroll.turning).side == -1)
        #expect(s.amount(0) == 0 && s.amount(s.time) == 0 && s.amount(1.5) == 1)
        #expect(abs(s.x(s.time) - (200 - 35 * (3 - Stroll.ease))) < 0.001)
        #expect(s.x(99) == s.end)
        var last = s.x(0)
        for i in 1...400 { let x = s.x(s.time * Double(i) / 400); #expect(x <= last + 1e-6 && last - x < 0.4); last = x }
    }

    @Test(arguments: [0.1, 0.3, 1.0, 2.9]) func askedToStaySheFinishesTheStep(_ t: Double) {
        var s = Stroll(from: 0, left: false, turns: false, speed: 35, walking: 3)
        let before = s.x(t)
        s.stop(at: t)
        #expect(abs(s.x(t) - before) < 1.5, "no jump under the finger")
        #expect(s.time <= t + Stroll.ease + 1e-6 && s.end >= before - 0.01 && s.pose(s.time).legL.magnitude < 1e-9)
    }

    /// the foot on the ground goes back under her as fast as she goes on
    @Test func herFeetDoNotSlide() {
        let leg = 508.0 - 398.0
        func foot(_ phase: Double) -> Double { phase * MascotPose.stride + leg * sin(MascotPose.walk(phase, 1).legL * .pi / 180) }
        let down = Double.pi / 2
        #expect(abs(foot(down + .pi) - foot(down)) < 2)
        for i in 0...20 {
            let p = down + .pi * Double(i) / 20
            #expect(MascotPose.walk(p, 1).liftL < 1e-9 && abs(foot(p) - foot(down)) < 8)
        }
        #expect(MascotPose.walk(0, 1).liftL > 9)
    }

    @Test func aBlinkOpensAgain() {
        #expect(MascotPose.blink(0) == 0 && MascotPose.blink(MascotPose.blinkTime) == 0 && MascotPose.blink(MascotPose.blinkTime / 2) == 1)
    }
}
