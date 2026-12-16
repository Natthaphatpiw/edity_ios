import SwiftUI

/// Where this account is signed in, and signing the others out.
struct DevicesScreen: View {
    private enum Ask { case others, all }
    @State private var list = Loader<[AuthClient.Device]> { try await AuthClient.devices() }
    @State private var asking: Ask?

    var body: some View {
        Screen("อุปกรณ์ที่เข้าสู่ระบบอยู่", refresh: { await list.load() }) {
            FreshSignIn(list) { all in
                let devices = all.sorted { a, b in a.isThis != b.isThis ? a.isThis : (a.createdAt ?? "") > (b.createdAt ?? "") }
                Card(padding: 0) { Rows(devices) { row($0) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) }
                if devices.count > 1 { Button("ออกจากระบบเครื่องอื่นทั้งหมด") { asking = .others }.buttonStyle(.lineLarge) }
                Button("ออกจากระบบทุกเครื่อง") { asking = .all }.buttonStyle(.danger)
            }
        }
        .confirmationDialog(asking == .all ? "ออกจากระบบทุกเครื่อง" : "ออกจากระบบเครื่องอื่นทั้งหมด", isPresented: Binding { asking != nil } set: { if !$0 { asking = nil } }, titleVisibility: .visible, presenting: asking) { what in
            Button("ออกจากระบบ", role: .destructive) { Task { await leave(what) } }
            Button("ยกเลิก", role: .cancel) {}
        } message: { what in Text(what == .all ? "รวมเครื่องนี้ด้วย ทุกเครื่องจะต้องเข้าสู่ระบบใหม่" : "ทุกเครื่องยกเว้นเครื่องนี้จะต้องเข้าสู่ระบบใหม่") }
    }

    private func row(_ d: AuthClient.Device) -> some View {
        HStack(spacing: 14) {
            IconTile(.screen)
            VStack(alignment: .leading, spacing: 3) {
                Text(d.name).font(.app(.body, .medium)).foregroundStyle(.ink)
                if d.isThis { Tag("เครื่องนี้", .sky) } else { Text(d.since).font(.app(.small)).foregroundStyle(.ink2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !d.isThis {
                ActionButton("ออก", style: .lineSmall) {
                    try await AuthClient.revoke(d)
                    Toast.show("ออกจากระบบเครื่องนั้นแล้ว")
                    await list.load()
                }
                .accessibilityLabel("ออกจากระบบ \(d.name)")
            }
        }
        .padding(.vertical, 12)
    }

    private func leave(_ what: Ask) async {
        do {
            try await AuthClient.revokeOthers()
            if what == .all { await Session.shared.signOut(); Router.shared.leave() } else { Toast.show("ออกจากระบบเครื่องอื่นแล้ว"); await list.load() }
        } catch { Problem.show(error) }
    }
}

/// The sign-in host shows devices and changes ways in only to someone who signed in within the last day.
/// Anyone else is asked to sign in again, and the list is read once more.
struct FreshSignIn<Value, Content: View>: View {
    let list: Loader<Value>
    @ViewBuilder var content: (Value) -> Content
    @State private var session = Session.shared
    init(_ list: Loader<Value>, @ViewBuilder content: @escaping (Value) -> Content) { self.list = list; self.content = content }

    var body: some View {
        Load(list, content: content) { Bone(height: 220, radius: Metrics.cardRadius) }
        if case .failed = list.phase {
            VStack(alignment: .leading, spacing: 10) {
                Text("หน้านี้เปิดได้เมื่อเพิ่งเข้าสู่ระบบภายใน 1 วัน ถ้าเข้ามานานกว่านั้น เข้าสู่ระบบอีกครั้งก่อน").font(.app(.small)).foregroundStyle(.n700)
                Button("เข้าสู่ระบบอีกครั้ง") { Router.shared.signIn { Task { await list.load() } } }.buttonStyle(.line)
            }
            .padding(.horizontal, 4)
        }
    }
}
