import SwiftUI

/// The colours of a creator's public page: one of four grounds, and the accent they picked.
struct KitTheme: Equatable {
    var ground, ink, soft, line, fill, plate, accent, onAccent: Color

    static let names: [(id: String, name: String)] = [("clean", "ขาว"), ("editorial", "เทาอ่อน"), ("warm", "โทนอุ่น"), ("contrast", "พื้นเข้ม")]
    static let accents = ["#1E7FC2", "#16191D", "#2F7D32", "#C2410C", "#BE185D", "#6D4AA8"]

    init(_ name: String, accent: String) {
        let c: (UInt32, UInt32, UInt32, UInt32, UInt32, UInt32) = switch name {
        case "editorial": (0xf0f3f6, 0x16191d, 0x555f6b, 0xe1e7ed, 0xffffff, 0xeff2f5)
        case "warm": (0xfbf1ea, 0x2a1d16, 0x6b564a, 0xeddccf, 0xfffdfb, 0xf8ece3)
        case "contrast": (0x16191d, 0xffffff, 0xb4bec8, 0x3a424b, 0x21262b, 0x2d333a)
        default: (0xffffff, 0x16191d, 0x555f6b, 0xe1e7ed, 0xffffff, 0xf2f5f8)
        }
        (ground, ink, soft, line, fill, plate) = (Color(hex: c.0), Color(hex: c.1), Color(hex: c.2), Color(hex: c.3), Color(hex: c.4), Color(hex: c.5))
        let a = Self.value(accent) ?? Self.value(Self.accents[0])!
        self.accent = Color(hex: a)
        onAccent = Self.reads(on: a)
    }

    /// on paper every theme is black on white
    func onPaper() -> KitTheme { var t = KitTheme("clean", accent: ""); t.accent = accent; t.onAccent = onAccent; return t }

    /// "#rrggbb" as a number; nil for anything else
    static func value(_ text: String) -> UInt32? { text.count == 7 && text.hasPrefix("#") ? UInt32(text.dropFirst(), radix: 16) : nil }
    static func colour(_ text: String) -> Color { Color(hex: value(text) ?? 0x1e7fc2) }
    /// a picked colour as the server keeps it
    static func text(_ c: Color) -> String {
        let r = c.resolve(in: EnvironmentValues())
        func part(_ v: Float) -> Int { Int((min(1, max(0, v)) * 255).rounded()) }
        return String(format: "#%02X%02X%02X", part(r.red), part(r.green), part(r.blue))
    }

    /// black or white, whichever reads better on the colour
    private static func reads(on hex: UInt32) -> Color {
        func part(_ shift: UInt32) -> Double { let c = Double(hex >> shift & 255) / 255; return c <= 0.03928 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4) }
        let l = 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0)
        return 1.05 / (l + 0.05) >= (l + 0.05) / 0.0595 ? .white : Color(hex: 0x16191d)
    }
}

extension EnvironmentValues { @Entry var kitTheme = KitTheme("clean", accent: "") }
