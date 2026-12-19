import AuthenticationServices
import Combine
import SwiftUI

/// Signing in, making an account, the code from the email and a new password, in one sheet.
struct SignInSheet: View {
    enum Step: Hashable { case signUp, email, code(String, AuthClient.CodeKind), forgot, newPassword(String) }
    @State private var path: [Step] = []
    @State private var email = ""

    var body: some View {
        NavigationStack(path: $path) {
            SignInForm(email: $email, path: $path).navigationDestination(for: Step.self) { step in
                switch step {
                case .signUp: SignUpForm(email: $email, path: $path)
                case .email: CodeByEmail(email: $email, path: $path)
                case .code(let address, let kind): CodeForm(email: address, kind: kind)
                case .forgot: ForgotForm(email: $email, path: $path)
                case .newPassword(let address): NewPasswordForm(email: address)
                }
            }
        }
        .presentationDragIndicator(.visible).presentationCornerRadius(32)
    }
}

private struct SignInForm: View {
    @Binding var email: String
    @Binding var path: [SignInSheet.Step]
    @State private var password = ""
    @State private var problem: String?
    @State private var entered = 0
    @FocusState private var onPassword: Bool
    @State private var config = AppConfig.shared

    var body: some View {
        Screen("เข้าสู่ระบบ", closes: true) {
            Standing { VStack(alignment: .leading, spacing: 16) {
                if config.google || config.apple { Providers(); OrLine() }
                EmailInput(email: $email, problem: nil).submitLabel(.next).onSubmit { onPassword = true }
                PasswordInput("รหัสผ่าน", text: $password, problem: problem).focused($onPassword).submitLabel(.go).onSubmit { entered += 1 }
                HStack { Spacer(); TextLink("ลืมรหัสผ่าน?") { path.append(.forgot) }.frame(minHeight: 44) }
                ActionButton("เข้าสู่ระบบ", busy: "กำลังเข้าสู่ระบบ", press: entered) { try await enter() }.disabled(!Check.email(email) || password.isEmpty)
                Button("รับรหัสทางอีเมลแทน") { path.append(.email) }.buttonStyle(PillStyle(kind: .line, large: true))
            } }
            TextLink("ยังไม่มีบัญชี? สมัครสมาชิก") { path.append(.signUp) }
                .frame(maxWidth: .infinity, minHeight: 44)
            Consent(lead: "เมื่อเข้าสู่ระบบ")
        }
    }

    private func enter() async throws {
        problem = nil
        do { try await AuthClient.signIn(email: Check.tidy(email), password: password); Router.shared.signedIn() }
        catch let e as APIError {
            if e.code == "EMAIL_NOT_VERIFIED" { path.append(.code(Check.tidy(email), .verify)) } else if e.status == 401 { problem = e.message; Haptic.failed() } else { throw e }
        }
    }
}

private struct SignUpForm: View {
    @Binding var email: String
    @Binding var path: [SignInSheet.Step]
    @State private var name = ""
    @State private var password = ""
    @State private var config = AppConfig.shared

    var body: some View {
        Screen("สมัครสมาชิก") {
            Standing { VStack(alignment: .leading, spacing: 16) {
                if config.google || config.apple { Providers(); OrLine() }
                TextInput("ชื่อที่แสดง", text: $name, prompt: "เช่น มายด์ รีวิวทุกอย่าง", limit: 60).textContentType(.name)
                EmailInput(email: $email, problem: nil)
                PasswordInput("รหัสผ่าน", text: $password, new: true)
                ActionButton("สมัครสมาชิก", busy: "กำลังสร้างบัญชี") {
                    try await AuthClient.signUp(name: name.trimmingCharacters(in: .whitespaces), email: Check.tidy(email), password: password)
                    path.append(.code(Check.tidy(email), .verify))
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || !Check.email(email) || password.count < 8)
            } }
            Consent(lead: "เมื่อสมัครสมาชิก")
        }
    }
}

private struct CodeByEmail: View {
    @Binding var email: String
    @Binding var path: [SignInSheet.Step]
    var body: some View {
        Screen("รหัสทางอีเมล") {
            Standing { VStack(alignment: .leading, spacing: 16) {
                EmailInput(email: $email, problem: nil)
                ActionButton("ส่งรหัสไปที่อีเมล", busy: "กำลังส่ง") { try await AuthClient.sendCode(to: Check.tidy(email), for: .signIn); path.append(.code(Check.tidy(email), .signIn)) }.disabled(!Check.email(email))
            } }
        }
    }
}

private struct CodeForm: View {
    let email: String
    let kind: AuthClient.CodeKind
    @State private var code = ""
    @State private var problem: String?
    @State private var busy = false

