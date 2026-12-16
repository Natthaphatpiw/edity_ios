import Foundation

/// What a style says about itself in a few words, and what it asks of the plan.
/// A copy of `styleHighlights` and `styleToPreferences` in the web's `lib/ai/reference.ts`: both must say the same.
extension StyleDNA {
    private static let roles = ["headline": "หัวเรื่อง", "keyword": "คำเน้นเด้ง", "product-header": "ชื่อสินค้า", "caption": "ซับ", "badge": "ป้ายโน้ต", "price": "ป้ายราคา", "cta": "ชวนกด"]
    private static let looks = ["photo-cutout": "ภาพไดคัท", "realistic": "ภาพจริง", "cartoon": "การ์ตูน", "painting": "ภาพวาด", "3d": "3D", "flat-icon": "ไอคอน"]
    private static func role(_ r: TextRole) -> String { roles[r.rawValue] ?? r.rawValue }

    /// short lines for chips: the cut, the subtitles, the sound, the look
    var highlights: [String] {
        let captionWords = ["selective-focus": "ขึ้นเฉพาะคำสำคัญ", "full-punchy": "ซับทุกประโยค จังหวะเร็ว", "full-clean": "ซับเต็ม เรียบ", "none": "ไม่มีซับ"]
        let musicWords = ["none": "ไม่ใส่เพลง", "subtle-bed": "เพลงเบา ๆ หลังเสียงพูด", "upbeat": "เพลงจังหวะสนุก"]
        let all = textRoles ?? []
        var out = ["ช็อตละ ~\(String(format: "%.1f", pacing.avgShotSeconds)) วิ", captionWords[captions.mode] ?? captions.mode, "เสียงเอฟเฟกต์ \(Int(audio.sfxIntensityPct.rounded()))%", musicWords[audio.musicMode] ?? audio.musicMode]
        if Labels.fontMeta.has(text.font) { out.append("ฟอนต์ \(Labels.fontMeta[text.font])") }
        if Labels.filterPresets.has(visual.filterPreset) { out.append("โทน\(Labels.filterPresets[visual.filterPreset])") }
        if let r = all.first(where: { !["", "none", "fade"].contains($0.animationIn) }) { out.append("\(Self.role(r.role))ขึ้นแบบ\(Labels.animationLabels[r.animationIn])") }
        if let r = all.first(where: { !["", "none"].contains($0.motion) }) { out.append("\(Self.role(r.role))\(Labels.motionLabels.has(r.motion) ? Labels.motionLabels[r.motion] : "")ตลอด") }
        if let i = illustrations, i.used { out.append("มีภาพประกอบแบบ\(Self.looks[i.look.description] ?? "ภาพ")") }
        return out.filter { !$0.isEmpty }
    }

