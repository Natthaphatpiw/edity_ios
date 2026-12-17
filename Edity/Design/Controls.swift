import SwiftUI

// MARK: buttons

/// `.ink` the one main action, `.line` second rank, `.sky` an offer from Edity, `.danger` takes away, `.delete` the last step of deleting.
/// `large` is the 56pt pill at the bottom of a screen.
struct PillStyle: ButtonStyle {
    enum Kind { case ink, line, sky, danger, delete }
    var kind: Kind
    var large = false
    var small = false
    @Environment(\.isEnabled) private var enabled
    @Environment(\.inCard) private var inCard
    @Environment(\.dynamicTypeSize) private var type

    func makeBody(configuration: Configuration) -> some View {
        // at the largest sizes a name may take a second line rather than lose its end
        let big = type.isAccessibilitySize
        configuration.label
            .font(.app(large ? .lead : small ? .small : .label, large ? .semibold : .medium))
            .lineLimit(big ? 3 : 1).minimumScaleFactor(0.8).multilineTextAlignment(.center)
            .padding(.horizontal, large ? (big ? 18 : 24) : small ? 14 : 20).padding(.vertical, big ? 6 : 0)
            .frame(maxWidth: large ? .infinity : nil, minHeight: large ? 56 : Metrics.touch)
            .foregroundStyle(ink)
            .background(ground, in: .rect(cornerRadius: big ? 28 : 100, style: big ? .continuous : .circular))
            .modifier(Lifted(on: kind == .line && !inCard))
            .opacity(enabled || solid ? 1 : 0.42)
            .scaleEffect(configuration.isPressed ? 0.975 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
            .contentShape(.capsule)
    }

    /// a solid button that cannot be pressed turns grey instead of see-through: it often floats over the page
    private var solid: Bool { kind == .ink || kind == .delete }
    private var ink: Color { if solid && !enabled { return .muted }; return switch kind { case .ink, .delete: .white; case .line: .ink; case .sky: .skyInk; case .danger: .bad } }
    private var ground: Color { if solid && !enabled { return .n200 }; return switch kind { case .ink: .ink; case .delete: .alert; case .line: inCard ? .n100 : .white; case .sky: .noteSky; case .danger: .badTint } }
}

private struct Lifted: ViewModifier { let on: Bool; func body(content: Content) -> some View { if on { content.lift() } else { content } } }

extension ButtonStyle where Self == PillStyle {
    static var ink: PillStyle { .init(kind: .ink) }
    static var line: PillStyle { .init(kind: .line) }
    static var skyPill: PillStyle { .init(kind: .sky) }
    static var danger: PillStyle { .init(kind: .danger) }
    static var inkSmall: PillStyle { .init(kind: .ink, small: true) }
    static var lineSmall: PillStyle { .init(kind: .line, small: true) }
    static var inkLarge: PillStyle { .init(kind: .ink, large: true) }
    static var lineLarge: PillStyle { .init(kind: .line, large: true) }
    static var deleteLarge: PillStyle { .init(kind: .delete, large: true) }
}

/// what an ink pill says at its right end, "ราว 30 เครดิต"; readable on the grey of a pill that is off as well
struct PillNote: View {
    let text: String
    @Environment(\.isEnabled) private var enabled
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.app(.small)).foregroundStyle(enabled ? .sky2 : .muted) }
}

/// The words of an ink pill with its note at the right end, or under them where the two do not fit in one line.
struct PillWords: View {
    let title: String
    let note: String?
    init(_ title: String, note: String?) { self.title = title; self.note = note }
    var body: some View {
        if let note {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { Text(title); Spacer(minLength: 8); PillNote(note) }
                VStack(spacing: 0) { Text(title); PillNote(note) }
            }
        } else { Text(title) }
    }
}

