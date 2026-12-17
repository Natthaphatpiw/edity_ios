import SwiftUI

extension View {
    /// Keeps a pushed form open until its changes are saved or given up: the back button asks, and the swipe from the edge waits.
    func asksBeforeLeaving(_ changed: Bool) -> some View { modifier(AsksBeforeLeaving(changed: changed)) }
}

private struct AsksBeforeLeaving: ViewModifier {
    let changed: Bool
    @State private var id = UUID()
    @State private var asking = false
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .onScreenClose { if changed { asking = true } else { dismiss() } }
            .onAppear { hold(changed) }
            .onChange(of: changed) { hold($1) }
            .onDisappear { hold(false) }
            // an alert, not a dialog of actions: that one leaves the way to stay unsaid
            .alert("ที่แก้ไว้ยังไม่ได้บันทึก", isPresented: $asking) {
                Button("ออกโดยไม่บันทึก", role: .destructive) { dismiss() }
                Button("แก้ต่อ", role: .cancel) {}
            }
    }

    /// the screen under this one may hold the swipe again before this one is gone, so each lets go only of its own
    private func hold(_ on: Bool) { if on { SwipeBack.holder = id } else if SwipeBack.holder == id { SwipeBack.holder = nil } }
}
