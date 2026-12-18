import SwiftUI

// MARK: buttons

/// `.ink` the one main action, `.line` second rank, `.sky` an offer from Edity, `.danger` takes away, `.delete` the last step of deleting.
/// `large` is the 56pt pill at the bottom of a screen.
struct PillStyle: ButtonStyle {
    enum Kind { case ink, line, sky, danger, delete }
    var kind: Kind
    var large = false
    var small = false
    func makeBody(configuration: Configuration) -> some View { PillFace(kind: kind, large: large, small: small, pressed: configuration.isPressed, label: configuration.label) }
}

/// how a pill looks, apart from what a press does
struct PillFace<Label: View>: View {
    let kind: PillStyle.Kind
    var large = false, small = false
    let pressed: Bool
    let label: Label
    @Environment(\.isEnabled) private var enabled
    @Environment(\.inCard) private var inCard
    @Environment(\.dynamicTypeSize) private var type

    var body: some View {
        // at the largest sizes a name may take a second line rather than lose its end
        let big = type.isAccessibilitySize
        label
            .font(.app(large ? .lead : small ? .small : .label, large ? .semibold : .medium))
            .lineLimit(big ? 3 : 1).minimumScaleFactor(0.8).multilineTextAlignment(.center)
            .padding(.horizontal, large ? (big ? 18 : 24) : small ? 14 : 20).padding(.vertical, big ? 6 : 0)
            .frame(maxWidth: large ? .infinity : nil, minHeight: large ? 56 : Metrics.touch)
            .foregroundStyle(ink)
            .background(ground, in: .rect(cornerRadius: big ? 28 : 100, style: big ? .continuous : .circular))
            .modifier(Lifted(on: kind == .line && !inCard))
            .opacity(enabled || solid ? 1 : 0.42)
            .sinks(pressed, to: 0.975)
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

/// Thrown by the work of an `ActionButton` that stopped because the form is not right yet: the fields say why, the button says nothing.
struct Unready: Error {}

/// The main action of a screen or sheet: runs the work, shows it is running, shows what went wrong.
/// `ticks` where the screen stays after it: a tick stands on the button for a second.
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
    var ticks = false
    @State private var busy = false
    @State private var done = false
    @Environment(\.isEnabled) private var ready

    init(_ title: String, busy: String? = nil, note: String? = nil, style: PillStyle = .inkLarge, press: Int = 0, ticks: Bool = false, work: @escaping () async throws -> Void) {
        self.title = title; busyTitle = busy; self.note = note; self.style = style; self.press = press; self.ticks = ticks; self.work = work
    }

    private func run() {
        guard !busy, !done else { return }
        busy = true
        Task {
            do { try await work() } catch { busy = false; Problem.show(error); return }
            busy = false
            guard ticks else { return }
            AccessibilityNotification.Announcement("บันทึกแล้ว").post()
            withAnimation(.move) { done = true }
            try? await Task.sleep(for: .seconds(1))
            withAnimation(.move) { done = false }
        }
    }

    var body: some View {
        Button(action: run) {
            HStack(spacing: 10) {
                if busy { ProgressView().tint(style.kind == .ink || style.kind == .delete ? .white : .ink) }
                PillWords(busy ? busyTitle ?? title : title, note: busy ? nil : note)
            }
            .opacity(done ? 0 : 1)
            .overlay { if done { Image(systemName: "checkmark").font(.system(size: style.large ? 19 : 16, weight: .bold)).transition(Motion.less ? .opacity : .scale(scale: 0.5).combined(with: .opacity)) } }
        }
        .buttonStyle(style)
        .allowsHitTesting(!busy && !done)
        // a form that is saved has nothing left to save: the button keeps its colour until the tick is gone
        .environment(\.isEnabled, ready || done)
        .accessibilityValue(busy ? "กำลังทำงาน" : done ? "เสร็จแล้ว" : "")
        .onChange(of: press) { if ready { run() } }
    }
}

/// a sky-deep link in running text or at the end of a heading, with a full touch target
struct TextLink: View {
    let title: String
    /// something seldom wanted, such as taking everything away: grey instead of blue
    let quiet: Bool
    let action: () -> Void
    init(_ title: String, quiet: Bool = false, action: @escaping () -> Void) { self.title = title; self.quiet = quiet; self.action = action }
    var body: some View { Button(action: action) { Text(title).font(.app(.small, quiet ? .regular : .medium)).foregroundStyle(quiet ? .ink2 : .skyDeep).frame(minHeight: Metrics.touch).contentShape(.rect) }.buttonStyle(Press()).padding(.vertical, -10) }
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
    func makeBody(configuration: Configuration) -> some View { configuration.label.sinks(configuration.isPressed) }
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
                // in a window of an odd width the chips stand between two pixels, and one a pixel too narrow would lose its last letters
                Text(title).font(.app(.small, on ? .medium : .regular)).lineLimit(1).minimumScaleFactor(0.97)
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
                .buttonStyle(Press()).accessibilityAddTraits(key == value ? .isSelected : [])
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

/// the box a text field sits in; white with an ink edge while something is typed into it
private struct FieldBox: ViewModifier {
    var bad = false, typing = false
    @Environment(\.inCard) private var inCard
    func body(content: Content) -> some View {
        content.font(.app(.body)).foregroundStyle(.ink).tint(.skyDeep)
            .padding(.horizontal, 16).padding(.vertical, 13).frame(minHeight: 52)
            .background(inCard && !typing ? Color.n100 : .white, in: .rect(cornerRadius: Metrics.fieldRadius, style: .continuous))
            .modifier(FieldEdge(radius: Metrics.fieldRadius, bad: bad, typing: typing))
            .modifier(Lifted(on: !inCard))
    }
}

/// the one edge of every box that is typed into: ink while the keyboard is in it, red when what it holds is wrong
private struct FieldEdge: ViewModifier {
    let radius: CGFloat
    let bad: Bool, typing: Bool
    func body(content: Content) -> some View {
        content.overlay { RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(bad ? Color.bad : .ink, lineWidth: 2).opacity(bad || typing ? 1 : 0).animation(.easeOut(duration: 0.12), value: typing).allowsHitTesting(false) }
    }
}

/// The line of text in a box is 25 points high, the box is what a finger aims at: a tap anywhere in it starts the typing.
private struct TypedBox: ViewModifier {
    /// nil for a box that draws its own ground
    var radius: CGFloat?
    var bad = false
    @FocusState private var typing: Bool
    func body(content: Content) -> some View {
        Group { if let radius { content.modifier(FieldEdge(radius: radius, bad: bad, typing: typing)) } else { content.modifier(FieldBox(bad: bad, typing: typing)) } }
            .focused($typing).contentShape(.rect).onTapGesture { typing = true }
    }
}

extension View {
    /// `face` for a button that only looks like a field
    @ViewBuilder func fieldBox(bad: Bool = false, face: Bool = false) -> some View { if face { modifier(FieldBox(bad: bad)) } else { modifier(TypedBox(bad: bad)) } }
    /// for a text field with a ground of its own, with corners of `radius`
    func typedBox(_ radius: CGFloat) -> some View { modifier(TypedBox(radius: radius)) }
    /// `left` turns true when the keyboard leaves a field in which `value` was changed
    func leaves(_ left: Binding<Bool>, after value: some Equatable) -> some View { modifier(Leaves(value: value, left: left)) }
}

private struct Leaves<Value: Equatable>: ViewModifier {
    let value: Value
    @Binding var left: Bool
    @FocusState private var typing: Bool
    @State private var before: Value?
    func body(content: Content) -> some View {
        content.focused($typing).onChange(of: typing) { if typing { before = value } else if let before, before != value { left = true } }
    }
}

/// What a field says under itself. `asked` is the form's answer after its button was pressed; `check` is the field's own:
/// it stays quiet until the field was left with something typed, and from then on it follows every letter.
private struct Said {
    let asked: String?
    let check: (() -> String?)?
    let left: Bool
    var text: String? { asked ?? (left ? check?() : nil) }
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
    /// what is wrong with the text as it is now, asked once the field was left and from then on while typing
    var check: (() -> String?)?
    @State private var left = false
    init(_ title: String, text: Binding<String>, prompt: String = "", help: String? = nil, error: String? = nil, lines: ClosedRange<Int>? = nil, limit: Int? = nil, check: (() -> String?)? = nil) {
        self.title = title; _text = text; self.prompt = prompt; self.help = help; self.error = error; self.lines = lines; self.limit = limit; self.check = check
    }

