import SwiftUI

/// Draws the rows around the playhead. Everything is placed relative to the playhead, so a tick of a microsecond is as sharp as one of a minute.
struct TimelineCanvas: View {
    let model: EditorModel
    let state: TimelineState
    let film: Filmstrips

    var body: some View {
        let now = model.time, _ = state.film
        Canvas { g, size in
            Painting(model: model, state: state, film: film, now: now, size: size).draw(&g)
        } symbols: {
            ForEach(Array(Self.icons.enumerated()), id: \.offset) { _, i in
                Duo(i, 16).tag(Mark.duo(i))
                Duo(i, 16, onInk: true).tag(Mark.duoInk(i))
            }
            Image(systemName: "lock.fill").font(.fixed(12)).foregroundStyle(Color.ink).tag(Mark.lock)
            Image(systemName: "plus").font(.fixed(17, .semibold)).foregroundStyle(.white).tag(Mark.plus)
            Duo(.transition, 14).tag(Mark.joint)
            Duo(.transition, 14, onInk: true).tag(Mark.jointOn)
        }
        .accessibilityRepresentation {
            VStack {
                ForEach(model.project.clips.sorted { $0.start < $1.start }) { c in
                    Button("\(c.assetId.map(model.missing.contains) == true ? "ขาดไฟล์ " : "")\(c.title(in: model.project)) เริ่ม \(TimeScale.clock(c.start, 1)) ยาว \(Pace.seconds(c.duration))") { model.tap(c.id) }
                        .accessibilityAddTraits(model.selection.contains(c.id) ? .isSelected : [])
                }
            }
        }
    }

    private static let icons: [DuoIcon] = [.video, .image, .caption, .text, .music, .sticker, .effects]
}

private enum Mark: Hashable { case duo(DuoIcon), duoInk(DuoIcon), lock, plus, joint, jointOn }

/// lengths and times as people read them
enum Pace {
    /// "4 วิ", "4.25 วิ"
    static func seconds(_ d: Double) -> String { "\(d.formatted(.number.precision(.fractionLength(0...2)).grouping(.never))) วิ" }
}

@MainActor private struct Painting {
    let model: EditorModel, state: TimelineState, film: Filmstrips
    let now: Double, size: CGSize
    private var p: Project { model.project }

    private func x(_ t: Double) -> CGFloat { size.width / 2 + (t - now) * model.pps }
    private func inside(_ t: Double, _ slack: CGFloat = 20) -> Bool { let at = x(t); return at > -slack && at < size.width + slack }

    func draw(_ g: inout GraphicsContext) {
        let plan = TimelinePlan(p)
        var rows = g
        rows.clip(to: Path(CGRect(x: 0, y: TimelinePlan.ruler, width: size.width, height: size.height)))
        rows.translateBy(x: 0, y: TimelinePlan.ruler - state.lift)
        for r in plan.rows { lane(r, rows) }
        let picked = Set(model.selection)
        for r in plan.rows {
            for c in p.clips where c.trackId == r.id && !picked.contains(c.id) { clip(c, r, rows, picked: false) }
            if r.track.kind == .video { joints(r, rows) }
        }
        for c in p.clips where picked.contains(c.id) { if let r = plan.row(c.trackId) { clip(c, r, rows, picked: true) } }
        ruler(g)
        if let t = state.guide, inside(t) {
            g.fill(Path(CGRect(x: x(t) - 0.75, y: TimelinePlan.ruler, width: 1.5, height: size.height)), with: .color(.skyDeep))
        }
    }

    // MARK: the ruler

