import Foundation

/// A template as the list and its own page send it: with what this person did to it.
struct ShelfTemplate: Decodable, Identifiable, Sendable {
    var template: ClipTemplate
    var owned: Bool
    var saved: Bool
    var id: String { template.id }
    private enum Keys: CodingKey { case owned, saved }
    init(from decoder: Decoder) throws {
        template = try ClipTemplate(from: decoder)
        let c = try decoder.container(keyedBy: Keys.self)
        owned = (try? c.decodeIfPresent(Bool.self, forKey: .owned)) ?? false
        saved = (try? c.decodeIfPresent(Bool.self, forKey: .saved)) ?? false
    }

    var locked: Bool { template.price > 0 && !owned }
    var cost: Int { Int(template.creditPrice ?? 12) }

    private var sameTake: Bool { template.cover.contains(/\/tpl\/(capcut|cinema|full|glitch|meme|minimal|paper|podcast|punch|scrapbook|tutor)\./) }
    /// Edity's own first styles share one take: two or three others stand between them
    /// A page at a time, so what is on screen already stays where it is when the next page comes.
    static func mixed(_ all: [ShelfTemplate], by page: Int = 24) -> [ShelfTemplate] {
        stride(from: 0, to: all.count, by: page).flatMap { mixed(Array(all[$0..<min($0 + page, all.count)])) }
    }
    private static func mixed(_ all: [ShelfTemplate]) -> [ShelfTemplate] {
        var same = all.filter(\.sameTake)[...], rest = all.filter { !$0.sameTake }[...]
        guard !same.isEmpty, !rest.isEmpty else { return all }
        var out: [ShelfTemplate] = [], n = 0
        while !same.isEmpty || !rest.isEmpty {
            if let s = same.popFirst() { out.append(s) }
            let take = n % 2 == 1 ? 2 : 3
            out += rest.prefix(take); rest = rest.dropFirst(take)
            n += 1
        }
        return out
    }
}

/// A template with the person's files in its slots, ready in the editor. The rest of the slots stay as cards to fill there.
@MainActor
enum TemplateUse {
    static func open(_ spec: TemplateSpec, name: String, files: [MediaFile], id: String? = nil) async {
        var p = TemplateProject.make(spec, name: name, templateId: id)
        for f in files {
            guard let slot = p.clips.filter({ c in c.assetId.flatMap { p.asset($0) }?.isPlaceholder == true }).min(by: { $0.start < $1.start }) else { MediaFile.discard(f); continue }
            p = TemplateProject.fill(p, slot.id, with: PlainProject.asset(f))
        }
        Projects.shared.save(p, cover: await VideoExport.cover(of: p))
        Router.shared.cover = .editor(.project(id: p.id))
    }
}
