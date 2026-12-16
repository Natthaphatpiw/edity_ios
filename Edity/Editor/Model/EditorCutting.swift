import AVFoundation
import Foundation
import UIKit

// The row of actions under the timeline.
extension EditorModel {
    func select(_ ids: [String], reveal: Bool = false) {
        selection = ids
        if reveal, let c = clip, time < c.start || time >= c.end { seek(c.start) }
    }

    /// a tap on a clip: alone, or added and taken away while several are being chosen
    func tap(_ id: String) {
        if choosing { select(selection.contains(id) ? selection.filter { $0 != id } : selection + [id]) } else { select(selection == [id] ? [] : [id]) }
    }

    func open(_ tab: ClipTab) {
        guard clip != nil else { return }
        self.tab = tab
        panel = .clip
    }

    private func isLocked(_ c: Clip) -> Bool { project.isLocked(c) }
    /// picked clips whose row is not locked
    private var editable: [Clip] { picked.filter { !isLocked($0) } }

    /// what a tool works on: the picked clips, or the main clip under the playhead
    private var targets: [Clip] {
        if !selection.isEmpty { return editable }
        return underneath.map { [$0] } ?? []
    }
    private var underneath: Clip? {
        let main = project.main
        return main.locked ? nil : project.clips.first { $0.trackId == main.id && $0.start <= time && $0.end > time }
    }

    /// what a cut goes through: the picked clips under the playhead, else everything there, or only the main clip
    private func under(onlyMain: Bool) -> [Clip] {
        let here = project.clips.filter { !isLocked($0) && $0.start < time - 0.03 && $0.end > time + 0.03 }
        let chosen = here.filter { selection.contains($0.id) }
        return !chosen.isEmpty ? chosen : here.filter { !onlyMain || $0.trackId == project.main.id }
    }

    private func settle(_ p: Project) -> Project { magnet ? TimelineOps.pack(p) : p }

    /// after a clip of the main row got longer or shorter: the row closes up, or with the magnet off what follows is pushed along
    func fit(_ p: Project, _ id: String) -> Project {
        guard let c = p.clip(id), c.trackId == p.main.id else { return p }
        if magnet { return TimelineOps.pack(p) }
        guard let next = p.clips(on: c.trackId).first(where: { $0.id != id && $0.start >= c.start }), next.start < c.end - 1e-4 else { return p }
        return TimelineOps.shift(p, c.trackId, from: next.start, by: c.end - next.start)
    }

    // MARK: cutting

    func split() {
        let ids = Set(under(onlyMain: false).map(\.id))
        guard !ids.isEmpty else { return say("วางหัวอ่านไว้กลางคลิปที่จะตัดก่อน") }
        pause()
        Haptic.tap()
        commit { TimelineOps.split($0, at: time, only: ids) }
    }

    func split(_ id: String, at t: Double) {
        guard let c = project.clip(id), !isLocked(c) else { return }
        Haptic.tap()
        commit { TimelineOps.split($0, at: t, only: [id]) }
    }

    func cut(left: Bool) {
        let hits = under(onlyMain: true)
        guard let first = hits.first else { return say("วางหัวอ่านไว้กลางคลิปที่จะตัดก่อน") }
        pause()
        Haptic.tap()
        commit { settle(TimelineOps.cutSide($0, hits.map(\.id), at: time, left: left)) }
        // the rest slid back: the playhead stays on the same picture
        if left, magnet, first.trackId == project.main.id, let now = project.clip(first.id) { seek(now.start) }
    }

    func delete() {
        guard !selection.isEmpty else { return }
        let ids = Set(editable.map(\.id))
        guard !ids.isEmpty else { return say("แทร็กนี้ล็อกอยู่ ปลดล็อกก่อนจึงจะลบได้") }
        pause()
        commit(select: []) { TimelineOps.remove($0, ids, ripple: magnet ? nil : false) }
        choosing = false
        if panel == .clip { panel = .timeline }
    }

    func duplicate() {
        let clips = editable.sorted { $0.start > $1.start }
        guard !clips.isEmpty else { return }
        let before = Set(project.clips.map(\.id))
        commit { settle(clips.reduce($0) { TimelineOps.duplicate($0, $1.id).0 }) }
        select(project.clips.filter { !before.contains($0.id) }.map(\.id))
    }

    func copy() {
        guard !picked.isEmpty else { return }
        clipboard = picked
        say("คัดลอก \(clipboard.count) ชิ้นแล้ว วางที่หัวอ่านได้")
    }

    func cutOut() {
        let clips = editable
        guard !clips.isEmpty else { return }
        clipboard = clips
        commit(select: []) { TimelineOps.remove($0, Set(clips.map(\.id)), ripple: magnet ? nil : false) }
    }

    func paste() {
        guard !clipboard.isEmpty else { return say("ยังไม่ได้คัดลอกอะไร") }
        let (next, ids) = TimelineOps.paste(project, clipboard, at: time)
        guard !ids.isEmpty else { return say("วางไม่ได้ ไฟล์ของคลิปที่คัดลอกไม่อยู่ในโปรเจกต์นี้แล้ว") }
        commit { _ in settle(next) }
        select(ids)
    }

