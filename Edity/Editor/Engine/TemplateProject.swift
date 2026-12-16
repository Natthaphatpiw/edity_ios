import CoreGraphics
import CoreText
import Foundation
import ImageIO

/// A template as a project: every slot a card that says what to film, texts, sounds and stickers in their places.
enum TemplateProject {
    private static let height: [String: Double] = ["top": 0.165, "upper": 0.27, "middle": 0.5, "lower": 0.66, "bottom": 0.76]
    private static let corner: [String: (Double, Double)] = ["top-left": (0.2, 0.2), "top-right": (0.8, 0.2), "bottom-left": (0.2, 0.7), "bottom-right": (0.8, 0.7), "center": (0.5, 0.5)]

    static func motion(_ name: String, _ d: Double) -> [ZoomKey]? {
        switch name {
        case "punch-in": [ZoomKey(t: 0, scale: 1, x: 0.5, y: 0.5), ZoomKey(t: min(0.22, d / 3), scale: 1.16, x: 0.5, y: 0.45)]
        case "slow-push": [ZoomKey(t: 0, scale: 1, x: 0.5, y: 0.5), ZoomKey(t: d, scale: 1.12, x: 0.5, y: 0.5)]
        default: nil
        }
    }

    static func make(_ spec: TemplateSpec, name: String, templateId: String? = nil) -> Project {
        var p = TimelineOps.create(name.isEmpty ? "เทมเพลตใหม่" : name, shape: spec.aspectRatio)
        p.templateId = templateId
        let main = p.main.id, look = EditorCatalog.look(spec.filterPreset)
        var starts: [Double] = [], t = 0.0
        for (i, slot) in spec.slots.enumerated() {
            starts.append(t)
            let title = "ช่อง \(i + 1): \(slot.label)"
            let card = SlotCard.address(i, of: spec.slots.count, slot.label, slot.hint, spec.aspectRatio)
            let size = SlotCard.size(spec.aspectRatio)
            let a = MediaAsset(id: TimelineOps.id("ast"), kind: .image, name: title, url: card, width: size.width, height: size.height, source: "placeholder",
                               slot: MediaAssetSlot(index: Double(i), label: slot.label, hint: slot.hint))
            p.assets.append(a)
            var c = TimelineOps.imageClip(a, at: t, duration: slot.duration)
            c.trackId = main
            if let look { c.filter = look.filter }
            if i > 0, slot.transition != "none", Labels.transitionLabels.has(slot.transition) { c.transition = ClipTransition(type: TransitionType(rawValue: slot.transition), duration: 0.35) }
            c.zoom = motion(slot.motion.rawValue, slot.duration)
            p.clips.append(c)
            t += slot.duration
        }
        let total = t
        func at(_ slot: Double, _ offset: Double) -> Double {
            let i = Int(slot)
            return min(max(0, (starts.indices.contains(i) ? starts[i] : 0) + max(0, offset)), max(0, total - 0.3))
        }
        for x in spec.texts {
            let preset = EditorCatalog.text(x.preset), start = at(x.slot, x.offset)
            var place = LayerTransform.normal
            place.y = height[x.position.rawValue] ?? 0.2
            p = TimelineOps.add(p, Clip(type: "text", transform: place, animationIn: ClipAnimation(type: Labels.animationLabels.has(x.animationIn) ? AnimationType(rawValue: x.animationIn) : .pop, duration: 0.35),
                                        id: TimelineOps.id("clp"), start: start, duration: max(0.4, min(x.duration, total - start)), name: String(x.text.prefix(24)), role: preset.role, text: x.text,
                                        style: preset.style, highlights: x.highlights.isEmpty ? nil : x.highlights))
        }
        for s in spec.sfx {
            guard let sound = ShelfSound.find(s.id) else { continue }
            p = TimelineOps.add(p, asset: sound.asset)
            var c = TimelineOps.audioClip(sound.asset, at: at(s.slot, s.offset))
            c.role = "sfx"
            c.volume = sound.volume ?? 0.48
            p = TimelineOps.add(p, c)
        }
        for s in spec.stickers {
            let start = at(s.slot, s.offset)
            var place = LayerTransform.normal
            if let (x, y) = corner[s.corner.rawValue] { (place.x, place.y) = (x, y) }
            p = TimelineOps.add(p, Clip(type: "sticker", transform: place, animationIn: ClipAnimation(type: .pop, duration: 0.3), id: TimelineOps.id("clp"), start: start,
                                        duration: max(0.5, min(s.duration, total - start)), emoji: s.emoji, size: 170))
        }
        if spec.music != "none", total > 0, let song = ShelfSound.music.first(where: { $0.id == spec.music }) {
            p = TimelineOps.add(p, asset: song.asset)
            var c = TimelineOps.audioClip(song.asset, at: 0)
            (c.role, c.duration, c.volume, c.loop, c.duck, c.fadeOut) = ("music", total, 0.32, true, true, 0.8)
            p = TimelineOps.add(p, c)
        }
        return p
    }

