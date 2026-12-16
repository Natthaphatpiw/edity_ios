import SwiftUI

/// One style of another creator: how clips look with it, and the way to have it.
struct PackSheet: View {
    @State var pack: StylePack
    let shelf: StyleShelf
    @State private var session = Session.shared
    @State private var config = AppConfig.shared
    @State private var clip: PlayClip?
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Panel(pack.title, pack.description.isEmpty ? nil : pack.description) {
            PackSamples(pack: pack) { clip = PlayClip($0) }.aspectRatio((pack.sampleBefore ?? "").isEmpty || (pack.sampleAfter ?? "").isEmpty ? 9 / 16 : 9 / 8, contentMode: .fit).frame(maxHeight: 400).clipShape(.rect(cornerRadius: 22, style: .continuous)).frame(maxWidth: .infinity)
            if let s = pack.summary, !s.isEmpty, !(pack.sampleAfter ?? "").isEmpty { Text(plainWords(s)).font(.app(.small)).foregroundStyle(.ink2) }
            if let d = pack.dna { Flow(spacing: 6) { ForEach(d.highlights, id: \.self) { Tag($0) } } }
            VStack(spacing: 0) {
                HStack { Text("โดย").foregroundStyle(.ink2); Spacer(); if pack.authorHandle.isEmpty { Text(pack.authorName).foregroundStyle(.ink) } else { TextLink("@\(pack.authorHandle)") { leave { Router.shared.go(.creator(pack.authorHandle)) } } } }.font(.app(.label)).padding(.vertical, 9)
                if pack.sales > 0 { Pair("ใช้แล้ว", "\(Fmt.count(pack.sales)) คน") }
            }
            action
        }
        .plays($clip)
    }

    @ViewBuilder private var action: some View {
        if pack.owned == true { Button("ใช้ในสตูดิโอ") { leave { Task { await StyleShelf.use(pack) } } }.buttonStyle(.inkLarge) }
        else if !session.signedIn { Button("เข้าสู่ระบบเพื่อรับสไตล์") { leave { Router.shared.signIn { Task { await shelf.load() } } } }.buttonStyle(.inkLarge) }
        else if pack.price <= 0 { ActionButton("เก็บฟรี", busy: "กำลังเก็บ", style: .inkLarge) { try await shelf.claim(pack); if let p = shelf.list.value?.items.first(where: { $0.id == pack.id }) { pack = p } else { dismiss() } } }
        else if config.digitalSales {
            VStack(spacing: 8) {
                Button("ซื้อ \(Fmt.baht(pack.price))") { leave { Router.shared.sheet = .checkout(.stylePack, itemId: pack.id) } }.buttonStyle(.inkLarge)
                Text("จ่ายครั้งเดียว เก็บไว้ในบัญชีตลอด").font(.app(.small)).foregroundStyle(.ink2)
            }
        }
    }

    /// what comes next cannot open over a sheet
    private func leave(_ then: @escaping () -> Void) { dismiss(); Task { try? await Task.sleep(for: .milliseconds(400)); then() } }
}
