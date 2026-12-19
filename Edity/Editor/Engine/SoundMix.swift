import Foundation

/// Everything that sounds in a project, mixed from any moment on. The player and the export use this same mix.
final class SoundMix: @unchecked Sendable {
    private struct Voice {
        var sound: SoundFile
        var start: Double, end: Double
        var from: Double, rate: Double
        var loops: Bool
        var gain: Double
        var keys: [PropKey]?
        var fadeIn: Double, fadeOut: Double
        var ducks: Bool
    }

    private var voices: [Voice] = []
    /// when somebody speaks
    private var speech: [(Double, Double)] = []
    private static let low = 0.32, ramp = 0.15

    /// asset ids whose sound is needed
    static func sounding(_ p: Project) -> [Clip] {
        let silent = Set(p.tracks.filter(\.muted).map(\.id))
        return p.clips.filter { c in
            guard c.runs, !c.isMuted, !silent.contains(c.trackId), let a = p.asset(c.assetId), a.hasAudio != false else { return false }
            return c.keys?["volume"].flatMap { $0.isEmpty ? nil : $0.contains { $0.v > 0 } } ?? (c.gain > 0)
        }
    }

    /// `at` finds the sound of an asset; what is not ready yet is left out
    init(_ p: Project, _ at: (String) -> SoundFile?) {
        for c in Self.sounding(p) {
            guard let a = c.assetId, let s = at(a) else { continue }
            var fi = max(0, c.fadeIn ?? 0), fo = max(0, c.fadeOut ?? 0)
            if c.isVideo {
                // a cut in the middle of a sound clicks without this
                let soft = min(0.012, c.duration * 0.1)
                (fi, fo) = (max(fi, soft), max(fo, soft))
            }
            if fi + fo > c.duration, fi + fo > 0 {
                let f = c.duration / (fi + fo)
                (fi, fo) = (fi * f, fo * f)
            }
            let keys = c.keys?["volume"].flatMap { $0.isEmpty ? nil : $0 }
            voices.append(Voice(sound: s, start: c.start, end: c.end, from: c.from, rate: c.rate, loops: c.isAudio && c.loop == true, gain: min(2, c.gain), keys: keys, fadeIn: fi, fadeOut: fo, ducks: c.isAudio && c.duck == true && c.role != "voice"))
        }
        guard voices.contains(where: \.ducks) else { return }
        // somebody speaks in every sounding video clip, and in a voice clip (a recording, or sound taken out of a video)
        let talking = Self.sounding(p).filter { ($0.isVideo && p.asset($0.assetId)?.hasAudio == true) || ($0.isAudio && $0.role == "voice") }.map { ($0.start, $0.end) }.sorted { $0.0 < $1.0 }
        for (a, b) in talking {
            if let last = speech.last, a - last.1 < 0.45 { speech[speech.count - 1].1 = max(last.1, b) } else { speech.append((a, b)) }
        }
    }

    var isSilent: Bool { voices.isEmpty }

    private func level(_ v: Voice, _ t: Double) -> Double {
        let lt = t - v.start, left = v.end - t
        var g = v.keys.map { min(2, max(0, Keyframes.value($0, at: lt, base: 1))) } ?? v.gain
        if v.fadeIn > 0, lt < v.fadeIn { g *= max(0, lt / v.fadeIn) }
        if v.fadeOut > 0, left < v.fadeOut { g *= max(0, left / v.fadeOut) }
        if v.ducks {
            var down = 0.0
            for (a, b) in speech where t > a - Self.ramp && t < b + Self.ramp { down = max(down, min(1, t < a ? 1 - (a - t) / Self.ramp : t > b ? 1 - (t - b) / Self.ramp : 1)) }
            g *= 1 - (1 - Self.low) * down
        }
        return g
    }

