import SwiftUI

/// Whether a control stands on the ground or inside a card: white there, grey here. `Card` sets it.
extension EnvironmentValues { @Entry var inCard = false }

/// A white card on the ground. `.sky` for money, Safe Pay or the one offer of a screen. Never put one inside another.
enum CardTone { case plain, sky }

struct Card<Content: View>: View {
    var tone = CardTone.plain
    var padding: CGFloat = Metrics.cardPadding
    var spacing: CGFloat = 12
    @ViewBuilder var content: Content

    init(_ tone: CardTone = .plain, padding: CGFloat = Metrics.cardPadding, spacing: CGFloat = 12, @ViewBuilder content: () -> Content) {
        self.tone = tone; self.padding = padding; self.spacing = spacing; self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) { content }
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .modifier(Surface(tone: tone))
            .environment(\.inCard, tone == .plain)
    }
}

private struct Surface: ViewModifier {
    let tone: CardTone
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Metrics.cardRadius, style: .continuous)
        content
            .background {
                shape.fill(LinearGradient(colors: tone == .sky ? [.white, Color(hex: 0xd6eafa)] : [.white, Color(hex: 0xf9fafc)], startPoint: .top, endPoint: .bottom))
                    .overlay(shape.strokeBorder(.white, lineWidth: 1.5))
                    .shadow(color: Color(hex: 0x1e2a3c, 0.11), radius: 11, y: 9)
                    .shadow(color: Color(hex: 0x1e2a3c, 0.05), radius: 1, y: 1)
            }
    }
}

extension View {
    /// the card's ground and shadow on a view that does its own layout (a picture tile, a button)
    func cardSurface(sky: Bool = false) -> some View { modifier(Surface(tone: sky ? .sky : .plain)) }
    /// a quiet plate inside a card
    func plate(_ padding: CGFloat = 14) -> some View { self.padding(padding).frame(maxWidth: .infinity, alignment: .leading).background(.n100, in: .rect(cornerRadius: Metrics.innerRadius, style: .continuous)) }
    /// a price or a date: smaller before it would break over two lines
    func oneLine() -> some View { lineLimit(1).minimumScaleFactor(0.6) }
    /// the soft lift of a white control on the ground
    func lift() -> some View { shadow(color: Color(hex: 0x1e2a3c, 0.10), radius: 2.5, y: 1) }
}

/// Things side by side, and one under the other at the largest type sizes, where a row would cut a name or break a price.
struct Beside<Content: View>: View {
    var alignment: VerticalAlignment = .center
    var spacing: CGFloat = 12
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var type
    init(alignment: VerticalAlignment = .center, spacing: CGFloat = 12, @ViewBuilder content: () -> Content) { self.alignment = alignment; self.spacing = spacing; self.content = content() }
    var body: some View {
        if type.isAccessibilitySize { VStack(alignment: .leading, spacing: min(spacing, 8)) { content }.frame(maxWidth: .infinity, alignment: .leading) }
        else { HStack(alignment: alignment, spacing: spacing) { content } }
    }
}

/// What stands at the right of a `Beside`, a price with a word under it; it starts at the left once it is stacked.
struct EndColumn<Content: View>: View {
    var spacing: CGFloat = 0
    @ViewBuilder var content: Content
    @Environment(\.dynamicTypeSize) private var type
    init(spacing: CGFloat = 0, @ViewBuilder content: () -> Content) { self.spacing = spacing; self.content = content() }
    var body: some View { VStack(alignment: type.isAccessibilitySize ? .leading : .trailing, spacing: spacing) { content } }
}

/// The first line of a card or of a block on the ground, with one link at its right.
struct CardHead: View {
    let title: String
    var sub: String?
    var more: String?
    var action: (() -> Void)?

    init(_ title: String, sub: String? = nil, more: String? = nil, action: (() -> Void)? = nil) { self.title = title; self.sub = sub; self.more = more; self.action = action }

    var body: some View {
        Beside(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if let action { TextLink(more ?? "ดูทั้งหมด", action: action).fixedSize() }
        }
    }
}

struct Hairline: View {
    var body: some View { Rectangle().fill(.hairline).frame(height: 1).accessibilityHidden(true) }
}