/// The main action of a screen or sheet: runs the work, shows it is running, shows what went wrong.
struct ActionButton: View {
    let title: String
    /// the label while it works, "กำลังบันทึก"
    var busyTitle: String?
    /// said at the right end, "ราว 30 เครดิต"
    var note: String?
    var style: PillStyle
    let work: () async throws -> Void
    /// counts up when the keyboard's Return key should press the button
    var press = 0
    @State private var busy = false
    @Environment(\.isEnabled) private var ready

    init(_ title: String, busy: String? = nil, note: String? = nil, style: PillStyle = .inkLarge, press: Int = 0, work: @escaping () async throws -> Void) {
        self.title = title; busyTitle = busy; self.note = note; self.style = style; self.press = press; self.work = work
    }

    private func run() {
        guard !busy else { return }
        busy = true
        Task {
            defer { busy = false }
            do { try await work() } catch { Problem.show(error) }
        }
    }

    var body: some View {
        Button(action: run) {
            HStack(spacing: 10) {
                if busy { ProgressView().tint(style.kind == .ink || style.kind == .delete ? .white : .ink) }
                PillWords(busy ? busyTitle ?? title : title, note: busy ? nil : note)
            }
        }
        .buttonStyle(style)
        .allowsHitTesting(!busy)
        .accessibilityValue(busy ? "กำลังทำงาน" : "")
        .onChange(of: press) { if ready { run() } }
    }
}

/// a sky-deep link in running text or at the end of a heading, with a full touch target
struct TextLink: View {
    let title: String
    let action: () -> Void
    init(_ title: String, action: @escaping () -> Void) { self.title = title; self.action = action }
    var body: some View { Button(action: action) { Text(title).font(.app(.small, .medium)).foregroundStyle(.skyDeep).frame(minHeight: Metrics.touch).contentShape(.rect) }.buttonStyle(.plain).padding(.vertical, -10) }
}

/// A round button of the top bar: white with a system symbol, or ink for "new".
struct RoundButton: View {
    let symbol: String
    let label: String
    var ink = false
    let action: () -> Void
    init(_ symbol: String, _ label: String, ink: Bool = false, action: @escaping () -> Void) { self.symbol = symbol; self.label = label; self.ink = ink; self.action = action }

    var body: some View {
        Button(action: action) { RoundFace(symbol: symbol, ink: ink) }.buttonStyle(Press()).accessibilityLabel(label)
    }
}

/// the same face for a `Menu` or a `NavigationLink` label
struct RoundFace: View {
    let symbol: String
    var ink = false
    var body: some View { Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(ink ? .white : .ink).frame(width: 48, height: 48).background(ink ? Color.ink : .white, in: .circle).lift().contentShape(.circle) }
}

/// a press that only sinks a little
struct Press: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.scaleEffect(configuration.isPressed ? 0.96 : 1).animation(.easeOut(duration: 0.12), value: configuration.isPressed) }
}

// MARK: choosing

/// A filter or an option among many: a pill, the picked one ink.
struct Chip: View {
    let title: String
    let on: Bool
    var icon: DuoIcon?
    let action: () -> Void
    @Environment(\.inCard) private var inCard
    init(_ title: String, on: Bool, icon: DuoIcon? = nil, action: @escaping () -> Void) { self.title = title; self.on = on; self.icon = icon; self.action = action }

    var body: some View {
        Button { Haptic.pick(); action() } label: {
            HStack(spacing: 6) {
                if let icon { Duo(icon, 18, onInk: on) }
                Text(title).font(.app(.small, on ? .medium : .regular)).lineLimit(1)
            }
            .foregroundStyle(on ? .white : .n700).padding(.horizontal, 16).frame(minWidth: Metrics.touch, minHeight: Metrics.touch)
            .background(on ? Color.ink : inCard ? .n100 : .white, in: .capsule)
            .modifier(Lifted(on: !on && !inCard))
        }
        .buttonStyle(Press())
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

/// Chips in one row that scrolls to the screen's edges. Put it on the ground, outside the gutter's padding is handled here.
struct ChipRow<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView(.horizontal) { HStack(spacing: 8) { content }.padding(.horizontal, Metrics.gutter).padding(.vertical, 4) }
            .scrollIndicators(.hidden).padding(.horizontal, -Metrics.gutter)
    }
}

