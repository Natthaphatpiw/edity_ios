import SwiftUI

@main
struct EdityApp: App {
    @UIApplicationDelegateAdaptor(PushDelegate.self) private var pushDelegate
    init() {
        Fonts.register()
        NoticeTaps.start()
        UITextField.appearance().clearButtonMode = .never
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .task { async let a: Void = AppConfig.shared.load(); async let b: Void = Session.shared.start(); _ = await (a, b); await RemoteAlerts.shared.resume(); await Waiting.shared.load() }
                .onOpenURL { Router.shared.open($0) }
                .onContinueUserActivity(NSUserActivityTypeBrowsingWeb) { if let u = $0.webpageURL { Router.shared.open(u) } }
        }
    }
}

struct RootView: View {
    @State private var router = Router.shared
    @State private var config = AppConfig.shared
    @State private var chat = RoomMove.shared
    @AppStorage("welcomed") private var welcomed = false
    @Environment(\.scenePhase) private var phase

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $router.place) {
                ForEach(Place.allCases) { p in
                    Tab(value: p) {
                        NavigationStack(path: router.path(p)) {
                            Root(place: p).safeAreaPadding(.leading, router.wide ? Metrics.rail : 0)
                                .navigationDestination(for: Route.self) { Destination(route: $0).id($0) }
                        }
                            .environment(\.place, p).toolbarVisibility(.hidden, for: .tabBar)
                    }
                }
            }
            if router.atRoot {
                if router.wide { TabBar(place: router.place, upright: true).padding(.leading, 10).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading).accessibilitySortPriority(1).transition(.slides(from: .leading)) }
                else { TabBar(place: router.place).padding(.bottom, 2).transition(.slides(from: .bottom)) }
            }
        }
        .onGeometryChange(for: Bool.self) { $0.size.width + $0.safeAreaInsets.leading + $0.safeAreaInsets.trailing >= Metrics.twoColumns } action: { router.wide = $0; chat.follow() }
        // what held the room is over: first let the sheet or the page be gone
        .onChange(of: chat.wants) { Task { try? await Task.sleep(for: .milliseconds(450)); chat.follow() } }
        .animation(.move, value: router.atRoot)
        .ignoresSafeArea(.keyboard, edges: .bottom)
        .environment(router)
        .tint(.ink)
        .fullScreenCover(item: $router.cover) { CoverView(cover: $0).environment(router).overlay(alignment: .top) { ToastView() }.routerSheets(overCover: true) }
        .routerSheets(overCover: false)
        // the pages under a screen that covers them all stay there for the eye only
        .accessibilityHidden(!welcomed || config.mustUpdate)
        .overlay { if !welcomed { WelcomeScreen { withAnimation(.easeInOut(duration: 0.3)) { welcomed = true } }.transition(.opacity) } }
        .overlay { if config.mustUpdate { UpdateScreen() } }
        .overlay(alignment: .top) { ToastView() }
        .preferredColorScheme(.light)
        .onChange(of: phase) { _, now in
            if now == .active { Projects.shared.sync.soon(0.5); Task { await AppConfig.shared.load(); await RemoteAlerts.shared.resume(); await Waiting.shared.load() } }
            if now == .background { Projects.shared.sync.away() }
        }
    }
}

extension View { fileprivate func routerSheets(overCover: Bool) -> some View { modifier(RouterSheets(overCover: overCover)) } }

/// The router's sheets. A sheet can only rise from what is on top, so the root and an open cover each carry them and one of the two answers.
private struct RouterSheets: ViewModifier {
    let overCover: Bool
    @State private var router = Router.shared
    func body(content: Content) -> some View {
        content.sheet(item: Binding { (router.cover != nil) == overCover ? router.sheet : nil } set: { if (router.cover != nil) == overCover { router.sheet = $0 } }, onDismiss: { router.dropAfterSignIn() }) {
            SheetView(sheet: $0).environment(router).overlay(alignment: .top) { ToastView() }
        }
    }
}

/// the place whose pages these are
extension EnvironmentValues { @Entry var place: Place? }

private struct Root: View {
    let place: Place
    var body: some View {
        switch place {
        case .home: HomeScreen()
        case .work: WorkScreen()
        case .edity: ComposerScreen()
        case .chats: ChatsScreen()
        case .me: MeScreen()
        }
    }
}
