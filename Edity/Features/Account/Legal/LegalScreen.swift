import SwiftUI

struct LegalPart: Identifiable {
    enum Block { case text(String), points([String]) }
    let id, title: String
    let blocks: [Block]
    init(_ id: String, _ title: String, _ blocks: [Block]) { self.id = id; self.title = title; self.blocks = blocks }
}

struct TermsScreen: View { var body: some View { LegalScreen(title: "ข้อตกลงการใช้งาน", lead: TermsText.lead, parts: TermsText.parts, other: ("นโยบายความเป็นส่วนตัว", .privacy)) } }
struct PrivacyScreen: View { var body: some View { LegalScreen(title: "นโยบายความเป็นส่วนตัว", lead: PrivacyText.lead, parts: PrivacyText.parts, other: ("ข้อตกลงการใช้งาน", .terms)) } }

/// A long text in parts, with the list of its parts to jump to.
private struct LegalScreen: View {
    let title: String
    let lead: String
    let parts: [LegalPart]
    let other: (String, Route)
    @State private var contents = false
    @State private var target: String?

    var body: some View {
        ScrollViewReader { page in
            Screen(title) {
                Text(lead).font(.app(.body)).foregroundStyle(.n700).padding(.horizontal, 2)
                Button { contents = true } label: { HStack { Text("หัวข้อในหน้านี้"); Spacer(); Image(systemName: "list.bullet").accessibilityHidden(true) } }.buttonStyle(.lineLarge)
                Card(spacing: 0) { ForEach(parts) { p in if p.id != parts.first?.id { Hairline() }; part(p).id(p.id) } }
                Button("อ่านต่อ: \(other.0)") { Router.shared.go(other.1) }.buttonStyle(.lineLarge)
            } trailing: { RoundButton("list.bullet", "หัวข้อในหน้านี้") { contents = true } }
            .sheet(isPresented: $contents, onDismiss: { if let t = target { withAnimation(.move) { page.scrollTo(t, anchor: .top) }; target = nil } }) {
                Panel("หัวข้อในหน้านี้") { VStack(spacing: 0) { Rows(parts) { p in Row(p.title, chevron: false, action: { target = p.id; contents = false }) } } }
            }
        }
        .environment(\.openURL, OpenURLAction { url in
            guard url.scheme == nil, let route = Route.of(url)?.route else { return .systemAction }
            Router.shared.go(route)
            return .handled
        })
        .task { await Fees.shared.load() }
    }

    private func part(_ p: LegalPart) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(p.title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
            ForEach(p.blocks.indices, id: \.self) { i in
                switch p.blocks[i] {
                case .text(let t): words(t)
                case .points(let all): VStack(alignment: .leading, spacing: 10) { ForEach(all, id: \.self) { t in HStack(alignment: .firstTextBaseline, spacing: 10) { Text("–").foregroundStyle(.n400).accessibilityHidden(true); words(t) } } }
                }
            }
        }
        .font(.app(.body)).lineSpacing(4).padding(.vertical, 18).frame(maxWidth: .infinity, alignment: .leading)
    }
    private func words(_ t: String) -> some View { Text((try? AttributedString(markdown: t)) ?? AttributedString(t)).foregroundStyle(.ink).tint(.skyDeep).textSelection(.enabled) }
}
