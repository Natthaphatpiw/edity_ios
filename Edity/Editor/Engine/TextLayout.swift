import CoreGraphics
import CoreText
import Foundation

/// A text clip laid out in px at 1080, before any scale: lines broken between Thai words found by a dictionary, every letter with its vowels and
/// marks as one unit in its place. The same numbers serve every output size.
final class TextLayout {
    struct Letter {
        var x: CGFloat
        var width: CGFloat
        var shape: CGPath
        var emoji: [(CTFont, CGGlyph, CGPoint)]
        var lit: Bool
        var start: Int
        var end: Int
    }

    struct Line {
        var text: String
        var letters: [Letter]
        var width: CGFloat
        var size: CGFloat
        var height: CGFloat
        /// the share of the first line's size
        var scale: CGFloat
        /// the middle of the line, from the middle of the block
        var y: CGFloat
        var x: CGFloat
        var drop: CGFloat
        var extra: CGFloat
        var isBlank: Bool { text.allSatisfy(\.isWhitespace) }
    }

    let style: TextStyle
    private(set) var lines: [Line] = []
    let width: CGFloat
    let height: CGFloat
    let pad: CGFloat
    /// degrees; 0 = straight. Only one line can bend
    let arc: CGFloat
    let letters: Int

    /// `frame` is the width of the output in px at 1080
    init(_ text: String, _ st: TextStyle, highlights: [String], frame: CGFloat, tracking: CGFloat = 0) {
        style = st
        let spacing = st.letterSpacing + tracking
        let second = st.secondLineScale.map { $0 > 0 && $0 < 1 ? $0 : 1 } ?? 1
        let third = st.thirdLineScale.map { $0 > 0 && $0 < 1 ? $0 : second } ?? second
        let limit = st.maxWidth * frame
        let found = highlights.filter { !$0.isEmpty }.sorted { $0.utf16.count > $1.utf16.count }
        var lines: [Line] = []
        for (i, para) in text.precomposedStringWithCanonicalMapping.components(separatedBy: "\n").enumerated() {
            let scale = i == 0 ? 1 : i == 1 ? second : third
            let size = st.size * scale
            let face = VideoFonts.face(st.font, weight: i == 0 || scale == 1 ? st.weight : max(400, st.weight - 200), size: size)
            let drop = VideoFonts.drop(face.font)
            for row in Self.wrap(para, face.font, spacing, limit) {
                let set = Self.set(row, face.font, spacing, lit: Self.lit(row, found))
                lines.append(Line(text: row, letters: set.0, width: set.1, size: size, height: size * st.lineHeight, scale: scale, y: 0, x: 0, drop: drop, extra: face.extra))
            }
        }
        let w = lines.reduce(1) { max($0, $1.width) }, h = lines.reduce(0) { $0 + $1.height }
        var y = -h / 2
        for i in lines.indices {
            lines[i].y = y + lines[i].height / 2
            y += lines[i].height
            lines[i].x = st.align == "left" ? -w / 2 : st.align == "right" ? w / 2 - lines[i].width : -lines[i].width / 2
        }
        (width, height, self.lines) = (w, h, lines)
        pad = InkColour(st.background) != nil ? st.backgroundPadding : 0
        arc = lines.count == 1 && abs(st.arc ?? 0) >= 3 ? CGFloat(st.arc!).clamped(-300...300) : 0
        letters = lines.reduce(0) { $0 + $1.letters.count }
    }

    /// the block as it is picked and framed
    var box: CGSize {
        let rad = abs(arc) * .pi / 180
        return CGSize(width: width + pad * 2, height: height + pad + (arc == 0 ? 0 : width / rad * (1 - cos(rad / 2))))
    }

    // MARK: words

    /// every piece of the text, spaces and marks included, cut where a Thai dictionary finds a word's edge
    static func words(_ text: String) -> [String] {
        let s = text as NSString
        guard s.length > 0 else { return [] }
        let tokens = CFStringTokenizerCreate(nil, s, CFRange(location: 0, length: s.length), kCFStringTokenizerUnitWordBoundary, Locale(identifier: "th") as CFLocale)
        var out: [String] = [], at = 0
        while CFStringTokenizerAdvanceToNextToken(tokens) != [] {
            let r = CFStringTokenizerGetCurrentTokenRange(tokens)
            if r.location > at { out.append(s.substring(with: NSRange(location: at, length: r.location - at))) }
            out.append(s.substring(with: NSRange(location: r.location, length: r.length)))
            at = r.location + r.length
        }
        if at < s.length { out.append(s.substring(from: at)) }
        return out
    }

