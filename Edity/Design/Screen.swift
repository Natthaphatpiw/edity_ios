import SwiftUI

/// The sky over the top of a screen. `tall` on the home screen and where a clip is cut, the short pale one elsewhere.
struct SkyTop: View {
    var tall = false
    var body: some View {
        VStack(spacing: 0) {
            LinearGradient(stops: tall ? [.init(color: .sky, location: 0), .init(color: .sky2, location: 0.45), .init(color: .desk, location: 1)] : [.init(color: Color(hex: 0xdfeafa), location: 0), .init(color: .desk, location: 1)], startPoint: .top, endPoint: .bottom)
                .frame(height: tall ? 430 : 210)
            Color.desk
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// What the close (or back) button of a `Screen` does instead of leaving at once: a form asks first when something would be lost.
struct ScreenCloseAction {
    let run: @MainActor () -> Void
    @MainActor func callAsFunction() { run() }
}

extension EnvironmentValues { @Entry var onClose: ScreenCloseAction? }

extension View {
    func onScreenClose(_ action: @escaping @MainActor () -> Void) -> some View {
        environment(\.onClose, ScreenCloseAction(run: action))
    }
}

extension View {
    /// What stands at the left of a top bar makes room for the three buttons iPadOS lays over the corner of a window that does not fill the screen. Where there are none (every phone), nothing moves.
    @ViewBuilder func clearOfWindowButtons() -> some View {
        if #available(iOS 26.0, *) { containerCornerOffset(.leading, sizeToFit: true) } else { self }
    }
}

/// A pushed screen: round back button, centred title, content that scrolls under them, and the main action at the bottom.
///
///     Screen("เครื่องมือทั้งหมด") { … } bottom: { ActionButton("บันทึก") { … } }
struct Screen<Content: View, Trailing: View, Bottom: View>: View {
    let title: String
    var sub: String?
    var tall = false
    /// shown as a sheet's first screen: a close button at the right instead of back
    var closes = false
    /// a list of cards that stands in columns in a wide window, see WidePage.swift
    var wide = false
    var spacing: CGFloat = Metrics.gap
    var refresh: (() async -> Void)?
    @ViewBuilder var content: Content
    @ViewBuilder var trailing: Trailing
    @ViewBuilder var bottom: Bottom
    @Environment(\.dismiss) private var dismiss
    @Environment(\.onClose) private var onClose
    @State private var scrolled = false
    /// what the buttons at the right take up; the title keeps clear of it and stays in the middle
    @State private var buttons: CGFloat = 0
    @Environment(\.dynamicTypeSize) private var type

    init(_ title: String, sub: String? = nil, tall: Bool = false, closes: Bool = false, wide: Bool = false, spacing: CGFloat = Metrics.gap, refresh: (() async -> Void)? = nil,
         @ViewBuilder content: () -> Content, @ViewBuilder trailing: () -> Trailing = { EmptyView() }, @ViewBuilder bottom: () -> Bottom = { EmptyView() }) {
        self.title = title; self.sub = sub; self.tall = tall; self.closes = closes; self.wide = wide; self.spacing = spacing; self.refresh = refresh
        self.content = content(); self.trailing = trailing(); self.bottom = bottom()
    }

    /// the page has the whole window to itself
    private var open: Bool { wide && Router.shared.wide }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) { content }
                .environment(\.widePage, open)
                .frame(maxWidth: open ? Metrics.page : Metrics.column, alignment: .leading)
                .padding(.horizontal, Metrics.gutter).padding(.top, 8).padding(.bottom, 32)
                .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .modifier(Pull(refresh: refresh))
        .modifier(KeepsPlace())
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) { bar }
        .safeAreaInset(edge: .bottom, spacing: 0) { if Bottom.self != EmptyView.self { BottomBar { bottom } } }
        .background { SkyTop(tall: tall) }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationTitle(title)
    }

    private func leave() { if let onClose { onClose() } else { dismiss() } }

    private var bar: some View {
        ZStack {
            VStack(spacing: 0) {
                Text(title).font(.app(.lead, .semibold)).foregroundStyle(.ink).lineLimit(type.isAccessibilitySize ? 4 : type >= .xxLarge ? 2 : 1).minimumScaleFactor(0.8).multilineTextAlignment(.center).accessibilityAddTraits(.isHeader)
                if let sub { Text(sub).font(.app(.tiny)).foregroundStyle(.n700).multilineTextAlignment(.center) }
            }
            .padding(.horizontal, max(64, buttons + 8))
            HStack {
                if !closes { RoundButton("chevron.left", "กลับ") { leave() } }
                Spacer()
                HStack { trailing; if closes { RoundButton("xmark", "ปิด") { leave() } } }.onGeometryChange(for: CGFloat.self) { $0.size.width } action: { buttons = $0 }
            }
        }
        .clearOfWindowButtons()
        .frame(maxWidth: open ? Metrics.page : Metrics.column)
        .padding(.horizontal, Metrics.gutter).padding(.vertical, 6)
        .frame(maxWidth: .infinity)
        // what stands still grows up to here, as the bars of iOS do; the rest of the screen is for the content
        .dynamicTypeSize(...Metrics.barType)
        .background { TopFade(on: scrolled, tall: tall) }
    }
}

