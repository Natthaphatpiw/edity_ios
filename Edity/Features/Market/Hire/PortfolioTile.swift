import SwiftUI

/// One piece of work: a clip that plays when the creator keeps the file with Edity, else a cover and the way to the post.
struct PortfolioTile: View {
    let item: PortfolioItem
    @State private var playing: PlayClip?
    @Environment(\.openURL) private var openURL

    var body: some View {
        let clip = PlayClip(item.videoUrl), post = safeLink(item.url)
        VStack(alignment: .leading, spacing: 3) {
            Button { if let clip { playing = clip } else if let post { openURL(post) } } label: {
                ZStack {
                    Color.n100
                    if item.thumb.isEmpty { PlatformMark(item.platform, 28).opacity(0.5) } else { Picture(item.thumb) }
                    if clip != nil { Image(systemName: "play.fill").font(.system(size: 17)).foregroundStyle(.ink).frame(width: 48, height: 48).background(.white.opacity(0.92), in: .circle).lift() }
                }
                .aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous))
            }
            .buttonStyle(Press()).disabled(clip == nil && post == nil)
            .accessibilityLabel(clip != nil ? "เล่นคลิป \(item.title)" : post != nil ? "เปิดโพสต์ \(item.title)" : item.title)
            .padding(.bottom, 4)
            Text(item.title).font(.app(.small, .medium)).foregroundStyle(.ink).lineLimit(2)
            HStack(spacing: 5) { PlatformMark(item.platform, 13); Text(item.views > 0 ? "\(Fmt.count(item.views)) ครั้ง" : Labels.platforms[item.platform]).lineLimit(1) }.font(.app(.tiny)).monospacedDigit().foregroundStyle(.ink2)
            if let b = item.brand, !b.isEmpty { Text(b).font(.app(.tiny)).foregroundStyle(.ink2).lineLimit(1) }
            if let post, clip != nil { Link("ดูโพสต์จริง", destination: post).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch) }
        }
        .plays($playing)
    }
}

/// pieces of work in a row that scrolls sideways out to the edge of the card
struct PortfolioStrip: View {
    let items: [PortfolioItem]
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .top, spacing: 12) { ForEach(Array(items.enumerated()), id: \.offset) { _, p in PortfolioTile(item: p).frame(width: 132) } }.padding(.horizontal, Metrics.cardPadding)
        }
        .padding(.horizontal, -Metrics.cardPadding)
    }
}
