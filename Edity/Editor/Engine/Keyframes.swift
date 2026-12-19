import Foundation

/// Values that move: one interpolation for the player, the export and the sound, and the edits the tools make.
/// Key times are seconds from the clip's start; keys outside the clip stay, they still shape what is left.
enum Keyframes {
    /// two keys closer than this are the same key
    static let near = 0.004
    static let transform = ["x", "y", "scale", "rotation", "opacity"]

    static func limits(_ prop: String) -> ClosedRange<Double> {
        switch prop {
        case "x", "y": -2...3
        case "scale": 0.01...10
        case "rotation": -3600...3600
        case "volume": 0...2
        default: 0...1
        }
    }

    static func value(_ keys: [PropKey]?, at lt: Double, base: Double) -> Double {
        guard let keys, let first = keys.first, let last = keys.last else { return base }
        if lt <= first.t { return first.v }
        if lt >= last.t { return last.v }
        for (a, b) in zip(keys, keys.dropFirst()) where lt >= a.t && lt <= b.t {
            return a.v + (b.v - a.v) * Ease.named(a.ease, curve: a.curve, (lt - a.t) / max(1e-4, b.t - a.t))
        }
        return last.v
    }

    static func place(_ c: Clip, at lt: Double) -> LayerTransform {
        let tr = c.place
        guard let k = c.keys, !k.isEmpty else { return tr }
        // a graph that overshoots (back, bounce, elastic, a curve of one's own) must not flip the picture or pass full opacity
        return LayerTransform(x: value(k["x"], at: lt, base: tr.x), y: value(k["y"], at: lt, base: tr.y), scale: max(0.01, value(k["scale"], at: lt, base: tr.scale)),
                              rotation: value(k["rotation"], at: lt, base: tr.rotation), opacity: value(k["opacity"], at: lt, base: tr.opacity).clamped(0...1))
    }

    static func has(_ c: Clip, _ prop: String) -> Bool { !(c.keys?[prop] ?? []).isEmpty }
    static func key(_ c: Clip, _ prop: String, at lt: Double) -> PropKey? { c.keys?[prop]?.first { abs($0.t - lt) < near } }

    // MARK: reading for the tools

    private static func base(_ c: Clip, _ prop: String) -> Double? {
        if prop == "volume" { return c.runs ? c.gain : nil }
        guard c.isPlaced else { return nil }
        let tr = c.place
        return switch prop {
        case "x": tr.x
        case "y": tr.y
        case "scale": tr.scale
        case "rotation": tr.rotation
        case "opacity": tr.opacity
        default: nil
        }
    }

    static func shown(_ c: Clip, _ prop: String, at lt: Double) -> Double? { base(c, prop).map { value(c.keys?[prop], at: lt, base: $0) } }

    /// every key on the part still shown, earliest first
    static func times(_ c: Clip, _ props: [String]? = nil) -> [Double] {
        var out: [Double] = []
        for (prop, list) in c.keys ?? [:] where props?.contains(prop) ?? true {
            for k in list where k.t >= -near && k.t <= c.duration + near && !out.contains(where: { abs($0 - k.t) < near }) { out.append(k.t) }
        }
        return out.sorted()
    }

    /// keys cut away by a trim or a split
    static func hidden(_ c: Clip, _ prop: String) -> Int { (c.keys?[prop] ?? []).filter { $0.t < -near || $0.t > c.duration + near }.count }

    static func easeAt(_ c: Clip, _ prop: String, at lt: Double) -> KeyEase {
        guard let list = c.keys?[prop], !list.isEmpty else { return .linear }
        return (list.last { $0.t <= lt + near } ?? list[0]).ease ?? .linear
    }

    // MARK: edits

    private static func put(_ keys: [String: [PropKey]]?, _ prop: String, _ list: [PropKey]) -> [String: [PropKey]]? {
        var next = keys ?? [:]
        next[prop] = list.isEmpty ? nil : list.sorted { $0.t < $1.t }
        return next.isEmpty ? nil : next
    }