    var body: some View {
        Screen(kind == .verify ? "ยืนยันอีเมล" : "ใส่รหัส") {
            Standing { VStack(alignment: .leading, spacing: 18) {
                Text("ส่งรหัสไปที่ \(email) แล้ว").font(.app(.body)).foregroundStyle(.ink2)
                CodeBoxes(code: $code, problem: $problem) { digits in Task { await send(digits) } }
                if busy { ProgressView().frame(maxWidth: .infinity) }
                Resend { try await AuthClient.sendCode(to: email, for: kind) }
            } }
        }
    }

    private func send(_ digits: String) async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        do {
            if kind == .verify { try await AuthClient.verify(email: email, code: digits) } else { try await AuthClient.signIn(email: email, code: digits) }
            Router.shared.signedIn()
        } catch { problem = error.thai; code = ""; Haptic.failed() }
    }
}

private struct ForgotForm: View {
    @Binding var email: String
    @Binding var path: [SignInSheet.Step]
    var body: some View {
        Screen("ลืมรหัสผ่าน") {
            Standing { VStack(alignment: .leading, spacing: 16) {
                EmailInput(email: $email, problem: nil)
                ActionButton("ส่งรหัสไปที่อีเมล", busy: "กำลังส่ง") { try await AuthClient.requestReset(email: Check.tidy(email)); path.append(.newPassword(Check.tidy(email))) }.disabled(!Check.email(email))
            } }
        }
    }
}

private struct NewPasswordForm: View {
    let email: String
    @State private var code = ""
    @State private var password = ""
    var body: some View {
        Screen("ตั้งรหัสผ่านใหม่") {
            Standing { VStack(alignment: .leading, spacing: 18) {
                Text("ส่งรหัสไปที่ \(email) แล้ว").font(.app(.body)).foregroundStyle(.ink2)
                CodeBoxes(code: $code, problem: .constant(nil))
                PasswordInput("รหัสผ่านใหม่", text: $password, new: true)
                ActionButton("ตั้งรหัสผ่านใหม่", busy: "กำลังบันทึก") {
                    try await AuthClient.resetPassword(email: email, code: code, password: password)
                    try await AuthClient.signIn(email: email, password: password)
                    Toast.show("ตั้งรหัสผ่านใหม่แล้ว")
                    Router.shared.signedIn()
                }
                .disabled(code.count < 6 || password.count < 8)
                Resend { try await AuthClient.requestReset(email: email) }
            } }
        }
    }
}

// MARK: pieces (the account screens use them too)

struct EmailInput: View {
    @Binding var email: String
    var title = "อีเมล"
    let problem: String?
    var body: some View {
        TextInput(title, text: $email, prompt: "you@example.com", error: problem) { Check.emailProblem(email) }.textContentType(.username).keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
    }
}

struct PasswordInput: View {
    let title: String
    @Binding var text: String
    var new = false
    var problem: String?
    @State private var shown = false
    @State private var left = false
    init(_ title: String, text: Binding<String>, new: Bool = false, problem: String? = nil) { self.title = title; _text = text; self.new = new; self.problem = problem }

    var body: some View {
        let said = problem ?? (new && left && text.count < 8 ? "รหัสผ่านต้องยาวอย่างน้อย 8 ตัวอักษร" : nil)
        VStack(alignment: .leading, spacing: 10) {
            Field(title, help: new ? "อย่างน้อย 8 ตัวอักษร" : nil, error: said) { box(said) }
            if new { PasswordMeter(password: text) }
        }
    }

    private func box(_ said: String?) -> some View {
        HStack {
            Group { if shown { TextField("", text: $text) } else { SecureField("", text: $text) } }.textContentType(new ? .newPassword : .password).textInputAutocapitalization(.never).autocorrectionDisabled().accessibilityLabel(title).accessibilityHint(said ?? "")
            Button { shown.toggle() } label: { Image(systemName: shown ? "eye.slash" : "eye").foregroundStyle(.ink2).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).padding(.vertical, -10).accessibilityLabel(shown ? "ซ่อนรหัสผ่าน" : "แสดงรหัสผ่าน")
        }
        .fieldBox(bad: said != nil)
        .leaves($left, after: text)
    }
}

/// six boxes over one hidden field, so the code from the email can be filled in by the keyboard
struct CodeBoxes: View {
    @Binding var code: String
    @Binding var problem: String?
    /// gets each full code once, from the field itself. `onChange` and `task(id:)` drop a change when two fall in one frame, and fast digits do: the sheet then waited for nothing
    var full: (String) -> Void = { _ in }
    @FocusState private var typing: Bool

    private func digits(_ s: String) -> String { String(s.filter(\.isNumber).prefix(6)) }
    private var typed: Binding<String> {
        Binding { code } set: { now in
            let was = digits(code), d = digits(now)
            code = now
            guard d != was else { return }
            problem = nil
            if d.count == 6 { full(d) }
        }
    }