/// The root of a tab: its name large at the left, buttons at the right, room for the tabs.
struct TabScreen<Content: View, Trailing: View>: View {
    let title: String
    /// a list of cards that stands in columns in a wide window, see WidePage.swift
    var wide = false
    var spacing: CGFloat = Metrics.gap
    var refresh: (() async -> Void)?
    @ViewBuilder var content: Content
    @ViewBuilder var trailing: Trailing
    @State private var scrolled = false
    @Environment(\.barStands) private var stands

    init(_ title: String, wide: Bool = false, spacing: CGFloat = Metrics.gap, refresh: (() async -> Void)? = nil, @ViewBuilder content: () -> Content, @ViewBuilder trailing: () -> Trailing = { EmptyView() }) {
        self.title = title; self.wide = wide; self.spacing = spacing; self.refresh = refresh; self.content = content(); self.trailing = trailing()
    }

    private var open: Bool { wide && Router.shared.wide }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) { content }
                .environment(\.widePage, open)
                .frame(maxWidth: open ? Metrics.page : Metrics.column, alignment: .leading)
                .padding(.horizontal, Metrics.gutter).padding(.top, 6).padding(.bottom, 24)
                .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .modifier(Pull(refresh: refresh))
        .modifier(KeepsPlace())
        .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in scrolled = now }
        .safeAreaInset(edge: .top, spacing: 0) {
            HStack(spacing: 8) {
                Text(title).font(.app(.title, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                trailing
            }
            .clearOfWindowButtons()
            .frame(minHeight: 48).frame(maxWidth: open ? Metrics.page : Metrics.column)
            .padding(.horizontal, Metrics.gutter + 2).padding(.vertical, 6).frame(maxWidth: .infinity)
            .background { TopFade(on: scrolled || stands) }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { TabBarRoom() }
        .background { SkyTop() }
        .toolbarVisibility(.hidden, for: .navigationBar)
        .navigationTitle(title)
    }
}

/// what a root screen leaves free for the floating tab bar; in a wide window the tabs stand at the left and the page ends at the edge
struct TabBarRoom: View { var body: some View { Color.clear.frame(height: Router.shared.wide ? 0 : Metrics.tabBar) } }

/// what stands behind a top bar once content passes under it: the sky itself, fading out at its lower edge
struct TopFade: View {
    let on: Bool
    var tall = false
    var body: some View {
        let low = tall ? Color.sky2 : Color(hex: 0xebf1f9)
        // solid behind everything in the bar, whatever its height, and only then the fade
        VStack(spacing: 0) {
            LinearGradient(colors: [tall ? .sky2 : Color(hex: 0xe6eefa), low], startPoint: .top, endPoint: .bottom)
            LinearGradient(colors: [low, low.opacity(0)], startPoint: .top, endPoint: .bottom).frame(height: 22)
        }
        .padding(.bottom, -14).ignoresSafeArea().opacity(on ? 1 : 0).animation(.easeOut(duration: 0.18), value: on).allowsHitTesting(false)
    }
}

/// The main action at the foot of a screen, on the ground that fades up behind it.
struct BottomBar<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        VStack(spacing: 10) { content }
            .frame(maxWidth: Metrics.column).padding(.horizontal, Metrics.gutter).padding(.top, 14).padding(.bottom, 8).frame(maxWidth: .infinity)
            .dynamicTypeSize(...Metrics.barType)
            // solid by the time the first line starts, however much stands in the bar
            .background { VStack(spacing: 0) { LinearGradient(colors: [.desk.opacity(0), .desk], startPoint: .top, endPoint: .bottom).frame(height: 20); Color.desk }.ignoresSafeArea() }
    }
}

private struct Pull: ViewModifier {
    let refresh: (() async -> Void)?
    func body(content: Content) -> some View {
        Group { if let refresh { content.refreshable { await refresh() } } else { content } }
            // a row that was swiped open shuts when the page moves
            .onScrollPhaseChange { _, now in if now == .interacting { OpenRow.close() } }
    }
}

/// The screen that must ask before it is left; while there is one, the swipe back waits.
@MainActor enum SwipeBack { static var holder: UUID? }

/// Our bars hide the system's; the swipe from the left edge must still go back.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }
    public func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool { viewControllers.count > 1 && transitionCoordinator == nil && SwipeBack.holder == nil }
}

