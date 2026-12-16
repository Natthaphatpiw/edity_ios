import Foundation

/// The rules of the timeline. Every change is a new project, so undo is keeping the old one.
/// The same rules run on the website (`lib/editor/ops.ts`) and shape what the AI writes.
enum TimelineOps {
    private static let eps = 1e-4
    private static let shortest = 0.1

    static func id(_ prefix: String) -> String { "\(prefix)_\(UUID().uuidString.prefix(8).lowercased())" }

    static func create(_ name: String = "โปรเจกต์ใหม่", shape: AspectRatio = .n916) -> Project {
        Project(id: id("prj"), name: name, aspectRatio: shape, fps: 30, background: "#000000",
                tracks: [TimelineTrack(id: id("trk"), kind: .video, name: "วิดีโอหลัก"), TimelineTrack(id: id("trk"), kind: .audio, name: "เสียง")])
    }

    // MARK: rows

    static func kind(for clip: Clip) -> TrackKind {
        if clip.isMedia { return .overlay }
        if clip.isAudio { return .audio }
        return clip.isEffect ? .effect : .text
    }

    static func takes(_ kind: TrackKind, _ clip: Clip) -> Bool {
        switch kind {
        case .video, .overlay: clip.isMedia
        case .audio: clip.isAudio
        case .text: clip.isText || clip.isSticker
        default: clip.isEffect
        }
    }

    static func rowName(_ kind: TrackKind) -> String {
        switch kind {
        case .video: "วิดีโอ"
        case .overlay: "ซ้อนภาพ"
        case .text: "ข้อความ"
        case .audio: "เสียง"
        default: "เอฟเฟกต์"
        }
    }

    /// An empty row in its usual place: effects on top, text under them, pictures just over the main row, sound at the bottom.
    static func addTrack(_ p: Project, _ kind: TrackKind) -> (Project, TimelineTrack) {
        let same = p.tracks.filter { $0.kind == kind }.count
        let row = TimelineTrack(id: id("trk"), kind: kind, name: same > 0 ? "\(rowName(kind)) \(same + 1)" : rowName(kind))
        let at: Int = switch kind {
        case .audio: p.tracks.count
        case .overlay: p.mainIndex
        case .effect: 0
        default: p.tracks.firstIndex { $0.kind != .effect } ?? 0
        }
        var n = p
        n.tracks.insert(row, at: at)
        return (n, row)
    }

    /// only an empty row goes; the main row always stays
    static func removeTrack(_ p: Project, _ id: String) -> Project {
        guard let t = p.track(id), t.kind != .video, !p.clips.contains(where: { $0.trackId == id }) else { return p }
        var n = p
        n.tracks.removeAll { $0.id == id }
        return n
    }

    static func change(_ p: Project, track id: String, _ edit: (inout TimelineTrack) -> Void) -> Project {
        guard let i = p.tracks.firstIndex(where: { $0.id == id }) else { return p }
        var n = p
        edit(&n.tracks[i])
        return n
    }

    static func covered(_ p: Project, at t: Double) -> Bool {
        let main = p.main.id
        return p.clips.contains { $0.trackId == main && $0.start <= t + eps && $0.end > t + eps }
    }

    static func isFree(_ p: Project, _ track: String, _ start: Double, _ end: Double, except: String? = nil) -> Bool {
        !p.clips.contains { $0.trackId == track && $0.id != except && $0.start < end - eps && $0.end > start + eps }
    }

    static func findTrack(_ p: Project, _ kind: TrackKind, _ start: Double, _ end: Double, prefer: String? = nil) -> (Project, String) {
        if let prefer, p.track(prefer) != nil, isFree(p, prefer, start, end) { return (p, prefer) }
        let rows = p.tracks.filter { $0.kind == kind && !$0.locked }
        for t in kind == .audio ? rows : rows.reversed() where isFree(p, t.id, start, end) { return (p, t.id) }
        let (n, row) = addTrack(p, kind)
        return (n, row.id)
    }

