import Foundation

/// Presets and choices of the editor, from the file the website's own tables are written to.
enum EditorCatalog {
    struct Look: Identifiable { var id: String; var label: String; var desc: String; var filter: FilterSettings }
    struct TextLook: Identifiable { var id: String; var label: String; var role: String; var desc: String; var style: TextStyle }
    struct Group: Identifiable { var id: String; var label: String; var items: [AnimationType] }
    struct SafeArea { var top = 0.0, bottom = 0.0, left = 0.0, right = 0.0, rightFrom = 0.0, corner: (x: Double, y: Double)? }

    private static let file: JSONValue = Bundle.main.url(forResource: "editor-catalog", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode(JSONValue.self, from: $0) } ?? .null

    static let looks: [Look] = (file["FILTER_PRESETS"]?.list ?? []).compactMap { row in
        guard let id = row["id"]?.string, var f = row["values"]?.decoded(FilterSettings.self) else { return nil }
        f.preset = id
        return Look(id: id, label: row["label"]?.string ?? id, desc: row["desc"]?.string ?? "", filter: f)
    }

    static let texts: [TextLook] = (file["TEXT_PRESETS"]?.list ?? []).compactMap { row in
        guard let id = row["id"]?.string, let style = row["style"]?.decoded(TextStyle.self) else { return nil }
        return TextLook(id: id, label: row["label"]?.string ?? id, role: row["role"]?.string ?? "label", desc: row["desc"]?.string ?? "", style: style)
    }

    static func look(_ id: String) -> Look? { looks.first { $0.id == id } }

    static func text(_ id: String?, or fallback: String = "title-tiktok") -> TextLook {
        let wanted = id.map { file["LEGACY_PRESETS"]?[$0]?.string ?? $0 } ?? fallback
        return texts.first { $0.id == wanted } ?? texts.first { $0.id == fallback } ?? texts.first { $0.id == "title-tiktok" } ?? TextLook(id: "", label: "", role: "title", desc: "", style: TextStyle())
    }

    /// the ground a text gets when its background is switched on
    static let plate = "#ffd6e7"

    static let animationGroups: [Group] = (file["ANIMATION_GROUPS"]?.list ?? []).map { row in
        Group(id: row["id"]?.string ?? "", label: row["label"]?.string ?? "", items: (row["items"]?.list ?? []).compactMap { $0.string.map(AnimationType.init(rawValue:)) })
    }

    static let stickers: [String] = (file["STICKER_SET"]?.list ?? []).compactMap(\.string)

    static func motion(_ type: LoopMotionType) -> LoopMotion? {
        guard type != .none, let row = file["MOTION_DEFAULTS"]?.list?.first(where: { $0["id"]?.string == type.rawValue }) else { return nil }
        return LoopMotion(type: type, amount: row["amount"]?.number ?? 0.35, speed: row["speed"]?.number ?? 1)
    }

    static func safeArea(_ platform: String, _ surface: String) -> SafeArea {
        guard let row = file["SAFE_AREAS"]?.list?.first(where: { $0["id"]?.string == platform })?[surface] else { return SafeArea(top: 0.05, bottom: 0.05, left: 0.05, right: 0.05) }
        func n(_ k: String) -> Double { row[k]?.number ?? 0 }
        var a = SafeArea(top: n("top"), bottom: n("bottom"), left: n("left"), right: n("right"), rightFrom: n("rightFrom"))
        if let c = row["corner"], let x = c["x1"]?.number, let y = c["y1"]?.number { a.corner = (x, y) }
        return a
    }
}

/// Music and sound effects that come with the app, under the ids a project knows them by.
struct ShelfSound: Codable, Hashable, Identifiable, Sendable {
    var id: String
    var kind: String
    var label: String
    var duration: Double
    /// what it sounds like and where it fits
    var use: String
    var tags: [String]
    var category: String
    var bpm: Double?
    var volume: Double?
    /// only the online ones have an address
    var url: String?

    var isMusic: Bool { kind == "music" }

    var asset: MediaAsset {
        MediaAsset(id: "lib_\(id)", kind: .audio, name: label, url: url ?? "/library/\(isMusic ? "music" : "sfx")/\(id).wav", duration: duration, hasAudio: true, source: "library", libraryId: id)
    }

    private struct File: Codable { var sounds: [ShelfSound]; var aliases: [String: String] }
    private static let file: File = Bundle.main.url(forResource: "sound-library", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        .flatMap { try? JSONDecoder().decode(File.self, from: $0) } ?? File(sounds: [], aliases: [:])

    static var music: [ShelfSound] { file.sounds.filter(\.isMusic) }
    static var effects: [ShelfSound] { file.sounds.filter { !$0.isMusic } }
    static func find(_ id: String) -> ShelfSound? { file.sounds.first { $0.id == id } ?? file.aliases[id].flatMap { a in file.sounds.first { $0.id == a } } }

    /// the file of a built-in sound, also under an older id
    static func bundled(_ id: String?) -> URL? {
        guard let id, let s = find(id) else { return nil }
        return Bundle.main.url(forResource: s.id, withExtension: "wav")
    }
}