    private static func settle(_ c: Clip, _ prop: String, _ v: Double) -> Clip {
        var n = c
        if prop == "volume" {
            if c.runs { n.volume = v.clamped(limits(prop)) }
            return n
        }
        guard c.isPlaced else { return c }
        var tr = c.place
        switch prop {
        case "x": tr.x = v
        case "y": tr.y = v
        case "scale": tr.scale = v
        case "rotation": tr.rotation = v
        case "opacity": tr.opacity = v
        default: break
        }
        n.transform = tr
        return n
    }

    /// A value that has keys gets one at `lt`; a value without keys changes where it rests.
    static func write(_ c: Clip, at lt: Double, _ values: [String: Double]) -> Clip {
        var n = c
        for (prop, v) in values where v.isFinite && base(n, prop) != nil {
            if has(n, prop) {
                let list = n.keys?[prop] ?? []
                let old = list.first { abs($0.t - lt) < near }
                let key = PropKey(t: old?.t ?? max(0, lt), v: v.clamped(limits(prop)), ease: old?.ease, curve: old?.curve)
                n.keys = put(n.keys, prop, list.filter { $0 != old } + [key])
            } else { n = settle(n, prop, v) }
        }
        return n
    }

    /// The diamond: takes the key at `lt` away, or adds one holding the value shown there. Losing the last key leaves the value where it was.
    static func toggle(_ c: Clip, _ prop: String, at lt: Double) -> Clip {
        guard let now = shown(c, prop, at: lt) else { return c }
        var n = c
        let list = c.keys?[prop] ?? []
        if let old = key(c, prop, at: lt) {
            n.keys = put(c.keys, prop, list.filter { abs($0.t - lt) >= near })
            return has(n, prop) ? n : settle(n, prop, old.v)
        }
        n.keys = put(c.keys, prop, list + [PropKey(t: max(0, lt), v: now.clamped(limits(prop)))])
        return n
    }

    static func setEase(_ c: Clip, _ prop: String, at lt: Double, _ ease: KeyEase) -> Clip {
        guard var list = c.keys?[prop], !list.isEmpty else { return c }
        let i = list.lastIndex { $0.t <= lt + near } ?? 0
        list[i].ease = ease == .linear ? nil : ease
        // the curve belongs to "custom" alone
        if ease != .custom { list[i].curve = nil }
        var n = c
        n.keys = put(c.keys, prop, list)
        return n
    }

    static func clear(_ c: Clip, _ prop: String, at lt: Double) -> Clip {
        guard let now = shown(c, prop, at: lt), has(c, prop) else { return c }
        var n = c
        n.keys = put(c.keys, prop, [])
        return settle(n, prop, now)
    }

    /// every key of the clip at `from` goes to `to`: dragging a diamond
    static func move(_ c: Clip, from: Double, to: Double) -> Clip {
        let target = max(0, min(c.duration, to))
        var n = c
        for (prop, list) in c.keys ?? [:] {
            guard var moving = list.first(where: { abs($0.t - from) < near }) else { continue }
            let rest = list.filter { $0 != moving && abs($0.t - target) >= near }
            moving.t = target
            n.keys = put(n.keys, prop, rest + [moving])
        }
        return n
    }

    static func remove(_ c: Clip, at lt: Double) -> Clip {
        (c.keys ?? [:]).keys.sorted().reduce(c) { n, prop in key(n, prop, at: lt) == nil ? n : toggle(n, prop, at: lt) }
    }

    static func shifted(_ keys: [String: [PropKey]]?, by: Double) -> [String: [PropKey]]? {
        guard abs(by) >= 1e-6 else { return keys }
        return keys?.mapValues { $0.map { PropKey(t: $0.t + by, v: $0.v, ease: $0.ease, curve: $0.curve) } }
    }

    static func scaled(_ keys: [String: [PropKey]]?, by f: Double) -> [String: [PropKey]]? {
        guard abs(f - 1) >= 1e-6 else { return keys }
        return keys?.mapValues { $0.map { PropKey(t: $0.t * f, v: $0.v, ease: $0.ease, curve: $0.curve) } }
    }
}

extension Comparable {
    func clamped(_ r: ClosedRange<Self>) -> Self { min(max(self, r.lowerBound), r.upperBound) }
}
