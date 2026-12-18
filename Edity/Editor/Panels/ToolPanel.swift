import SwiftUI

/// A tool in the timeline's place: its name, เสร็จ, sometimes a way back to the start, and what it offers.
struct ToolPanel<Content: View>: View {
    let title: String
    let model: EditorModel
    var reset: (() -> Void)?
    /// the content scrolls by itself
    var scrolls = true
    @ViewBuilder var content: Content

    init(_ title: String, _ model: EditorModel, reset: (() -> Void)? = nil, scrolls: Bool = true, @ViewBuilder content: () -> Content) {
        (self.title, self.model, self.reset, self.scrolls, self.content) = (title, model, reset, scrolls, content())
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(title).font(.app(.lead, .semibold)).foregroundStyle(.ink).lineLimit(1).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
                if let reset { Button("รีเซ็ต", action: reset).buttonStyle(.lineSmall) }
                Button("เสร็จ") {
                    model.endGesture()
                    model.panel = .timeline
                }
                .buttonStyle(.inkSmall)
            }
            .padding(.leading, 18).padding(.trailing, 12).padding(.top, 10).padding(.bottom, 4)
            if scrolls {
                ScrollView { LazyVStack(alignment: .leading, spacing: 14) { content }.padding(.horizontal, 16).padding(.top, 6).padding(.bottom, 24).frame(maxWidth: .infinity, alignment: .leading) }
                    .scrollDismissesKeyboard(.interactively)
            } else { content }
        }
        .environment(\.inCard, true)
    }
}

/// One subject inside a tool, with one small action at its right. No title when the tool's own name says it.
struct PanelPart<Content: View>: View {
    let title: String
    var action: String?
    var run: () -> Void = {}
    @ViewBuilder var content: Content

    init(_ title: String = "", action: String? = nil, run: @escaping () -> Void = {}, @ViewBuilder content: () -> Content) { (self.title, self.action, self.run, self.content) = (title, action, run, content()) }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if !title.isEmpty {
                HStack(spacing: 10) {
                    Text(title).font(.app(.body, .semibold)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading).accessibilityAddTraits(.isHeader)
                    if let action { TextLink(action, action: run) }
                }
                .frame(minHeight: Metrics.touch)
            }
            content
        }
        .padding(.bottom, 4)
        .overlay(alignment: .bottom) { Hairline().offset(y: 8) }
    }
}

struct PanelHint: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(.app(.small)).foregroundStyle(.ink2).fixedSize(horizontal: false, vertical: true) }
}

/// Its name at the left, what it is at the right.
struct PanelRow<Content: View>: View {
    let label: String
    @ViewBuilder var content: Content
    init(_ label: String, @ViewBuilder content: () -> Content) { (self.label, self.content) = (label, content()) }
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                Text(label).font(.app(.small)).foregroundStyle(.ink2).lineLimit(1).frame(minWidth: 84, alignment: .leading)
                Spacer(minLength: 0)
                content
            }
            VStack(alignment: .leading, spacing: 4) {
                Text(label).font(.app(.small)).foregroundStyle(.ink2)
                content
            }
        }
        .frame(minHeight: Metrics.touch)
    }
}

/// A value on an ink track. One drag is one step of undo.
struct EditSlider: View {
    let label: String
    let value: Double
    let range: ClosedRange<Double>
    var step = 0.01
    let shown: (Double) -> String
    var began: () -> Void = {}
    var ended: () -> Void = {}
    let change: (Double) -> Void
    @Environment(\.dynamicTypeSize) private var type

    init(_ label: String, _ value: Double, _ range: ClosedRange<Double>, step: Double = 0.01, shown: @escaping (Double) -> String, began: @escaping () -> Void = {}, ended: @escaping () -> Void = {}, change: @escaping (Double) -> Void) {
        (self.label, self.value, self.range, self.step, self.shown, self.began, self.ended, self.change) = (label, value, range, step, shown, began, ended, change)
    }

    var body: some View {
        let big = type.isAccessibilitySize, held = value.clamped(range)
        let layout = big ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2)) : AnyLayout(HStackLayout(spacing: 12))
        layout {
            Text(label).font(.app(.small)).foregroundStyle(.ink2).lineLimit(2).minimumScaleFactor(0.85).frame(width: big ? nil : 92, alignment: .leading)
            HStack(spacing: 10) {
                Slider(value: Binding { held } set: { change((($0 / step).rounded() * step).clamped(range)) }, in: range) { editing in editing ? began() : ended() }
                    .tint(.ink).accessibilityLabel(label).accessibilityValue(shown(held))
                Text(shown(held)).font(.app(.small, .medium)).monospacedDigit().foregroundStyle(.ink).lineLimit(1).minimumScaleFactor(0.7).frame(width: big ? 90 : 54, alignment: .trailing).accessibilityHidden(true)
            }
        }
        .frame(minHeight: Metrics.touch)
    }
}

/// One of a list, behind a pill that shows the pick.
struct MenuPick<T: Hashable>: View {
    let label: String
    let value: T
    let options: [(T, String)]
    let pick: (T) -> Void
    init(_ label: String, _ value: T, _ options: [(T, String)], pick: @escaping (T) -> Void) { (self.label, self.value, self.options, self.pick) = (label, value, options, pick) }

