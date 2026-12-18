import CoreText
import SwiftUI

// Colours, type and sizes of DESIGN.md. Features use these names; no hex, font name or corner size outside this folder.

extension Color {
    init(hex: UInt32, _ opacity: Double = 1) {
        self.init(.sRGB, red: Double(hex >> 16 & 255) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255, opacity: opacity)
    }
}

extension ShapeStyle where Self == Color {
    static var sky: Color { Color(hex: 0x86bbf5) }
    static var sky2: Color { Color(hex: 0xb9d7f9) }
    static var skyDeep: Color { Color(hex: 0x2a66ad) }
    static var skyInk: Color { Color(hex: 0x1f4f87) }
    static var skyTint: Color { Color(hex: 0xe7f0fa) }
    static var noteSky: Color { Color(hex: 0xdcebfb) }
    /// the ground of every screen
    static var desk: Color { Color(hex: 0xf2f4f7) }
    static var card: Color { Color(hex: 0xffffff) }
    static var n50: Color { Color(hex: 0xf6f8fa) }
    /// the quiet fill inside a card
    static var n100: Color { Color(hex: 0xeff2f5) }
    static var n200: Color { Color(hex: 0xe1e7ed) }
    static var n300: Color { Color(hex: 0xc7d1da) }
    static var n400: Color { Color(hex: 0x9aa6b2) }
    static var muted: Color { Color(hex: 0x626c78) }
    static var ink2: Color { Color(hex: 0x555f6b) }
    static var n700: Color { Color(hex: 0x3a424b) }
    static var n800: Color { Color(hex: 0x262b31) }
    static var ink: Color { Color(hex: 0x16191d) }
    static var hairline: Color { Color(hex: 0xe8edf2) }
    /// waiting counts, and the last step of deleting
    static var alert: Color { Color(hex: 0xd9264a) }
    static var good: Color { Color(hex: 0x17734a) }
    static var goodTint: Color { Color(hex: 0xe3f3ea) }
    static var bad: Color { Color(hex: 0xc01d40) }
    static var badTint: Color { Color(hex: 0xfdecef) }
    static var warn: Color { Color(hex: 0x8a5a0f) }
    static var warnTint: Color { Color(hex: 0xfbf1dc) }
    static var star: Color { Color(hex: 0xb97800) }
    /// handles of the clip picked on the editor's timeline, and nothing else
    static var lime: Color { Color(hex: 0xc2ec4b) }
    static var viz1: Color { Color(hex: 0x257de0) }
    static var viz2: Color { Color(hex: 0xf47230) }
    // rows of the editor's timeline
    static var trackText: Color { Color(hex: 0xf6ecd6) }
    static var trackCaption: Color { Color(hex: 0xe4eed3) }
    static var trackSound: Color { Color(hex: 0xd9e8fa) }
    static var trackSticker: Color { Color(hex: 0xf3e2d3) }
    static var trackEffect: Color { Color(hex: 0xe4dff6) }
}

/// The type scale. Every step grows with the reader's text size.
enum TypeStep {
    /// the greeting on the home screen
    case hero
    /// the name of a tab's root screen, big amounts
    case title
    /// a card's or a section's heading
    case heading
    /// prices in a list, the title of a pushed screen
    case lead
    case body
    /// names in dense rows, chips
    case label
    case small
    case tiny

    var size: CGFloat { switch self { case .hero: 27; case .title: 26; case .heading: 20; case .lead: 18; case .body: 16; case .label: 15; case .small: 14; case .tiny: 12 } }
    var relative: Font.TextStyle { switch self { case .hero, .title: .title; case .heading: .title3; case .lead: .headline; case .body: .body; case .label: .callout; case .small: .subheadline; case .tiny: .caption } }
}

extension Font {
    /// Noto Sans Thai, the face of Edity. 400 text, 500 names, 600 headings and prices; nothing heavier.
    static func app(_ step: TypeStep, _ weight: Weight = .regular) -> Font { .custom(face(weight), size: step.size, relativeTo: step.relative) }
    /// for the few places that must not grow: the tab bar, the timeline
    static func fixed(_ size: CGFloat, _ weight: Weight = .regular) -> Font { .custom(face(weight), fixedSize: size) }

    private static func face(_ w: Weight) -> String {
        switch w { case .medium: "NotoSansThai-Medium"; case .semibold: "NotoSansThai-SemiBold"; case .bold: "NotoSansThai-Bold"; case .heavy: "NotoSansThai-ExtraBold"; default: "NotoSansThai-Regular" }
    }
}

enum Fonts {
    /// the interface face and the faces offered for text on a video
    static func register() {
        let files = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        CTFontManagerRegisterFontURLs(files as CFArray, .process, true, nil)
    }
}

enum Metrics {
    /// from the screen's sides to the cards
    static let gutter: CGFloat = 16
    static let gap: CGFloat = 14
    static let cardPadding: CGFloat = 18
    static let cardRadius: CGFloat = 24
    static let fieldRadius: CGFloat = 16
    static let innerRadius: CGFloat = 18
    static let tileRadius: CGFloat = 12
    static let touch: CGFloat = 44
    /// reading width on an iPad or an opened foldable
    static let column: CGFloat = 640
    /// The one width where the app turns from a phone's layout to a big screen's. A window this wide has its tabs on the left, its
    /// lists in columns and the chats beside the room; a room this wide shows both its parts at once, as the web does,
    static let twoColumns: CGFloat = 840
    /// together no wider than this
    static let pair: CGFloat = 1040
    /// the widest a page of cards gets in a wide window
    static let page: CGFloat = 1120
    /// room the floating tab bar takes at the bottom of a root screen
    static let tabBar: CGFloat = 84
    /// room the tabs take at the left of a root screen in a wide window
    static let rail: CGFloat = 86
    /// how far the text in a bar that stands still grows
    static let barType = DynamicTypeSize.accessibility1
}
