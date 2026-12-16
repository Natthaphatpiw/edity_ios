import CoreGraphics

/// Where the two handles of a picked layer are: they follow its lower corners but never leave the player.
struct StageHandles {
    let scale: CGPoint, turn: CGPoint

    init(_ box: LayerBox, in area: CGRect) {
        let inside = area.insetBy(dx: 16, dy: 16)
        func held(_ p: CGPoint) -> CGPoint { CGPoint(x: p.x.clamped(inside.minX...max(inside.minX, inside.maxX)), y: p.y.clamped(inside.minY...max(inside.minY, inside.maxY))) }
        // a small layer stays readable: its handles stand outside it
        let out = min(18, max(0, 72 - min(box.size.width, box.size.height)) / 2)
        let w = box.size.width / 2 + out, h = box.size.height / 2 + out
        scale = held(box.point(w, h))
        turn = held(box.point(-w, h))
    }

    /// How far น้อง Edity steps up from the lower right corner, so a handle there stays free to hold.
    @MainActor static func room(_ model: EditorModel, _ stage: StageState) -> CGFloat {
        guard !model.playing, !model.picking, let c = model.clip, c.isPlaced, !model.project.isLocked(c), let box = stage.boxes.last(where: { $0.id == c.id }) else { return 0 }
        let area = CGRect(origin: .zero, size: stage.area), h = StageHandles(box.on(stage.frame(model.project.aspectRatio.frame)), in: area)
        let corner = CGRect(x: area.maxX - 94, y: area.maxY - 94, width: 94, height: 94)
        return [h.scale, h.turn].filter(corner.contains).map { min(area.height - 76, area.maxY - $0.y + 18) }.max() ?? 0
    }
}

/// The mask of a clip on the picture: its box, and the corner that sizes it.
struct MaskShape {
    let box: LayerBox
    let isOval: Bool
    var corner: CGPoint { box.point(box.size.width / 2, box.size.height / 2) }

    init(_ m: ClipMask, _ c: Clip, _ on: LayerBox) {
        let x = (c.flipH == true ? 1 - m.x : m.x) - 0.5, y = (c.flipV == true ? 1 - m.y : m.y) - 0.5
        box = LayerBox(id: c.id, centre: on.point(x * on.size.width, y * on.size.height), size: CGSize(width: m.w * on.size.width, height: m.h * on.size.height), rotation: on.rotation)
        isOval = m.shape == "ellipse"
    }
}
