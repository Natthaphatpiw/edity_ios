import CoreGraphics
import CoreText
import Foundation

/// The eight typefaces a video can use, with the weights that exist. A weight that is missing is replaced the way a browser does it.
enum VideoFonts {
    struct Face {
        var font: CTFont
        /// no bold file: the letters are thickened by this many px
        var extra: CGFloat
    }

    private static let families: [String: (file: String, weights: [Int])] = [
        "noto-sans-thai": ("NotoSansThai", [400, 500, 600, 700, 800]), "kanit": ("Kanit", [400, 500, 600, 700, 800]), "prompt": ("Prompt", [400, 500, 600, 700, 800]),
        "mitr": ("Mitr", [400, 600]), "itim": ("Itim", [400]), "sriracha": ("Sriracha", [400]), "chakra-petch": ("ChakraPetch", [400, 600, 700]), "pridi": ("Pridi", [400, 500, 600, 700]),
    ]
    private static let names = [400: "Regular", 500: "Medium", 600: "SemiBold", 700: "Bold", 800: "ExtraBold"]
    static let weightLabels = LabelMap([("400", "ปกติ"), ("500", "กลาง"), ("600", "หนา"), ("700", "หนามาก"), ("800", "หนาสุด")])

    static func weights(_ key: String) -> [Int] { families[key]?.weights ?? [400, 600, 800] }

    static func closest(_ wanted: Int, in have: [Int]) -> Int {
        if have.contains(wanted) { return wanted }
        let up = have.filter { $0 > wanted }.sorted(), down = have.filter { $0 < wanted }.sorted(by: >)
        if (400...500).contains(wanted) { return up.first { $0 <= 500 } ?? down.first ?? up.first ?? 400 }
        return (wanted < 400 ? down.first ?? up.first : up.first ?? down.first) ?? 400
    }

    static func face(_ key: String, weight: Double, size: CGFloat) -> Face {
        let family = families[key] ?? families["noto-sans-thai"]!
        let wanted = Int(weight)
        let got = closest(wanted, in: family.weights)
        return Face(font: CTFontCreateWithName("\(family.file)-\(names[got] ?? "Regular")" as CFString, size, nil), extra: wanted >= 600 && got < 600 ? size / 32 : 0)
    }

    /// how far the letters' baseline lies under the middle of a line: half the difference of the font's own ascent and descent, as a browser sets "middle"
    static func drop(_ font: CTFont) -> CGFloat {
        var up = CTFontGetAscent(font), down = CTFontGetDescent(font)
        if let table = CTFontCopyTable(font, CTFontTableTag(kCTFontTableOS2), []) as Data?, table.count >= 72 {
            func short(_ i: Int) -> CGFloat { CGFloat(Int16(bitPattern: UInt16(table[i]) << 8 | UInt16(table[i + 1]))) }
            let a = short(68), d = -short(70)
            if a + d > 0 { (up, down) = (a, d) }
        }
        return up + down > 0 ? CTFontGetSize(font) * (up - down) / (up + down) / 2 : 0
    }
}
