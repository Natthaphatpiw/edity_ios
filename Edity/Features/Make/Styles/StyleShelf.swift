import Observation
import SwiftUI

/// Editing styles by other creators, and the ones this person shares.
@MainActor @Observable
final class StyleShelf {
    struct Mine: Decodable { var made: [StylePack] = []; var bought: [StylePack]?; var earningsNetThb: Double? }
    /// other people's; without sales, only those that cost nothing or are bought already
    let list = Pages<Paged<StylePack>>("/v1/style-packs", StyleShelf.query)
    static var query: [String: String?] { ["others": "1", "usable": AppConfig.shared.digitalSales ? nil : "1"] }
    private(set) var mine = Mine()

    func load() async { list.ask(Self.query); async let a: Void = list.load(); async let b: Void = loadMine(); _ = await (a, b) }
    func loadMine() async { mine = Session.shared.signedIn ? (try? await API.get("/v1/style-packs/mine")) ?? mine : Mine() }

    static let price = 99.0...299.0
    /// what the author keeps of a sale
    static let share = 75

    func claim(_ p: StylePack) async throws {
        try await API.tell("POST", "/v1/style-packs/\(p.id)/claim")
        Haptic.done()
        Toast.show("เก็บไว้ในสไตล์ของฉันแล้ว")
        await load()
        await CutDesk.shared.loadMemory()
    }

    /// the copy of the pack among the person's own styles goes onto the desk
    static func use(_ p: StylePack) async {
        await CutDesk.shared.loadMemory()
        guard let s = CutDesk.shared.memory?.styles.first(where: { $0.packId == p.id }) else { Router.shared.openStudio(StudioStart()); return }
        Router.shared.openStudio(StudioStart(mode: .reference, style: s))
    }
}

/// The style half of the template shop.
struct StylePacksPart: View {
    let shelf: StyleShelf
    @State private var config = AppConfig.shared
    @State private var session = Session.shared
    @State private var shown: StylePack?
    @State private var editing: Editing?
    private enum Editing: Identifiable { case new, pack(StylePack); var id: String { if case .pack(let p) = self { p.id } else { "new" } }; var pack: StylePack? { if case .pack(let p) = self { p } else { nil } } }

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.gap) { content }
            .task(id: session.user?.id) { await shelf.loadMine() }
            .sheet(item: $shown) { p in PackSheet(pack: p, shelf: shelf).inSheet() }
            .sheet(item: $editing) { e in PackForm(pack: e.pack) { await shelf.load() }.inSheet() }
            .onPaid(.stylePack) { await shelf.load(); await CutDesk.shared.loadMemory() }
    }

    @ViewBuilder private var content: some View {
        Text("เก็บสไตล์ของครีเอเตอร์คนอื่นไว้ในบัญชี แล้วให้ Edity ตัดคลิปของคุณตามสไตล์นั้น").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4).reading()
        if session.signedIn { Card(padding: 0) { Row(.sliders, "สไตล์ของฉัน", sub: "สไตล์ที่ Edity อ่านจากคลิปและที่เก็บมา") { Router.shared.go(.myStyles) }.padding(.horizontal, Metrics.cardPadding).padding(.vertical, 4) }.reading() }
        Load(shelf.list) { page in
            if page.items.isEmpty { EmptyNote(.filter, "ยังไม่มีสไตล์ให้เลือก", "สไตล์ที่ครีเอเตอร์คนอื่นแบ่งปันจะขึ้นที่นี่ ระหว่างนี้ให้ Edity เรียนสไตล์จากคลิปของคุณเองได้ในสตูดิโอ", button: "ตัดตามต้นแบบ") { Router.shared.openStudio(StudioStart(mode: .reference)) } }
            else { HowMany(shelf.list.total, "สไตล์"); columns { ForEach(page.items) { p in PackTile(pack: p) { shown = p } } }; MoreRows(shelf.list, taps: true) }
        } skeleton: { columns { ForEach(0..<4, id: \.self) { _ in Bone().aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous)) } } }
        if session.signedIn { mine.reading() }
    }
    private func columns(@ViewBuilder _ content: () -> some View) -> some View { TileGrid(content: content) }

    private var mine: some View {
        Card {
            let made = shelf.mine.made, earned = shelf.mine.earningsNetThb ?? 0
            CardHead("สไตล์ที่ฉันแบ่งปัน", sub: !config.digitalSales ? nil : made.isEmpty ? "แจกฟรี หรือขาย \(Int(StyleShelf.price.lowerBound)) ถึง \(Int(StyleShelf.price.upperBound)) บาท ได้รับ \(StyleShelf.share)% ของทุกยอดขาย" : earned > 0 ? "ได้รับจากการขายแล้ว \(Fmt.baht(earned))" : nil)
            if !made.isEmpty {
                Rows(made) { p in
                    // what the team took down cannot be changed any more
                    if p.removed { VStack(alignment: .leading, spacing: 0) { row(p); RemovedNote(.stylePack).padding(.bottom, 10) } }
                    else { Button { editing = .pack(p) } label: { row(p) }.buttonStyle(RowPress()) }
                }
            }
            Button(config.digitalSales ? "แบ่งปันหรือขายสไตล์" : "แบ่งปันสไตล์") { editing = .new }.buttonStyle(.line)
        }
    }

    private func row(_ p: StylePack) -> some View {
        Beside(spacing: 14) {
            Group { if let s = p.sampleAfter, !s.isEmpty { SampleFace(address: s) } else { Duo(.filter, 24) } }.frame(width: 44, height: 60).opacity(p.removed ? 0.6 : 1).background(.n100).clipShape(.rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(p.title).font(.app(.body, .medium)).foregroundStyle(p.removed ? .ink2 : .ink).lineLimit(2)
                Text("\(p.price > 0 ? Fmt.baht(p.price) : "ฟรี") มีคนใช้ \(Fmt.count(p.sales)) คน").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2)
                if !p.removed, p.status == "draft" { Tag("ปิดการขายอยู่") }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if !p.removed { Text("แก้ไข").font(.app(.small, .medium)).foregroundStyle(.skyDeep) }
        }
        .multilineTextAlignment(.leading).padding(.vertical, 10).contentShape(.rect)
    }
}

