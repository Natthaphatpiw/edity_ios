import SwiftUI
import Testing
import UIKit
@testable import Edity

/// Pictures of the app's screens at the sizes of other phones, with a list of what a finger or VoiceOver meets on each. It runs only when asked:
///
///     TEST_RUNNER_EDITY_TOUR=/path/plan.json xcodebuild test … -only-testing:EdityTests/ScreenTour
///
/// The plan names the folder for the pictures, the account to use and the stops (see `Plan`). The local servers must be running.
@MainActor @Suite(.serialized) struct ScreenTour {
    struct Plan: Decodable {
        struct Stop: Decodable {
            var name: String
            /// an address of the website without its host, or "welcome"
            var path: String
            /// 0: the window of the phone the tour runs on, with the edges that phone really has (a folding one, as its hinge stands)
            var width: Double, height: Double
            /// the parts of the screen under the clock and the home bar
            var top: Double, bottom: Double
            /// large, xxxLarge, accessibility3 …
            var type: String?
            /// pixels to a point, 2 on an iPad; what the phone has when left out
            var scale: Double?
            var wait: Double?
            /// points to scroll the page down before the picture
            var scroll: Double?
            /// other sizes the open window is pulled to afterwards, [width, height] each, with a picture "name-1", "name-2" …
            var then: [[Double]]?
        }
        var out: String
        /// the server the tour is meant for, "http://localhost:…": it stops when the app talks to another one
        var api: String?
        var email: String?
        var passwordFile: String?
        /// what the server is to say for some addresses, where the test data has too little to look at: "/v1/hub/channel": {…}
        var answers: [String: JSONValue]?
        var stops: [Stop]
    }

    struct Found: Encodable { var label: String, role: String, x: Double, y: Double, w: Double, h: Double }
    struct Seen: Encodable { var name: String, path: String, width: Double, height: Double, type: String, found: [Found] }

    nonisolated static let plan = ProcessInfo.processInfo.environment["EDITY_TOUR"]

