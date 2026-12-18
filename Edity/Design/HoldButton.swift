import SwiftUI

/// Work or a file that cannot be brought back goes only when the finger stays down until the ring is full.
/// It stands in an `AskPanel`, which already asked: VoiceOver, Switch Control and a keyboard, which cannot hold, press it once.
///
/// Not a `Button`: the action of one also runs for a quick tap, and then before anything says that a finger was there.
/// Here a touch has no other way to the work than the full hold.
struct HoldButton: View {
    static let time = 0.9, back = 0.15
    /// "กดค้างเพื่อลบคลิป"
    let title: String
    /// what a press means to someone who does not hold: "ลบคลิป"
    let spoken: String
    var symbol = "trash"
    let work: () async throws -> Void
    @State private var down = false
    @State private var busy = false
    @ScaledMetric(relativeTo: .headline) private var ring: CGFloat = 28

    var body: some View {
        PillFace(kind: .delete, large: true, pressed: down, label: HStack(spacing: 10) {
            ZStack {
                Circle().stroke(.white.opacity(0.3), lineWidth: 2.5)
                Circle().trim(from: 0, to: busy || down ? 1 : 0).stroke(.white, style: .init(lineWidth: 2.5, lineCap: .round)).rotationEffect(.degrees(-90))
                    .animation(down ? .linear(duration: Self.time) : .easeOut(duration: Self.back), value: down)
                if busy { ProgressView().tint(.white).controlSize(.small) } else { Image(systemName: symbol).font(.system(size: ring * 0.46, weight: .semibold)) }
            }
            .frame(width: ring, height: ring)
            Text(title)
        })
        .contentShape(.rect)
        .onLongPressGesture(minimumDuration: Self.time, maximumDistance: 40) { Haptic.held(); run() } onPressingChanged: { down = $0 }
        .allowsHitTesting(!busy)
        .accessibilityElement(children: .ignore).accessibilityAddTraits(.isButton)
        .accessibilityLabel(spoken).accessibilityValue(busy ? "กำลังทำงาน" : "")
        .accessibilityAction { run() }
    }

    private func run() {
        guard !busy else { return }
        busy = true
        Task { defer { busy = false }; do { try await work() } catch { Problem.show(error) } }
    }
}
