import SwiftUI

/// น้อง Edity on the top edge of what stands below: she walks a little, rests, and turns round at the ends. A tap makes her stay where
/// she is, another lets her go on. She stands still with Reduce Motion or Low Power Mode on, and nothing runs while she is not seen.
struct WalkingMascot: View {
    var width: CGFloat = 108
    /// false while something lies over the screen
    var seen = true

    @AppStorage("mascotStays") private var stays = false
    @State private var walker = Walker(width: 108)
    @State private var onScreen = false
    @State private var saving = ProcessInfo.processInfo.isLowPowerModeEnabled
    @Environment(\.accessibilityReduceMotion) private var still
    @Environment(\.scenePhase) private var phase

    private var able: Bool { !still && !saving }
    private var runs: Bool { able && !stays && seen && onScreen && phase == .active }

    var body: some View {
        // asleep between two movements, and then nothing here is drawn or counted
        TimelineView(.animation(minimumInterval: 1 / 60, paused: walker.resting)) { clock in
            let now = walker.now(clock.date)
            Group {
                if able {
                    Button { stays.toggle() } label: { MascotFigure(pose: now.pose, width: width).contentShape(.rect) }
                        .buttonStyle(Press()).accessibilityLabel(stays ? "ให้น้อง Edity เดิน" : "ให้น้อง Edity หยุดเดิน")
                } else { MascotFigure(pose: now.pose, width: width).accessibilityHidden(true) }
            }
            .offset(x: now.x)
        }
        .frame(maxWidth: .infinity, alignment: .leading).frame(height: MascotFigure.height(width))
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { walker.fit($0 - width) }
        .onScrollVisibilityChange(threshold: 0.2) { onScreen = $0 }
        .onDisappear { onScreen = false }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: RunLoop.main)) { _ in saving = ProcessInfo.processInfo.isLowPowerModeEnabled }
        .onChange(of: runs, initial: true) { _, on in on ? walker.go() : walker.stop(gently: stays) }
    }
}

/// carries the plan out
@MainActor @Observable
final class Walker {
    private enum Act { case stand, walk(Stroll, Date), blink(Date) }
    private var plan: WalkPlan
    private var act = Act.stand
    @ObservationIgnored private var life: Task<Void, Never>?
    @ObservationIgnored private var dice = SystemRandomNumberGenerator()

    init(width: CGFloat) { plan = WalkPlan(scale: width / MascotFigure.box.width) }

    var resting: Bool { if case .stand = act { true } else { false } }
    func fit(_ room: CGFloat) { if room != plan.room { settle(); plan.fit(room) } }

    func now(_ date: Date) -> (x: CGFloat, pose: MascotPose) {
        let side: Double = plan.left ? -1 : 1
        switch act {
        case .stand: return (plan.x, MascotPose(side: side))
        case .walk(let s, let since): let t = date.timeIntervalSince(since); return (s.x(t), s.pose(t))
        case .blink(let since): return (plan.x, MascotPose(blink: MascotPose.blink(date.timeIntervalSince(since)), side: side))
        }
    }

    func go() {
        life?.cancel()
        settle()
        life = Task { [weak self] in
            while !Task.isCancelled {
                guard var left = self?.rest() else { return }
                while left > 0 {
                    let pause = min(left, .random(in: 1.6...3.6))
                    left -= pause
                    guard await Self.sleep(pause) else { return }
                    if left > 0.5 { self?.act = .blink(.now); guard await Self.sleep(MascotPose.blinkTime) else { return }; self?.act = .stand }
                }
                guard let s = self?.next() else { return }
                self?.act = .walk(s, .now)
                guard await Self.sleep(s.time) else { return }
                self?.settle()
            }
        }
    }

    /// `gently`: someone is looking, so she finishes her step
    func stop(gently: Bool) {
        life?.cancel()
        guard gently, case .walk(var s, let since) = act else { return settle() }
        let t = Date.now.timeIntervalSince(since)
        s.stop(at: t)
        act = .walk(s, since)
        life = Task { [weak self] in if await Self.sleep(s.time - t) { self?.settle() } }
    }

    private func rest() -> Double { plan.rest(&dice) }
    private func next() -> Stroll? { plan.next(&dice) }
    /// she stands where the walk brought her, or would have by now
    private func settle() {
        if case .walk(var s, let since) = act { let t = Date.now.timeIntervalSince(since); if t < s.time { s.stop(at: max(0, t - Stroll.ease)) }; plan.did(s) }
        act = .stand
    }
    private static func sleep(_ s: Double) async -> Bool { (try? await Task.sleep(for: .seconds(max(0, s)))) != nil }
}