    var body: some View {
        PanelRow(label) {
            Menu {
                Picker(label, selection: Binding { value } set: { pick($0) }) { ForEach(options, id: \.0) { Text($0.1).tag($0.0) } }
            } label: {
                HStack(spacing: 8) {
                    Text(options.first { $0.0 == value }?.1 ?? "").font(.app(.small, .medium)).lineLimit(1)
                    Image(systemName: "chevron.up.chevron.down").font(.fixed(12)).foregroundStyle(.muted)
                }
                .foregroundStyle(.ink).padding(.horizontal, 14).frame(minHeight: 40).background(.n100, in: .capsule).frame(minHeight: Metrics.touch)
            }
            .accessibilityLabel(label).accessibilityValue(options.first { $0.0 == value }?.1 ?? "")
        }
    }
}

struct PanelSwitch: View {
    let label: String
    let on: Bool
    let change: (Bool) -> Void
    init(_ label: String, _ on: Bool, change: @escaping (Bool) -> Void) { (self.label, self.on, self.change) = (label, on, change) }
    var body: some View {
        Toggle(isOn: Binding { on } set: { change($0) }) { Text(label).font(.app(.small)).foregroundStyle(.ink2) }.tint(.ink).frame(minHeight: Metrics.touch)
    }
}

/// A number typed with the keyboard, taken when typing ends.
struct NumberPick: View {
    let label: String
    let value: Double
    let range: ClosedRange<Double>
    var unit = ""
    /// without its name beside it, for tables
    var bare = false
    let change: (Double) -> Void
    @State private var typed = ""
    @FocusState private var typing: Bool

    init(_ label: String, _ value: Double, _ range: ClosedRange<Double>, unit: String = "", bare: Bool = false, change: @escaping (Double) -> Void) { (self.label, self.value, self.range, self.unit, self.bare, self.change) = (label, value, range, unit, bare, change) }

    var body: some View { if bare { box } else { PanelRow(label) { box } } }

    private var box: some View {
        HStack(spacing: 4) {
            TextField("", text: $typed).keyboardType(range.lowerBound < 0 ? .numbersAndPunctuation : .decimalPad).multilineTextAlignment(.trailing).monospacedDigit().focused($typing).frame(minWidth: bare ? 20 : 60, maxWidth: bare ? .infinity : 110)
            if !unit.isEmpty { Text(unit).foregroundStyle(.ink2) }
        }
        .font(.app(.small, .medium)).foregroundStyle(.ink).padding(.horizontal, bare ? 8 : 14).frame(minHeight: Metrics.touch).background(.n100, in: .rect(cornerRadius: Metrics.tileRadius, style: .continuous)).typedBox(Metrics.tileRadius)
        .accessibilityLabel(label)
        .onAppear { typed = text }
        .onChange(of: value) { if !typing { typed = text } }
        .onChange(of: typing) { _, now in if !now { take() } }
        .onSubmit { take() }
        .toolbar { if typing { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("เสร็จ") { typing = false } } } }
    }

    private var text: String { value.formatted(.number.precision(.fractionLength(0...6)).grouping(.never).locale(Locale(identifier: "en_US_POSIX"))) }
    private func take() {
        if let v = Double(typed.replacingOccurrences(of: ",", with: ".")), v.isFinite, abs(v - value) > 1e-9 { change(v.clamped(range)) }
        typed = text
    }
}

/// A colour, picked with the system's colour panel.
struct ColourPick: View {
    let label: String
    let hex: String
    let change: (String) -> Void
    init(_ label: String, _ hex: String, change: @escaping (String) -> Void) { (self.label, self.hex, self.change) = (label, hex, change) }

    var body: some View {
        let c = InkColour(hex) ?? InkColour(r: 0, g: 0, b: 0)
        PanelRow(label) {
            HStack(spacing: 12) {
                Text(hex).font(.app(.small)).monospaced().foregroundStyle(.ink2)
                ColorPicker(label, selection: Binding { Color(.sRGB, red: c.r, green: c.g, blue: c.b) } set: { change(Self.hex($0)) }, supportsOpacity: false).labelsHidden().frame(width: Metrics.touch, height: Metrics.touch)
            }
        }
    }

    static func hex(_ c: Color) -> String {
        var (r, g, b, a) = (CGFloat(0), CGFloat(0), CGFloat(0), CGFloat(0))
        UIColor(c).getRed(&r, green: &g, blue: &b, alpha: &a)
        func byte(_ v: CGFloat) -> Int { Int((v.clamped(0...1) * 255).rounded()) }
        return String(format: "#%02x%02x%02x", byte(r), byte(g), byte(b))
    }
}

enum Shown {
    static func percent(_ v: Double) -> String { "\(Int((v * 100).rounded()))%" }
    static func whole(_ v: Double) -> String { "\(Int((v * 100).rounded()))" }
    static func signed(_ v: Double) -> String { let n = Int((v * 100).rounded()); return n > 0 ? "+\(n)" : "\(n)" }
    static func times(_ v: Double) -> String { String(format: "%.2f×", v) }
    static func degrees(_ v: Double) -> String { "\(Int(v.rounded()))°" }
    static func seconds(_ v: Double) -> String { String(format: "%.2f วิ", v) }
    static func plain(_ v: Double) -> String { "\(Int(v.rounded()))" }
}