    /// Empty rows go, the main row and one sound row stay.
    static func prune(_ p: Project) -> Project {
        let used = Set(p.clips.map(\.trackId))
        var n = p
        n.tracks = p.tracks.filter { $0.kind == .video || used.contains($0.id) }
        if !n.tracks.contains(where: { $0.kind == .audio }), let audio = p.tracks.first(where: { $0.kind == .audio }) { n.tracks.append(audio) }
        return n
    }

    // MARK: adding

    static func add(_ p: Project, asset: MediaAsset) -> Project {
        guard p.asset(asset.id) == nil else { return p }
        var n = p
        n.assets.append(asset)
        return n
    }

    /// `clip.trackId` is the row asked for, "" for any
    static func add(_ p: Project, _ clip: Clip) -> Project {
        let wanted = clip.trackId.isEmpty ? nil : clip.trackId
        let onMain = clip.isVideo && (wanted == nil || p.track(wanted!)?.kind == .video)
        var (n, row) = findTrack(p, onMain ? .video : kind(for: clip), clip.start, clip.end, prefer: wanted)
        var c = clip
        c.trackId = row
        n.clips.append(c)
        return n
    }

    static func videoClip(_ a: MediaAsset, at start: Double, from: Double = 0, to: Double? = nil) -> Clip {
        Clip(type: "video", transform: .normal, fit: "cover", filter: .plain, id: id("clp"), start: start, duration: max(0.05, (to ?? a.duration) - from), name: a.name,
             assetId: a.id, trimStart: from, speed: 1, volume: 1, muted: false, fadeIn: 0, fadeOut: 0)
    }

    static func imageClip(_ a: MediaAsset, at start: Double, duration: Double = 3) -> Clip {
        Clip(type: "image", transform: .normal, fit: "cover", filter: .plain, id: id("clp"), start: start, duration: duration, name: a.name, assetId: a.id)
    }

    static func audioClip(_ a: MediaAsset, at start: Double) -> Clip {
        Clip(type: "audio", id: id("clp"), start: start, duration: a.duration, name: a.name, assetId: a.id, trimStart: 0, speed: 1, volume: 1, muted: false, fadeIn: 0, fadeOut: 0)
    }

    static func append(_ before: Project, _ a: MediaAsset, duration: Double? = nil) -> Project {
        let p = add(before, asset: a)
        let main = p.main.id
        let end = p.clips(on: main).reduce(0) { max($0, $1.end) }
        if a.isAudio { return add(p, audioClip(a, at: end)) }
        var c = a.isImage ? imageClip(a, at: end, duration: duration ?? 3) : videoClip(a, at: end)
        c.trackId = main
        var n = p
        n.clips.append(c)
        return n
    }

    // MARK: changing

    static func change(_ p: Project, _ id: String, _ edit: (inout Clip) -> Void) -> Project {
        guard let i = p.clips.firstIndex(where: { $0.id == id }) else { return p }
        var n = p
        edit(&n.clips[i])
        return n
    }

    /// The main row end to end from 0. Other rows never move with it.
    static func pack(_ p: Project, as order: [String]? = nil) -> Project {
        var n = p
        var t = 0.0
        for id in order ?? p.clips(on: p.main.id).map(\.id) {
            guard let i = n.clips.firstIndex(where: { $0.id == id }) else { continue }
            n.clips[i].start = t
            t += n.clips[i].duration
        }
        return n
    }

    static func remove(_ p: Project, _ ids: Set<String>, ripple: Bool? = nil) -> Project {
        let main = p.main.id
        var n = p
        n.clips.removeAll { ids.contains($0.id) }
        return ripple ?? p.clips.contains(where: { ids.contains($0.id) && $0.trackId == main }) ? pack(n) : n
    }