    func selectAll() {
        choosing = true
        selection = project.clips.map(\.id)
    }

    // MARK: the picture

    func mirror() {
        let ids = targets.filter(\.isMedia).map(\.id)
        guard !ids.isEmpty else { return say("เลือกคลิปวิดีโอหรือรูปก่อน") }
        commit { p in ids.reduce(p) { TimelineOps.change($0, $1) { $0.flipH = $0.flipH == true ? nil : true } } }
    }

    func rotate() {
        let hits = targets.filter(\.isPlaced)
        guard !hits.isEmpty else { return say("เลือกคลิปที่จะหมุนก่อน") }
        commit { p in
            hits.reduce(p) { n, c in
                let lt = c.inner(time), now = Keyframes.shown(c, "rotation", at: lt) ?? 0
                return TimelineOps.change(n, c.id) { $0 = Keyframes.write($0, at: lt, ["rotation": (((now / 90).rounded() + 1) * 90).truncatingRemainder(dividingBy: 360)]) }
            }
        }
    }

    func mute() {
        let hits = targets.filter(\.runs)
        guard !hits.isEmpty else { return say("เลือกคลิปวิดีโอหรือเสียงก่อน") }
        let off = !hits.allSatisfy(\.isMuted)
        commit { p in hits.reduce(p) { TimelineOps.change($0, $1.id) { $0.muted = off } } }
        say(off ? "ปิดเสียงคลิปแล้ว" : "เปิดเสียงคลิปแล้ว")
    }

    /// opens a page of settings for the picked clip, or for the one under the playhead when nothing picked has such a page
    func open(_ tab: ClipTab, for wanted: (Clip) -> Bool, else text: String) {
        guard let c = targets.first(where: wanted) ?? underneath.flatMap({ wanted($0) ? $0 : nil }) else { return say(text) }
        pause()
        select([c.id])
        self.tab = tab
        panel = .clip
    }

    func openSpeed() { open(.speed, for: \.runs, else: "เลือกคลิปวิดีโอหรือเสียงก่อน") }
    func openColour() { open(.adjust, for: \.isMedia, else: "เลือกคลิปวิดีโอหรือรูปก่อน") }
    func openCrop() { open(.basic, for: \.isMedia, else: "เลือกคลิปวิดีโอหรือรูปก่อน") }

    /// Holds the picture under the playhead for 3 seconds, between the two halves of the clip.
    func freeze() async {
        pause()
        let t = time
        let here = project.clips.filter { $0.isVideo && !isLocked($0) && $0.start <= t && $0.end >= t }
        guard let c = here.first(where: { selection.contains($0.id) }) ?? here.first(where: { $0.trackId == project.main.id }) else { return say("วางหัวอ่านบนคลิปวิดีโอที่จะหยุดภาพก่อน") }
        guard let a = project.asset(c.assetId), let url = AssetFiles.url(a) else { return say("อ่านภาพจากคลิปนี้ไม่ได้", .bad) }
        let g = AVAssetImageGenerator(asset: AVURLAsset(url: url))
        g.appliesPreferredTrackTransform = true
        (g.requestedTimeToleranceBefore, g.requestedTimeToleranceAfter) = (.zero, .zero)
        let at = c.sourceTime(min(t, c.end - 1 / project.frameRate)).clamped(0...max(0, a.duration - 0.05))
        guard let image = try? await g.image(at: CMTime(seconds: at, preferredTimescale: 90_000)).image else { return say("อ่านภาพจากคลิปนี้ไม่ได้", .bad) }
        let name = "ภาพนิ่ง \(a.name.replacingOccurrences(of: #"\.[^.]+$"#, with: "", options: .regularExpression)).jpg"
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).jpg")
        guard let data = UIImage(cgImage: image).jpegData(compressionQuality: 0.95), (try? data.write(to: file)) != nil, let still = try? await MediaFile.take(file, name: name, move: true) else { return say("สร้างภาพนิ่งไม่สำเร็จ", .bad) }
        var hold: String?
        commit { p in
            let (n, id) = TimelineOps.freeze(p, c.id, at: t, still.asset)
            hold = id
            return n
        }
        if let hold { select([hold]) }
    }

    // MARK: rows, markers, jumping

    func toggle(row id: String, _ key: WritableKeyPath<TimelineTrack, Bool>) { commit { TimelineOps.change($0, track: id) { $0[keyPath: key].toggle() } } }
    func removeRow(_ id: String) { commit { TimelineOps.removeTrack($0, id) } }

    func addMarker() {
        let before = project.markers?.count ?? 0
        commit { TimelineOps.addMarker($0, at: time) }
        if project.markers?.count ?? 0 == before { say("มีหมุดอยู่ตรงนี้แล้ว") } else { Haptic.tap() }
    }

    func jump(_ way: Double) {
        let points = [0, length] + project.clips.flatMap { [$0.start, $0.end] } + (project.markers ?? []).map(\.t)
        let next = way > 0 ? points.filter { $0 > time + 0.01 }.min() : points.filter { $0 < time - 0.01 }.max()
        if let next { seek(next) }
    }
}