/// Chips that wrap, for a form.
struct ChipWrap<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View { Flow(spacing: 8) { content } }
}

struct Flow: Layout {
    var spacing: CGFloat = 8
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { place(proposal.width ?? .infinity, subviews).size }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (v, p) in zip(subviews, place(bounds.width, subviews).points) { v.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: ProposedViewSize(width: min(v.sizeThatFits(.unspecified).width, bounds.width), height: nil)) }
    }
    private func place(_ width: CGFloat, _ subviews: Subviews) -> (size: CGSize, points: [CGPoint]) {
        var x: CGFloat = 0, y: CGFloat = 0, row: CGFloat = 0, widest: CGFloat = 0, points: [CGPoint] = []
        for v in subviews {
            var s = v.sizeThatFits(.unspecified)
            // wider than a whole row: it takes more lines, and the next row starts under them
            if s.width > width { s = v.sizeThatFits(ProposedViewSize(width: width, height: nil)) }
            let w = min(s.width, width)
            // the width comes back as the widest row: a hair of rounding must not break that row again
            if x > 0, x + w > width + 0.5 { x = 0; y += row + spacing; row = 0 }
            points.append(CGPoint(x: x, y: y))
            x += w + spacing; row = max(row, s.height); widest = max(widest, x - spacing)
        }
        return (CGSize(width: widest, height: y + row), points)
    }
}

/// Two to four ways of the same thing: a grey track with a white knob.
struct Segmented<T: Hashable>: View {
    let options: [(T, String)]
    @Binding var value: T
    @Namespace private var knob
    @Environment(\.inCard) private var inCard
    @Environment(\.dynamicTypeSize) private var type
    init(_ options: [(T, String)], value: Binding<T>) { self.options = options; _value = value }

    var body: some View {
        // at the largest sizes three names stand under each other and four in two pairs
        let big = type.isAccessibilitySize, rows = big && options.count > 2 ? options.count == 4 ? 2 : 1 : options.count
        let track = RoundedRectangle(cornerRadius: big ? 30 : 100, style: .continuous), face = RoundedRectangle(cornerRadius: big ? 26 : 100, style: .continuous)
        Grid(horizontalSpacing: 0, verticalSpacing: 0) {
            ForEach(Array(stride(from: 0, to: options.count, by: max(1, rows))), id: \.self) { start in
            GridRow {
            ForEach(options[start..<min(start + rows, options.count)], id: \.0) { key, title in
                Button { Haptic.pick(); withAnimation(.move) { value = key } } label: {
                    Text(title).font(.app(.body, key == value ? .semibold : .medium)).foregroundStyle(key == value ? .ink : .ink2).lineLimit(big ? 3 : 1).minimumScaleFactor(0.75).multilineTextAlignment(.center).padding(.horizontal, 6)
                        .frame(maxWidth: .infinity, minHeight: Metrics.touch + 4).contentShape(face)
                        .background { if key == value { face.fill(.white).shadow(color: Color(hex: 0x1e2a3c, 0.14), radius: 3, y: 2).matchedGeometryEffect(id: "knob", in: knob) } }
                }
                .buttonStyle(.plain).accessibilityAddTraits(key == value ? .isSelected : [])
            }
            }
            }
        }
        .padding(4).background(inCard ? Color.n100 : Color(hex: 0xe4e9f0), in: track)
    }
}

