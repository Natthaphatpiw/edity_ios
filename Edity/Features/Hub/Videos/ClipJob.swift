import SwiftUI

/// One long piece of work at a time (rendering, uploading): what is happening, how far, what went wrong, and a way to stop it.
@MainActor @Observable
final class ClipJob {
    private(set) var label: String?
    private(set) var part = 0.0
    private(set) var error: Error?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var turn = 0
    var busy: Bool { label != nil }

    func run(_ label: String, _ work: @escaping @MainActor (_ step: @escaping @MainActor (String, Double) -> Void) async throws -> Void) {
        guard !busy else { return }
        turn += 1
        let mine = turn
        self.label = label; part = 0; error = nil
        UIApplication.shared.isIdleTimerDisabled = true
        task = Task {
            do {
                // an upload can report its last bit after the work is over: that must not bring the bar back
                try await work { l, p in guard self.turn == mine, self.busy else { return }; self.label = l; self.part = min(1, max(0, p)) }
                Haptic.done()
            } catch { if error.thai != nil, !Task.isCancelled, self.turn == mine { self.error = error; Haptic.failed() } }
            if self.turn == mine { self.end() }
        }
    }

    func cancel() { turn += 1; task?.cancel(); end() }
    func fail(_ text: String) { error = APIError(status: 400, message: text) }
    func forget() { error = nil }
    private func end() { label = nil; task = nil; UIApplication.shared.isIdleTimerDisabled = false }
}

/// The running work with its bar, or the sentence about what went wrong with the way out of it.
struct ClipJobNote: View {
    let job: ClipJob
    /// closes the sheet this stands in, before another screen opens
    var leave: (() -> Void)?
    @State private var topUp = false

    var body: some View {
        if let label = job.label {
            VStack(alignment: .leading, spacing: 4) {
                ProgressLine(label, job.part)
                HStack {
                    Text("เปิดหน้านี้ค้างไว้จนเสร็จ").font(.app(.small)).foregroundStyle(.ink2)
                    Spacer()
                    Button("ยกเลิก") { job.cancel() }.font(.app(.small, .medium)).foregroundStyle(.ink).frame(minHeight: Metrics.touch).buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 16).padding(.top, 14).background(.white, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous)).lift()
        } else if let e = job.error, let text = e.thai {
            VStack(alignment: .leading, spacing: 10) {
                Note(text, .bad)
                if e.api?.needsPlan == true { Button("ดูแพ็กเกจ Pro") { go { Router.shared.go(.hubPlan) } }.buttonStyle(.line) }
                else if e.api?.outOfCredits == true { Button("เติมเครดิต") { topUp = true }.buttonStyle(.line) }
            }
            .sheet(isPresented: $topUp, onDismiss: job.forget) { TopUpSheet().inSheet() }
        }
    }

    private func go(_ next: @escaping @MainActor () -> Void) {
        guard let leave else { return next() }
        leave()
        Task { try? await Task.sleep(for: .milliseconds(400)); next() }
    }
}

/// A tall sheet for the tools that work on one clip: its own bar and messages, and a question before running work is thrown away.
struct ClipSheet<Content: View>: View {
    let job: ClipJob
    @ViewBuilder var content: Content
    @State private var asking = false
    @Environment(\.dismiss) private var dismiss
    init(_ job: ClipJob, @ViewBuilder content: () -> Content) { self.job = job; self.content = content() }

    var body: some View {
        NavigationStack { content.environment(\.onClose) { if job.busy { asking = true } else { dismiss() } } }
            .overlay(alignment: .top) { ToastView() }
            .interactiveDismissDisabled(job.busy)
            .presentationDragIndicator(.visible).presentationCornerRadius(32)
            .confirmationDialog("งานนี้ยังไม่เสร็จ", isPresented: $asking, titleVisibility: .visible) {
                Button("หยุดและปิด", role: .destructive) { job.cancel(); dismiss() }
                Button("ทำต่อ", role: .cancel) {}
            }
    }
}