/// a sample of a style: a clip's first moments or a picture
struct SampleFace: View {
    let address: String
    static func isClip(_ a: String) -> Bool { a.firstMatch(of: /(?i)\.(mp4|mov|webm|m4v)(\?|$)/) != nil }
    var body: some View { if Self.isClip(address) { ClipCover(CreatorVideo(id: "sample:\(address)", url: address)) } else { Picture(address) } }
}

private struct PackTile: View {
    let pack: StylePack
    let open: () -> Void
    @State private var session = Session.shared
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        let big = type.isAccessibilitySize
        VStack(alignment: .leading, spacing: 3) {
            Button(action: open) { PackSamples(pack: pack).aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous)).tileCover(type) }
                .buttonStyle(Press()).padding(.bottom, 5)
                .accessibilityElement(children: .ignore).accessibilityLabel("\(pack.title) โดย \(pack.authorName) \(pack.price > 0 ? Fmt.baht(pack.price) : "ฟรี")").accessibilityAddTraits(.isButton)
            HStack(spacing: 4) {
                Text(pack.title).font(.app(.label, .medium)).foregroundStyle(.ink).lineLimit(big ? 3 : 1).frame(maxWidth: .infinity, alignment: .leading).accessibilityHidden(true)
                // the dots reach to the edge of the tile, and the line stays as low as its words
                if !pack.removed, pack.authorId != session.user?.id { SafetyMenu(what: .init(target: .stylePack, id: pack.id, name: pack.title), label: "รายงาน Style Pack นี้", look: .plain).padding(.vertical, -11).padding(.trailing, -10) }
            }
            Beside(spacing: 6) {
                Text(pack.authorHandle.isEmpty ? pack.authorName : "@\(pack.authorHandle)").lineLimit(big ? 2 : 1)
                if !big { Spacer(minLength: 0) }
                Text(pack.owned == true ? "มีแล้ว" : pack.price > 0 ? Fmt.baht(pack.price) : "ฟรี").foregroundStyle(pack.price > 0 && pack.owned != true ? .ink : .ink2).fixedSize()
            }
            .font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).accessibilityHidden(true)
        }
        .multilineTextAlignment(.leading).contentShape(.rect).onTapGesture(perform: open)
    }
}

/// after the style, beside what the clip was before it
struct PackSamples: View {
    let pack: StylePack
    var play: ((String) -> Void)?
    var body: some View {
        let after = pack.sampleAfter ?? "", before = pack.sampleBefore ?? ""
        HStack(spacing: 2) {
            if after.isEmpty {
                VStack(spacing: 12) { Duo(.filter, 34); Text(pack.summary.flatMap { $0.isEmpty ? nil : $0 } ?? "ยังไม่มีคลิปตัวอย่าง").font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center) }.padding(16).frame(maxWidth: .infinity, maxHeight: .infinity).background(.white)
            } else {
                if !before.isEmpty { face(before, "ก่อน") }
                face(after, before.isEmpty ? nil : "หลัง")
            }
        }
    }
    @ViewBuilder private func face(_ a: String, _ name: String?) -> some View {
        let one = SampleFace(address: a).frame(maxWidth: .infinity, maxHeight: .infinity).background(.ink).clipped()
            .overlay(alignment: .bottomLeading) { if let name { Text(name).font(.app(.tiny)).foregroundStyle(.white).padding(.horizontal, 10).padding(.vertical, 3).background(.ink.opacity(0.75), in: .capsule).padding(8) } }
        if let play, SampleFace.isClip(a) {
            Button { play(a) } label: { one.overlay { Image(systemName: "play.fill").font(.system(size: 20)).foregroundStyle(.ink).frame(width: 56, height: 56).background(.white, in: .circle).lift() } }.buttonStyle(Press()).accessibilityLabel("เล่นคลิปตัวอย่าง \(name ?? "")")
        } else { one }
    }
}