    /// the preferences the questions would have produced, for a cut that follows this style
    func preferences(note: String? = nil) -> JSONObject {
        let sfx = audio.sfxIntensityPct, pct = max(0, min(100, sfx.rounded())), fast = pacing.avgShotSeconds < 1.6
        let lively: Set = ["letter-pop", "word-pop", "wave", "elastic", "scale-bounce", "stamp", "bounce", "swing", "drop", "glitch-in", "shake-in"]
        let moves = lively.contains(text.animationIn) || (textRoles ?? []).contains { lively.contains($0.animationIn) }
        var lines = [
            "เลียนแบบสไตล์คลิปตัวอย่างของผู้ใช้: \(summary)",
            "ฟอนต์ \(text.font) สีหลัก \(text.primaryColor) สีเน้น \(text.highlightColor) ขอบ \(text.strokeColor)\(text.backgroundBox ? " มีกล่องพื้นหลัง" : "") แอนิเมชันเข้า \(text.animationIn)",
            "ซับวางตำแหน่ง \(captions.position) ไม่เกิน \(Self.plain(captions.maxWordsPerLine)) คำต่อบรรทัด เน้นคำแบบ: \(captions.emphasisStyle)",
            "โทนภาพ \(visual.filterPreset) · ซูม \(visual.zoomPunchIns) · ทรานสิชัน \(visual.transitions.isEmpty ? "ตัดตรง" : visual.transitions.joined(separator: ", "))",
            "ฮุก: \(hook)",
        ]
        lines += (textRoles ?? []).map(Self.line)
        if let i = illustrations, i.used {
            lines.append("ใส่ภาพประกอบด้วย op image แบบ \(i.look) กรอบ \(i.frame) \(i.trigger) (~\(Int(i.perMinute.rounded())) ภาพ/นาที ค้าง \(String(format: "%.1f", i.holdSeconds)) วิ วาง \(i.placement) เข้าแบบ \(i.animationIn)\(i.motion != "none" ? " แล้ว \(i.motion)" : ""))")
        }
        lines += plannerDirectives
        lines += avoid.map { "ห้าม: \($0)" }
        if let note, !note.isEmpty { lines.append("ผู้ใช้สั่งเพิ่ม: \(note)") }

        var out = Sound(pct).json
        out["summaryForUser"] = .string(summary)
        out["summaryForPlanner"] = .string(lines.joined(separator: " | "))
        out["captionMode"] = .string(captions.mode)
        out["textEnergy"] = .string(!moves && sfx <= 35 ? "minimal-clean" : moves && sfx >= 55 ? "lively-kinetic" : "balanced-kol")
        out["musicMode"] = .string(audio.musicMode)
        out["pacingStyle"] = .string(pacing.cutStyle == "jump-tight" ? (fast ? "ultra-fast" : "tight-kol") : "natural")
        out["pacingTightnessPct"] = .number(pacing.cutStyle == "natural" ? (pacing.keepsPauses ? 15 : 30) : fast ? 80 : 55)
        out["keepFunnyMoments"] = .bool(pacing.keepsPauses)
        out["directives"] = .list(lines.map { .string($0) })
        if let i = illustrations {
            out["illustrations"] = ["use": .bool(i.used), "look": .string(Labels.imageLooks.has(i.look.description) ? i.look.description : "photo-cutout"), "frame": .string(["none", "rounded", "outline", "shadow", "torn", "circle", "polaroid"].contains(i.frame.description) ? i.frame.description : "outline"), "density": .string(i.perMinute >= 6 ? "many" : i.perMinute >= 2 ? "some" : "few"), "subjects": .list(i.subjects.map { .string($0.description) })]
        }
        return out
    }

    /// how loud the effects are, in the three words the plan reads
    struct Sound {
        let pct: Double
        init(_ pct: Double) { self.pct = pct }
        var json: JSONObject {
            ["sfxIntensityPct": .number(pct),
             "sfxStyle": .string(pct <= 0 ? "none" : pct <= 25 ? "subtle-smooth" : pct <= 55 ? "balanced-kol" : pct <= 80 ? "fun-energetic" : "extreme-viral"),
             "textSfxSync": .string(pct <= 0 ? "none" : pct <= 25 ? "key-headers" : pct <= 60 ? "important-texts" : "almost-all-texts")]
        }
    }

    private static func plain(_ n: Double) -> String { n == n.rounded() ? "\(Int(n))" : "\(n)" }

    private static func line(_ r: TextRoleStyle) -> String {
        var bits = ["preset \(r.preset)", "animationIn \(r.animationIn)"]
        if r.motion != "none" { bits.append("motion \(r.motion) (ขยับตลอดตอนอยู่บนจอ)") }
        if r.rotation != 0 { bits.append("เอียง \(r.rotationVaries ? "สลับ ±" : "")\(Int(r.rotation.rounded()))°") }
        if r.underline { bits.append("ขีดเส้นใต้") }
        if r.arc != 0 { bits.append("โค้ง \(Int(r.arc.rounded()))°") }
        bits.append("ตำแหน่ง \(r.position)")
        return "\(role(r.role)): \(bits.joined(separator: " · ")) เช่น \"\(r.example)\""
    }
}

/// keeps the AI's own names for things out of what people read
func plainWords(_ t: String) -> String {
    t.replacing(/\(?\s*(?:ตาม\s*)?StyleDNA[^)\s]*\)?/.ignoresCase(), with: "ตามสไตล์คลิปตัวอย่าง").replacing(/CreatorMemory/.ignoresCase(), with: "งานเดิมของคุณ").replacing(/\s{2,}/, with: " ")
}

/// the questions come with pictographs now and then; the app draws none
func withoutPictographs(_ t: String) -> String {
    String(String.UnicodeScalarView(t.unicodeScalars.filter { !($0.properties.isEmojiPresentation || $0.value == 0xFE0F || $0.value == 0x200D || ($0.value > 0x238C && $0.properties.isEmoji)) })).replacing(/\s{2,}/, with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
}