    static func split(_ p: Project, _ id: String, at t: Double) -> (Project, left: String?, right: String?) {
        guard let i = p.clips.firstIndex(where: { $0.id == id }) else { return (p, nil, nil) }
        let c = p.clips[i]
        guard t > c.start + 0.03, t < c.end - 0.03 else { return (p, nil, nil) }
        let cut = t - c.start
        var left = c, right = c
        left.duration = cut
        right.id = self.id("clp")
        right.start = t
        right.duration = c.duration - cut
        if c.runs { right.trimStart = c.from + cut * c.rate }
        right.transition = nil
        right.animationIn = nil
        left.animationOut = nil
        if let zoom = c.zoom {
            left.zoom = zoom.filter { $0.t <= cut }
            right.zoom = zoom.filter { $0.t >= cut }.map { ZoomKey(t: $0.t - cut, scale: $0.scale, x: $0.x, y: $0.y) }
        }
        right.keys = Keyframes.shifted(c.keys, by: -cut)
        if c.runs {
            left.fadeOut = 0
            right.fadeIn = 0
        }
        var n = p
        n.clips.replaceSubrange(i...i, with: [left, right])
        return (n, left.id, right.id)
    }

    static func split(_ p: Project, at t: Double, only ids: Set<String> = []) -> Project {
        p.clips.filter { $0.start < t && $0.end > t && (ids.isEmpty || ids.contains($0.id)) }.reduce(p) { split($0, $1.id, at: t).0 }
    }

    /// seconds of timeline the file still has from the clip's start; nil when nothing limits it
    static func room(_ p: Project, _ c: Clip) -> Double? {
        guard c.runs, !(c.isAudio && c.loop == true), let a = p.asset(c.assetId), a.duration > 0 else { return nil }
        return (a.duration - c.from) / c.rate
    }

    static func trimEnd(_ p: Project, _ id: String, to t: Double) -> Project {
        guard let c = p.clip(id) else { return p }
        return change(p, id) { $0.duration = max(shortest, min(t - c.start, room(p, c) ?? .infinity)) }
    }

    static func trimStart(_ p: Project, _ id: String, to t: Double) -> Project {
        guard let c = p.clip(id) else { return p }
        let end = c.end
        var start = max(0, min(t, end - shortest))
        if c.runs {
            var from = c.from + (start - c.start) * c.rate
            if from < 0 {
                start -= from / c.rate
                from = 0
            }
            let moved = start - c.start
            return change(p, id) { n in
                n.start = start
                n.duration = end - start
                n.trimStart = from
                if c.isVideo, let zoom = c.zoom, !zoom.isEmpty { n.zoom = zoom.map { ZoomKey(t: $0.t - moved, scale: $0.scale, x: $0.x, y: $0.y) }.filter { $0.t >= -eps } }
                n.keys = Keyframes.shifted(c.keys, by: -moved)
            }
        }
        return change(p, id) { n in
            n.start = start
            n.duration = end - start
            n.keys = Keyframes.shifted(c.keys, by: c.start - start)
        }
    }

    /// the same footage, faster or slower; keys stay on the same pictures
    static func setSpeed(_ p: Project, _ id: String, _ speed: Double) -> Project {
        guard let c = p.clip(id), c.runs else { return p }
        let s = speed.clamped(0.25...4)
        let f = c.rate / s
        return change(p, id) { n in
            n.speed = s
            n.duration = c.duration * c.rate / s
            n.keys = Keyframes.scaled(c.keys, by: f)
            if c.isVideo, let zoom = c.zoom, !zoom.isEmpty { n.zoom = zoom.map { ZoomKey(t: $0.t * f, scale: $0.scale, x: $0.x, y: $0.y) } }
        }
    }

    static func shift(_ p: Project, _ track: String, from: Double, by: Double) -> Project {
        var n = p
        for i in n.clips.indices where n.clips[i].trackId == track && n.clips[i].start >= from - eps { n.clips[i].start += by }
        return n
    }

    /// On the main row later clips make way; inside a clip the new one goes after it.
    static func insertOnMain(_ p: Project, _ clip: Clip, at: Double) -> Project {
        let main = p.main.id
        let inside = p.clips(on: main).first { $0.start < at - eps && $0.end > at + eps }
        let start = max(0, inside?.end ?? at)
        var n = shift(p, main, from: start, by: clip.duration)
        var c = clip
        c.trackId = main
        c.start = start
        n.clips.append(c)
        return n
    }

