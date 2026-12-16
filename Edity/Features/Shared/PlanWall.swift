import SwiftUI

/// The server says a plan is needed (402 `plan`): its sentence, and the way to the plans.
///
///     @State private var wall: String?
///     do { … } catch where error.api?.needsPlan == true { wall = error.thai } catch { Problem.show(error) }
///     .planWall($wall, .hubPlan)
extension View {
    func planWall(_ text: Binding<String?>, _ plans: Route, button: String = "ดูแพ็กเกจ Pro") -> some View {
        sheet(isPresented: Binding { text.wrappedValue != nil } set: { if !$0 { text.wrappedValue = nil } }) { WallPanel(text: text.wrappedValue ?? "", button: button) { text.wrappedValue = nil; Task { try? await Task.sleep(for: .milliseconds(350)); Router.shared.go(plans) } } }
    }
}

private struct WallPanel: View {
    let text: String, button: String
    let go: () -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel("ต้องใช้แพ็กเกจที่สูงขึ้น") {
            Text(text).font(.app(.body)).foregroundStyle(.ink2)
            Button(button, action: go).buttonStyle(.inkLarge)
            Button("ไว้ก่อน") { dismiss() }.buttonStyle(.lineLarge)
        }
    }
}
