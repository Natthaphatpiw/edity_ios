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
    @State private var router = Router.shared
    /// tiles in a row of a wide page
    @State private var across = 5
    @Environment(\.dynamicTypeSize) private var type

    init(_ side: Side, category: String = "all") { _side = State(initialValue: side); _shelf = State(initialValue: TemplateShelf(category)) }

    var body: some View {
        Screen(side == .styles ? "สไตล์ตัดต่อ" : "เทมเพลตวิดีโอ", wide: true, refresh: { if side == .styles { await packs.load() } else { await shelf.list.load() } }) {
            Segmented([(Side.templates, "เทมเพลต"), (.styles, "สไตล์ตัดต่อ")], value: $side).reading()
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
        .reading()
        ChipRow {
            Chip("ทั้งหมด", on: shelf.category == "all") { shelf.category = "all" }
            ForEach(Labels.templateCategories.items) { c in Chip(c.label, on: shelf.category == c.id) { shelf.category = c.id } }
        }
        Load(shelf.list) { page in grid(page) } skeleton: { columns { ForEach(0..<6, id: \.self) { _ in Bone().aspectRatio(9 / 16, contentMode: .fit).clipShape(.rect(cornerRadius: 18, style: .continuous)) } } }
            .task(id: shelf.query) { await shelf.changed() }
    }

    @ViewBuilder private func grid(_ page: Paged<ShelfTemplate>) -> some View {
        let items = shelf.sort == "recommended" ? ShelfTemplate.mixed(page.items, by: TemplateShelf.page) : page.items
        if items.isEmpty {
            EmptyNote(.templates, "ยังไม่มีเทมเพลตแบบนี้", "ลองให้ AI วางเทมเพลตจากไอเดียของคุณดู", button: "สร้างเทมเพลตด้วย AI") { TemplateMaker.shared.idea = shelf.words; Router.shared.go(.templateNew) }
        } else {
            Text("\(Fmt.number(page.total)) เทมเพลต").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).padding(.horizontal, 4)
            // after two rows of a phone, after the first of a wide page
            let first = router.wide ? across : 4
            VStack(alignment: .leading, spacing: Metrics.gap) {
                columns { ForEach(items.prefix(first)) { TemplateTile(template: $0.template, owned: $0.owned) } }
                OwnSampleCard().reading()
                columns { ForEach(items.dropFirst(first)) { TemplateTile(template: $0.template, owned: $0.owned) } }
            }
            .onGeometryChange(for: Int.self) { [type] in TileGrid<EmptyView>.across($0.size.width, big: type.isAccessibilitySize) } action: { across = $0 }
            .opacity(shelf.list.stale ? 0.6 : 1)
            MoreRows(shelf.list)
        }
    }
    private func columns(@ViewBuilder _ content: () -> some View) -> some View { TileGrid(content: content) }
}

@MainActor @Observable
final class TemplateShelf {
    static let sorts = [("recommended", "แนะนำ"), ("popular", "ใช้เยอะสุด"), ("new", "ใหม่ล่าสุด"), ("free", "ฟรี"), ("paid", "พรีเมียม")]
    var words = ""
    var category = "all"
    var sort = "recommended"
    static let page = 24
    let list: Pages<Paged<ShelfTemplate>>

    /// without sales, what would have to be bought is not shown
    var query: [String: String?] { Self.query(sort, category, words) }
    private static func query(_ sort: String, _ category: String, _ words: String) -> [String: String?] {
        ["sort": sort, "category": category == "all" ? nil : category, "q": words.trimmingCharacters(in: .whitespaces), "usable": AppConfig.shared.digitalSales ? nil : "1"]
    }
    init(_ category: String) {
        self.category = category
        list = Pages("/v1/templates", Self.query("recommended", category, ""), size: Self.page)
    }
    /// waits for the typing to rest; the first list is read by `Load`
    func changed() async {
        guard list.query != query else { return }
        if list.value != nil { try? await Task.sleep(for: .milliseconds(280)) }
        guard !Task.isCancelled else { return }
        list.ask(query)
        await list.load()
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