    static func duplicate(_ p: Project, _ id: String) -> (Project, String?) {
        guard var c = p.clip(id) else { return (p, nil) }
        let onMain = c.trackId == p.main.id
        c.start = c.end
        c.id = self.id("clp")
        return (onMain ? insertOnMain(p, c, at: c.start) : add(p, c), c.id)
    }

    static func paste(_ p: Project, _ clips: [Clip], at: Double) -> (Project, [String]) {
        guard let first = clips.map(\.start).min() else { return (p, []) }
        var n = p, ids: [String] = []
        for src in clips.sorted(by: { $0.start < $1.start }) {
            if let a = src.assetId, n.asset(a) == nil { continue }
            var c = src
            c.id = id("clp")
            c.start = max(0, at + (src.start - first))
            let row = n.track(src.trackId)
            if let row, row.kind == .video, !row.locked { n = insertOnMain(n, c, at: c.start) } else {
                c.trackId = row.map { $0.locked ? "" : $0.id } ?? ""
                n = add(n, c)
            }
            ids.append(c.id)
        }
        return (n, ids)
    }

    /// cuts away what lies before or after `t`
    static func cutSide(_ p: Project, _ ids: [String], at t: Double, left: Bool) -> Project {
        ids.reduce(p) { n, id in
            guard let c = n.clip(id), t > c.start + 0.03, t < c.end - 0.03 else { return n }
            return left ? trimStart(n, id, to: t) : trimEnd(n, id, to: t)
        }
    }

    /// Holds one frame: the clip is split at `t` and `still` sits between the halves.
    static func freeze(_ p: Project, _ clip: String, at t: Double, _ still: MediaAsset, duration: Double = 3) -> (Project, String?) {
        guard let c = p.clip(clip), c.isVideo else { return (p, nil) }
        let at = t.clamped(c.start...c.end)
        var n = add(p, asset: still)
        if at > c.start + 0.03, at < c.end - 0.03 { n = split(n, c.id, at: at).0 }
        n = shift(n, c.trackId, from: at, by: duration)
        let hold = Clip(type: "image", transform: Keyframes.place(c, at: at - c.start), fit: c.fit, filter: c.look, flipH: c.flipH == true ? true : nil, flipV: c.flipV == true ? true : nil,
                        crop: c.crop, blend: c.blend, chroma: c.chroma, mask: c.mask, id: id("clp"), trackId: c.trackId, start: at, duration: duration, name: still.name, assetId: still.id)
        n.clips.append(hold)
        return (n, hold.id)
    }

    // MARK: markers

    static func addMarker(_ p: Project, at t: Double) -> Project {
        guard !(p.markers ?? []).contains(where: { abs($0.t - t) < 0.02 }) else { return p }
        var n = p
        n.markers = ((p.markers ?? []) + [Marker(id: id("mrk"), t: max(0, t))]).sorted { $0.t < $1.t }
        return n
    }

    static func change(_ p: Project, marker id: String, _ edit: (inout Marker) -> Void) -> Project {
        var n = p
        guard let i = n.markers?.firstIndex(where: { $0.id == id }) else { return p }
        edit(&n.markers![i])
        n.markers?.sort { $0.t < $1.t }
        return n
    }

    static func removeMarker(_ p: Project, _ id: String) -> Project {
        var n = p
        n.markers?.removeAll { $0.id == id }
        return n
    }

    // MARK: snapping

    static func snapPoints(_ p: Project, except: Set<String> = []) -> [Double] {
        var pts: Set<Double> = [0]
        for m in p.markers ?? [] { pts.insert(m.t) }
        for c in p.clips where !except.contains(c.id) {
            pts.insert(c.start)
            pts.insert(c.end)
        }
        return pts.sorted()
    }
}
