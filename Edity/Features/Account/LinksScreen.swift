import SwiftUI

/// The ways into this account: the password, Google, Apple. One has to stay.
struct LinksScreen: View {
    @State private var list = Loader<[AuthClient.Account]> { try await AuthClient.accounts() }
    @State private var config = AppConfig.shared
    @State private var cutting: AuthClient.Account?
    private static let names = ["google": "Google", "apple": "Apple"]

    var body: some View {
        Screen("วิธีเข้าสู่ระบบที่เชื่อมไว้", refresh: { await list.load() }) {
            Load(list) { all in
                let linked = all.filter { $0.providerId != "credential" }
                Card(padding: 0) {
                    VStack(spacing: 0) {
                        Row(.shield, "อีเมลและรหัสผ่าน", sub: all.contains { $0.providerId == "credential" } ? "ใช้งานได้" : "ยังไม่ได้ตั้งรหัสผ่าน", action: { Router.shared.go(.accountPassword) })
                        ForEach(linked) { a in Hairline(); row(a, only: all.count < 2) }
                        if let id = config.googleClientId, !linked.contains(where: { $0.providerId == "google" }) {
                            Hairline()
                            Row(.link, "Google", sub: "ใช้บัญชี Google ที่อีเมลตรงกับบัญชีนี้", trailing: {
                                ActionButton("เชื่อม", style: .lineSmall) { try await GoogleSignIn.link(clientId: id); Toast.show("เชื่อม Google แล้ว"); await list.load() }.accessibilityLabel("เชื่อม Google")
                            })
                        }
                    }
                    .padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4)
                }
                if all.count < 2 { Text("เชื่อมวิธีเข้าสู่ระบบอื่นก่อน จึงจะยกเลิกวิธีนี้ได้").font(.app(.small)).foregroundStyle(.n700).padding(.horizontal, 6) }
            } skeleton: { Bone(height: 180, radius: Metrics.cardRadius) }
        }
        .confirmationDialog("ยกเลิกการเชื่อม \(Self.names[cutting?.providerId ?? ""] ?? "บัญชี")", isPresented: Binding { cutting != nil } set: { if !$0 { cutting = nil } }, titleVisibility: .visible, presenting: cutting) { a in
            Button("ยกเลิกการเชื่อม", role: .destructive) { Task { await cut(a) } }
            Button("ไม่ยกเลิก", role: .cancel) {}
        }
    }

    private func row(_ a: AuthClient.Account, only: Bool) -> some View {
        Row(.link, Self.names[a.providerId] ?? a.providerId, sub: "เชื่อมไว้แล้ว", trailing: {
            if !only { Button("ยกเลิก") { cutting = a }.buttonStyle(.lineSmall).accessibilityLabel("ยกเลิกการเชื่อม \(Self.names[a.providerId] ?? a.providerId)") }
        })
    }

    private func cut(_ a: AuthClient.Account) async {
        do { try await AuthClient.unlink(a.id); Toast.show("ยกเลิกการเชื่อมบัญชีแล้ว"); await list.load() }
        catch let e as APIError where e.code == "SESSION_NOT_FRESH" { Toast.show("เข้าสู่ระบบอีกครั้งก่อน แล้วลองใหม่", .plain); Router.shared.signIn { Task { await cut(a) } } }
        catch { Problem.show(error) }
    }
}
