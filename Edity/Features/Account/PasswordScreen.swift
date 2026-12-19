import SwiftUI

/// A new password. An account made with Google or an emailed code has none yet: the code from the email sets the first one.
struct PasswordScreen: View {
    @State private var has: Loader<Bool> = Loader { try await AuthClient.accounts().contains { $0.providerId == "credential" } }
    @State private var byEmail = false

    var body: some View {
        Screen("เปลี่ยนรหัสผ่าน") {
            Load(has) { has in
                if has, !byEmail { ChangePassword(forgot: { withAnimation(.move) { byEmail = true } }) } else { PasswordByEmail(first: !has) }
            } skeleton: { Bone(height: 280, radius: Metrics.cardRadius) }
        }
    }
}

private struct ChangePassword: View {
    let forgot: () -> Void
    @State private var old = ""
    @State private var new = ""
    @State private var problem: String?
    var body: some View {
        Card(spacing: 18) {
            PasswordInput("รหัสผ่านปัจจุบัน", text: $old, problem: problem)
            PasswordInput("รหัสผ่านใหม่", text: $new, new: true)
            Text("เครื่องอื่นที่เข้าสู่ระบบอยู่จะถูกออกจากระบบ").font(.app(.small)).foregroundStyle(.ink2)
            ActionButton("เปลี่ยนรหัสผ่าน", busy: "กำลังบันทึก") {
                problem = nil
                do { try await AuthClient.changePassword(from: old, to: new) } catch let e as APIError where e.code == "INVALID_PASSWORD" { problem = e.message; Haptic.failed(); return }
                Toast.show("เปลี่ยนรหัสผ่านแล้ว")
                Router.shared.back()
            }
            .disabled(old.isEmpty || !(8...128).contains(new.count))
            TextLink("จำรหัสผ่านปัจจุบันไม่ได้", action: forgot)
        }
    }
}

private struct PasswordByEmail: View {
    let first: Bool
    @State private var sent = false
    @State private var code = ""
    @State private var new = ""
    @State private var problem: String?
    private var email: String { Session.shared.user?.email ?? "" }

    var body: some View {
        Card(spacing: 18) {
            Text(first ? "บัญชีนี้ยังไม่มีรหัสผ่าน ขอรหัสทางอีเมลเพื่อตั้งรหัสผ่านได้" : "ขอรหัสทางอีเมลเพื่อตั้งรหัสผ่านใหม่").font(.app(.body)).foregroundStyle(.ink)
            if sent {
                Text("ส่งรหัสไปที่ \(email) แล้ว").font(.app(.small)).foregroundStyle(.ink2)
                CodeBoxes(code: $code, problem: $problem)
                PasswordInput("รหัสผ่านใหม่", text: $new, new: true)
                ActionButton("ตั้งรหัสผ่านใหม่", busy: "กำลังบันทึก") {
                    problem = nil
                    do { try await AuthClient.resetPassword(email: email, code: code, password: new) } catch let e as APIError where e.status == 400 { problem = e.message; Haptic.failed(); return }
                    // a reset ends every session, this one too
                    try await AuthClient.signIn(email: email, password: new)
                    Toast.show("ตั้งรหัสผ่านใหม่แล้ว")
                    Router.shared.back()
                }
                .disabled(code.count < 6 || !(8...128).contains(new.count))
                Resend { try await AuthClient.requestReset(email: email) }
            } else {
                ActionButton("ส่งรหัสไปที่อีเมล", busy: "กำลังส่ง") { try await AuthClient.requestReset(email: email); withAnimation(.move) { sent = true } }
            }
        }
    }
}
