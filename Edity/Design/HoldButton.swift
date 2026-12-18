import SwiftUI

/// Work or a file that cannot be brought back goes only when the finger stays down until the ring is full.
/// It stands in an `AskPanel`, which already asked: VoiceOver, Switch Control and a keyboard, which cannot hold, press it once.
struct HoldButton: View {
    /// "กดค้างเพื่อลบคลิป"
    let title: String
    /// what a press means to someone who does not hold: "ลบคลิป"
    let spoken: String
    var symbol = "trash"
    let work: () async throws -> Void
    @State private var hold = Hold()
    @State private var busy = false
    @ScaledMetric(relativeTo: .headline) private var ring: CGFloat = 28

    var body: some View {
        Button { if !hold.byFinger { run() }; hold.lifted() } label: {
            HStack(spacing: 10) {
                ZStack {
                    Circle().stroke(.white.opacity(0.3), lineWidth: 2.5)
                    Circle().trim(from: 0, to: busy ? 1 : hold.full ? 1 : 0).stroke(.white, style: .init(lineWidth: 2.5, lineCap: .round)).rotationEffect(.degrees(-90))
                        .animation(hold.full ? .linear(duration: Hold.time) : .easeOut(duration: Hold.back), value: hold.full)
                    if busy { ProgressView().tint(.white).controlSize(.small) } else { Image(systemName: symbol).font(.system(size: ring * 0.46, weight: .semibold)) }
                }
                .frame(width: ring, height: ring)
                Text(title)
            }
        }
        .buttonStyle(HoldStyle { $0 ? hold.press(then: { Haptic.held(); run() }) : hold.release() })
        .allowsHitTesting(!busy)
        .accessibilityLabel(spoken).accessibilityValue(busy ? "กำลังทำงาน" : "")
        .onDisappear { hold.release() }
    }

    private func run() {
        guard !busy else { return }
        busy = true
        Task { defer { busy = false }; do { try await work() } catch { Problem.show(error) } }
    }
}

/// the finger, the ring and the moment it is full
@MainActor @Observable
final class Hold {
    static let time = 0.9, back = 0.15
    /// the ring fills while this is true
    private(set) var full = false
    /// this press came from a finger: lifting it is not a press of the button
    private(set) var byFinger = false
    @ObservationIgnored private var wait: Task<Void, Never>?

    func press(for time: Double = time, then done: @escaping () -> Void) {
        wait?.cancel()
        byFinger = true; full = true
        wait = Task { [weak self] in
            try? await Task.sleep(for: .seconds(time))
            guard !Task.isCancelled else { return }
            self?.wait = nil
            self?.full = false
            done()
        }
    }
    /// let go, or slid away: before the ring is full nothing happens
    func release() { wait?.cancel(); wait = nil; full = false }
    func lifted() { byFinger = false }
}

private struct HoldStyle: ButtonStyle {
    let pressing: (Bool) -> Void
    func makeBody(configuration: Configuration) -> some View {
        PillFace(kind: .delete, large: true, pressed: configuration.isPressed, label: configuration.label).onChange(of: configuration.isPressed) { pressing($1) }
    }
}
