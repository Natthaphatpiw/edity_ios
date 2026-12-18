import SwiftUI

/// vertical clips, the first one large when the creator chose that layout
struct KitClips: View {
    let clips: [PortfolioItem]
    let big: Bool
    let use: KitPage.Use
    let count: (String, String?) -> Void
    @State private var playing: PlayClip?
    @Environment(\.kitTheme) private var theme
    @Environment(\.openURL) private var openURL

    var body: some View {
        let lead = big && use != .paper, rest = Array(clips.enumerated().dropFirst(lead ? 1 : 0))
        VStack(spacing: 18) {
            if lead, let first = clips.first { tile(first, size: 48) }
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: use == .paper ? 6 : rest.count == 3 ? 3 : 2), alignment: .leading, spacing: 18) { ForEach(rest, id: \.offset) { _, c in tile(c, size: 44) } }
        }
        .plays($playing)
    }

    private func tile(_ c: PortfolioItem, size: CGFloat) -> some View {
        let clip = PlayClip(c.videoUrl), post = safeLink(c.url), opens = use == .live && (clip != nil || post != nil)
        return VStack(alignment: .leading, spacing: 2) {
            Button {
                if let id = c.id { count("clip", id) }
                if let clip { playing = clip } else if let post { openURL(post) }
            } label: {
                ZStack {
                    Color.n800
                    if c.thumb.isEmpty { Text(c.title).font(.app(.label, .medium)).foregroundStyle(.white).multilineTextAlignment(.center).lineLimit(4).padding(12) } else { Picture(c.thumb) }
                    if use != .paper, clip != nil || post != nil { Image(systemName: clip != nil ? "play.fill" : "arrow.up.right").font(.system(size: 17, weight: .semibold)).foregroundStyle(.white).frame(width: size, height: size).background(Color.ink.opacity(0.7), in: .circle) }
                }
                .aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 16, style: .continuous))
            }
            .buttonStyle(Press()).allowsHitTesting(opens).accessibilityLabel(clip != nil ? "เล่นคลิป \(c.title)" : post != nil ? "เปิดโพสต์ \(c.title)" : c.title)
            .padding(.bottom, 5)
            Text(c.title).font(.app(.small, .medium)).lineLimit(2)
            Text(Labels.platforms[c.platform] + (c.views > 0 ? " \(Fmt.count(c.views)) วิว" : "")).font(.app(.tiny)).monospacedDigit().foregroundStyle(theme.soft)
            if let b = c.brand, !b.isEmpty { Text(b).font(.app(.tiny)).foregroundStyle(theme.soft).lineLimit(1) }
        }
    }
}

/// what can be hired: prices at a glance, the packages when opened (always open on paper)
struct KitRates: View {
    let services: [ServiceCard]
    let demo: Bool
    let use: KitPage.Use
    let count: (String, String?) -> Void
    @State private var open: String?
    @Environment(\.kitTheme) private var theme

    init(services: [ServiceCard], demo: Bool, use: KitPage.Use, count: @escaping (String, String?) -> Void) {
        self.services = services; self.demo = demo; self.use = use; self.count = count
        _open = State(initialValue: services.count == 1 ? services[0].id : nil)
    }

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(services.enumerated()), id: \.element.id) { i, s in
                let on = open == s.id || use == .paper
                if i > 0 { theme.line.frame(height: 1) }
                Button {
                    if open != s.id { count("ratecard", nil) }
                    withAnimation(.move) { open = open == s.id ? nil : s.id }
                } label: {
                    HStack(spacing: 10) {
                        Text(s.title).font(.app(.body, .medium)).multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading)
                        if s.packages.count > 1 { Text("เริ่ม").font(.app(.small)).foregroundStyle(theme.soft) }
                        Text(Fmt.baht(s.startingPrice)).oneLine().font(.app(.lead, .semibold)).monospacedDigit()
                        if use != .paper { Image(systemName: "chevron.down").font(.system(size: 13, weight: .semibold)).foregroundStyle(theme.soft).rotationEffect(.degrees(on ? 180 : 0)).accessibilityHidden(true) }
                    }
                    .frame(minHeight: 52).contentShape(.rect)
                }
                .buttonStyle(Press()).accessibilityHint(on ? "ปิดแพ็กเกจ" : "ดูแพ็กเกจ")
                if on { packages(s).padding(.bottom, 12) }
            }
        }
    }

    private func packages(_ s: ServiceCard) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            VStack(spacing: 0) {
                ForEach(Array(s.packages.enumerated()), id: \.offset) { i, p in
                    if i > 0 { theme.line.frame(height: 1) }
                    Beside(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(p.name).font(.app(.body, .medium))
                            Group { Text(p.deliverables.joined(separator: ", ")); Text("ส่งภายใน \(Int(p.days)) วัน แก้ได้ \(Int(p.revisions)) ครั้ง" + (p.usageRights.isEmpty ? "" : " ยิงโฆษณา: \(p.usageRights)")) }.font(.app(.small)).foregroundStyle(theme.soft)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Text(Fmt.baht(p.price)).oneLine().font(.app(.body, .semibold)).monospacedDigit()
                    }
                    .padding(.vertical, 12)
                }
            }
            .padding(.horizontal, 16).background(theme.plate, in: .rect(cornerRadius: 18, style: .continuous))
            if !demo, use == .live { Button { Router.shared.go(.service(s.id)) } label: { Text("จ้างผ่าน Edity เงินพักไว้จนงานเสร็จ").font(.app(.small, .medium)).underline().frame(minHeight: Metrics.touch) }.buttonStyle(Press()) }
        }
    }
}

/// where the audience is, the largest channel as the full bar
struct KitChannels: View {
    let platforms: [PlatformStat]
    let figures: Bool
    let use: KitPage.Use
    @Environment(\.kitTheme) private var theme

    var body: some View {
        let most = platforms.map(\.followers).max() ?? 0, bars = figures && platforms.filter { $0.followers > 0 }.count > 1
        VStack(spacing: 0) {
            ForEach(Array(platforms.enumerated()), id: \.offset) { i, p in
                if i > 0 { theme.line.frame(height: 1) }
                if let u = safeLink(p.url), use == .live { Link(destination: u) { row(p, most, bars, true) }.foregroundStyle(theme.ink) } else { row(p, most, bars, false) }
            }
        }
    }

    private func row(_ p: PlatformStat, _ most: Double, _ bars: Bool, _ opens: Bool) -> some View {
        HStack(spacing: 14) {
            PlatformMark(p.platform, 24)
            VStack(spacing: 7) {
                HStack(alignment: .firstTextBaseline) {
                    Text(Labels.platforms[p.platform]).font(.app(.body, .medium))
                    Spacer(minLength: 8)
                    if figures, p.followers > 0 { Text("ผู้ติดตาม").font(.app(.small)).foregroundStyle(theme.soft); Text(Fmt.count(p.followers)).font(.app(.body, .semibold)).monospacedDigit() }
                }
                if bars { Capsule().fill(theme.plate).frame(height: 8).overlay(alignment: .leading) { GeometryReader { g in Capsule().fill(theme.accent).frame(width: g.size.width * max(0.02, p.followers / most)) } }.accessibilityHidden(true) }
            }
            if opens { Image(systemName: "arrow.up.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(theme.soft).accessibilityHidden(true) }
        }
        .frame(minHeight: 56).padding(.vertical, 6).contentShape(.rect)
    }
}
