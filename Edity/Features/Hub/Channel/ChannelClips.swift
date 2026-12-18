import SwiftUI

/// The newest clips with their numbers, and which of them people took part in most.
struct ChannelClips: View {
    let clips: [ChannelClip]
    /// the numbers are typed in, so they can be changed
    let typed: Bool
    let add: () -> Void
    let edit: (ChannelClip) -> Void
    let delete: (ChannelClip) -> Void
    @State private var by = ChannelNumbers.Order.new
    @State private var all = false
    private static let first = 10

    var body: some View {
        Card(spacing: 14) {
            CardHead("คลิป", sub: ChannelNumbers.average(clips), more: "เพิ่มคลิป", action: typed && !clips.isEmpty ? add : nil)
            if clips.isEmpty {
                if typed { EmptyNote(.video, "ยังไม่มีคลิป", "วางลิงก์คลิปและใส่ยอดดู แล้วเทียบกันได้ว่าคลิปไหนคนดูมีส่วนร่วมมากที่สุด", button: "เพิ่มคลิปแรก", action: add) }
                else { Text("ช่องนี้ยังไม่มีคลิปสาธารณะ").font(.app(.small)).foregroundStyle(.ink2) }
            } else {
                if clips.count > 2 { Segmented(ChannelNumbers.Order.allCases.map { ($0, $0.title) }, value: $by) }
                let list = ChannelNumbers.sorted(clips, by), shown = all ? list : Array(list.prefix(Self.first))
                VStack(spacing: 0) {
                    ForEach(shown) { c in
                        if c.id != shown.first?.id { Hairline() }
                        row(c)
                    }
                }
                if list.count > shown.count { Button("ดูอีก \(list.count - shown.count) คลิป") { withAnimation(.move) { all = true } }.buttonStyle(.line) }
                Hairline()
                Text("มีส่วนร่วม คือถูกใจ ความเห็น และแชร์รวมกัน ต่อยอดดู 100 ครั้ง").font(.app(.small)).foregroundStyle(.ink2)
            }
        }
    }

    private func row(_ c: ChannelClip) -> some View {
        HStack(spacing: 12) {
            let face = HStack(alignment: .top, spacing: 12) {
                ChannelCover(address: c.thumb)
                VStack(alignment: .leading, spacing: 3) {
                    Text(c.title).font(.app(.body, .medium)).foregroundStyle(.ink).lineLimit(2)
                    FactLine("ดู \(Fmt.count(c.views))", "ถูกใจ \(Fmt.count(c.likes))", "ความเห็น \(Fmt.count(c.comments))", "แชร์ \(Fmt.count(c.shares))", c.postedAt.map { Fmt.thai($0) })
                    if let e = c.engagementPct { Text("มีส่วนร่วม \(e.formatted(.number.precision(.fractionLength(0...2)).locale(Locale(identifier: "en_US"))))%").font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.ink) }
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
            }
            .contentShape(.rect)
            if let u = URL(string: c.url) { Link(destination: u) { face }.accessibilityHint("เปิดใน TikTok") } else { face }
            if typed {
                Menu {
                    Button("แก้ตัวเลข", systemImage: "pencil") { edit(c) }
                    Button("ลบคลิปนี้", systemImage: "trash", role: .destructive) { delete(c) }
                } label: { MoreDots() }
                    .accessibilityLabel("ตัวเลือกของ \(c.title)")
            }
        }
        .padding(.vertical, 12)
    }
}

/// TikTok's cover works for a few hours; after that, and for a clip that was typed in, TikTok's mark
private struct ChannelCover: View {
    let address: String?
    @State private var image: UIImage?
    var body: some View {
        Color.n100.overlay { if let image { Image(uiImage: image).resizable().scaledToFill() } else { PlatformMark(.tiktok, 18) } }
            .frame(width: 48, height: 64).clipShape(.rect(cornerRadius: 12, style: .continuous)).accessibilityHidden(true)
            .task(id: address) { image = if let address, !address.isEmpty { await Pictures.shared.load(address) } else { nil } }
    }
}
