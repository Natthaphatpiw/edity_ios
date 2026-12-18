import Foundation

// Everything that puts something new on the timeline, with the website's starting values.
extension EditorModel {
    /// Files picked from the phone. The first one starts the main row; the rest wait in "คลิปของฉัน" unless asked onto the timeline.
    func take(_ files: [MediaFile], onTimeline: Bool = false) {
        guard !files.isEmpty else { return }
        let isNew = project.clips.isEmpty && project.assets.isEmpty && project.name == TimelineOps.create().name
        if isNew, let first = files.first { rename(first.name.replacingOccurrences(of: #"\.[^.]+$"#, with: "", options: .regularExpression)) }
        commit { p in
            files.map(\.asset).reduce(p) { n, a in
                let empty = n.clips(on: n.main.id).isEmpty
                return onTimeline || (empty && !a.isAudio) ? TimelineOps.append(n, a) : TimelineOps.add(n, asset: a)
            }
        }
    }

    /// the + on a file of the shelf
    func add(_ a: MediaAsset, at: Double? = nil) {
        let t = at ?? time
        if a.isAudio {
            let c = TimelineOps.audioClip(a, at: t)
            commit(select: [c.id]) { TimelineOps.add(TimelineOps.add($0, asset: a), c) }
        } else if a.isImage, TimelineOps.covered(project, at: t) { addLayer(a, at: t) } else {
            commit { TimelineOps.append($0, a) }
            if let last = project.clips(on: project.main.id).last { select([last.id], reveal: true) }
        }
    }

    /// A picture or video on a row above the main clip. A picture comes as a small framed one, so it does not hide the footage.
    func addLayer(_ a: MediaAsset, at: Double? = nil, newRow: Bool = false) {
        guard !a.isAudio else { return add(a, at: at) }
        let t = at ?? time
        var c = a.isVideo ? TimelineOps.videoClip(a, at: t) : TimelineOps.imageClip(a, at: t)
        if a.isImage {
            c.fit = "contain"
            c.transform?.scale = 0.6
        }
        var row = "", made = false
        commit(select: [c.id]) { old in
            let p = TimelineOps.add(old, asset: a)
            var (n, id) = newRow ? { let (q, r) = TimelineOps.addTrack(p, .overlay); return (q, r.id) }() : TimelineOps.findTrack(p, .overlay, t, t + c.duration)
            made = n.tracks.count > p.tracks.count
            row = n.track(id)?.name ?? ""
            c.trackId = id
            n.clips.append(c)
            return n
        }
        say(made ? "เพิ่มแถวใหม่ “\(row)” เหนือคลิปหลักแล้ว" : "วางบนแถว “\(row)” เหนือคลิปหลักแล้ว")
    }

    func addRow(_ kind: TrackKind) {
        var name = ""
        commit { p in
            let (n, row) = TimelineOps.addTrack(p, kind)
            name = row.name
            return n
        }
        say("เพิ่มแถว “\(name)” แล้ว")
    }

    /// Music starts at 0, runs as long as the clip, loops and steps back while somebody speaks. An effect lands at the playhead.
    func add(_ s: ShelfSound) {
        var c = TimelineOps.audioClip(s.asset, at: s.isMusic ? 0 : time)
        c.role = s.isMusic ? "music" : "sfx"
        c.volume = s.isMusic ? 0.25 : s.volume ?? 0.55
        c.loop = s.isMusic
        c.duck = s.isMusic
        if s.isMusic {
            (c.fadeIn, c.fadeOut) = (0.5, 1)
            c.duration = length > 0 ? length : s.duration
        }
        commit(select: [c.id]) { TimelineOps.add(TimelineOps.add($0, asset: s.asset), c) }
        say("วาง “\(s.asset.name)” บนไทม์ไลน์แล้ว", .good)
    }

    static func text(_ preset: EditorCatalog.TextLook, _ words: String, at t: Double, duration: Double = 3) -> Clip {
        var place = LayerTransform.normal
        place.y = switch preset.role { case "caption": 0.64; case "cta": 0.8; case "price": 0.62; default: 0.2 }
        return Clip(type: "text", transform: place, animationIn: ClipAnimation(type: preset.role == "caption" ? .none : .fade, duration: 0.2), id: TimelineOps.id("clp"), start: t, duration: duration,
                    name: String(words.prefix(24)), role: preset.role, text: words, style: preset.style)
    }

    func addText(_ id: String) {
        let preset = EditorCatalog.text(id)
        let c = Self.text(preset, preset.role == "caption" ? "พิมพ์ซับตรงนี้" : preset.label, at: time)
        commit(select: [c.id]) { TimelineOps.add($0, c) }
        open(.text)
    }

    func addSticker(_ emoji: String) {
        var place = LayerTransform.normal
        (place.x, place.y) = (0.75, 0.35)
        let c = Clip(type: "sticker", transform: place, animationIn: ClipAnimation(type: .pop, duration: 0.3), id: TimelineOps.id("clp"), start: time, duration: 2, emoji: emoji, size: 160)
        commit(select: [c.id]) { TimelineOps.add($0, c) }
    }

    func addEffect(_ kind: EffectKind) {
        let c = Clip(type: "effect", id: TimelineOps.id("clp"), start: time, duration: kind == .flash ? 0.4 : kind == .zoomPulse ? 0.6 : 1.5, effect: kind, intensity: 0.8)
        commit(select: [c.id]) { TimelineOps.add($0, c) }
        say("วาง “\(Labels.effectLabels[kind.rawValue])” ที่หัวอ่านแล้ว", .good)
    }

    /// how a picture of each look sits on the clip at first
    private static let looks: [String: (ImageFrame, Bool, Double)] = [
        "photo-cutout": (.outline, true, 0.38), "cartoon": (.outline, true, 0.36), "3d": (.none, true, 0.36), "flat-icon": (.none, true, 0.28), "realistic": (.polaroid, false, 0.46), "painting": (.torn, false, 0.46),
    ]

    /// a picture that was found or drawn: lower right, clear of a talking face and over the captions
    func addPicture(_ a: MediaAsset, look: String, at: Double? = nil) {
        let (frame, floats, width) = Self.looks[look] ?? (.outline, true, 0.38)
        let f = project.aspectRatio.frame, s = a.pixels ?? CGSize(width: 1, height: 1)
        let shown = min(f.width, f.height * s.width / s.height) / f.width
        var motion = floats ? EditorCatalog.motion(.float) : nil
        motion?.amount = 0.22
        let c = Clip(type: "image", transform: LayerTransform(x: 0.72, y: 0.56, scale: width / max(0.05, shown), rotation: 0, opacity: 1), fit: "contain", filter: .plain, animationIn: ClipAnimation(type: .pop, duration: 0.35),
                     animationOut: ClipAnimation(type: .fade, duration: 0.2), frame: frame, motion: motion, id: TimelineOps.id("clp"), start: at ?? time, duration: 3, name: a.name, assetId: a.id)
        commit(select: [c.id]) { TimelineOps.add(TimelineOps.add($0, asset: a), c) }
    }

    /// another picture in the same place, size and movement
    func swapPicture(_ id: String, with a: MediaAsset) {
        commit(select: [id]) { p in
            TimelineOps.change(TimelineOps.add(p, asset: a), id) { c in
                guard c.isImage else { return }
                c.assetId = a.id
                c.name = a.name
            }
        }
    }

    // MARK: looks of what is there

    /// whose beginnings a transition goes to: the picked pictures, or the one under the playhead
    var joined: [Clip] {
        let some = picked.filter(\.isMedia)
        return some.isEmpty ? project.clips.first { $0.isMedia && $0.start <= time && time < $0.end }.map { [$0] } ?? [] : some
    }

    func apply(_ type: TransitionType) -> Bool {
        let ids = joined.map(\.id)
        guard !ids.isEmpty else { return false }
        commit { p in ids.reduce(p) { TimelineOps.change($0, $1) { $0.transition = ClipTransition(type: type, duration: 0.4) } } }
        return true
    }

    /// on the picked pictures, or on every one when none is picked
    func apply(_ look: EditorCatalog.Look) {
        let ids = Set(picked.filter(\.isMedia).map(\.id))
        commit { p in
            var n = p
            for i in n.clips.indices where n.clips[i].isMedia && (ids.isEmpty || ids.contains(n.clips[i].id)) { n.clips[i].filter = look.filter }
            return n
        }
    }

    /// the look of one caption is the look of all
    func captionLook(_ preset: EditorCatalog.TextLook) {
        commit { p in
            var n = p
            for i in n.clips.indices where n.clips[i].isCaption { n.clips[i].style = preset.style }
            return n
        }
    }
}

extension MediaFile {
    /// as the project writes it down: the address stays empty, the file is found by its id
    var asset: MediaAsset {
        MediaAsset(id: id, kind: kind == .video ? .video : kind == .image ? .image : .audio, name: name, duration: duration, width: kind == .audio ? nil : width, height: kind == .audio ? nil : height,
                   hasAudio: kind == .image ? nil : hasAudio, source: "upload")
    }
}
