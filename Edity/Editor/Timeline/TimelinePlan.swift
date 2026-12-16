import CoreGraphics

/// Which row lies where. The main row is the tall one, the way phone editors show it.
struct TimelinePlan {
    struct Row: Identifiable {
        let track: TimelineTrack
        let y: CGFloat, height: CGFloat
        let isEmpty: Bool
        var id: String { track.id }
        func holds(_ at: CGFloat) -> Bool { at >= y - 2 && at < y + height + 2 }
    }

    static let ruler: CGFloat = 30, gap: CGFloat = 4, heads: CGFloat = 44, grip: CGFloat = 16
    let rows: [Row]
    let height: CGFloat

    init(_ p: Project) {
        let used = Set(p.clips.map(\.trackId))
        var y = Self.gap
        rows = p.tracks.map { t in
            let r = Row(track: t, y: y, height: t.kind == .video ? 60 : t.kind == .overlay ? 44 : 40, isEmpty: !used.contains(t.id))
            y += r.height + Self.gap
            return r
        }
        height = y
    }

    func row(_ track: String) -> Row? { rows.first { $0.id == track } }
    var main: Row? { rows.first { $0.track.kind == .video } }
}

extension Clip {
    /// what is written on the clip
    func title(in p: Project) -> String {
        if isText { return text ?? "" }
        if isSticker { return emoji ?? "" }
        if isEffect { return effect.flatMap { Labels.effectLabels[$0.rawValue] } ?? effect?.rawValue ?? "" }
        return (p.asset(assetId)?.name ?? name ?? "") + (rate != 1 ? " \(rate.formatted(.number.precision(.fractionLength(0...2))))x" : "")
    }

    var icon: DuoIcon {
        if isVideo { return .video }
        if isImage { return .image }
        if isText { return isCaption ? .caption : .text }
        return isAudio ? .music : isSticker ? .sticker : .effects
    }
}
