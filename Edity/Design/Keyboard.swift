import SwiftUI

extension View {
    /// true while the keyboard on the screen takes room; keys outside the screen do not count
    func followsKeyboard(_ up: Binding<Bool>) -> some View { modifier(FollowsKeyboard(up: up)) }

    /// `on` while a text field has the keys, also those of a keyboard that takes no room on the screen
    func followsWriting(_ on: Binding<Bool>) -> some View {
        onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification).merge(with: NotificationCenter.default.publisher(for: UITextView.textDidBeginEditingNotification))) { _ in on.wrappedValue = true }
            .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidEndEditingNotification).merge(with: NotificationCenter.default.publisher(for: UITextView.textDidEndEditingNotification))) { _ in on.wrappedValue = false }
    }
}

private struct FollowsKeyboard: ViewModifier {
    @Binding var up: Bool
    func body(content: Content) -> some View {
        content
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillChangeFrameNotification)) { n in
                // turning the phone announces a keyboard too: only one that takes room counts
                guard let f = n.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect else { return }
                let screen = UIScreen.main.bounds
                set(f.width > screen.width * 0.8 && screen.height - f.minY > 120)
            }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in set(false) }
    }
    private func set(_ on: Bool) { if on != up { withAnimation(.easeOut(duration: 0.2)) { up = on } } }
}