    /// adds nothing but fills: `out` holds left and right in turn, `count` pairs from frame `first` (48,000 a second)
    func fill(_ out: UnsafeMutablePointer<Float>, from first: Int, count: Int) {
        out.update(repeating: 0, count: count * 2)
        let rate = SoundFile.rate, step = 32
        for v in voices {
            let a = max(first, Int((v.start * rate).rounded())), b = min(first + count, Int((v.end * rate).rounded()))
            guard a < b, v.sound.frames > 1 else { continue }
            let total = v.sound.frames
            let origin = v.loops ? (v.from * rate).truncatingRemainder(dividingBy: Double(total)) : v.from * rate
            v.sound.read { s in
                var i = a
                var g0 = level(v, Double(a) / rate)
                while i < b {
                    let n = min(step, b - i)
                    let g1 = level(v, Double(i + n) / rate)
                    for j in 0..<n {
                        var pos = origin + (Double(i + j) / rate - v.start) * rate * v.rate
                        if v.loops { pos = pos.truncatingRemainder(dividingBy: Double(total)) }
                        guard pos >= 0, pos < Double(total) else { continue }
                        let g = Float(g0 + (g1 - g0) * Double(j) / Double(n)) / 32768
                        let k = Int(pos), f = Float(pos - Double(k)), o = (i + j - first) * 2
                        if f < 1e-4 {
                            out[o] += Float(s[k * 2]) * g
                            out[o + 1] += Float(s[k * 2 + 1]) * g
                            continue
                        }
                        func at(_ q: Int) -> Int { v.loops ? (q + total) % total : min(max(0, q), total - 1) }
                        let p0 = at(k - 1) * 2, p1 = k * 2, p2 = at(k + 1) * 2, p3 = at(k + 2) * 2
                        for c in 0..<2 {
                            let y0 = Float(s[p0 + c]), y1 = Float(s[p1 + c]), y2 = Float(s[p2 + c]), y3 = Float(s[p3 + c])
                            let c1 = (y2 - y0) / 2, c2 = y0 - 2.5 * y1 + 2 * y2 - y3 / 2, c3 = (y3 - y0) / 2 + 1.5 * (y1 - y2)
                            out[o + c] += (((c3 * f + c2) * f + c1) * f + y1) * g
                        }
                    }
                    g0 = g1
                    i += n
                }
            }
        }
    }
}

/// Holds the peaks of the whole mix near -1.5 dB, looking 3 ms ahead so nothing slips through.
final class SoundLimiter {
    private var envelope: Float = 0
    private let ahead = 144
    private var room: [Float] = []

    /// `mix` goes straight to `out`, `count` pairs from frame `first`
    func run(_ mix: SoundMix, into out: UnsafeMutablePointer<Float>, from first: Int, count: Int) {
        let n = count + ahead
        if room.count < n * 2 { room = [Float](repeating: 0, count: n * 2) }
        let rise = exp(-1 / Float(0.003 * SoundFile.rate)), fall = exp(-1 / Float(0.08 * SoundFile.rate))
        room.withUnsafeMutableBufferPointer { r in
            mix.fill(r.baseAddress!, from: first, count: n)
            for i in 0..<count {
                let j = (i + ahead) * 2
                let peak = max(abs(r[j]), abs(r[j + 1]))
                // dB the loudest moment ahead has to come down: ratio 12 over a knee of 4 dB
                let over = peak > 1e-5 ? 20 * log10(peak) + 1.5 : -90
                let need: Float = over <= -2 ? 0 : over < 2 ? (1 - 1 / 12) * (over + 2) * (over + 2) / 8 : over * (1 - 1 / 12)
                envelope = need > envelope ? rise * envelope + (1 - rise) * need : fall * envelope + (1 - fall) * need
                let g = envelope < 0.01 ? 1 : pow(10, -envelope / 20)
                out[i * 2] = max(-1, min(1, r[i * 2] * g))
                out[i * 2 + 1] = max(-1, min(1, r[i * 2 + 1] * g))
            }
        }
    }

    func reset() { envelope = 0 }
}
