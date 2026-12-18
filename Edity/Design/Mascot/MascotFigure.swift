import SwiftUI

// น้อง Edity as a drawing with separate parts, the same one as on the website (`src/components/mascot/` there: paths.ts, figure.tsx,
// motion.ts). Only what walking on the home screen needs: no hands, no card, no other faces. All numbers are in the pixels of that
// drawing; a part is drawn once and then only moved, turned or squeezed.

/// How she stands at one moment.
struct MascotPose: Equatable {
    /// hips in degrees, forward is positive; feet off the ground
    var legL = 0.0, legR = 0.0, liftL = 0.0, liftR = 0.0
    /// all above the legs
    var bodyY = 0.0, bodyTurn = 0.0
    /// 0 open, 1 shut
    var blink = 0.0
    /// 1 as drawn, -1 to the left, in between while she turns round
    var side = 1.0

    /// one point of a walk, `phase` in radians; `amount` 0...1 fades it in and out
    static func walk(_ phase: Double, _ amount: Double) -> MascotPose {
        let s = sin(phase), c = cos(phase)
        return MascotPose(legL: s * 19 * amount, legR: -s * 19 * amount, liftL: max(0, c) * 10 * amount, liftR: max(0, -c) * 10 * amount, bodyY: -abs(c) * 7 * amount, bodyTurn: s * 1.6 * amount)
    }
    /// ground covered for each radian of a walk
    static let stride = 23.0
    static let blinkTime = 0.16
    static func blink(_ t: Double) -> Double { t > 0 && t < blinkTime ? sin(t / blinkTime * .pi) : 0 }
}

struct MascotFigure: View {
    let pose: MascotPose
    let width: CGFloat

    /// the box of the drawing, and where her feet stand in it
    static let box = CGSize(width: 520, height: 512), corner = CGPoint(x: -28, y: -2)
    static func height(_ width: CGFloat) -> CGFloat { width * box.height / box.width }

    private var k: CGFloat { width / Self.box.width }
    private func at(_ x: CGFloat, _ y: CGFloat) -> UnitPoint { UnitPoint(x: (x - Self.corner.x) / Self.box.width, y: (y - Self.corner.y) / Self.box.height) }

    var body: some View {
        let lid = 1 - pose.blink * 0.93
        ZStack {
            MascotPart(.legL, k).rotationEffect(.degrees(-pose.legL), anchor: at(203, 398)).offset(y: -pose.liftL * k)
            MascotPart(.legR, k).rotationEffect(.degrees(-pose.legR), anchor: at(250, 398)).offset(y: -pose.liftR * k)
            ZStack {
                MascotPart(.body, k)
                MascotPart(.farEye, k).scaleEffect(x: 1, y: lid, anchor: at(0, 237.6))
                MascotPart(.nearEye, k).scaleEffect(x: 1, y: lid, anchor: at(0, 228.3))
            }
            .rotationEffect(.degrees(pose.bodyTurn), anchor: at(232, 430)).offset(y: pose.bodyY * k)
        }
        .frame(width: width, height: Self.height(width))
        .scaleEffect(x: pose.side, y: 1, anchor: at(225, 508))
    }
}

/// One part, drawn once: nothing in it changes while she moves.
private struct MascotPart: View {
    enum Part { case legL, legR, body, farEye, nearEye }
    let part: Part
    let k: CGFloat
    init(_ part: Part, _ k: CGFloat) { self.part = part; self.k = k }

    var body: some View {
        Canvas { c, _ in
            c.scaleBy(x: k, y: k)
            c.translateBy(x: -MascotFigure.corner.x, y: -MascotFigure.corner.y)
            switch part {
            case .legL: Ink.leg(Ink.legL, c)
            case .legR: Ink.leg(Ink.legR, c)
            case .body: Ink.body(c)
            case .farEye: Ink.eye(.far, c)
            case .nearEye: Ink.eye(.near, c)
            }
        }
        .accessibilityHidden(true)
    }
}

/// the drawing itself
private enum Ink {
    static let dark = Color(hex: 0x1d1e21)

    static func leg(_ p: Path, _ c: GraphicsContext) {
        c.fill(p, with: .linearGradient(Gradient(stops: [.init(color: Color(hex: 0x1795e4), location: 0), .init(color: Color(hex: 0x2cb3fb), location: 0.45), .init(color: Color(hex: 0x12bef8), location: 1)]), startPoint: CGPoint(x: 0, y: 404), endPoint: CGPoint(x: 0, y: 509)))
    }