/// A choice that needs a sentence: a box with a tick, the picked one with an ink edge.
struct OptionBox: View {
    let title: String
    var text: String?
    var foot: String?
    let on: Bool
    let action: () -> Void
    var body: some View {
        Button { Haptic.pick(); action() } label: {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                if let text { Text(text).font(.app(.small)).foregroundStyle(.ink2) }
                if let foot { Text(foot).font(.app(.small, .medium)).foregroundStyle(.skyDeep).padding(.top, 3) }
            }
            .multilineTextAlignment(.leading).frame(maxWidth: .infinity, alignment: .leading).padding(16).padding(.trailing, 28)
            .background(.white, in: .rect(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(on ? Color.ink : .n200, lineWidth: 1.5))
            .overlay(alignment: .topTrailing) { if on { Tick().padding(14) } }
        }
        .buttonStyle(Press()).accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct Tick: View { var body: some View { Image(systemName: "checkmark").font(.system(size: 11, weight: .heavy)).foregroundStyle(.white).frame(width: 22, height: 22).background(.ink, in: .circle).accessibilityHidden(true) } }

/// a line that is switched on or off
struct SwitchRow: View {
    let title: String
    var sub: String?
    @Binding var on: Bool
    init(_ title: String, sub: String? = nil, on: Binding<Bool>) { self.title = title; self.sub = sub; _on = on }
    var body: some View {
        Toggle(isOn: $on) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.app(.body, .medium)).foregroundStyle(.ink)
                if let sub { Text(sub).font(.app(.small)).foregroundStyle(.ink2) }
            }
        }
        .tint(.ink).padding(.vertical, 8).frame(minHeight: 52)
    }
}

// MARK: typing

/// A field with its name above and help or an error below. White on the ground, grey in a card.
struct Field<Input: View>: View {
    let title: String
    var help: String?
    var error: String?
    @ViewBuilder var input: Input
    init(_ title: String, help: String? = nil, error: String? = nil, @ViewBuilder input: () -> Input) { self.title = title; self.help = help; self.error = error; self.input = input() }

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if !title.isEmpty { Text(title).font(.app(.small, .medium)).foregroundStyle(.ink) }
            input
            if let error { Text(error).font(.app(.small)).foregroundStyle(.bad) } else if let help { Text(help).font(.app(.small)).foregroundStyle(.ink2) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// the box a text field sits in
struct FieldBox: ViewModifier {
    var bad = false
    @Environment(\.inCard) private var inCard
    func body(content: Content) -> some View {
        content.font(.app(.body)).foregroundStyle(.ink).tint(.skyDeep)
            .padding(.horizontal, 16).padding(.vertical, 13).frame(minHeight: 52)
            .background(inCard ? Color.n100 : .white, in: .rect(cornerRadius: Metrics.fieldRadius, style: .continuous))
            .overlay { if bad { RoundedRectangle(cornerRadius: Metrics.fieldRadius, style: .continuous).strokeBorder(Color.bad, lineWidth: 1.5) } }
            .modifier(Lifted(on: !inCard))
    }
}
/// The line of text in a box is 25 points high, the box is what a finger aims at: a tap anywhere in it starts the typing.
struct TapToType: ViewModifier {
    @FocusState private var typing: Bool
    func body(content: Content) -> some View { content.focused($typing).contentShape(.rect).onTapGesture { typing = true } }
}
extension View {
    func tapToType() -> some View { modifier(TapToType()) }
    /// `face` for a button that only looks like a field
    @ViewBuilder func fieldBox(bad: Bool = false, face: Bool = false) -> some View { if face { modifier(FieldBox(bad: bad)) } else { modifier(FieldBox(bad: bad)).tapToType() } }
}

/// The common text field: name, box, help.
struct TextInput: View {
    let title: String
    @Binding var text: String
    var prompt = ""
    var help: String?
    var error: String?
    var lines: ClosedRange<Int>?
    /// characters allowed; the count shows near the end
    var limit: Int?
    init(_ title: String, text: Binding<String>, prompt: String = "", help: String? = nil, error: String? = nil, lines: ClosedRange<Int>? = nil, limit: Int? = nil) {
        self.title = title; _text = text; self.prompt = prompt; self.help = help; self.error = error; self.lines = lines; self.limit = limit
    }

    var body: some View {
        Field(title, help: help, error: error) {
            VStack(alignment: .trailing, spacing: 4) {
                if let lines { TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.muted), axis: .vertical).lineLimit(lines) }
                else { TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.muted)) }
                if let limit, text.count > limit * 4 / 5 { Text("\(text.count)/\(limit)").font(.app(.tiny)).monospacedDigit().foregroundStyle(text.count > limit ? .bad : .muted) }
            }
            .fieldBox(bad: error != nil)
            .accessibilityLabel(title.isEmpty ? prompt : title)
            .onChange(of: text) { _, new in if let limit, new.count > limit { text = String(new.prefix(limit)) } }
        }
    }
}

