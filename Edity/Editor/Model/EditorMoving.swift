import Foundation

// What happens to the other clips when a finger lets go of one.
extension EditorModel {
    enum Pull { case move, start, end }

    /// where a dragged edge lands: on the closest edge, marker or playhead within reach
    func snap(_ t: Double, _ points: [Double], reach: Double) -> Double? {
        guard snapping else { return nil }
        return points.min { abs($0 - t) < abs($1 - t) }.flatMap { abs($0 - t) < reach ? $0 : nil }
    }

    /// `ids` hang on the finger: everything is put in order as the website does when a drag ends
    /// `slot` is the place among the other clips of the main row that the finger chose, when that row closes up by itself
    func settle(_ ids: [String], _ pull: Pull, from row: String, slot: Int? = nil) {
        live { p in
            var n = p
            let main = p.main.id
            var touched = row == main
            for id in ids {
                guard let c = n.clip(id) else { continue }
                if c.trackId == main {
                    touched = true
                    continue
                }
                // landed on another clip of a side row: a free row of the same kind
                if !TimelineOps.isFree(n, c.trackId, c.start, c.end, except: id), let kind = n.track(c.trackId)?.kind {
                    n.clips.removeAll { $0.id == id }
                    let (q, to) = TimelineOps.findTrack(n, kind, c.start, c.end)
                    var moved = c
                    moved.trackId = to
                    n = q
                    n.clips.append(moved)
                }
            }
            guard touched else { return n }
            if magnet {
                guard let slot, pull == .move else { return TimelineOps.pack(n) }
                let here = n.clips(on: main), rest = here.filter { !ids.contains($0.id) }, at = min(slot, rest.count)
                return TimelineOps.pack(n, as: (rest[..<at] + here.filter { ids.contains($0.id) } + rest[at...]).map(\.id))
            }
            // gaps stay, but clips of the main row still never overlap: later ones are pushed along
            for id in ids {
                guard let c = n.clip(id), c.trackId == main, !TimelineOps.isFree(n, main, c.start, c.end, except: id) else { continue }
                let others = n.clips(on: main).filter { $0.id != id }
                switch pull {
                case .end: if let after = others.first(where: { $0.start >= c.start }) { n = TimelineOps.shift(n, main, from: after.start, by: c.end - after.start) }
                case .start: if let before = others.last(where: { $0.start < c.start }) { n = TimelineOps.shift(n, main, from: c.start, by: before.end - c.start) }
                case .move:
                    n.clips.removeAll { $0.id == id }
                    n = TimelineOps.insertOnMain(n, c, at: c.start)
                }
            }
            return n
        }
        endGesture()
    }
}
