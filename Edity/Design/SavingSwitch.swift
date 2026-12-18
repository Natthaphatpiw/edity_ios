import SwiftUI

/// A switch that saves itself: it moves at once, says "บันทึกแล้ว" beside itself when the server has it,
/// and goes back with the reason when the server says no. `save` also puts the answer where `on` comes from.
struct SavingSwitch: View {
    let title: String
    var sub: String?
    let on: Bool
    let save: (Bool) async throws -> Void
    /// where the finger put it while the server has not answered
    @State private var asked: Bool?
    @State private var saved = 0
    init(_ title: String, sub: String? = nil, on: Bool, save: @escaping (Bool) async throws -> Void) { self.title = title; self.sub = sub; self.on = on; self.save = save }

    var body: some View {
        Toggle(isOn: Binding(get: { asked ?? on }, set: flip)) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(title).font(.app(.body, .medium)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
                    if saved > 0 { Text("บันทึกแล้ว").font(.app(.small, .medium)).foregroundStyle(.good).fixedSize().transition(.opacity).accessibilityHidden(true) }
                }
                if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
            }
        }
        .tint(.ink).padding(.vertical, 8).frame(minHeight: 52)
        .task(id: saved) {
            guard saved > 0 else { return }
            try? await Task.sleep(for: .seconds(1.5))
            if !Task.isCancelled { withAnimation(.move) { saved = 0 } }
        }
    }

    private func flip(_ new: Bool) {
        let first = asked == nil, was = on
        asked = new
        // flipped again while the first answer is on its way: that one goes on with the last wish
        guard first else { return }
        Task {
            var kept = was
            do {
                while let want = asked, want != kept { try await save(want); kept = want }
                asked = nil
                if kept != was { withAnimation(.move) { saved += 1 }; AccessibilityNotification.Announcement("บันทึกแล้ว").post() }
            } catch { withAnimation(.move) { asked = nil }; Problem.show(error) }
        }
    }
}