    private static func wrap(_ para: String, _ font: CTFont, _ spacing: CGFloat, _ limit: CGFloat) -> [String] {
        var out: [String] = [], line = ""
        for w in words(para) {
            let longer = line + w
            if !line.isEmpty, measure(longer, font, spacing) > limit {
                out.append(line.trimmedEnd)
                line = w.trimmedStart
            } else { line = longer }
        }
        out.append(line.trimmedEnd)
        return out
    }

    private static func line(_ text: String, _ font: CTFont, _ spacing: CGFloat) -> CTLine {
        var a: [NSAttributedString.Key: Any] = [NSAttributedString.Key(kCTFontAttributeName as String): font]
        if spacing != 0 { a[NSAttributedString.Key(kCTLigatureAttributeName as String)] = 0 }
        return CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: a))
    }

    static func measure(_ text: String, _ font: CTFont, _ spacing: CGFloat) -> CGFloat {
        text.isEmpty ? 0 : CGFloat(CTLineGetTypographicBounds(line(text, font, spacing), nil, nil, nil)) + spacing * CGFloat(text.count)
    }

    /// Which UTF-16 places are highlighted: from the left, the longest match wins.
    private static func lit(_ text: String, _ found: [String]) -> [Bool] {
        let u = Array(text.utf16)
        var out = [Bool](repeating: false, count: u.count)
        guard !found.isEmpty else { return out }
        let needles = found.map { Array($0.utf16) }
        var i = 0
        while i < u.count {
            if let n = needles.first(where: { i + $0.count <= u.count && Array(u[i..<i + $0.count]) == $0 }) {
                for j in i..<i + n.count { out[j] = true }
                i += n.count
            } else { i += 1 }
        }
        return out
    }

    private static func set(_ text: String, _ font: CTFont, _ spacing: CGFloat, lit: [Bool]) -> ([Letter], CGFloat) {
        guard !text.isEmpty else { return ([], 0) }
        var starts: [Int] = [], at = 0
        for c in text {
            starts.append(at)
            at += c.utf16.count
        }
        let ends = Array(starts.dropFirst()) + [at]
        var owner = [Int](repeating: 0, count: at)
        for (i, s) in starts.enumerated() { for j in s..<ends[i] { owner[j] = i } }
        var advance = [CGFloat](repeating: 0, count: starts.count)
        var marks: [(Int, CTFont, CGGlyph, CGPoint)] = []
        for case let run as CTRun in CTLineGetGlyphRuns(line(text, font, spacing)) as NSArray {
            let n = CTRunGetGlyphCount(run)
            var glyphs = [CGGlyph](repeating: 0, count: n), places = [CGPoint](repeating: .zero, count: n), steps = [CGSize](repeating: .zero, count: n), from = [CFIndex](repeating: 0, count: n)
            let all = CFRange(location: 0, length: 0)
            CTRunGetGlyphs(run, all, &glyphs)
            CTRunGetPositions(run, all, &places)
            CTRunGetAdvances(run, all, &steps)
            CTRunGetStringIndices(run, all, &from)
            let used = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName as String] as! CTFont
            for i in 0..<n {
                let o = owner[min(max(0, from[i]), at - 1)]
                advance[o] += steps[i].width
                marks.append((o, used, glyphs[i], places[i]))
            }
        }
        var natural: [CGFloat] = [], sum: CGFloat = 0
        for a in advance {
            natural.append(sum)
            sum += a
        }
        var out = starts.indices.map { i in
            Letter(x: natural[i] + spacing * CGFloat(i), width: advance[i] + spacing, shape: CGMutablePath(), emoji: [], lit: lit[starts[i]], start: starts[i], end: ends[i])
        }
        for (o, f, g, p) in marks {
            let place = CGPoint(x: p.x - natural[o], y: p.y)
            if CTFontGetSymbolicTraits(f).contains(.traitColorGlyphs) {
                out[o].emoji.append((f, g, place))
                continue
            }
            // letters stand up in the font, the frame counts down
            let up = CGAffineTransform(a: 1, b: 0, c: 0, d: -1, tx: place.x, ty: -place.y)
            if let shape = withUnsafePointer(to: up, { CTFontCreatePathForGlyph(f, g, $0) }) { (out[o].shape as! CGMutablePath).addPath(shape) }
        }
        return (out, sum + spacing * CGFloat(starts.count))
    }
}

private extension String {
    var trimmedEnd: String {
        var s = Substring(self)
        while let c = s.last, c.isWhitespace { s.removeLast() }
        return String(s)
    }
    var trimmedStart: String { String(drop(while: \.isWhitespace)) }
}
