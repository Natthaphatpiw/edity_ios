import SwiftUI

struct TemplatesScreen: View { var category: String?; var body: some View { TemplateShop(.templates, category: category ?? "all") } }
struct StylePacksScreen: View { var body: some View { TemplateShop(.styles) } }

/// Templates and, behind the other half of the switch, editing styles of other creators.
private struct TemplateShop: View {
    enum Side: Hashable { case templates, styles }
    @State private var side: Side
    @State private var shelf: TemplateShelf
    @State private var packs = StyleShelf()
    @State private var config = AppConfig.shared

    init(_ side: Side, category: String = "all") { _side = State(initialValue: side); _shelf = State(initialValue: TemplateShelf(category)) }

    var body: some View {
        Screen(side == .styles ? "สไตล์ตัดต่อ" : "เทมเพลตวิดีโอ", refresh: { if side == .styles { await packs.load() } else { await shelf.list.load() } }) {
            Segmented([(Side.templates, "เทมเพลต"), (.styles, "สไตล์ตัดต่อ")], value: $side)
            if side == .styles { StylePacksPart(shelf: packs) } else { templates }
        } trailing: { if side == .templates { RoundButton("plus", "สร้างเทมเพลตด้วย AI", ink: true) { Router.shared.go(.templateNew) } } }
    }

    @ViewBuilder private var templates: some View {
        HStack(spacing: 8) {
            SearchField(text: $shelf.words, prompt: "ค้นหา เช่น รีวิวลิป, คาเฟ่")
            Menu {
                Picker("เรียงตาม", selection: $shelf.sort) { ForEach(TemplateShelf.sorts.filter { config.digitalSales || $0.0 != "paid" }, id: \.0) { Text($0.1).tag($0.0) } }
            } label: { RoundFace(symbol: "arrow.up.arrow.down") }
            .accessibilityLabel("เรียงตาม \(TemplateShelf.sorts.first { $0.0 == shelf.sort }?.1 ?? "")")
        }
        ChipRow {
            Chip("ทั้งหมด", on: shelf.category == "all") { shelf.category = "all" }
            ForEach(Labels.templateCategories.items) { c in Chip(c.label, on: shelf.category == c.id) { shelf.category = c.id } }
        }
        Load(shelf.list) { page in grid(page) } skeleton: { columns { ForEach(0..<6, id: \.self) { _ in Bone().aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous)) } } }
            .task(id: shelf.query) { await shelf.changed() }
    }

    @ViewBuilder private func grid(_ page: Paged<ShelfTemplate>) -> some View {
        // without sales, what would have to be bought is not shown
        let open = config.digitalSales ? page.items : page.items.filter { !$0.locked }, items = shelf.sort == "recommended" ? ShelfTemplate.mixed(open) : open
        if items.isEmpty {
            EmptyNote(.templates, "ยังไม่มีเทมเพลตแบบนี้", "ลองให้ AI วางเทมเพลตจากไอเดียของคุณดู", button: "สร้างเทมเพลตด้วย AI") { TemplateMaker.shared.idea = shelf.words; Router.shared.go(.templateNew) }
        } else {
            Text("\(config.digitalSales ? Int(page.total) : items.count) เทมเพลต").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).padding(.horizontal, 4)
            Group {
                columns { ForEach(items.prefix(4)) { TemplateTile(template: $0.template, owned: $0.owned) } }
                OwnSampleCard()
                columns { ForEach(items.dropFirst(4)) { TemplateTile(template: $0.template, owned: $0.owned) } }
            }
            .opacity(shelf.waiting ? 0.6 : 1)
        }
    }
    private func columns(@ViewBuilder _ content: () -> some View) -> some View { LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 12, alignment: .top)], spacing: 20, content: content) }
}

@MainActor @Observable
final class TemplateShelf {
    static let sorts = [("recommended", "แนะนำ"), ("popular", "ใช้เยอะสุด"), ("new", "ใหม่ล่าสุด"), ("free", "ฟรี"), ("paid", "พรีเมียม")]
    var words = ""
    var category = "all"
    var sort = "recommended"
    private(set) var waiting = false
    private(set) var list = Loader<Paged<ShelfTemplate>> { throw CancellationError() }
    /// what the list on screen was asked with
    @ObservationIgnored private var asked: String?

    var query: String { "\(sort)|\(category)|\(words.trimmingCharacters(in: .whitespaces))" }
    init(_ category: String) {
        self.category = category
        list.fetch = { [weak self] in
            guard let self else { throw CancellationError() }
            asked = query
            let q = words.trimmingCharacters(in: .whitespaces)
            return try await API.get("/v1/templates", ["sort": sort, "category": category == "all" ? nil : category, "q": q.isEmpty ? nil : q])
        }
    }
    /// waits for the typing to rest; the first list is read by `Load`
    func changed() async {
        guard let asked, asked != query else { return }
        try? await Task.sleep(for: .milliseconds(280))
        guard !Task.isCancelled else { return }
        waiting = true
        await list.load()
        waiting = false
    }
}

/// no template fits, but there is a clip they like: the studio copies the cut of that one
private struct OwnSampleCard: View {
    var body: some View {
        Button { Router.shared.openStudio(StudioStart(mode: .reference)) } label: {
            HStack(alignment: .bottom, spacing: 8) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("มีคลิปที่ชอบอยู่แล้ว").font(.app(.heading, .semibold)).foregroundStyle(.ink)
                    Text("ใส่คลิปนั้นเป็นต้นแบบ แล้ว Edity ตัดตามให้").font(.app(.label)).foregroundStyle(.n700)
                }
                .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 22)
                Image(.star).resizable().scaledToFit().frame(width: 120).padding(.bottom, -14).accessibilityHidden(true)
            }
            .padding(.horizontal, 20).clipped().cardSurface(sky: true)
        }
        .buttonStyle(Press())
    }
}
