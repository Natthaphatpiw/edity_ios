import SwiftUI

/// The pieces an employer opens first, in the order the creator wants them seen. The whole list goes back each time: it is short, and the order is part of it.
struct PortfolioScreen: View {
    static let most = 12
    /// a clip of the library on its way in: the form opens with it
    var videoId: String?
    @State private var profile = Loader<HubProfile> { try await API.get("/v1/hub/profile") }
    @State private var draft: PortfolioDraft?
    @State private var sorting = false
    @State private var given = false

    private var items: [PortfolioItem] { profile.value?.creator?.portfolio ?? [] }

    var body: some View {
        Screen("ผลงานที่โชว์", refresh: { await Undo.shared.settle(); await profile.load() }) {
            Load(profile) { _ in
                if items.isEmpty {
                    Card {
                        EmptyNote(.star, "ยังไม่มีผลงานในโปรไฟล์", "แปะลิงก์คลิปที่เคยลงได้เลย ใส่ 3 ถึง 6 ชิ้นก็พอ", button: "เพิ่มผลงานแรก") { draft = PortfolioDraft() }
                        Hairline()
                        Text("ยังไม่เคยรับงาน? หยิบของที่ใช้จริงมาถ่าย 30 วินาที แล้วให้ Edity ตัดเป็นคลิปโชว์ฝีมือ เก็บเข้าคลังวิดีโอแล้วนำมาโชว์ที่นี่").font(.app(.small)).foregroundStyle(.ink2)
                        TextLink("ให้ Edity ตัดคลิป") { Router.shared.openStudio(.init()) }
                    }
                } else { list }
            }
        } trailing: {
            if items.count > 1 { RoundButton("arrow.up.arrow.down", "จัดลำดับผลงาน") { sorting = true } }
        } bottom: {
            if !items.isEmpty, items.count < Self.most { Button("เพิ่มผลงาน") { draft = PortfolioDraft() }.buttonStyle(.inkLarge) }
        }
        .sheet(item: $draft) { PortfolioForm(draft: $0) { piece in try await save([piece] + items) } }
        .sheet(isPresented: $sorting) { PortfolioOrder(items: items) { try await save($0) } }
        .task { await bring() }
        .settlesUndo()
    }

    private var list: some View {
        Card(spacing: 4) {
            CardHead("ในโปรไฟล์ตอนนี้ \(items.count)/\(Self.most)", sub: "ใส่ชิ้นที่ใกล้กับงานที่อยากได้ที่สุดไว้บนสุด")
            ForEach(Array(items.enumerated()), id: \.offset) { i, it in
                if i > 0 { Hairline() }
                HStack(alignment: .center, spacing: 14) {
                    PieceCover(item: it).frame(width: 60, height: 106)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(it.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(3)
                        HStack(spacing: 6) { PlatformMark(it.platform, 16); Text(Labels.platforms[it.platform]).font(.app(.small)).foregroundStyle(.ink2) }
                        FactLine(it.brand, it.views > 0 ? "\(Fmt.count(it.views)) ครั้ง" : nil, (it.videoUrl ?? "").isEmpty ? nil : "เล่นได้ในโปรไฟล์")
                        if let u = it.url.flatMap(URL.init(string:)) { Link("ลิงก์โพสต์", destination: u).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Menu {
                        if i > 0 { Button("ย้ายไปบนสุด", systemImage: "arrow.up.to.line") { move(i, to: 0) }; Button("เลื่อนขึ้น", systemImage: "arrow.up") { move(i, to: i - 1) } }
                        if i < items.count - 1 { Button("เลื่อนลง", systemImage: "arrow.down") { move(i, to: i + 1) } }
                        Button("เอาออกจากโปรไฟล์", systemImage: "trash", role: .destructive) { takeOut(i) }
                    } label: { MoreDots() }
                        .accessibilityLabel("ตัวเลือกของ \(it.title)")
                }
                .padding(.vertical, 10)
            }
        }
    }

    private func move(_ i: Int, to j: Int) { var l = items; l.insert(l.remove(at: i), at: j); keep(l) }

    /// Gone from the page at once, from the profile when "เลิกทำ" is over. The whole list is what is sent, so any other change
    /// in between has taken it out already, and bringing it back sends the list once more.
    private func takeOut(_ i: Int) {
        let piece = items[i], page = profile
        func put(_ edit: (inout [PortfolioItem]) -> Void) { guard var p = page.value, p.creator != nil else { return }; edit(&p.creator!.portfolio); withAnimation(.move) { page.set(p) } }
        Undo.shared.offer("เอา “\(piece.title)” ออกจากโปรไฟล์แล้ว") {
            put { $0.insert(piece, at: min(i, $0.count)) }
            keep(page.value?.creator?.portfolio ?? [])
        } send: {
            do { page.set(try await API.send("PUT", "/v1/hub/portfolio", ["items": page.value?.creator?.portfolio ?? []])) } catch {
                put { $0.insert(piece, at: min(i, $0.count)) }
                Problem.show(error)
            }
        }
        put { $0.remove(at: i) }
    }

    /// shows the change at once and takes it back if the server refuses
    private func keep(_ next: [PortfolioItem]) {
        guard let old = profile.value else { return }
        var now = old
        now.creator?.portfolio = next
        withAnimation(.move) { profile.set(now) }
        Task { do { try await save(next) } catch { profile.set(old); Problem.show(error) } }
    }
    private func save(_ next: [PortfolioItem]) async throws {
        // a piece on its way out sends the whole list too, and would overtake this one
        await Undo.shared.settle()
        let p: HubProfile = try await API.send("PUT", "/v1/hub/portfolio", ["items": next])
        withAnimation(.move) { profile.set(p) }
        Haptic.done()
    }

    private func bring() async {
        guard let videoId, !given else { return }
        given = true
        if profile.value == nil { await profile.load() }
        guard profile.value != nil, let v = try? await VideoStore.shared.read(videoId), items.count < Self.most, !items.contains(where: { $0.videoUrl == v.url }) else { return }
        draft = PortfolioDraft(v)
    }
}

/// the picture of a piece, or the mark of its channel
struct PieceCover: View {
    let item: PortfolioItem
    var body: some View {
        ZStack { Color.n100; if item.thumb.isEmpty { PlatformMark(item.platform, 24) } else { Picture(item.thumb) } }.clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
    }
}

/// The same pieces as a plain list to drag into order.
private struct PortfolioOrder: View {
    @State var items: [PortfolioItem]
    let save: ([PortfolioItem]) async throws -> Void
    @State private var busy = false
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(items.enumerated()), id: \.element) { _, it in
                    HStack(spacing: 12) { PieceCover(item: it).frame(width: 34, height: 60); Text(it.title).font(.app(.body)).foregroundStyle(.ink).lineLimit(2) }
                }
                .onMove { items.move(fromOffsets: $0, toOffset: $1); Haptic.pick() }
                .onDelete { items.remove(atOffsets: $0) }
            }
            .environment(\.editMode, .constant(.active))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) { Text("จัดลำดับผลงาน").font(.app(.lead, .semibold)).accessibilityAddTraits(.isHeader) }
                ToolbarItem(placement: .cancellationAction) { Button("ยกเลิก") { dismiss() }.font(.app(.body)) }
                ToolbarItem(placement: .confirmationAction) { Button("บันทึก") { busy = true; Task { defer { busy = false }; do { try await save(items); dismiss() } catch { Problem.show(error) } } }.font(.app(.body, .semibold)).disabled(busy) }
            }
        }
        .tint(.ink).inSheet().presentationDragIndicator(.visible).presentationCornerRadius(32)
    }
}
