import SwiftUI

/// What is easy to bring back goes at once, without a question, and a line offers "เลิกทำ" for five seconds.
/// Only then does the real delete go out; or at once, when the screen or the app is left.
///
///     Undo.shared.offer("ลบ “…” แล้ว") { put it back } send: { await delete it }
@MainActor
final class Undo {
    static let shared = Undo()
    private var waiting: (id: UUID, back: () -> Void, send: () async -> Void)?
    /// the ones on their way to the server, one after the other
    private var sending: Task<Void, Never>?

    /// someone who listens to the screen needs longer to reach the button
    static var time: Double { UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning ? 15 : 5 }

    init() {
        NotificationCenter.default.addObserver(forName: UIApplication.didEnterBackgroundNotification, object: nil, queue: .main) { _ in MainActor.assumeIsolated { self.now() } }
    }

    func offer(_ text: String, for seconds: Double? = nil, back: @escaping () -> Void, send: @escaping () async -> Void) {
        // one at a time: the one before is no longer on the screen, so it is final
        now()
        let id = UUID(), time = seconds ?? Self.time
        waiting = (id, back, send)
        Toast.show(text, undo: .init(id: id, time: time) { [weak self] in self?.takeBack() })
        Task { try? await Task.sleep(for: .seconds(time)); if waiting?.id == id { now() } }
    }

    func takeBack() {
        guard let w = waiting else { return }
        waiting = nil
        Toast.hide(w.id)
        withAnimation(.move) { w.back() }
        AccessibilityNotification.Announcement("เลิกทำแล้ว").post()
    }

    /// what waits is sent now
    func now() { if let send = take() { sending = Task { [before = sending] in await before?.value; await send() } } }
    /// The same, and waits for the answer. For a page that is about to be read again, which must not bring back what is on its way out; and before
    /// the same thing is written again (today's numbers, the clip of a link), or the deletion would take the new one with it.
    func settle() async { now(); await sending?.value }

    private func take() -> (() async -> Void)? {
        guard let w = waiting else { return nil }
        waiting = nil
        Toast.hide(w.id)
        let hold = UIApplication.shared.beginBackgroundTask(withName: "undo")
        return { await w.send(); if hold != .invalid { UIApplication.shared.endBackgroundTask(hold) } }
    }
}

extension View {
    /// on a screen whose rows go away with `Undo`: leaving it makes them final
    func settlesUndo() -> some View { onDisappear { Undo.shared.now() } }
}
