import SwiftUI

/// One clip of the library: watch it, then choose the one thing to do with it next.
struct VideoScreen: View {
    private enum Tool: Identifiable { case review, openings, lemon8; var id: Self { self } }
    let orderId: String?
    @Environment(\.dynamicTypeSize) private var type
    @State private var store = VideoStore.shared
    @State private var clip: Loader<CreatorVideo>
    @State private var links: Pages<Paged<ReviewLink>>
    /// the clip it was made from and every version made from that, wherever they are in the library
    @State private var kin = Loader<[CreatorVideo]> { [] }
    @State private var profile = Loader<HubProfile> { try await API.get("/v1/hub/profile") }
    @State private var job = ClipJob()
    @State private var tool: Tool?
    /// opened for an order: the form for sending it comes up by itself, once
    @State private var offered = false
    @State private var renaming = false
    @State private var leaving: CreatorVideo?
    @State private var sharing: ShareThing?

    init(id: String, orderId: String? = nil) {
        self.orderId = orderId
        _clip = State(initialValue: Loader { try await VideoStore.shared.read(id) })
        _links = State(initialValue: VideoStore.shared.links(of: id))
    }

    var body: some View {
        Screen(clip.value?.title ?? "คลิป", refresh: { await clip.load(); await store.reload(); await links.load(); await kin.load() }) {
            Load(clip) { v in content(v).onAppear { if orderId != nil, !offered { offered = true; tool = .review } } } skeleton: { Bone(height: 400, radius: 24); Card { RowSkeleton(rows: 3) } }
        } trailing: {
            if let v = clip.value { menu(v) }
        } bottom: {
            if clip.value != nil {
                ClipJobNote(job: job)
                if !job.busy { Button(orderId == nil ? "ส่งลิงก์ให้ลูกค้าตรวจ" : "ส่งร่างให้ผู้จ้างตรวจ") { tool = .review }.buttonStyle(.inkLarge) }
            }
        }
        .task {
            async let a: Void = links.load(); async let b: Void = profile.load()
            _ = await (a, b)
        }
        .task(id: clip.value?.parentVideoId ?? clip.value?.id) {
            guard let v = clip.value else { return }
            let root = v.parentVideoId ?? v.id
            kin.fetch = { try await Pages<Paged<CreatorVideo>>("/v1/hub/videos", ["family": root]).all() }
            await kin.load()
        }
        .sheet(item: $tool, onDismiss: { Task { await clip.load(); await kin.load() } }) { t in
            if let v = clip.value {
                switch t {
                case .review: ReviewLinkForm(video: v, orderId: orderId)
                case .openings: OpeningsSheet(video: v)
                case .lemon8: Lemon8Sheet(video: v)
                }
            }
        }
        .sheet(isPresented: $renaming) { if let v = clip.value { RenamePanel(title: v.title) { name in try await store.rename(v, to: name); await clip.load() } } }
        .deletesClip($leaving, store) { Router.shared.back(); Toast.show("ลบคลิปแล้ว") }
        .shares($sharing)
        .onDisappear { if job.busy { job.cancel() } }
    }