    var body: some View {
        Field("รหัส 6 หลักจากอีเมล", error: problem) {
            ZStack {
                TextField("", text: typed).keyboardType(.numberPad).textContentType(.oneTimeCode).focused($typing).foregroundStyle(.clear).tint(.clear).accessibilityLabel("รหัส 6 หลักจากอีเมล")
                    .onChange(of: code) { _, now in if digits(now) != now { code = digits(now) } }
                HStack(spacing: 8) {
                    ForEach(0..<6, id: \.self) { i in
                        Text(i < code.count ? String(Array(code)[i]) : "").font(.app(.title, .semibold)).foregroundStyle(.ink).frame(maxWidth: .infinity, minHeight: 58)
                            .background(.n100, in: .rect(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(problem != nil ? Color.bad : typing && i == min(code.count, 5) ? .ink : .clear, lineWidth: 1.5))
                    }
                }
                .allowsHitTesting(false).accessibilityHidden(true)
            }
            .contentShape(.rect).onTapGesture { typing = true }
        }
        .onAppear { typing = true }
    }
}

struct Resend: View {
    let send: () async throws -> Void
    @State private var left = 60
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    var body: some View {
        Group {
            if left > 0 { Text("ส่งอีกครั้งได้ใน \(left) วินาที").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
            else { TextLink("ส่งรหัสอีกครั้ง") { left = 60; Task { do { try await send(); Toast.show("ส่งรหัสแล้ว ดูในอีเมลของคุณ") } catch { left = 0; Problem.show(error) } } } }
        }
        .frame(minHeight: 28)
        .onReceive(tick) { _ in if left > 0 { left -= 1 } }
    }
}

/// a card with น้อง Edity looking over its edge
struct Standing<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 0) {
            Image(.star).resizable().scaledToFit().frame(width: 108).padding(.bottom, -24).accessibilityHidden(true)
            Card { content }
        }
    }
}

private struct Providers: View {
    @State private var config = AppConfig.shared
    @State private var nonce = UUID().uuidString
    @State private var opening = false
    @State private var errorText: String?
    var body: some View {
        VStack(spacing: 10) {
            if config.apple {
                SignInWithAppleButton(.continue) { nonce = UUID().uuidString; $0.requestedScopes = [.fullName, .email]; $0.nonce = nonce } onCompletion: { result in
                    guard case .success(let a) = result, let c = a.credential as? ASAuthorizationAppleIDCredential, let t = c.identityToken.flatMap({ String(data: $0, encoding: .utf8) }) else { return }
                    let person: JSONValue = ["name": ["firstName": .string(c.fullName?.givenName ?? ""), "lastName": .string(c.fullName?.familyName ?? "")], "email": .string(c.email ?? "")]
                    Task { do { try await AuthClient.signIn(provider: "apple", idToken: t, nonce: nonce, user: person); Router.shared.signedIn() } catch { Problem.show(error) } }
                }
                .signInWithAppleButtonStyle(.black).frame(height: 56).clipShape(.capsule)
            }
            if config.google {
                Button {
                    guard !opening else { return }
                    errorText = nil
                    opening = true
                    Task {
                        defer { opening = false }
                        do {
                            if let id = config.googleClientId { try await GoogleSignIn.run(clientId: id) }
                            else { try await GoogleSignIn.browserLogin() }
                            Router.shared.signedIn()
                        } catch is CancellationError { return }
                        catch { errorText = error.thai }
                    }
                } label: {
                    HStack(spacing: 12) {
                        if opening { ProgressView() }
                        else { Image("GoogleMark").resizable().scaledToFit().frame(width: 22, height: 22).accessibilityHidden(true) }
                        Text(opening ? "กำลังเปิด Google" : "ดำเนินการต่อด้วย Google")
                    }
                }
                .buttonStyle(PillStyle(kind: .line, large: true))
                .disabled(opening)
                if let errorText { Text(errorText).font(.app(.small)).foregroundStyle(.alert) }
            }
        }
    }
}

private struct OrLine: View {
    var body: some View { HStack(spacing: 12) { Hairline(); Text("หรือใช้อีเมล").font(.app(.small)).fixedSize(horizontal: true, vertical: false).foregroundStyle(.ink2); Hairline() } }
}

private struct Consent: View {
    let lead: String
    var body: some View {
        Text("\(lead) ถือว่าคุณยอมรับ[ข้อตกลงการใช้งาน](\(Hosts.site.absoluteString)/terms) และรับทราบ[นโยบายความเป็นส่วนตัว](\(Hosts.site.absoluteString)/privacy)")
            .font(.app(.small)).foregroundStyle(.ink2).tint(.skyDeep).multilineTextAlignment(.center).frame(maxWidth: .infinity).padding(.horizontal, 12)
    }
}