// MARK: sheets

/// The look of a small sheet: a title, content, the action at the foot. Use with `.sheet`; it sizes itself to what it holds.
struct Panel<Content: View>: View {
    let title: String
    var text: String?
    var refresh: (() async -> Void)?
    @ViewBuilder var content: Content
    @State private var height: CGFloat = 320
    init(_ title: String, _ text: String? = nil, refresh: (() async -> Void)? = nil, @ViewBuilder content: () -> Content) { self.title = title; self.text = text; self.refresh = refresh; self.content = content() }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title).font(.app(.heading, .semibold)).foregroundStyle(.ink).accessibilityAddTraits(.isHeader)
                    if let text { Text(text).font(.app(.small)).foregroundStyle(.ink2) }
                }
                content
            }
            .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height = $0 }
        }
        .scrollBounceBehavior(refresh == nil ? .basedOnSize : .always)
        .modifier(Pull(refresh: refresh))
        .environment(\.inCard, true)
        .presentationDetents([.height(height)])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(32)
        .presentationBackground(.white)
    }
}

// MARK: messages

/// A short line at the top of the screen: saved, could not reach the server, taken away with a way back.
@MainActor @Observable
final class Toast {
    enum Tone { case good, plain, bad }
    /// the button "เลิกทำ", and how long it is there
    struct Undoing { let id: UUID, time: Double; let run: @MainActor () -> Void }
    struct Line: Identifiable, Equatable { let id: UUID; let text: String; let tone: Tone; var undo: Undoing?; static func == (a: Line, b: Line) -> Bool { a.id == b.id } }
    static let shared = Toast()
    private(set) var line: Line?

    static func show(_ text: String, _ tone: Tone = .good) {
        let l = Line(id: UUID(), text: text, tone: tone)
        withAnimation(.move) { shared.line = l }
        if tone == .bad { Haptic.failed() } else if tone == .good { Haptic.done() }
        AccessibilityNotification.Announcement(text).post()
        Task { try? await Task.sleep(for: .seconds(tone == .bad ? 4.5 : 2.6)); hide(l.id) }
    }
    /// stays until `Undo` takes it away
    static func show(_ text: String, undo: Undoing) {
        withAnimation(.move) { shared.line = Line(id: undo.id, text: text, tone: .plain, undo: undo) }
        AccessibilityNotification.Announcement("\(text) กดเลิกทำได้ที่ด้านบนของจอ").post()
    }
    static func hide(_ id: UUID) { if shared.line?.id == id { withAnimation(.move) { shared.line = nil } } }
}

struct ToastView: View {
    @State private var toast = Toast.shared
    var body: some View {
        if let l = toast.line {
            HStack(spacing: 10) {
                if l.tone != .plain { Image(systemName: l.tone == .bad ? "exclamationmark.circle.fill" : "checkmark.circle.fill").foregroundStyle(l.tone == .bad ? Color(hex: 0xff9db0) : .sky2) }
                Text(l.text).font(.app(.small, .medium)).foregroundStyle(.white).lineLimit(4)
                if let u = l.undo {
                    Button { u.run() } label: { Text("เลิกทำ").font(.app(.small, .semibold)).foregroundStyle(.sky2).fixedSize().padding(.horizontal, 12).frame(minWidth: Metrics.touch, minHeight: Metrics.touch).contentShape(.rect) }
                        .buttonStyle(Press()).padding(.vertical, -10).padding(.trailing, -12)
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 13)
            .overlay(alignment: .bottomLeading) { if let u = l.undo, !Motion.less { RunsOut(time: u.time).padding(.horizontal, 22) } }
            .background(.ink, in: .rect(cornerRadius: 22, style: .continuous))
            .padding(.horizontal, Metrics.gutter).padding(.top, 8)
            .onTapGesture { if l.undo == nil { Toast.hide(l.id) } }
            .transition(.slides(from: .top))
            .id(l.id)
        }
    }
}

/// the time that is left, as a thin line
private struct RunsOut: View {
    let time: Double
    @State private var left: CGFloat = 1
    var body: some View {
        Capsule().fill(.sky2).frame(height: 2).scaleEffect(x: left, anchor: .leading).accessibilityHidden(true)
            .onAppear { withAnimation(.linear(duration: time)) { left = 0 } }
    }
}

/// What a failed call means for the person: sign in, top up, see the plans, or just read the sentence.
@MainActor
enum Problem {
    static func show(_ error: Error) {
        guard let text = error.thai else { return }
        if let e = error.api {
            if e.needsSignIn { Router.shared.signIn(); return }
            if e.outOfCredits { Router.shared.sheet = .topUp; return }
        }
        Toast.show(text, .bad)
    }
}