    /// The user's footage in place of a card, with the slot's length, look and movement. Short footage is slowed to half speed at most.
    static func fill(_ p: Project, _ clipId: String, with a: MediaAsset) -> Project {
        guard let i = p.clips.firstIndex(where: { $0.id == clipId }), p.clips[i].isMedia else { return p }
        let old = p.clips[i]
        var n = TimelineOps.add(p, asset: a)
        if a.isImage {
            n.clips[i].assetId = a.id
            n.clips[i].name = a.name
        } else {
            let speed = a.duration >= old.duration ? 1 : max(0.5, a.duration / old.duration)
            var c = TimelineOps.videoClip(a, at: old.start, to: min(a.duration, old.duration * speed))
            (c.trackId, c.speed, c.duration) = (old.trackId, speed, min(old.duration, a.duration / speed))
            (c.filter, c.transition, c.zoom) = (old.filter ?? .plain, old.transition, old.zoom)
            n.clips[i] = c
        }
        if let gone = old.assetId, p.asset(gone)?.isPlaceholder == true, !n.clips.contains(where: { $0.assetId == gone }) { n.assets.removeAll { $0.id == gone } }
        return n
    }
}

/// The quiet card in an empty slot: its number, what to film and how.
enum SlotCard {
    static func size(_ shape: AspectRatio) -> CGSize { CGSize(width: shape.frame.width / 2, height: shape.frame.height / 2) }

    static func address(_ i: Int, of total: Int, _ label: String, _ hint: String, _ shape: AspectRatio) -> String {
        guard let image = draw(i, total, label, hint, size(shape)) else { return "" }
        return jpeg(image, quality: 0.86).map { "data:image/jpeg;base64,\($0.base64EncodedString())" } ?? ""
    }

    /// a card whose picture did not come along is drawn again from what it says
    static func image(_ a: MediaAsset) -> CGImage? {
        guard !a.url.hasPrefix("data:"), let slot = a.slot else { return nil }
        return draw(Int(slot.index), nil, slot.label, slot.hint, a.pixels ?? CGSize(width: 540, height: 960))
    }

    static func jpeg(_ image: CGImage, quality: Double) -> Data? {
        let out = NSMutableData()
        guard let d = CGImageDestinationCreateWithData(out, "public.jpeg" as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(d, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(d) ? out as Data : nil
    }

    private static func draw(_ i: Int, _ total: Int?, _ label: String, _ hint: String, _ size: CGSize) -> CGImage? {
        guard let b = Bitmap(width: Int(size.width), height: Int(size.height)) else { return nil }
        let g = b.context, w = size.width, h = size.height
        let ink = InkColour("#16191d")!
        func faded(_ a: Double) -> CGColor { InkColour(r: ink.r, g: ink.g, b: ink.b, a: a).cg }
        g.setFillColor(InkColour(i % 2 == 1 ? "#eef7d6" : "#e6f5ff")!.cg)
        g.fill(CGRect(origin: .zero, size: size))
        g.setLineDash(phase: 0, lengths: [10, 8])
        g.setLineWidth(3)
        g.setStrokeColor(faded(0.28))
        g.stroke(CGRect(x: 22, y: 22, width: w - 44, height: h - 44))
        func write(_ text: String, _ weight: Double, _ px: CGFloat, _ colour: CGColor, at y: CGFloat, step: CGFloat = 0, rows: Int = 1) -> CGFloat {
            let font = VideoFonts.face("noto-sans-thai", weight: weight, size: px.rounded()).font
            var line = "", out: [String] = [], y = y
            for word in TextLayout.words(text) {
                if !line.isEmpty, TextLayout.measure(line + word, font, 0) > w - 100 {
                    out.append(line)
                    line = word
                } else { line += word }
            }
            for row in (out + [line]).prefix(rows) {
                g.saveGState()
                g.translateBy(x: 50, y: y)
                g.scaleBy(x: 1, y: -1)
                g.setFillColor(colour)
                g.textPosition = .zero
                CTLineDraw(CTLineCreateWithAttributedString(NSAttributedString(string: row, attributes: [
                    NSAttributedString.Key(kCTFontAttributeName as String): font, NSAttributedString.Key(kCTForegroundColorFromContextAttributeName as String): true,
                ])), g)
                g.restoreGState()
                y += step
            }
            return y
        }
        _ = write("\(i + 1)", 700, w * 0.3, ink.cg, at: h * 0.36)
        _ = write(total.map { "ช่องที่ \(i + 1) จาก \($0)" } ?? "ช่องที่ \(i + 1)", 500, w * 0.045, faded(0.55), at: h * 0.42)
        let y = write(label, 600, w * 0.075, ink.cg, at: h * 0.52, step: w * 0.095, rows: 4)
        _ = write(hint, 400, w * 0.05, faded(0.7), at: y + w * 0.02, step: w * 0.07, rows: 4)
        _ = write("แทนที่ด้วยคลิปของคุณในหน้าตัดต่อ", 500, w * 0.042, faded(0.5), at: h - 56)
        return g.makeImage()
    }
}