/// baht and other whole numbers
struct NumberInput: View {
    let title: String
    @Binding var value: Double
    var unit: String?
    var help: String?
    init(_ title: String, value: Binding<Double>, unit: String? = nil, help: String? = nil) { self.title = title; _value = value; self.unit = unit; self.help = help }
    var body: some View {
        Field(title, help: help) {
            HStack {
                TextField("", text: Binding(get: { value == 0 ? "" : Fmt.number(value) }, set: { value = Double($0.filter(\.isNumber)) ?? 0 }), prompt: Text("0").foregroundStyle(.muted)).keyboardType(.numberPad).monospacedDigit().accessibilityLabel(title)
                if let unit { Text(unit).foregroundStyle(.ink2) }
            }
            .fieldBox()
        }
    }
}

struct SearchField: View {
    @Binding var text: String
    let prompt: String
    var body: some View {
        HStack(spacing: 10) {
            Duo(.search, 20)
            TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.muted)).submitLabel(.search).autocorrectionDisabled()
            if !text.isEmpty { Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.muted).frame(width: 32, height: 32) }.accessibilityLabel("ล้างคำค้น") }
        }
        .fieldBox()
    }
}

// MARK: pictures of people

/// A round picture, or the first letter on a soft tint that stays the same for one name.
struct Avatar: View {
    let name: String
    var image: String?
    var size: CGFloat = 44
    init(_ name: String, image: String? = nil, size: CGFloat = 44) { self.name = name; self.image = image; self.size = size }

    private static let tints: [UInt32] = [0xcfe3f8, 0xdfd9f5, 0xf6e3c8, 0xd9ecdf, 0xf6d9e1]
    /// "แพรว" goes by พ, because the vowel written in front of it says nothing alone
    static func initial(of name: String) -> String {
        let points = name.trimmingCharacters(in: .whitespaces).unicodeScalars
        return (points.first { CharacterSet.alphanumerics.subtracting(.nonBaseCharacters).contains($0) && !(0xe40...0xe44).contains($0.value) } ?? points.first).map { String($0).uppercased() } ?? "?"
    }
    var body: some View {
        // the same sum as on the web, so a person has the same colour in both places
        let tint = Self.tints[name.trimmingCharacters(in: .whitespaces).unicodeScalars.reduce(0) { $0 + Int($1.value) } % Self.tints.count]
        ZStack {
            Circle().fill(Color(hex: tint))
            Text(Self.initial(of: name)).font(.fixed(size * 0.4, .semibold)).foregroundStyle(.ink)
            if let url = image, !url.isEmpty { Picture(url) }
        }
        .frame(width: size, height: size).clipShape(.circle).accessibilityHidden(true)
    }
}

// MARK: feel

enum Haptic {
    @MainActor static func pick() { UISelectionFeedbackGenerator().selectionChanged() }
    @MainActor static func tap() { UIImpactFeedbackGenerator(style: .light).impactOccurred() }
    @MainActor static func done() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    @MainActor static func failed() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}