/// Rows of a list in one card, parted by hairlines.
struct Rows<Data: RandomAccessCollection, Content: View>: View where Data.Element: Identifiable {
    let data: Data
    @ViewBuilder var content: (Data.Element) -> Content
    init(_ data: Data, @ViewBuilder content: @escaping (Data.Element) -> Content) { self.data = data; self.content = content }
    var body: some View {
        VStack(spacing: 0) {
            ForEach(data) { item in
                if item.id != data.first?.id { Hairline() }
                content(item)
            }
        }
    }
}

/// One line of a list: icon or picture, name, one line of help, a value or control at the right.
struct Row<Media: View, Trailing: View>: View {
    let title: String
    var sub: String?
    var chevron = false
    var action: (() -> Void)?
    @ViewBuilder var media: Media
    @ViewBuilder var trailing: Trailing

    init(_ title: String, sub: String? = nil, chevron: Bool? = nil, action: (() -> Void)? = nil, @ViewBuilder media: () -> Media = { EmptyView() }, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title; self.sub = sub; self.action = action; self.chevron = chevron ?? (action != nil); self.media = media(); self.trailing = trailing()
    }

    var body: some View {
        if let action { Button(action: action) { line }.buttonStyle(RowPress()) } else { line }
    }

    private var line: some View {
        HStack(spacing: 14) {
            media
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                if let sub, !sub.isEmpty { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing
            if chevron { Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundStyle(.n400).accessibilityHidden(true) }
        }
        .padding(.vertical, 11)
        .frame(minHeight: 56)
        .contentShape(.rect)
    }
}

extension Row where Media == IconTile {
    init(_ icon: DuoIcon, _ title: String, sub: String? = nil, chevron: Bool? = nil, action: (() -> Void)? = nil, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.init(title, sub: sub, chevron: chevron, action: action, media: { IconTile(icon) }, trailing: trailing)
    }
}

/// a pressed row darkens a little past its text, inside the card
struct RowPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background { if configuration.isPressed { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.n100).padding(.horizontal, -8) } }
    }
}

struct IconTile: View {
    let icon: DuoIcon
    var size: CGFloat = 44
    @Environment(\.inCard) private var inCard
    init(_ icon: DuoIcon, _ size: CGFloat = 44) { self.icon = icon; self.size = size }
    var body: some View { Duo(icon, (size * 0.54).rounded()).frame(width: size, height: size).background(inCard ? Color.n100 : .white, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous)) }
}

/// A state or a kind, in a small pill.
struct Tag: View {
    enum Tone { case plain, sky, good, bad, warn, ink, alert }
    let text: String
    var tone = Tone.plain
    @Environment(\.dynamicTypeSize) private var type
    init(_ text: String, _ tone: Tone = .plain) { self.text = text; self.tone = tone }

    var body: some View {
        // one line always, until the type is so large that the line would push past the screen
        let big = type.isAccessibilitySize
        Text(text).font(.app(.tiny, .medium)).lineLimit(big ? 3 : 1).foregroundStyle(ink).padding(.horizontal, 10).padding(.vertical, big ? 2 : 0).frame(minHeight: 24)
            .background(ground, in: .rect(cornerRadius: big ? 14 : 100, style: .continuous)).fixedSize(horizontal: !big, vertical: true)
    }
    private var ink: Color { switch tone { case .plain: .n700; case .sky: .skyInk; case .good: .good; case .bad: .bad; case .warn: .warn; case .ink, .alert: .white } }
    private var ground: Color { switch tone { case .plain: Color(hex: 0xe7ebf1); case .sky: .noteSky; case .good: .goodTint; case .bad: .badTint; case .warn: .warnTint; case .ink: .ink; case .alert: .alert } }
}

/// every seeded item says so
struct SampleTag: View { var body: some View { Tag("ตัวอย่าง") } }

/// name left, value right: prices, a summary. At the accessibility text sizes the value goes under its name
struct Pair: View {
    let name: String
    let value: String
    var strong = false
    @Environment(\.dynamicTypeSize) private var type
    init(_ name: String, _ value: String, strong: Bool = false) { self.name = name; self.value = value; self.strong = strong }
    var body: some View {
        let big = type.isAccessibilitySize
        let row = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 16))
        row {
            Text(name).font(.app(strong ? .body : .label, strong ? .medium : .regular)).foregroundStyle(strong ? .ink : .ink2)
            if !big { Spacer(minLength: 0) }
            Text(value).font(.app(strong ? .heading : .label, strong ? .semibold : .medium)).monospacedDigit().foregroundStyle(.ink)
                .multilineTextAlignment(big ? .leading : .trailing).lineLimit(isFigure ? 1 : nil).minimumScaleFactor(isFigure ? 0.6 : 1).layoutPriority(value.hasPrefix("฿") ? 1 : 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 5)
        .accessibilityElement(children: .combine)
    }
    /// an amount stays on one line and shrinks; words wrap, since Thai has no spaces to tell the two apart by
    private var isFigure: Bool { !value.contains(" ") && value.contains(where: \.isNumber) }
}

