import SwiftUI

/// A creator's public media kit, opened from their link: in the colours they chose, with the way to ask for a price.
struct MediaKitScreen: View {
    let handle: String
    @State private var page: Loader<PublicMediaKit>
    @State private var asking = false
    @State private var counted = false
    @State private var sharing: ShareThing?
    @Environment(\.dismiss) private var dismiss
    private let path: String

    init(handle: String) {
        self.handle = handle
        let p = "/v1/mediakit/" + (handle.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_."))) ?? handle)
        path = p
        _page = State(initialValue: Loader { try await API.get(p) })
    }

    var body: some View {
        Group { if let kit = page.value { shown(kit) } else { waiting } }
            .toolbarVisibility(.hidden, for: .navigationBar)
            .sheet(isPresented: $asking) { InquirySheet(path: path, name: page.value?.creator.name ?? "").inSheet() }
            .shares($sharing)
    }

    private var waiting: some View {
        Screen("มีเดียคิท") {
            Load(page) { _ in EmptyView() } skeleton: { CardBones(count: 3, height: 220) }
            if case .failed = page.phase {
                Text("ลองตรวจลิงก์อีกครั้ง หรือหน้านี้อาจยังไม่เปิดให้คนอื่นดู").font(.app(.small)).foregroundStyle(.ink2).padding(.horizontal, 4)
                Button("ดูครีเอเตอร์คนอื่น") { Router.shared.workSide = .hire; Router.shared.go(to: .work) }.buttonStyle(.line)
            }
        }
    }

    private func shown(_ kit: PublicMediaKit) -> some View {
        let config = kit.creator.mediaKit ?? .standard, theme = KitTheme(config.theme, accent: config.accent), asks = config.showInquiry && !kit.creator.demo
        return ScrollView {
            KitPage(kit: kit, count: count).frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 8).padding(.bottom, 24).frame(maxWidth: .infinity)
        }
        .refreshable { await page.load() }
        .safeAreaInset(edge: .top, spacing: 0) { bar(kit) }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if asks {
                Button { asking = true } label: { Text("ขอใบเสนอราคา").font(.app(.body, .semibold)).foregroundStyle(theme.onAccent).frame(maxWidth: .infinity, minHeight: 56).background(theme.accent, in: .capsule) }
                    .buttonStyle(Press()).frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 8)
            }
        }
        .background { ZStack(alignment: .top) { theme.ground; LinearGradient(colors: [theme.accent.opacity(0.38), theme.accent.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 420) }.ignoresSafeArea() }
        .onAppear { if !counted { counted = true; count("view", nil) } }
    }

    private func bar(_ kit: PublicMediaKit) -> some View {
        HStack(spacing: 8) {
            RoundButton("chevron.left", "กลับ") { dismiss() }
            Spacer()
            ShareLink(item: siteLink("/m/\(kit.creator.handle)")) { RoundFace(symbol: "square.and.arrow.up") }.buttonStyle(Press()).accessibilityLabel("ส่งต่อลิงก์")
            Menu { Button("บันทึกเป็น PDF", systemImage: "doc") { Task { await paper(kit) } } } label: { RoundFace(symbol: "ellipsis") }.accessibilityLabel("เพิ่มเติม")
        }
        .clearOfWindowButtons()
        .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.vertical, 6).frame(maxWidth: .infinity)
    }

    /// counting never gets in the visitor's way: a failed count is dropped
    private func count(_ action: String, _ target: String?) {
        var b: [String: JSONValue] = ["action": .string(action)]
        if let target { b["targetId"] = .string(target) }
        API.quietly("POST", "\(path)/event", JSONValue.object(b))
    }

    private func paper(_ kit: PublicMediaKit) async {
        if let file = await KitPaper.make(kit) { sharing = ShareThing(file) } else { Toast.show("บันทึกเป็น PDF ไม่สำเร็จ ลองอีกครั้ง", .bad) }
    }
}