    /// light and shade as soft spots on the flat body: x, y, width and height from the middle, colour, strength
    private static let spots: [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32, Double)] = [
        (122, 66, 98, 122, 0xe9f8ff, 0.46), (6, 226, 118, 88, 0xd6f6ff, 0.6), (70, 418, 84, 74, 0x7cf3ff, 0.6), (346, 404, 88, 76, 0x38e4ff, 0.4), (372, 70, 78, 92, 0xffffff, 0.14),
        (424, 112, 100, 128, 0x0077db, 0.62), (486, 268, 96, 106, 0x0a86e4, 0.5), (428, 356, 78, 78, 0x0090e6, 0.34), (296, 70, 76, 56, 0x0a86e4, 0.22), (224, 426, 112, 44, 0x0093de, 0.34),
    ]

    static func body(_ c: GraphicsContext) {
        c.fill(trunk, with: .linearGradient(Gradient(stops: [.init(color: Color(hex: 0x4abbff), location: 0), .init(color: Color(hex: 0x2fb6fd), location: 0.55), .init(color: Color(hex: 0x0ccbfc), location: 1)]), startPoint: CGPoint(x: 250, y: 0), endPoint: CGPoint(x: 216, y: 467)))
        c.drawLayer { l in
            l.clip(to: trunk)
            for (x, y, rx, ry, hex, strength) in spots {
                var s = l
                s.translateBy(x: x, y: y); s.scaleBy(x: rx, y: ry)
                let color = Color(hex: hex)
                s.fill(Path(ellipseIn: CGRect(x: -1, y: -1, width: 2, height: 2)), with: .radialGradient(Gradient(stops: [.init(color: color.opacity(strength), location: 0), .init(color: color.opacity(strength * 0.5), location: 0.5), .init(color: color.opacity(0), location: 1)]), center: .zero, startRadius: 0, endRadius: 1))
            }
        }
        let round = { (w: CGFloat) in StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round) }
        c.stroke(smile, with: .color(dark), style: round(23))
        c.stroke(shine, with: .color(.white.opacity(0.16)), style: round(3.4))
        spark(CGRect(x: 31.9, y: 23.6, width: 34.2, height: 77.4), -28.7, CGPoint(x: 49, y: 62.3), c)
        spark(CGRect(x: -10, y: 75.6, width: 34.2, height: 75.4), -55.3, CGPoint(x: 7.1, y: 113.3), c)
    }

    private static func spark(_ r: CGRect, _ turn: Double, _ about: CGPoint, _ c: GraphicsContext) {
        turned(c, turn, about).fill(Path(roundedRect: r, cornerRadius: 17.1), with: .linearGradient(Gradient(colors: [Color(hex: 0xd3f53f), Color(hex: 0xacdf12)]), startPoint: r.origin, endPoint: CGPoint(x: r.minX + r.width * 0.6, y: r.maxY)))
    }

    struct Eye { let at: CGPoint, half: CGSize, pupil: CGPoint, pupilHalf: CGSize, light: CGPoint
        static let near = Eye(at: .init(x: 189.4, y: 228.3), half: .init(width: 41.6, height: 67), pupil: .init(x: 199.2, y: 227.2), pupilHalf: .init(width: 25.5, height: 47.3), light: .init(x: 186.8, y: 205))
        static let far = Eye(at: .init(x: 262.2, y: 237.6), half: .init(width: 38, height: 63.4), pupil: .init(x: 266, y: 237.1), pupilHalf: .init(width: 25.3, height: 46.2), light: .init(x: 255.4, y: 216))
    }
    static func eye(_ e: Eye, _ c: GraphicsContext) {
        let round = turned(c, 3, e.at), white = oval(e.at, e.half), r = white.boundingRect
        // a thin shade under the white, then the white itself
        round.fill(oval(CGPoint(x: e.at.x + 2, y: e.at.y + 4), CGSize(width: e.half.width + 2, height: e.half.height + 2)), with: .color(Color(hex: 0x0668b8, 0.28)))
        round.fill(white, with: .linearGradient(Gradient(stops: [.init(color: .white, location: 0.45), .init(color: Color(hex: 0xd9e1e9), location: 1)]), startPoint: CGPoint(x: r.minX + r.width * 0.25, y: r.minY), endPoint: CGPoint(x: r.minX + r.width * 0.8, y: r.maxY)))
        turned(c, 3, e.pupil).fill(oval(e.pupil, e.pupilHalf), with: .color(dark))
        turned(c, 10, e.light).fill(oval(e.light, CGSize(width: 6.3, height: 12.4)), with: .color(.white))
    }

    private static func oval(_ p: CGPoint, _ half: CGSize) -> Path { Path(ellipseIn: CGRect(x: p.x - half.width, y: p.y - half.height, width: half.width * 2, height: half.height * 2)) }
    private static func turned(_ c: GraphicsContext, _ degrees: Double, _ p: CGPoint) -> GraphicsContext { var t = c; t.translateBy(x: p.x, y: p.y); t.rotate(by: .degrees(degrees)); t.translateBy(x: -p.x, y: -p.y); return t }

    /// the smile runs to one side and ends in a short cheek line
    private static let smile = Path(outline: "M139.4 305.8C163 329 195 340.6 225.2 340.6C266 340.6 312 324 336 272M322 257.4L352.6 270.6")
    private static let shine = Path(outline: "M141 301C165 324 197 334.5 225.2 334.5C262 334.5 302 321 326 282")
    static let trunk = Path(outline: "M161.9 0.9C169.9 0.2 178.4 1.4 186.2 4.1C194.1 6.9 202.1 12 209.1 17.3C216.2 22.7 222.5 29.8 228.5 36.4C234.5 43 239.1 50.7 245.1 57.2C251 63.7 257 73.2 264.1 75.4C271.2 77.7 280.2 74.2 287.6 70.8C295 67.4 301.4 59.8 308.4 54.8C315.5 49.9 322.3 45 329.9 41.3C337.5 37.7 346 34.3 354.2 32.9C362.4 31.6 371.1 31.2 379.2 33C387.2 34.9 396.1 38.6 402.5 44C408.9 49.3 414.3 57.4 417.6 65C420.9 72.7 422 81.6 422.2 90C422.5 98.3 420.9 106.6 419.2 114.9C417.4 123.2 414 131.6 411.9 139.9C409.8 148.2 405.3 157.1 406.6 164.8C407.9 172.6 414.1 180.6 419.7 186.3C425.4 192 433.6 194.7 440.5 199.2C447.5 203.6 454.7 207.7 461.3 213.2C467.9 218.8 475.4 225.4 480.2 232.4C485 239.5 488.6 247.3 490.1 255.3C491.5 263.3 491.1 272.3 488.7 280.3C486.3 288.2 481.3 296.5 475.7 302.9C470.2 309.3 462.8 314.3 455.3 318.7C447.7 323.2 438.7 325.9 430.6 329.6C422.6 333.3 412.5 335.4 406.9 341.1C401.3 346.7 397.9 355.6 397.1 363.5C396.3 371.4 400.8 380.1 402 388.4C403.2 396.8 405.1 405.1 404.4 413.4C403.7 421.7 401.8 430.8 397.8 438C393.7 445.3 387.1 452.6 380.1 456.9C373.1 461.2 364 463.5 355.8 464.1C347.6 464.7 339 463.1 330.8 460.7C322.6 458.3 315.8 454.9 306.4 449.5C296.9 444.1 284.7 434.7 274 428.4C263.4 422.2 252.5 414.8 242.4 412C232.2 409.1 223.1 408.8 213.3 411.3C203.5 413.7 194.2 420.9 183.4 426.9C172.6 432.8 158.5 441.7 148.5 446.9C138.6 452.1 132 455.2 123.7 458C115.5 460.9 107.1 463.9 98.9 464C90.6 464.1 81.5 462.4 74.3 458.6C67 454.7 59.9 447.8 55.3 440.9C50.8 434 48.1 425.2 46.9 417C45.7 408.9 47 400.4 48.3 392.1C49.6 383.8 53.5 375.4 54.8 367.1C56.2 358.8 59 349.5 56.2 342.3C53.4 335.1 44.5 329.2 38 323.8C31.6 318.4 24.2 315.2 17.2 310.1C10.3 305.1 2.7 300 -3.6 293.7C-9.8 287.4 -16.6 280 -20.5 272.3C-24.3 264.6 -26.8 255.8 -26.7 247.5C-26.7 239.3 -23.8 230.6 -20.1 222.9C-16.4 215.2 -10.7 207.8 -4.8 201.3C1.2 194.8 8.7 189.1 15.7 184C22.7 179 29.7 175.2 37.2 171.1C44.7 167 53.2 164 60.6 159.5C67.9 155.1 76.5 150.9 81.2 144.4C85.9 137.9 87.4 128.8 89 120.6C90.6 112.5 89.8 104 90.8 95.7C91.7 87.4 92.7 79 94.9 70.7C97 62.5 99.9 53.8 103.7 46.1C107.5 38.4 112 30.8 117.7 24.4C123.5 18.1 130.9 11.9 138.2 7.9C145.6 4 153.9 1.5 161.9 0.9Z")
    static let legL = Path(outline: "M215.4 383.8C220 386.8 217.4 395.5 218 400.4C218.6 405.3 219.1 409.1 219 413.4C218.9 417.7 218 422.1 217.6 426.4C217.2 430.7 216.8 435.1 216.6 439.4C216.3 443.7 216.1 448.1 215.9 452.4C215.6 456.7 215.3 461.1 215 465.4C214.7 469.7 214.6 474.1 214.3 478.4C214 482.7 214.4 487.2 213.2 491.4C212.1 495.6 210.5 500.8 207.5 503.6C204.4 506.4 199.3 507.1 195.1 508C190.8 508.9 186.4 508.9 182.1 509C177.7 509.2 173.4 509.1 169.1 509.1C164.7 509.1 160.4 509.2 156.1 509C151.7 508.9 147.3 509.1 143.1 508C138.9 506.9 133.4 505.5 130.9 502.6C128.4 499.6 127.8 494.6 128.2 490.4C128.7 486.2 131.7 481.6 133.7 477.4C135.8 473.1 138.3 469.1 140.6 464.9C143 460.6 139.3 465.7 147.6 451.9C155.9 438.1 179.1 393.6 190.4 382.2C201.7 370.8 210.8 380.7 215.4 383.8Z")
    static let legR = Path(outline: "M263.2 382.2C273.7 392.8 293.9 434.2 301.2 447.2C308.4 460.2 304.7 455.9 306.8 460.2C308.8 464.5 311.5 468.9 313.6 473.2C315.8 477.5 318.7 481.9 319.8 486.2C321 490.5 322.2 495.7 320.4 499.2C318.7 502.6 313.5 505.3 309.5 506.9C305.5 508.5 300.8 508.2 296.5 508.5C292.1 508.9 287.8 509 283.5 509C279.1 509.1 274.8 509 270.5 508.9C266.1 508.8 261.8 509.1 257.5 508.3C253.2 507.6 247.9 506.8 244.7 504.1C241.6 501.5 239.7 496.6 238.5 492.4C237.2 488.3 237.6 483.8 237.4 479.4C237.1 475.1 237.2 470.8 237 466.4C236.9 462.1 236.8 457.8 236.6 453.4C236.5 449.1 236.3 444.8 236.2 440.4C236 436.1 235.9 431.8 235.6 427.4C235.3 423.1 234.6 418.9 234.6 414.4C234.6 409.9 235 405.5 235.6 400.4C236.2 395.3 233.6 386.8 238.2 383.8C242.8 380.7 252.7 371.6 263.2 382.2Z")
}

extension Path {
    /// an outline as the website writes it; only its M, L, C and Z, which is all that is in them
    init(outline s: String) {
        self.init()
        var numbers: [CGFloat] = [], step: Character = "M"
        let scan = Scanner(string: s)
        scan.charactersToBeSkipped = CharacterSet(charactersIn: " ,")
        while !scan.isAtEnd {
            if let n = scan.scanDouble() { numbers.append(n) } else if let c = scan.scanCharacter() { step = c; if c == "Z" { closeSubpath() } }
            let p = { (i: Int) in CGPoint(x: numbers[i], y: numbers[i + 1]) }
            switch (step, numbers.count) {
            case ("M", 2): move(to: p(0)); numbers = []
            case ("L", 2): addLine(to: p(0)); numbers = []
            case ("C", 6): addCurve(to: p(4), control1: p(0), control2: p(2)); numbers = []
            default: break
            }
        }
    }
}
