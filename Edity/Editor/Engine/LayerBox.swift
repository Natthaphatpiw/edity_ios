import CoreGraphics

/// Where a clip sits in the frame (px of the canvas, or shares of it with both sizes counted in widths): for picking it with a finger and for the line around it. Later ones lie on top.
struct LayerBox: Equatable, Identifiable {
    var id: String
    var centre: CGPoint
    var size: CGSize
    /// degrees
    var rotation: Double

    /// the same box on a picture that lies at `frame`
    func on(_ frame: CGRect) -> LayerBox {
        LayerBox(id: id, centre: CGPoint(x: frame.minX + centre.x * frame.width, y: frame.minY + centre.y * frame.height), size: CGSize(width: size.width * frame.width, height: size.height * frame.width), rotation: rotation)
    }

    /// a point given in the box's own directions from its middle
    func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
        let r = rotation * .pi / 180
        return CGPoint(x: centre.x + x * cos(r) - y * sin(r), y: centre.y + x * sin(r) + y * cos(r))
    }

    /// the other way round
    func inner(_ p: CGPoint) -> CGPoint {
        let r = -rotation * .pi / 180, dx = p.x - centre.x, dy = p.y - centre.y
        return CGPoint(x: dx * cos(r) - dy * sin(r), y: dx * sin(r) + dy * cos(r))
    }

    func contains(_ p: CGPoint, slack: CGFloat = 0) -> Bool {
        let q = inner(p)
        return abs(q.x) <= size.width / 2 + slack && abs(q.y) <= size.height / 2 + slack
    }
}
