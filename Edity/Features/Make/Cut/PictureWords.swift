import UIKit

/// What the plan is told about the person's own pictures and extra clips. The same shapes as the web's `lib/ai/settle.ts`.
enum PictureWords {
    static func note(_ x: CutOrder.Extra) -> JSONValue? { let t = x.note.trimmingCharacters(in: .whitespacesAndNewlines); return t.isEmpty ? nil : .string(String(t.prefix(CutOrder.noteLimit))) }

    /// base64 of small JPEGs on white: a cut-out must not turn black
    static func encode(_ list: [CutOrder.Extra], side: CGFloat, quality: CGFloat) async -> [(CutOrder.Extra, String)] {
        var out: [(CutOrder.Extra, String)] = []
        for x in list { if let i = await x.file.frame(at: 0, side: side), let d = i.onWhite.jpegData(compressionQuality: quality) { out.append((x, d.base64EncodedString())) } }
        return out
    }

    static func pictures(_ list: [CutOrder.Extra], _ notes: JSONObject) -> JSONValue? {
        let rows = list.compactMap { x -> JSONValue? in
            guard let n = notes[x.id]?.object else { return nil }
            var o: JSONObject = ["id": .string(x.id), "name": .string(x.file.name), "width": .number(x.file.width), "height": .number(x.file.height)]
            for k in ["description", "shows", "text", "kind", "orientation", "readsSmall", "userPrompt"] { o[k] = n[k] }
            return .object(o)
        }
        return rows.isEmpty ? nil : .list(rows)
    }

    static func extras(_ list: [CutOrder.Extra], _ notes: JSONObject) -> JSONValue? {
        let rows = list.map { x -> JSONValue in
            let f = x.file
            var o: JSONObject = notes[x.id]?.object ?? ["description": .string(String((f.name as NSString).deletingPathExtension.prefix(60))), "shows": "", "bestStart": 0, "bestEnd": .number(min(f.duration > 0 ? f.duration : 4, 4)), "orientation": .string(f.width > f.height * 1.15 ? "landscape" : f.height > f.width * 1.15 ? "portrait" : "square"), "suggestedPlacement": "pip", "suggestedMoment": ""]
            o["id"] = .string(x.id); o["name"] = .string(f.name); o["duration"] = .number(f.duration); o["width"] = .number(f.width); o["height"] = .number(f.height)
            if let n = note(x) { o["userPrompt"] = n }
            return .object(o)
        }
        return rows.isEmpty ? nil : .list(rows)
    }
}

extension UIImage {
    var onWhite: UIImage {
        let f = UIGraphicsImageRendererFormat.default()
        f.scale = 1; f.opaque = true
        let s = CGSize(width: size.width * scale, height: size.height * scale)
        return UIGraphicsImageRenderer(size: s, format: f).image { c in UIColor.white.setFill(); c.fill(CGRect(origin: .zero, size: s)); draw(in: CGRect(origin: .zero, size: s)) }
    }
}

/// The answers read as preferences without the AI: when the stage that sums them up fails.
@MainActor
enum PlainPreferences {
    static func make(_ ask: ClarifyPayload, _ r: CutQuestions.Reply, brief: JSONValue?) -> JSONObject {
        let density = brief?["audio"]?["sfxDensity"]?.string, cut = brief?["pacing"]?["cutAggressiveness"]?.string, look = brief?["stylePreset"]?.string
        var sfx: Double = density == "high" ? 70 : density == "low" ? 20 : density == "none" ? 0 : 45, pace: Double = cut == "low" ? 25 : cut == "high" ? 75 : 50
        let lines = ask.questions.compactMap { q -> String? in
            let words = r.custom[q.id]?.trimmingCharacters(in: .whitespaces) ?? ""
            if q.inputType == .slider, let s = q.slider, let v = r.answers[q.id]?.number {
                if q.topic == "sfx" { sfx = v }
                if q.topic == "pacing" { pace = v }
                return "\(q.topic): \(s.text(v))\(s.zones.first { v >= $0.min && v <= $0.max }.map { " (\($0.label))" } ?? "")"
            }
            let picks = (r.answers[q.id]?.list ?? []).compactMap(\.string)
            if picks.first == CutQuestions.own, !words.isEmpty { return "\(q.topic) (ผู้ใช้กำหนดเอง): \(words)" }
            var names = (q.options ?? []).filter { picks.contains($0.id) }.map(\.label)
            if !words.isEmpty { names.append("เพิ่มเติม: \(words)") }
            return names.isEmpty ? nil : "\(q.topic): \(names.joined(separator: ", "))"
        }
        let clean = look == "beauty-glam" || look == "lemon8-minimal"
        var o = StyleDNA.Sound(sfx).json
        o["summaryForUser"] = .string(lines.isEmpty ? "ใช้ค่าแนะนำ" : lines.joined(separator: ", "))
        o["summaryForPlanner"] = .string(lines.joined(separator: " | ") + (r.note.isEmpty ? "" : " | เพิ่มเติม: \(r.note)"))
        o["captionMode"] = brief?["captions"]?["mode"] ?? "selective-focus"
        o["textArchetype"] = .string(clean ? "editorial-clean" : "kol-pro")
        o["textEnergy"] = .string(clean ? "minimal-clean" : "balanced-kol")
        o["musicMode"] = .string(brief?["audio"]?["music"]?.string == "none" ? "none" : "subtle-bed")
        o["pacingTightnessPct"] = .number(pace)
        o["pacingStyle"] = .string(pace <= 30 ? "natural" : pace <= 70 ? "tight-kol" : "ultra-fast")
        o["keepFunnyMoments"] = true
        o["directives"] = .list(lines.map { .string($0) })
        return o
    }
}
