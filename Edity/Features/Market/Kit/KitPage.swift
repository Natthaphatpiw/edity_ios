import SwiftUI

/// A creator's public page as it looks, also the live preview while they design it. It only shows what the server
/// worked out: a number that is not there is left out, never filled in.
struct KitPage: View {
    enum Use { case live, preview, paper }
    let kit: PublicMediaKit
    var use = Use.live
    var count: (_ action: String, _ target: String?) -> Void = { _, _ in }

    private var config: MediaKitConfig { kit.creator.mediaKit ?? .standard }
    private var theme: KitTheme { let t = KitTheme(config.theme, accent: config.accent); return use == .paper ? t.onPaper() : t }

    var body: some View {
        let cr = kit.creator
        VStack(spacing: 14) {
            KitHeader(kit: kit, config: config)
            if !kit.topClips.isEmpty { KitBlock("ผลงาน") { KitClips(clips: kit.topClips, big: config.layout == "spotlight", use: use, count: count) } }
            if !kit.services.isEmpty { KitBlock("เรตการ์ด") { KitRates(services: kit.services, demo: cr.demo, use: use, count: count) } }
            if !cr.platforms.isEmpty { KitBlock("ช่องทาง") { KitChannels(platforms: cr.platforms, figures: config.showStats, use: use) } }
            if !cr.bio.isEmpty || !cr.dealTypes.isEmpty {
                KitBlock("เกี่ยวกับงานที่รับ") {
                    if !cr.bio.isEmpty { Text(cr.bio).font(.app(.body)) }
                    if !cr.dealTypes.isEmpty { Text("รับงานแบบ \(cr.dealTypes.map { Labels.dealTypes[$0] }.joined(separator: ", "))").font(.app(.small)).foregroundStyle(theme.soft) }
                }
            }
            if !kit.hideBranding { branding }
        }
        .foregroundStyle(theme.ink).environment(\.kitTheme, theme)
    }

    @ViewBuilder private var branding: some View {
        if use == .live { Button { Router.shared.go(.forCreators) } label: { (Text("ทำมีเดียคิทของคุณฟรีที่ ") + Text("Edity").underline()).frame(minHeight: Metrics.touch).frame(maxWidth: .infinity) }.buttonStyle(Press()).font(.app(.small)).foregroundStyle(theme.soft) }
        else { Text("ทำมีเดียคิทของคุณฟรีที่ Edity").font(.app(.small)).foregroundStyle(theme.soft).padding(.vertical, 8) }
    }
}

extension MediaKitConfig {
    /// the same as the server's, for a page that was never changed
    static let standard = MediaKitConfig(theme: "clean", accent: KitTheme.accents[0], layout: "grid", headline: "", showRateCard: true, showStats: true, showInquiry: true, featuredIds: [])
}

struct KitBlock<Content: View>: View {
    let title: String
    @ViewBuilder var content: Content
    @Environment(\.kitTheme) private var theme
    init(_ title: String, @ViewBuilder content: () -> Content) { self.title = title; self.content = content() }
    var body: some View { VStack(alignment: .leading, spacing: 12) { if !title.isEmpty { Text(title).font(.app(.heading, .semibold)).accessibilityAddTraits(.isHeader) }; content }.modifier(KitSurface(theme: theme)) }
}

private struct KitSurface: ViewModifier {
    let theme: KitTheme
    func body(content: Content) -> some View {
        content.frame(maxWidth: .infinity, alignment: .leading).padding(Metrics.cardPadding)
            .background(theme.fill, in: .rect(cornerRadius: Metrics.cardRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous).strokeBorder(theme.line, lineWidth: 1))
    }
}

/// who this is, in their own words, and the numbers that are known
private struct KitHeader: View {
    let kit: PublicMediaKit
    let config: MediaKitConfig
    @Environment(\.kitTheme) private var theme
    private struct Figure: Identifiable { let number, label, note: String; var id: String { label } }

    private var figures: [Figure] {
        guard config.showStats else { return [] }
        let cr = kit.creator
        var f: [Figure] = []
        if kit.totalFollowers > 0 { f.append(.init(number: Fmt.count(kit.totalFollowers), label: "ผู้ติดตาม", note: cr.platforms.count > 1 ? "รวม \(cr.platforms.count) ช่องทาง" : "")) }
        if kit.avgViewsComputed > 0 { f.append(.init(number: Fmt.count(kit.avgViewsComputed), label: "ยอดดูเฉลี่ยต่อคลิป", note: kit.avgViewsFrom == "posts" ? "เฉลี่ยจากโพสต์จริง \(Int(kit.postsCounted)) คลิป" : "ตามที่ครีเอเตอร์แจ้ง")) }
        if cr.completedOrders > 0 { f.append(.init(number: "\(Int(cr.completedOrders))", label: "งานที่จบบน Edity", note: cr.completedOrders >= 3 ? "ส่งตรงเวลา \(Int(cr.onTimePct))%" : "")) }
        if cr.reviewCount > 0 { f.append(.init(number: String(format: "%.1f", cr.rating), label: "คะแนนจากลูกค้า", note: "\(Int(cr.reviewCount)) รีวิว")) }
        return f
    }

    var body: some View {
        let cr = kit.creator, line = config.headline.isEmpty ? cr.tagline : config.headline
        KitBlock("") {
            HStack(spacing: 16) {
                if let a = cr.avatar, !a.isEmpty { Picture(a).frame(width: 80, height: 80).clipShape(.circle).accessibilityHidden(true) }
                else { Text(String(cr.name.prefix(1))).font(.app(.title, .semibold)).foregroundStyle(theme.onAccent).frame(width: 80, height: 80).background(theme.accent, in: .circle).accessibilityHidden(true) }
                VStack(alignment: .leading, spacing: 2) {
                    Text(cr.name).font(.app(.title, .semibold)).accessibilityAddTraits(.isHeader)
                    Text("@\(cr.handle)" + (cr.city.isEmpty ? "" : "  \(cr.city)")).font(.app(.small)).foregroundStyle(theme.soft)
                    if cr.demo { SampleTag() }
                }
            }
            VStack(alignment: .leading, spacing: 3) {
                if !line.isEmpty { Text(line).font(.app(.lead, .medium)) }
                if !cr.categories.isEmpty { Text(cr.categories.map { Labels.marketCategories[$0] }.joined(separator: ", ")).font(.app(.small)).foregroundStyle(theme.soft) }
                if cr.verified { Text("ยืนยันตัวตนกับ Edity แล้ว").font(.app(.small)).foregroundStyle(theme.soft) }
            }
            if !figures.isEmpty {
                theme.line.frame(height: 1)
                LazyVGrid(columns: [GridItem(.flexible(), alignment: .topLeading), GridItem(.flexible(), alignment: .topLeading)], alignment: .leading, spacing: 14) {
                    ForEach(figures) { f in
                        VStack(alignment: .leading, spacing: 0) {
                            Text(f.number).font(.app(.title, .semibold)).monospacedDigit()
                            Text(f.label).font(.app(.small)).foregroundStyle(theme.soft)
                            if !f.note.isEmpty { Text(f.note).font(.app(.tiny)).foregroundStyle(theme.soft) }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }
}
