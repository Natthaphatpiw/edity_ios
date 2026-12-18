import SwiftUI

/// Every clip kept in Edity, and the links clients check drafts with. With an order, a tap on a clip goes straight to sending it.
struct VideosScreen: View {
    private enum Side { case clips, links }
    @State private var store = VideoStore.shared
    @State private var order: String?
    @State private var side: Side
    @State private var asking = false
    @State private var fromPhotos = false
    @State private var fromFiles = false
    @State private var leaving: CreatorVideo?
    /// the clip a client is to check
    @State private var checking: CreatorVideo?
    @State private var router = Router.shared

    init(orderId: String? = nil, links: Bool = false) { _order = State(initialValue: orderId); _side = State(initialValue: links ? .links : .clips) }

    var body: some View {
        Screen("คลังวิดีโอ", wide: true, refresh: { await store.reload() }) {
            if let order { forOrder(order).reading() }
            Load(store.plan) { StorageCard(plan: $0).reading() } skeleton: { Card { Bone(width: 120, height: 24); Bone(height: 10) }.reading() }
            Segmented([(.clips, title("คลิป", store.clips.total)), (.links, title("ลิงก์ตรวจงาน", store.links.total))], value: $side).reading()
            if side == .clips { clips } else { ReviewLinkList(store: store).reading() }
        } bottom: {
            if store.upload.busy || store.upload.error != nil { ClipJobNote(job: store.upload) }
            if !store.upload.busy { Button("อัปโหลดคลิป") { asking = true }.buttonStyle(.inkLarge) }
        }
        .confirmationDialog("อัปโหลดคลิปจากไหน", isPresented: $asking, titleVisibility: .visible) {
            Button("รูปภาพในเครื่อง") { fromPhotos = true }
            Button("ไฟล์") { fromFiles = true }
        }
        .mediaPicker($fromPhotos) { $0.first.map(store.send) }
        .background { Color.clear.mediaPicker($fromFiles, fromFiles: true) { $0.first.map(store.send) } }
        .deletesClip($leaving, store)
        .sheet(item: $checking) { ReviewLinkForm(video: $0, orderId: order) }
        .task { await store.links.load() }
    }

    private func title(_ name: String, _ n: Int) -> String { n > 0 ? "\(name) \(Fmt.number(Double(n)))" : name }

    private func forOrder(_ id: String) -> some View {
        Card(.sky, spacing: 2) {
            Text("กำลังส่งร่างให้งานที่รับไว้").font(.app(.body, .semibold)).foregroundStyle(.ink)
            Text("เลือกคลิปที่จะส่งให้ผู้จ้างตรวจ").font(.app(.small)).foregroundStyle(.n700)
            HStack { TextLink("ดูรายละเอียดงาน") { Router.shared.go(.order(id)) }; Spacer(); TextLink("ยกเลิก") { withAnimation(.move) { order = nil } } }.padding(.top, 6)
        }
    }

    @ViewBuilder private func commands(_ v: CreatorVideo) -> some View {
        Button("แก้ใน Editor", systemImage: "slider.horizontal.3") { Router.shared.cover = .editor(.video(v)) }
        Button("ส่งลิงก์ให้ลูกค้าตรวจ", systemImage: "link") { checking = v }
        Button("โชว์ในโปรไฟล์", systemImage: "star") { Router.shared.go(.portfolioWith(video: v.id)) }
        Button("ลบคลิปนี้", systemImage: "trash", role: .destructive) { leaving = v }
    }

