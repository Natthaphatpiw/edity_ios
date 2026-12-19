import SwiftUI

/// Changing the address: a code goes to the new one, and the old one works until the code is typed.
struct EmailScreen: View {
    @State private var email = ""
    @State private var code = ""
    @State private var sentTo: String?
    @State private var problem: String?
    @State private var busy = false

    var body: some View {
        Screen("เปลี่ยนอีเมล") {
            if let sentTo {
                Card(spacing: 18) {
                    CardHead("ยืนยันอีเมลใหม่", sub: "ใส่รหัสที่ส่งไปที่ \(sentTo) เพื่อเปลี่ยนอีเมล")
                    CodeBoxes(code: $code, problem: $problem) { digits in Task { await confirm(digits) } }
                    if busy { ProgressView().frame(maxWidth: .infinity) }
                    Resend { try await AuthClient.requestEmailChange(to: sentTo) }
                    TextLink("ใช้อีเมลอื่น") { withAnimation(.move) { self.sentTo = nil; code = ""; problem = nil } }
                }
            } else {
                Card(spacing: 18) {
                    if let now = Session.shared.user?.email { Pair("อีเมลตอนนี้", now) }
                    EmailInput(email: $email, title: "อีเมลใหม่", problem: problem)
                    ActionButton("ส่งรหัสไปที่อีเมลใหม่", busy: "กำลังส่ง") {
                        let to = Check.tidy(email)
                        problem = nil
                        do { try await AuthClient.requestEmailChange(to: to); withAnimation(.move) { sentTo = to } } catch let e as APIError where e.status == 400 { problem = e.message; Haptic.failed() }
                    }
                    .disabled(!Check.email(email) || Check.tidy(email) == Session.shared.user?.email)
                }
            }
        }
        .onChange(of: email) { _, _ in if sentTo == nil { problem = nil } }
    }

    private func confirm(_ digits: String) async {
        guard let sentTo, !busy else { return }
        busy = true
        defer { busy = false }
        do {
            try await AuthClient.changeEmail(to: sentTo, code: digits)
            await Session.shared.refresh()
            Toast.show("เปลี่ยนอีเมลแล้ว")
            Router.shared.back()
        } catch { problem = error.thai; code = ""; Haptic.failed() }
    }
}