    @Test(.enabled(if: plan != nil), .timeLimit(.minutes(60))) func tour() async throws {
        let plan = try JSONDecoder().decode(Plan.self, from: Data(contentsOf: URL(fileURLWithPath: try #require(Self.plan))))
        if let api = plan.api { try #require(Hosts.api.absoluteString == api, "start the app with -EdityAPI, -EdityWeb and -EdityBlob") }
        let out = URL(fileURLWithPath: plan.out)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        Self.tellAccessibility()
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        // an iPad keeps a window for the keyboard in the scene as well, and that one is not ours to empty
        for w in scene.windows where w.windowLevel == .normal { w.rootViewController = UIViewController() }
        UserDefaults.standard.set(true, forKey: "welcomed")
        if let email = plan.email, let file = plan.passwordFile {
            if Session.shared.user?.email != email {
                if Session.shared.signedIn { await Session.shared.signOut() }
                let password = try String(contentsOfFile: file, encoding: .utf8).trimmingCharacters(in: .whitespacesAndNewlines)
                try await AuthClient.signIn(email: email, password: password)
                await Session.shared.signedIn()
            }
            #expect(Session.shared.user?.email == email)
        } else if Session.shared.signedIn { await Session.shared.signOut() }
        await AppConfig.shared.load()
        let said = (plan.answers ?? [:]).mapValues { String(decoding: (try? JSONEncoder().encode($0)) ?? Data(), as: UTF8.self) }
        if !said.isEmpty { API.stand = { r in r.httpMethod == "GET" ? said[r.url?.path() ?? ""].map { (200, $0) } : nil } }
        defer { API.stand = nil }

        var seen: [Seen] = []
        for stop in plan.stops {
            let window = UIWindow(windowScene: scene)
            let own = stop.width == 0
            if !own { window.frame = CGRect(x: 0, y: 0, width: stop.width, height: stop.height) }
            let size = DynamicTypeSize.named(stop.type ?? "large")
            let host: UIViewController
            if stop.path == "welcome" { host = UIHostingController(rootView: WelcomeScreen {}.dynamicTypeSize(size)) } else {
                let r = Router.shared
                (r.sheet, r.cover, r.paths, r.place) = (nil, nil, [:], .home)
                host = UIHostingController(rootView: RootView().dynamicTypeSize(size))
            }
            func classes(_ w: Double, _ h: Double) {
                window.traitOverrides.horizontalSizeClass = w >= 700 ? .regular : .compact
                window.traitOverrides.verticalSizeClass = h < 480 ? .compact : .regular
            }
            if !own { classes(stop.width, stop.height) }
            window.traitOverrides.preferredContentSizeCategory = UIContentSizeCategory(size)
            if let s = stop.scale { window.traitOverrides.displayScale = s }
            window.rootViewController = host
            window.makeKeyAndVisible()
            window.layoutIfNeeded()
            // what this phone gives, taken away again, and what the other one would give
            let here = host.view.safeAreaInsets
            if !own { host.additionalSafeAreaInsets = UIEdgeInsets(top: stop.top - here.top, left: -here.left, bottom: stop.bottom - here.bottom, right: -here.right) }
            if stop.path != "welcome" {
                try await Task.sleep(for: .milliseconds(150))
                Router.shared.open(URL(string: stop.path)!)
            }
            try await Task.sleep(for: .seconds(stop.wait ?? 2))
            if let y = stop.scroll, let s = Self.page(in: window) {
                s.setContentOffset(CGPoint(x: s.contentOffset.x, y: min(y, max(0, s.contentSize.height - s.bounds.height + s.adjustedContentInset.bottom))), animated: false)
                try await Task.sleep(for: .milliseconds(700))
            }
            func take(_ name: String) throws {
                let f = UIGraphicsImageRendererFormat()
                f.scale = 2
                let picture = UIGraphicsImageRenderer(size: window.bounds.size, format: f).image { _ in window.drawHierarchy(in: window.bounds, afterScreenUpdates: true) }
                try picture.pngData()?.write(to: out.appending(path: "\(name).png"))
                var found: [Found] = []
                Self.walk(window, in: window, &found, depth: 0)
                seen.append(Seen(name: name, path: stop.path, width: window.bounds.width, height: window.bounds.height, type: stop.type ?? "large", found: found))
            }
            try take(stop.name)
            for (i, size) in (stop.then ?? []).enumerated() {
                classes(size[0], size[1])
                window.frame.size = CGSize(width: size[0], height: size[1])
                window.layoutIfNeeded()
                try await Task.sleep(for: .seconds(1.5))
                try take("\(stop.name)-\(i + 1)")
            }
            if own { print("TOUR", stop.name, window.bounds.size, host.view.safeAreaInsets) }
            window.isHidden = true
            window.rootViewController = nil
        }
        let e = JSONEncoder()
        e.outputFormatting = [.withoutEscapingSlashes]
        try e.encode(seen).write(to: out.appending(path: "seen.json"))
    }

    /// the page itself: the tallest scroll view on top
    private static func page(in v: UIView) -> UIScrollView? {
        var all: [UIScrollView] = []
        func look(_ v: UIView) {
            if v.isHidden { return }
            if let s = v as? UIScrollView, s.contentSize.height > s.bounds.height, s.bounds.height > 200 { all.append(s) }
            v.subviews.forEach(look)
        }
        look(v)
        return all.last
    }

    private static func walk(_ o: NSObject, in window: UIWindow, _ found: inout [Found], depth: Int) {
        if depth > 60 || o.accessibilityElementsHidden { return }
        if let v = o as? UIView, v.isHidden || v.alpha < 0.02 { return }
        if o.isAccessibilityElement {
            let r = window.convert(o.accessibilityFrame, from: window.screen.coordinateSpace), t = o.accessibilityTraits
            guard r.origin.x.isFinite, r.origin.y.isFinite, r.width.isFinite, r.height.isFinite else { return }
            let role = t.contains(.adjustable) ? "adjust" : t.contains(.button) ? "button" : t.contains(.link) ? "link" : t.contains(.header) ? "header" : t.contains(.image) ? "image" : o is UITextField || o is UITextView ? "field" : "text"
            found.append(Found(label: [o.accessibilityLabel, o.accessibilityValue].compactMap { $0 }.joined(separator: " | "), role: role + (t.contains(.notEnabled) ? " off" : "") + (t.contains(.selected) ? " on" : ""),
                               x: r.minX, y: r.minY, w: r.width, h: r.height))
            return
        }
        if let inside = o.accessibilityElements, !inside.isEmpty { for case let i as NSObject in inside { walk(i, in: window, &found, depth: depth + 1) }; return }
        let n = o.accessibilityElementCount()
        if n > 0, n != NSNotFound { for i in 0..<n { if let e = o.accessibilityElement(at: i) as? NSObject { walk(e, in: window, &found, depth: depth + 1) } }; return }
        if let v = o as? UIView { for s in v.subviews { walk(s, in: window, &found, depth: depth + 1) } }
    }

    /// SwiftUI describes its views only while something asks, as VoiceOver and the UI tests do
    static func tellAccessibility() {
        guard let lib = dlopen("/usr/lib/libAccessibility.dylib", RTLD_NOW), let f = dlsym(lib, "_AXSSetAutomationEnabled") else { return }
        unsafeBitCast(f, to: (@convention(c) (Int32) -> Void).self)(1)
    }
}

private extension DynamicTypeSize {
    static func named(_ n: String) -> DynamicTypeSize {
        switch n {
        case "small": .small
        case "xxLarge": .xxLarge
        case "xxxLarge": .xxxLarge
        case "accessibility1": .accessibility1
        case "accessibility3": .accessibility3
        case "accessibility5": .accessibility5
        default: .large
        }
    }
}
