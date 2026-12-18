import Foundation

/// What a person asks for: the clips and how to cut them. The choices are the ones of the web's studio.
struct CutOrder: Hashable, Codable {
    enum Platform: String, CaseIterable, Codable { case tiktok, lemon8; var title: String { self == .lemon8 ? "Lemon8" : "TikTok / Reels" } }
    enum Tier: String, CaseIterable, Codable {
        case pro, balanced
        var title: String { self == .pro ? "ละเอียดระดับโปร" : "สมดุล" }
        var text: String { self == .pro ? "ดูคลิปและตรวจงานละเอียดทุกขั้น เหมาะกับงานลูกค้าและคลิปสำคัญ" : "ตัดไวและประหยัดเครดิตลงราว 30% โดยยังวางแผนตัดต่อระดับโปรครบถ้วน" }
    }
    struct Vibe: Identifiable, Hashable { let id: String; let label: String; let display: String; var text: String { id.isEmpty ? "Edity เลือกแนวจากคำสั่งและเนื้อหาคลิป" : Labels.stylePresets[id] } }
    /// a picture or an extra clip, with the person's words on where it goes
    struct Extra: Identifiable, Hashable, Codable { let file: MediaFile; var note = ""; var id: String { file.id } }

    static let vibes = [
        Vibe(id: "", label: "ให้ Edity เลือกเอง", display: ""),
        Vibe(id: "kol-review", label: "รีวิว KOL มือโปร", display: "ป้ายยา KOL ไวรัล"),
        Vibe(id: "beauty-glam", label: "บิวตี้คลีน Editorial", display: "บิวตี้ / น้ำหอมหรู"),
        Vibe(id: "teen-fast", label: "วัยรุ่นจังหวะสนุก", display: "วัยรุ่นเร็วปัง"),
        Vibe(id: "tiktok-shop", label: "ขายของ TikTok Shop", display: "ขายของ TikTok Shop"),
        Vibe(id: "honest-review", label: "รีวิวจริงใจ / ลิสต์ข้อ", display: "รีวิวจริงใจ"),
        Vibe(id: "lemon8-minimal", label: "Lemon8 มินิมอล", display: "Lemon8 มินิมอล"),
    ]
    static let lengths: [(Int, String)] = [(0, "อัตโนมัติ"), (15, "15 วิ"), (30, "30 วิ"), (60, "60 วิ")]
    static let examples = [
        "ตัดรีวิวเครื่องสำอางสไตล์ KOL มือโปร ขึ้นการ์ดชื่อรุ่นด้านบนและโน้ตสั้นไร้กล่องด้านล่าง",
        "ตัดคลิปบิวตี้/น้ำหอมแบบมินิมอลคลีน แค่ชื่อแบรนด์และรุ่น ไม่ต้องใส่เพลง",
        "ตัดคลิปลิสต์ 5 ของใช้แล้วชอบ ขึ้นรายการรันข้อสะสม 1, 2, 3 ด้านล่าง",
        "ทำคลิปขายของ TikTok Shop ใส่ราคา 290 บาท ปิดท้ายชวนกดตะกร้า",
    ]
    static let maxClips = 6, maxPictures = 6, maxExtras = 4, noteLimit = 300

    var mode = StudioStart.Mode.brief
    var reference: MediaFile?
    var style: StyleProfile?
    var clips: [MediaFile] = []
    var pictures: [Extra] = []
    var extras: [Extra] = []
    var brief = ""
    var platform = Platform.tiktok
    var length = 0
    var vibe = ""
    var tier = Tier.pro
    /// the job this clip is for
    var orderId: String?

    var words: String { brief.trimmingCharacters(in: .whitespacesAndNewlines) }
    var follows: Bool { mode == .reference }
    var aspect: AspectRatio { platform == .lemon8 ? .n34 : .n916 }
    enum Missing { case reference, clips }
    /// everything it needs on this phone
    var files: [MediaFile] { clips + pictures.map(\.file) + extras.map(\.file) + (reference.map { [$0] } ?? []) }
    var missing: Missing? { follows && reference == nil && style == nil ? .reference : clips.isEmpty ? .clips : nil }

    /// what the AI reads: the note and the options picked on the desk
    func prompt(_ text: String) -> String {
        var l = [text.isEmpty ? "ตัดต่อคลิปนี้ให้พร้อมโพสต์" : text]
        l.append(platform == .lemon8 ? "แพลตฟอร์ม: Lemon8 (อัตราส่วน 3:4)" : "แพลตฟอร์ม: TikTok / Reels (อัตราส่วน 9:16)")
        if !vibe.isEmpty, !follows { l.append("สไตล์ที่เลือก: \(vibe) — \(Labels.stylePresets[vibe])") }
        if length > 0 { l.append(lengthLine) }
        return l.joined(separator: "\n")
    }
    private var lengthLine: String { "ความยาวเป้าหมาย: ประมาณ \(length) วินาที" }
    /// a reference alone asks for nothing more: no questions, straight to a cut in that style
    var firstPrompt: String { follows && words.isEmpty ? (length > 0 ? lengthLine : "") : prompt(words) }
    var projectName: String { clips.first.map { ($0.name as NSString).deletingPathExtension } ?? "คลิปใหม่" }
}

/// What a cut will take, in the website's words and numbers.
@MainActor
struct CutCost {
    let order: CutOrder
    private var typical: AIStatus.Typical? { AI.shared.status?.credits?.typical }
    var proDiscount: Double { Session.shared.isPro ? AI.shared.status?.credits?.proDiscountPct ?? 0 : 0 }

    static func extra(_ c: AIStatus.Extra?, _ n: Int) -> Int { guard let c, let each = c.each, each > 0, n > 0 else { return 0 }; return max(1, Int(((c.base ?? 0) + each * Double(n)).rounded())) }

    func clip(_ tier: CutOrder.Tier) -> Int? {
        guard let t = typical else { return nil }
        let by = t.tiers?[tier.rawValue]
        guard let base = order.follows ? by?.clipWithReference ?? t.clipWithReference : by?.clip ?? t.clip else { return nil }
        return tier == .pro && proDiscount > 0 ? max(1, Int((base * (1 - proDiscount / 100)).rounded())) : Int(base)
    }
    var pictures: Int { Self.extra(typical?.pictures, order.pictures.count) }
    var extras: Int { Self.extra(typical?.overlays, order.extras.count) }
    var total: Int? { clip(order.tier).map { $0 + pictures + extras } }
    /// said at the end of the main button
    var label: String? { Session.shared.freeAI ? "ไม่หักเครดิต" : total.map { "ราว \($0) เครดิต" } }
}
