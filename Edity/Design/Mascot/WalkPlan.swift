import CoreGraphics

// When น้อง Edity walks, rests and turns round. Only numbers: the time and the dice come from outside, so it can be tested.

/// One short walk along an edge. Her place, her legs and the way she faces follow from the time since it began.
struct Stroll: Equatable {
    /// radians of her legs a second, and how long she takes to set off, to stand still and to turn round
    static let rate = 7.4, ease = 0.3, turning = 0.24

    let from: CGFloat
    let left: Bool
    /// she looked the other way before
    let turns: Bool
    /// points a second, so that the foot on the ground stays where it is
    let speed: CGFloat
    /// of the walking alone
    private(set) var walking: Double

    init(from: CGFloat, left: Bool, turns: Bool, speed: CGFloat, walking: Double) { self.from = from; self.left = left; self.turns = turns; self.speed = speed; self.walking = walking }

    private var lead: Double { turns ? Self.turning : 0 }
    var time: Double { lead + walking }
    var end: CGFloat { x(time) }

    /// 0 standing, 1 in full stride
    func amount(_ t: Double) -> Double { max(0, min(1, (t - lead) / Self.ease, (time - t) / Self.ease)) }
    func x(_ t: Double) -> CGFloat {
        let t = min(max(0, t - lead), walking), e = Self.ease, r = min(e, walking / 2)
        let whole = r * r / e + walking - 2 * r
        let gone = t < r ? t * t / (2 * e) : t > walking - r ? whole - (walking - t) * (walking - t) / (2 * e) : r * r / (2 * e) + (t - r) * r / e
        return from + (left ? -1 : 1) * speed * gone
    }
    func pose(_ t: Double) -> MascotPose {
        var p = MascotPose.walk(max(0, t - lead) * Self.rate, amount(t))
        let side: Double = left ? -1 : 1
        p.side = turns && t < lead ? -side * cos(max(0, t) / lead * .pi) : side
        return p
    }
    /// she was asked to stand still: the step that is begun is finished, then she stops
    mutating func stop(at t: Double) { walking = min(walking, max(0, t - lead) + Self.ease) }
}

/// Where she is between two walks, and which one comes next.
struct WalkPlan {
    static let walks = 2.0...5.0, rests = 4.0...8.0

    /// how far she may go from the start of the edge, and how big she is drawn
    private(set) var room: CGFloat = 0
    let speed: CGFloat
    private(set) var x: CGFloat = 0
    private(set) var left = false

    init(scale: CGFloat) { speed = Stroll.rate * MascotPose.stride * scale }

    /// the shortest walk does not fit: she only stands there
    var canWalk: Bool { room >= least }
    private var least: CGFloat { speed * (Self.walks.lowerBound - Stroll.ease) }

    /// the edge is known, or another one now; she starts at its end, and keeps her place in it later
    mutating func fit(_ new: CGFloat) { let new = max(0, new); x = room > 0 ? min(x, new) : new; room = new }

    func rest(_ dice: inout some RandomNumberGenerator) -> Double { .random(in: Self.rests, using: &dice) }

    /// nil when there is no room to walk
    mutating func next(_ dice: inout some RandomNumberGenerator) -> Stroll? {
        guard canWalk else { return nil }
        let ahead = left ? x : room - x, turns = ahead < least, way = turns ? !left : left
        let free = turns ? room - ahead : ahead
        return Stroll(from: x, left: way, turns: turns, speed: speed, walking: min(.random(in: Self.walks, using: &dice), free / speed + Stroll.ease))
    }
    mutating func did(_ s: Stroll) { x = min(max(0, s.end), room); left = s.left }
}
