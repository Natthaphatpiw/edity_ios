import Observation
import SwiftUI

/// How the picture lies in the player, and what is under the fingers there.
@MainActor @Observable
final class StageState {
    static let zooms: ClosedRange<CGFloat> = 0.25...16

    var area = CGSize.zero
    /// 1 = the whole picture fits
    var zoom: CGFloat = 1
    var shift = CGSize.zero
    /// layers on the frame that shows, lowest first, in shares of the frame
    var boxes: [LayerBox] = []
    var guideX = false
    var guideY = false
    var dragging = false

    var isFit: Bool { zoom == 1 && shift == .zero }
    var label: String { isFit ? "พอดีจอ" : "\(Int((zoom * 100).rounded()))%" }

    func fitted(_ shape: CGSize) -> CGSize {
        guard area.width > 0, area.height > 0 else { return .zero }
        let s = min(area.width / shape.width, area.height / shape.height)
        return CGSize(width: shape.width * s, height: shape.height * s)
    }

    /// the picture in points of the player
    func frame(_ shape: CGSize) -> CGRect {
        let f = fitted(shape), w = f.width * zoom, h = f.height * zoom
        return CGRect(x: (area.width - w) / 2 + shift.width, y: (area.height - h) / 2 + shift.height, width: w, height: h)
    }

    /// zooms around a point that stays under the fingers
    func zoom(to z: CGFloat, around p: CGPoint) {
        let next = z.clamped(Self.zooms), f = next / zoom
        let c = CGPoint(x: area.width / 2 + shift.width, y: area.height / 2 + shift.height)
        zoom = next
        shift = CGSize(width: (c.x - p.x) * f + p.x - area.width / 2, height: (c.y - p.y) * f + p.y - area.height / 2)
        hold()
    }

    func move(by d: CGPoint) {
        shift.width += d.x
        shift.height += d.y
        hold()
    }

    /// some of the picture always stays in sight
    private func hold() {
        let x = area.width * max(0.5, zoom * 0.6), y = area.height * max(0.5, zoom * 0.6)
        shift = CGSize(width: shift.width.clamped(-x...x), height: shift.height.clamped(-y...y))
    }

    /// close to the whole picture means the whole picture
    func settle() { if abs(zoom - 1) < 0.04 { fit() } }
    func fit() { (zoom, shift) = (1, .zero) }
}