    private var clips: some View {
        Load(store.clips) { _ in
            if store.items.isEmpty {
                Card { EmptyNote(.video, "ยังไม่มีคลิปในคลัง", "ตัดคลิปเสร็จแล้วกด “เก็บเข้าคลังวิดีโอ” หรืออัปโหลดคลิปที่มีอยู่แล้ว", button: "ตัดคลิปแรก") { Router.shared.openStudio(StudioStart(order: order)) } }.reading()
            } else {
                TileGrid(gap: 14) {
                    ForEach(store.items) { v in
                        ClipTile(video: v, dots: true) { Router.shared.go(order.map { .videoFor(v.id, order: $0) } ?? .video(v.id)) }
                            .overlay(alignment: .bottomTrailing) { Menu { commands(v) } label: { MoreDots() }.accessibilityLabel("ตัวเลือกของ \(v.title)") }
                            .contextMenu { commands(v) }
                            // between other tiles there is no room to pull one aside: the menu has the same commands
                            .swipes(router.wide ? [] : [SwipeAction("ลิงก์ตรวจงาน", "link") { checking = v }, SwipeAction("ลบ", "trash", .danger) { leaving = v }], tall: true)
                    }
                }
                .padding(.top, 2)
                MoreRows(store.clips)
            }
        } skeleton: {
            TileGrid(gap: 14) { ForEach(0..<4, id: \.self) { _ in Bone(height: 270, radius: 20) } }
        }
    }
}

/// what is used of the plan's space, and more of it when it runs out
private struct StorageCard: View {
    let plan: PlanState
    private var s: PlanStateStorage { plan.storage }
    private var used: Double { s.limitBytes > 0 ? min(1, s.usedBytes / s.limitBytes) : 0 }
    private var tight: Bool { plan.plan != .pro && (used > 0.7 || (s.maxVideos.map { $0 > 0 && s.videos >= $0 - 1 } ?? false)) }

    var body: some View {
        Card(spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(s.usedBytes > 0 ? Fmt.bytes(s.usedBytes) : "0 MB").font(.app(.title, .semibold)).foregroundStyle(.ink)
                Spacer()
                Text("จาก \(Fmt.bytes(s.limitBytes))").font(.app(.small)).foregroundStyle(.ink2)
            }
            .monospacedDigit()
            Meter(used)
            if let m = s.maxVideos, m > 0 { Text("เก็บแล้ว \(Int(s.videos)) จาก \(Int(m)) คลิป").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2) }
            if tight { TextLink("เพิ่มพื้นที่") { Router.shared.go(.hubPlan) } }
        }
    }
}

struct ClipTile: View {
    let video: CreatorVideo
    /// leaves room for a menu at the end of its words
    var dots = false
    let action: () -> Void
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        let big = type.isAccessibilitySize
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                ClipCover(video).frame(maxWidth: .infinity).aspectRatio(9 / 16, contentMode: .fit).background(.ink).clipShape(.rect(cornerRadius: 20, style: .continuous))
                    .overlay(alignment: .bottomTrailing) { if video.duration > 0 { Text(Fmt.clock(video.duration)).font(.app(.tiny, .medium)).monospacedDigit().foregroundStyle(.white).padding(.horizontal, 9).padding(.vertical, 3).background(.ink.opacity(0.75), in: .capsule).padding(10) } }
                    .tileCover(type).padding(.bottom, 6)
                Group {
                    Text(video.title).font(.app(.label, .medium)).foregroundStyle(.ink).lineLimit(big ? 3 : 1)
                    Text((video.variantLabel ?? "").isEmpty ? Fmt.thai(video.createdAt) : video.variantLabel!).font(.app(.small)).foregroundStyle(.ink2).lineLimit(big ? 2 : 1)
                }
                .padding(.trailing, dots ? 40 : 0)
            }
            .multilineTextAlignment(.leading)
        }
        .buttonStyle(Press())
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// asks before a clip goes for good; `then` runs once it is gone
    func deletesClip(_ clip: Binding<CreatorVideo?>, _ store: VideoStore, then: (() -> Void)? = nil) -> some View {
        sheet(item: clip) { v in
            AskPanel(title: "ลบคลิปนี้", text: "“\(v.title)” ลบไฟล์นี้ถาวร กู้คืนไม่ได้", yes: "ลบคลิป", no: "ไม่ลบ", hold: "กดค้างเพื่อลบคลิป") { try await store.delete(v); then?() }
        }
    }
}
