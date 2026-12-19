@testable import Edity
import CoreGraphics
import Foundation

/// The editor's numbers against the website's. Every function returns what is wrong; nothing = the same.
enum EditorChecks {
    private static func far(_ a: Double, _ b: Double, _ by: Double = 6e-5) -> Bool { !(abs(a - b) <= by) }

    static func easing() -> [String] {
        let at = [0.1, 0.25, 0.5, 0.75, 0.9]
        let rows: [(String, (Double) -> Double, [Double])] = [
            ("out", Ease.out, [0.271, 0.5781, 0.875, 0.9844, 0.999]), ("in-out", Ease.inOut, [0.004, 0.0625, 0.5, 0.9375, 0.996]),
            ("back", Ease.outBack, [0.4088, 0.8174, 1.0877, 1.0641, 1.0143]), ("bounce", Ease.outBounce, [0.0756, 0.4727, 0.7656, 0.9727, 0.9881]),
        ]
        return rows.flatMap { name, f, want in zip(at, want).compactMap { far(f($0), $1) ? "\(name) \($0): \(f($0)) not \($1)" : nil } }
    }

    /// animations, transitions and motion
    static func moves() -> [String] {
        var wrong: [String] = [], part = ""
        for line in EditorValues.moves.split(separator: "\n").map(String.init) {
            let words = line.split(separator: " ", maxSplits: 3).map(String.init)
            if !line.contains("{") { part = words[0]; continue }
            let want = (try? JSONDecoder().decode([String: Double].self, from: Data(line[line.firstIndex(of: "{")!...].utf8))) ?? [:]
            var m = MoveState()
            switch words[0] {
            case "in", "out": m.animate(AnimationType(rawValue: words[2]), Double(words[1])!, 1080, 1920, coming: words[0] == "in")
            case _ where part == "transitions": m = alone(TransitionType(rawValue: words[1]), Double(words[0])!)
            default: if let d = EditorCatalog.motion(LoopMotionType(rawValue: words[0])) { m.move(d, 1.3, 1080, 1920) }
            }
            for (name, value, rest) in fields(m) where far(value, want[name] ?? rest) { wrong.append("\(line): \(name) is \(value)") }
        }
        return wrong
    }

    /// A clip coming in with nothing going out before it, as the one state the older test values are written in.
    private static func alone(_ type: TransitionType, _ p: Double) -> MoveState {
        var m = MoveState()
        for step in CutMix.steps(type, p, hasA: false, 1080, 1920, pivot: CGPoint(x: 540, y: 960)) {
            switch step {
            case .b(let b, _): (m.alpha, m.dx, m.dy, m.scale, m.blur) = (b.alpha, b.dx, b.dy, b.scale, b.blur)
            case .fill(let white, let alpha): if white { m.flash = alpha } else { m.dark = alpha }
            case .a: break
            }
        }
        return m
    }

    private static func fields(_ m: MoveState) -> [(String, Double, Double)] {
        [("alpha", m.alpha, 1), ("scale", m.scale, 1), ("scaleX", m.scaleX, 1), ("scaleY", m.scaleY, 1), ("rot", m.rot, 0), ("dx", m.dx, 0), ("dy", m.dy, 0), ("blur", m.blur, 0), ("wipe", m.wipe, 1), ("split", m.split, 1),
         ("flash", m.flash, 0), ("dark", m.dark, 0), ("reveal", m.reveal, 1), ("letterPop", m.letterPop, 1), ("wordPop", m.wordPop, 1), ("wave", m.wave, 1), ("extraTracking", m.extraTracking, 0), ("glitch", m.glitch, 0)]
    }

    static func keys() -> [String] {
        var wrong: [String] = []
        func same(_ what: String, _ got: Double, _ want: Double, _ by: Double = 6e-5) { if far(got, want, by) { wrong.append("\(what): \(got) not \(want)") } }
        let zoom = ZoomKey.at([ZoomKey(t: 0, scale: 1, x: 0.5, y: 0.5), ZoomKey(t: 0.22, scale: 1.16, x: 0.5, y: 0.45)], 0.11)
        same("zoom scale", zoom?.scale ?? 0, 1.08)
        same("zoom y", zoom?.y ?? 0, 0.475)
        let list = [PropKey(t: 0, v: 0.5, ease: .inOut), PropKey(t: 1, v: 0.7), PropKey(t: 2, v: 0.2, ease: .out)]
        for (t, v) in zip([-1, 0, 0.25, 0.5, 1, 1.5, 3], [0.5, 0.5, 0.5125, 0.6, 0.7, 0.45, 0.2]) { same("key at \(t)", Keyframes.value(list, at: t, base: 9), v) }
        let table = ToneCurveMath.table([CurvePoint(x: 0, y: 0), CurvePoint(x: 0.25, y: 0.18), CurvePoint(x: 0.75, y: 0.82), CurvePoint(x: 1, y: 1)])
        for (i, v) in [(16, 11), (64, 46), (128, 128), (192, 210), (240, 245)] { same("curve \(i)", Double(table[i]), Double(v)) }
        same("noise", Ease.noise(31 * 0.5), 0.8559)
        let rnd = FrameRenderer.tear("clp_a1b2c3d4")
        same("torn 0", rnd(0), 0.3395)
        same("torn 1", rnd(1), 0.4099)
        return wrong
    }

    // MARK: timeline