    private func ruler(_ g: GraphicsContext) {
        let tick = TimeScale.tick(model.pps), unit = tick.step / Double(tick.minor)
        let first = max(0, Int(((now - size.width / 2 / model.pps) / unit).rounded(.down))), last = Int(((now + size.width / 2 / model.pps) / unit).rounded(.up))
        guard last >= first, last - first < 2000 else { return }
        for i in first...last {
            let at = x(Double(i) * unit)
            if i % tick.minor == 0 {
                g.fill(Path(CGRect(x: at - 0.5, y: 22, width: 1, height: 8)), with: .color(.n400))
                g.draw(Text(TimeScale.clock(Double(i) * unit, tick.decimals)).font(.fixed(12)).monospacedDigit().foregroundStyle(Color.muted), at: CGPoint(x: at, y: 11))
            } else { g.fill(Path(CGRect(x: at - 0.5, y: 26, width: 1, height: 4)), with: .color(.n300)) }
        }
        for m in p.markers ?? [] where inside(m.t) {
            let at = x(m.t)
            var flag = Path()
            flag.move(to: CGPoint(x: at, y: 30))
            flag.addLine(to: CGPoint(x: at, y: 14))
            flag.addLine(to: CGPoint(x: at + 11, y: 18.5))
            flag.addLine(to: CGPoint(x: at, y: 23))
            g.fill(flag, with: .color(.skyDeep))
            g.stroke(flag, with: .color(.skyDeep), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))
        }
    }

    // MARK: rows

    private func lane(_ r: TimelinePlan.Row, _ g: GraphicsContext) {
        let from = max(-20, x(0)), box = CGRect(x: from, y: r.y, width: size.width + 20 - from, height: r.height)
        g.fill(Path(roundedRect: box, cornerRadius: 12), with: .color(r.track.locked ? .n200 : r.track.kind == .video ? .n100 : .n50))
        let hint: String? = r.track.kind == .video ? (r.isEmpty ? "กด + เพื่อเพิ่มคลิป" : nil) : r.isEmpty ? "แถวว่าง" : nil
        if let hint { g.draw(Text(hint).font(.fixed(12)).foregroundStyle(Color.muted), at: CGPoint(x: max(from, TimelinePlan.heads) + (r.track.kind == .video ? 64 : 12), y: r.y + r.height / 2), anchor: .leading) }
        if r.track.kind == .video {
            let at = x(p.clips(on: r.id).last?.end ?? 0)
            if at < size.width {
                let add = CGRect(x: at + 8, y: r.y + (r.height - 44) / 2, width: 44, height: 44)
                g.fill(Path(roundedRect: add, cornerRadius: 14), with: .color(.ink))
                symbol(.plus, g, CGPoint(x: add.midX, y: add.midY))
            }
        }
    }

    private func symbol(_ m: Mark, _ g: GraphicsContext, _ at: CGPoint) { if let s = g.resolveSymbol(id: m) { g.draw(s, at: at) } }

    /// the little squares between two clips of the main row: what happens at the cut
    private func joints(_ r: TimelinePlan.Row, _ g: GraphicsContext) {
        let clips = p.clips(on: r.id)
        for (a, b) in zip(clips, clips.dropFirst()) where inside(b.start) && a.duration * model.pps > 44 && b.duration * model.pps > 44 && b.start - a.end < 0.01 {
            let on = (b.transition?.type ?? .none) != .none, box = CGRect(x: x(b.start) - 11, y: r.y + r.height / 2 - 11, width: 22, height: 22)
            g.fill(Path(roundedRect: box.insetBy(dx: -1.5, dy: -1.5), cornerRadius: 8), with: .color(.ink.opacity(0.25)))
            g.fill(Path(roundedRect: box, cornerRadius: 7), with: .color(on ? .ink : .white))
            symbol(on ? .jointOn : .joint, g, CGPoint(x: box.midX, y: box.midY))
        }
    }

    // MARK: clips

    private func ground(_ c: Clip) -> Color {
        if c.isVideo { return .n800 }
        if c.isImage { return .n700 }
        if c.isText { return c.isCaption ? .trackCaption : .trackText }
        return c.isAudio ? .trackSound : c.isSticker ? .trackSticker : .trackEffect
    }

    private func clip(_ c: Clip, _ r: TimelinePlan.Row, _ g: GraphicsContext, picked: Bool) {
        let left = x(c.start), right = max(left + 4, x(c.end))
        guard right > -40, left < size.width + 40 else { return }
        // a clip can be billions of points long: only what shows is drawn
        let from = max(left, -30), to = min(right, size.width + 30)
        let box = CGRect(x: from, y: r.y, width: to - from, height: r.height)
        var g = g
        if r.track.hidden || r.track.locked { g.opacity = 0.55 }
        let shape = Path(roundedRect: box, cornerRadius: min(10, box.width / 2))
        var floor = g
        if state.held == c.id { floor.addFilter(.shadow(color: .ink.opacity(0.35), radius: 8, y: 4)) }
        floor.fill(shape, with: .color(ground(c)))

        var within = g
        within.clip(to: shape)
        if lost(c) { stripes(box, within) } else if c.isMedia { frames(c, left, box, within) }
        if c.runs { wave(c, left, box, within) }
        label(c, left, right, box, r, within, picked: picked)
        if picked { frame(c, left, right, box, g, locked: r.track.locked) }
        keys(c, left, right, box, g, picked: picked)
    }

    private func lost(_ c: Clip) -> Bool { c.assetId.map(model.missing.contains) ?? false }
    /// its file is not on this phone
    private func stripes(_ box: CGRect, _ g: GraphicsContext) {
        var lines = Path()
        for x in stride(from: box.minX - box.height, to: box.maxX, by: 14) {
            lines.move(to: CGPoint(x: x, y: box.maxY))
            lines.addLine(to: CGPoint(x: x + box.height, y: box.minY))
        }
        g.stroke(lines, with: .color(.white.opacity(0.16)), lineWidth: 5)
    }

    private func frames(_ c: Clip, _ left: CGFloat, _ box: CGRect, _ g: GraphicsContext) {
        guard let a = p.asset(c.assetId) else { return }
        let s = a.pixels ?? CGSize(width: 9, height: 16), w = max(24, min(box.height * 2, box.height * s.width / s.height))
        let one: CGImage? = a.isImage ? film.still(a) : nil
        if a.isImage, one == nil { return }
        var k = Double(((box.minX - left) / w).rounded(.down))
        while left + k * w < box.maxX {
            let tile = CGRect(x: left + k * w, y: box.minY, width: w + 0.5, height: box.height)
            if let image = one ?? film.frame(a, at: c.from + (k + 0.5) * w / model.pps * c.rate, span: w / model.pps * c.rate) { g.draw(Image(decorative: image, scale: 1), in: cover(image, tile)) }
            k += 1
        }
    }

    /// fills the tile; what sticks out is cut by the next one or by the clip
    private func cover(_ image: CGImage, _ t: CGRect) -> CGRect {
        let s = max(t.width / CGFloat(image.width), t.height / CGFloat(image.height)), w = CGFloat(image.width) * s, h = CGFloat(image.height) * s
        return w > t.width + 1 ? CGRect(x: t.midX - t.width / 2, y: t.midY - h / 2, width: t.width, height: h) : CGRect(x: t.midX - w / 2, y: t.midY - h / 2, width: w, height: h)
    }

    private func wave(_ c: Clip, _ left: CGFloat, _ box: CGRect, _ g: GraphicsContext) {
        guard let id = c.assetId, let peaks = model.peaks[id], !peaks.isEmpty else { return }
        let gap = 3.0, over = c.isVideo, high = over ? box.height * 0.34 : box.height * 0.8, base = over ? box.maxY : box.midY
        let per = gap / model.pps * c.rate * 50, loops = c.isAudio && c.loop == true
        var bars = Path(), i = ((max(box.minX, 0) - left) / gap).rounded(.down)
        while true {
            let at = left + i * gap
            if at > min(box.maxX, size.width + 3) { break }
            var n = (c.from + (at - left) / model.pps * c.rate) * 50
            if loops { n = n.truncatingRemainder(dividingBy: Double(peaks.count)) }
            let a = Int(n), b = min(peaks.count, max(a + 1, Int((n + per).rounded(.up))))
            if a >= 0, a < b {
                let h = max(1.5, CGFloat(peaks[a..<b].max() ?? 0).squareRoot() * high)
                bars.addRoundedRect(in: CGRect(x: at, y: over ? base - h : base - h / 2, width: 1.8, height: h), cornerSize: CGSize(width: 0.9, height: 0.9))
            }
            i += 1
        }
        g.fill(bars, with: .color(c.isMuted ? (over ? .white.opacity(0.25) : .n400) : over ? .white.opacity(0.8) : .skyDeep.opacity(0.45)))
    }

    private func label(_ c: Clip, _ left: CGFloat, _ right: CGFloat, _ box: CGRect, _ r: TimelinePlan.Row, _ g: GraphicsContext, picked: Bool) {
        guard right - left > 26 else { return }
        // the name stays beside the row's button while the clip runs under it
        let at = min(max(left, TimelinePlan.heads) + 8, right - 24), dark = c.isMedia
        let words = g.resolve(Text((lost(c) ? "ขาดไฟล์ " : "") + c.title(in: p).replacingOccurrences(of: "\n", with: " ")).font(.fixed(12, .medium)).foregroundStyle(dark ? .white : Color.ink))
        let w = min(words.measure(in: CGSize(width: 400, height: 20)).width, right - at - 30)
        let mid = dark ? box.minY + 13 : box.midY
        if dark { g.fill(Path(roundedRect: CGRect(x: at - 4, y: box.minY + 3, width: 24 + max(0, w > 12 ? w + 4 : 0), height: 20), cornerRadius: 6), with: .color(.ink.opacity(0.7))) }
        // over a wave the name keeps a ground of its own
        if c.isAudio { g.fill(Path(roundedRect: CGRect(x: at - 4, y: mid - 10, width: 24 + max(0, w > 12 ? w + 4 : 0), height: 20), cornerRadius: 6), with: .color(ground(c).opacity(0.86))) }
        symbol(r.track.locked ? .lock : dark ? .duoInk(c.icon) : .duo(c.icon), g, CGPoint(x: at + 8, y: mid))
        if w > 12 {
            var t = g
            t.clip(to: Path(CGRect(x: at + 20, y: box.minY, width: w, height: box.height)))
            t.draw(words, at: CGPoint(x: at + 21, y: mid), anchor: .leading)
        }
        if c.aiNote != nil { g.fill(Path(ellipseIn: CGRect(x: min(at + 24 + max(0, w), right - 9), y: mid - 3, width: 6, height: 6)), with: .color(dark ? .sky : .skyDeep)) }
    }

    /// the line around the picked clip and the two grips that pull its ends
    private func frame(_ c: Clip, _ left: CGFloat, _ right: CGFloat, _ box: CGRect, _ g: GraphicsContext, locked: Bool) {
        g.stroke(Path(roundedRect: box.insetBy(dx: 1, dy: 1), cornerRadius: 9), with: .color(.lime), lineWidth: 2.5)
        if !locked, !model.choosing, model.selection.count == 1 {
            let w = TimelinePlan.grip
            for (at, isLeft) in [(left - w, true), (right, false)] where at > -w && at < size.width {
                let grip = CGRect(x: at, y: box.minY, width: w + 2, height: box.height).offsetBy(dx: isLeft ? 0 : -2, dy: 0)
                let radii = RectangleCornerRadii(topLeading: isLeft ? 10 : 0, bottomLeading: isLeft ? 10 : 0, bottomTrailing: isLeft ? 0 : 10, topTrailing: isLeft ? 0 : 10)
                g.fill(UnevenRoundedRectangle(cornerRadii: radii).path(in: grip), with: .color(.lime))
                g.fill(Path(roundedRect: CGRect(x: grip.midX - 1.25, y: box.midY - 8, width: 2.5, height: 16), cornerRadius: 1.25), with: .color(.ink.opacity(0.7)))
            }
        }
        if right - left > 96 {
            let words = g.resolve(Text(Pace.seconds(c.duration)).font(.fixed(12, .medium)).monospacedDigit().foregroundStyle(.white)), s = words.measure(in: size)
            // in the middle of a picture, at the end of a row of words
            let from = max(box.minX, TimelinePlan.heads), to = min(box.maxX, size.width)
            let mid = CGPoint(x: c.isMedia ? (from + to) / 2 : to - s.width / 2 - 16, y: box.midY)
            g.fill(Path(roundedRect: CGRect(x: mid.x - s.width / 2 - 8, y: mid.y - s.height / 2 - 2, width: s.width + 16, height: s.height + 4), cornerRadius: 8), with: .color(.ink))
            g.draw(words, at: mid)
        }
    }

    private func keys(_ c: Clip, _ left: CGFloat, _ right: CGFloat, _ box: CGRect, _ g: GraphicsContext, picked: Bool) {
        let lt = now - c.start
        for t in Keyframes.times(c) where inside(c.start + t) {
            let on = picked && abs(t - lt) < Keyframes.near, r: CGFloat = picked ? 6.5 : 4.5
            let at = CGPoint(x: x(c.start + t), y: box.maxY - r - 3)
            let d = Path { d in
                d.move(to: CGPoint(x: at.x, y: at.y - r))
                d.addLine(to: CGPoint(x: at.x + r, y: at.y))
                d.addLine(to: CGPoint(x: at.x, y: at.y + r))
                d.addLine(to: CGPoint(x: at.x - r, y: at.y))
                d.closeSubpath()
            }
            g.fill(d, with: .color(on ? .skyDeep : .white))
            g.stroke(d, with: .color(on ? .white : .ink), lineWidth: 1.5)
        }
    }
}