/// A tinted slip: a tip, a remembered habit, what went wrong.
struct Note: View {
    enum Tone { case sky, plain, bad, warn }
    let text: String
    var tone = Tone.sky
    var icon: DuoIcon?
    init(_ text: String, _ tone: Tone = .sky, icon: DuoIcon? = nil) { self.text = text; self.tone = tone; self.icon = icon }
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            if let icon { Duo(icon, 22) }
            Text(text).font(.app(.small)).foregroundStyle(tone == .bad ? .bad : tone == .warn ? .warn : Color(hex: 0x1d2a33)).frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .background(tone == .sky ? Color.noteSky : tone == .bad ? .badTint : tone == .warn ? .warnTint : .n100, in: .rect(cornerRadius: 16, style: .continuous))
    }
}

/// Nothing here yet: what will be here, and one action.
struct EmptyNote: View {
    let icon: DuoIcon
    let title: String
    var text: String?
    var button: String?
    var action: (() -> Void)?
    init(_ icon: DuoIcon, _ title: String, _ text: String? = nil, button: String? = nil, action: (() -> Void)? = nil) { self.icon = icon; self.title = title; self.text = text; self.button = button; self.action = action }

    var body: some View {
        VStack(spacing: 6) {
            Duo(icon, 36).padding(.bottom, 6)
            Text(title).font(.app(.lead, .semibold)).foregroundStyle(.ink)
            if let text { Text(text).font(.app(.small)).foregroundStyle(.ink2) }
            if let button, let action { Button(button, action: action).buttonStyle(.line).padding(.top, 10) }
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 20).padding(.vertical, 36)
        .frame(maxWidth: Metrics.column).frame(maxWidth: .infinity)
    }
}

/// Something could not be read: the sentence, and "ลองใหม่".
struct Trouble: View {
    let text: String
    let retry: () -> Void
    var body: some View {
        VStack(spacing: 14) {
            Text(text).font(.app(.label)).foregroundStyle(.ink2).multilineTextAlignment(.center)
            Button("ลองใหม่", action: retry).buttonStyle(.line)
        }
        .padding(.vertical, 32).frame(maxWidth: .infinity)
    }
}

// MARK: skeletons

/// A block in the shape of what is coming.
struct Bone: View {
    var width: CGFloat?
    var height: CGFloat = 16
    var radius: CGFloat = 8
    @State private var dim = false
    @Environment(\.accessibilityReduceMotion) private var still
    var body: some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Color(hex: 0x16191d, dim ? 0.04 : 0.08)).frame(width: width, height: height)
            .onAppear { if !still { withAnimation(.easeInOut(duration: 0.9).repeatForever()) { dim = true } } }
    }
}

struct RowSkeleton: View {
    var rows = 4
    var body: some View {
        VStack(spacing: 20) {
            ForEach(0..<rows, id: \.self) { i in
                HStack(spacing: 14) {
                    Bone(width: 44, height: 44, radius: 12)
                    VStack(alignment: .leading, spacing: 8) { Bone(width: i % 2 == 0 ? 190 : 150); Bone(width: i % 2 == 0 ? 110 : 140, height: 12) }
                    Spacer()
                }
            }
        }
        .padding(.vertical, 12)
    }
}

/// The white a sheet stands on, from its round top to below the end of the page. It reaches the edges of the screen:
/// a folding phone that is closed keeps its camera and clock in a strip at the side, and the white must not stop short of it.
struct SheetGround: View {
    var corner: CGFloat = 34
    var body: some View {
        UnevenRoundedRectangle(topLeadingRadius: corner, topTrailingRadius: corner, style: .continuous).fill(.white).padding(.bottom, -900).ignoresSafeArea(edges: .horizontal)
    }
}