    var body: some View {
        let said = Said(asked: error, check: check, left: left).text
        Field(title, help: help, error: said) {
            VStack(alignment: .trailing, spacing: 4) {
                if let lines { TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.muted), axis: .vertical).lineLimit(lines) }
                else { TextField("", text: $text, prompt: Text(prompt).foregroundStyle(.muted)) }
                if let limit, text.length > limit * 4 / 5 { Text("\(text.length)/\(limit)").font(.app(.tiny)).monospacedDigit().foregroundStyle(text.length > limit ? .bad : .muted) }
            }
            .fieldBox(bad: said != nil)
            .accessibilityLabel(title.isEmpty ? prompt : title).accessibilityHint(said ?? "")
            .leaves($left, after: text)
            .onChange(of: left) { if let t = check?() { AccessibilityNotification.Announcement(t).post() } }
            .onChange(of: text) { _, new in if let limit, new.length > limit { text = new.cut(limit) } }
        }
    }
}

/// baht and other whole numbers; for a field where 0 is an answer bind a `Double?`
struct NumberInput: View {
    let title: String
    @Binding var value: Double?
    var unit: String?
    var help: String?
    var error: String?
    var check: (() -> String?)?
    @State private var left = false
    init(_ title: String, value: Binding<Double>, unit: String? = nil, help: String? = nil, error: String? = nil, check: (() -> String?)? = nil) {
        self.init(title, given: Binding { value.wrappedValue == 0 ? nil : value.wrappedValue } set: { value.wrappedValue = $0 ?? 0 }, unit: unit, help: help, error: error, check: check)
    }
    init(_ title: String, given value: Binding<Double?>, unit: String? = nil, help: String? = nil, error: String? = nil, check: (() -> String?)? = nil) { self.title = title; _value = value; self.unit = unit; self.help = help; self.error = error; self.check = check }
    var body: some View {
        let said = Said(asked: error, check: check, left: left).text
        Field(title, help: help, error: said) {
            HStack {
                TextField("", text: Binding(get: { value.map(Fmt.number) ?? "" }, set: { value = Double($0.compactMap(\.wholeNumberValue).map(String.init).joined()) }), prompt: Text("0").foregroundStyle(.muted)).keyboardType(.numberPad).monospacedDigit().accessibilityLabel(title)
                if let unit { Text(unit).foregroundStyle(.ink2) }
            }
            .fieldBox(bad: said != nil).accessibilityHint(said ?? "")
            .leaves($left, after: value)
            .onChange(of: left) { if let t = check?() { AccessibilityNotification.Announcement(t).post() } }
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
            if !text.isEmpty { Button { text = "" } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.muted).frame(width: 44, height: 44).contentShape(.rect) }.buttonStyle(Press()).padding(.vertical, -10).padding(.trailing, -10).accessibilityLabel("ล้างคำค้น") }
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
    /// the ring of a `HoldButton` is full
    @MainActor static func held() { UIImpactFeedbackGenerator(style: .medium).impactOccurred() }
    @MainActor static func failed() { UINotificationFeedbackGenerator().notificationOccurred(.error) }
}

/// the three dots at the end of a row or a card: the label of its menu
struct MoreDots: View {
    var body: some View { Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).foregroundStyle(.ink).frame(width: Metrics.touch, height: Metrics.touch).contentShape(.rect) }
}