    @ViewBuilder private func content(_ v: CreatorVideo) -> some View {
        VStack(spacing: 12) {
            ClipPlayer(video: v)
            FactLine(v.variantLabel, "\(Int(v.duration.rounded())) วินาที", Fmt.bytes(v.bytes), Fmt.thai(v.createdAt)).frame(maxWidth: .infinity)
        }
        HStack(spacing: 8) {
            Button("แก้ใน Editor") { Router.shared.cover = .editor(.video(v)) }.frame(maxWidth: .infinity)
            Button("บันทึกลงเครื่อง") { save(v) }.frame(maxWidth: .infinity)
        }
        .buttonStyle(.line).disabled(job.busy)
        Card(spacing: 0) {
            Row(.layers, "ทำ 3 แบบเปิดไว้ยิงแอด", sub: "เปลี่ยนช่วงเปิด เนื้อคลิปเดิม ได้ 3 คลิปเต็ม" + under(OpeningsSheet.credits), action: { tool = .openings }) { price(OpeningsSheet.credits) }
            if v.aspectRatio != "3:4" { Hairline(); Row(.resize, "ทำเวอร์ชัน Lemon8", sub: "คลิป 3:4 รูปปก และแคปชัน" + under(Lemon8Sheet.credits), action: { tool = .lemon8 }) { price(Lemon8Sheet.credits) } }
            Hairline()
            if (profile.value?.creator?.portfolio ?? []).contains(where: { $0.videoUrl == v.url }) { Row(.star, "โชว์ในโปรไฟล์อยู่", sub: "นายจ้างกดเล่นได้ในหน้าโปรไฟล์", action: { Router.shared.go(.portfolio) }) }
            else { Row(.star, "โชว์ในโปรไฟล์", sub: "นายจ้างกดเล่นได้ในหน้าโปรไฟล์", action: { Router.shared.go(.portfolioWith(video: v.id)) }) }
        }
        if !links.items.isEmpty { Card { CardHead("ลิงก์ตรวจงาน \(Fmt.number(Double(links.total)))"); Rows(links.items) { ReviewLinkRow(link: $0, store: store) }; MoreRows(links, taps: true) } }
        let kin = family(v)
        if !kin.isEmpty {
            Card {
                CardHead("คลิปที่มาจากต้นฉบับเดียวกัน")
                Rows(kin) { k in
                    Row(k.id == v.parentVideoId ? "ต้นฉบับ: \(k.title)" : (k.variantLabel ?? "").isEmpty ? k.title : k.variantLabel!, sub: Fmt.clock(k.duration), action: { Router.shared.go(.video(k.id)) }, media: {
                        ClipCover(k).frame(width: 40, height: 64).background(.ink).clipShape(.rect(cornerRadius: 10, style: .continuous))
                    })
                }
            }
        }
    }

    /// at the right end, or in the line below the name once the type leaves no room there
    @ViewBuilder private func price(_ n: Int) -> some View { if !type.isAccessibilitySize { Text("\(n) เครดิต").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).fixedSize() } }
    private func under(_ n: Int) -> String { type.isAccessibilitySize ? " ใช้ \(n) เครดิต" : "" }

    /// the clip this one was made from, and the others made from the same
    private func family(_ v: CreatorVideo) -> [CreatorVideo] {
        let root = v.parentVideoId ?? v.id, all = kin.value ?? []
        return all.filter { $0.id == v.parentVideoId } + all.filter { $0.id != v.id && $0.parentVideoId == root }
    }

    private func menu(_ v: CreatorVideo) -> some View {
        Menu {
            Button("แชร์ไฟล์คลิป", systemImage: "square.and.arrow.up") { share(v) }.disabled(job.busy)
            Button("เปลี่ยนชื่อ", systemImage: "pencil") { renaming = true }
            Button("ลบคลิปนี้", systemImage: "trash", role: .destructive) { leaving = v }.disabled(job.busy)
        } label: { RoundFace(symbol: "ellipsis") }
        .accessibilityLabel("ตัวเลือกของคลิป")
    }

    private func save(_ v: CreatorVideo) {
        job.run("กำลังโหลดคลิป") { step in
            let f = try await ClipLibrary.file(v) { step("กำลังโหลดคลิป", $0 * 0.95) }
            defer { try? FileManager.default.removeItem(at: f.deletingLastPathComponent()) }
            try await ClipLibrary.toPhotos(f)
            Toast.show("บันทึกลงรูปภาพแล้ว")
        }
    }
    private func share(_ v: CreatorVideo) { job.run("กำลังโหลดคลิป") { step in sharing = ShareThing(try await ClipLibrary.file(v) { step("กำลังโหลดคลิป", $0) }) } }
}

private struct RenamePanel: View {
    @State var title: String
    let save: (String) async throws -> Void
    @State private var bad: String?
    @Environment(\.dismiss) private var dismiss
    private var clean: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    var body: some View {
        Panel("เปลี่ยนชื่อคลิป") {
            TextInput("ชื่อคลิป", text: $title, error: bad, limit: 100)
            ActionButton("บันทึก", busy: "กำลังบันทึกชื่อ") { do { try await save(clean); dismiss() } catch { bad = error.thai } }.disabled(clean.isEmpty)
        }
    }
}