    static func timeline() -> [String] {
        var wrong: [String] = []
        func same(_ what: String, _ got: [Double], _ want: [Double]) {
            if got.count != want.count || zip(got, want).contains(where: { far($0, $1, 1e-3) }) { wrong.append("\(what): \(got) not \(want)") }
        }
        var base = TimelineOps.create("t")
        let file = MediaAsset(id: "ast_1", kind: .video, name: "a", duration: 10, width: 1080, height: 1920, hasAudio: true)
        base.assets = [file]
        var a = TimelineOps.videoClip(file, at: 0, from: 2, to: 6)
        (a.id, a.trackId, a.speed, a.fadeIn, a.fadeOut) = ("A", base.main.id, 1.5, 0.5, 0.5)
        a.transition = ClipTransition(type: .fade, duration: 0.35)
        a.animationIn = ClipAnimation(type: .pop, duration: 0.32)
        a.animationOut = ClipAnimation(type: .fade, duration: 0.32)
        a.zoom = [ZoomKey(t: 0, scale: 1, x: 0.5, y: 0.5), ZoomKey(t: 3, scale: 1.3, x: 0.5, y: 0.5)]
        a.keys = ["x": [PropKey(t: 0, v: 0.5), PropKey(t: 2, v: 0.7)]]
        var b = TimelineOps.videoClip(file, at: 4, to: 2)
        (b.id, b.trackId) = ("B", base.main.id)
        base.clips = [a, b]
        func x(_ c: Clip) -> [Double] { c.keys?["x"]?.map(\.t) ?? [] }
        func z(_ c: Clip) -> [Double] { c.zoom?.map(\.t) ?? [] }

        let (cut, l, r) = TimelineOps.split(base, "A", at: 1)
        if let l = cut.clip(l ?? ""), let r = cut.clip(r ?? "") {
            same("split left", [l.duration, l.fadeOut!, l.fadeIn!], [1, 0, 0.5])
            same("split left keys", z(l) + x(l), [0, 0, 2])
            same("split right", [r.start, r.duration, r.trimStart!, r.fadeIn!, r.fadeOut!], [1, 3, 3.5, 0, 0.5])
            same("split right keys", z(r) + x(r), [2, -1, 1])
            if l.transition == nil || l.animationIn == nil || l.animationOut != nil || r.animationOut == nil || r.transition != nil { wrong.append("split moves the wrong animations") }
        } else { wrong.append("no split") }
        let trimmed = TimelineOps.pack(TimelineOps.trimStart(base, "A", to: 1)), t = trimmed.clip("A")!
        same("trim start", [t.start, t.duration, t.trimStart!, trimmed.clip("B")!.start] + z(t) + x(t), [0, 3, 3.5, 3, 2, -1, 1])
        same("trim end", [TimelineOps.trimEnd(base, "A", to: 99).clip("A")!.duration], [5.3333])
        let fast = TimelineOps.pack(TimelineOps.setSpeed(base, "A", 3)), f = fast.clip("A")!
        same("speed", [f.duration, fast.clip("B")!.start] + z(f) + x(f), [2, 2, 0, 1.5, 0, 1])
        let (two, copy) = TimelineOps.duplicate(base, "A")
        same("duplicate", [two.clip(copy ?? "")?.start ?? -1, two.clip("B")!.start], [4, 8])
        same("remove", [TimelineOps.remove(base, ["A"]).clip("B")!.start], [0])
        var c = TimelineOps.videoClip(file, at: 0, to: 2)
        c.id = "C"
        let put = TimelineOps.insertOnMain(base, c, at: 1)
        same("insert", ["A", "C", "B"].map { put.clip($0)!.start }, [0, 4, 6])

        var rows = TimelineOps.create("r")
        let still = MediaAsset(id: "ast_2", kind: .image, name: "i", width: 10, height: 10), sound = MediaAsset(id: "ast_3", kind: .audio, name: "s", duration: 3)
        rows.assets = [still, sound]
        func text() -> Clip { Clip(type: "text", id: TimelineOps.id("clp"), start: 0, duration: 2, text: "ก", style: TextStyle()) }
        for clip in [text(), TimelineOps.imageClip(still, at: 0), TimelineOps.audioClip(sound, at: 0), Clip(type: "effect", id: "fx", start: 0, duration: 1, effect: .flash), text(), TimelineOps.imageClip(still, at: 0), TimelineOps.audioClip(sound, at: 0)] {
            rows = TimelineOps.add(rows, clip)
        }
        let names = rows.tracks.map { $0.kind == .video ? "main" : $0.name }
        if names != ["เอฟเฟกต์", "ข้อความ 2", "ข้อความ", "ซ้อนภาพ", "ซ้อนภาพ 2", "main", "เสียง", "เสียง 2"] { wrong.append("rows: \(names)") }
        return wrong
    }

    static func clock() -> [String] {
        var wrong: [String] = []
        for (t, d, want) in [(4.256, 0, "00:04"), (4.256, 2, "00:04.25"), (64.123456, 6, "01:04.123456")] where TimeScale.clock(t, d) != want { wrong.append("clock \(t): \(TimeScale.clock(t, d))") }
        for (s, want) in [("4", 4), ("4,25", 4.25), ("1:02.5", 62.5), ("00:01:02.123456", 62.123456), ("x", nil), ("1:", nil)] as [(String, Double?)] where TimeScale.parse(s) != want { wrong.append("parse \(s)") }
        if TimeScale.tick(TimeScale.range.upperBound).step != 1e-6 { wrong.append("deepest tick \(TimeScale.tick(TimeScale.range.upperBound))") }
        if TimeScale.tick(1).step < 60 { wrong.append("widest tick \(TimeScale.tick(1))") }
        return wrong
    }
}
