import Observation
import SwiftUI

/// Where the app is. Screens move with `router.go(.job(id))`; every place keeps its own path.
@MainActor @Observable
final class Router {
    static let shared = Router()

    /// The window is as wide as `Metrics.twoColumns` or wider, measured by `RootView`: split screen, a resized window and an opened
    /// phone all go through this one answer.
    var wide = false
    /// the open chat stands beside the list and not over it; `RoomMove` lets it follow `wide`
    var paired = false
    var place = Place.home
    var paths: [Place: [Route]] = [:]
    var cover: Cover?
    var sheet: Sheet?
    /// รับงาน or จ้างงาน on the work screen
    var workSide = WorkSide.take
    /// clips and words on their way into the studio's composer
    var studio = StudioStart()
    @ObservationIgnored private var afterSignIn: (() -> Void)?

    /// the pages that lie over the root of a place: a chat beside the list is a part of the root
    private func pages(_ p: Place) -> ArraySlice<Route> { (paths[p] ?? []).dropFirst(p == .chats && room != nil ? 1 : 0) }
    /// nothing lies over the place, and its tabs are shown
    var atRoot: Bool { pages(place).isEmpty && (wide || place != .chats || room == nil) }

    func path(_ p: Place) -> Binding<[Route]> {
        Binding { Array(self.pages(p)) } set: { now in self.paths[p] = (self.paths[p] ?? []).dropLast(self.pages(p).count) + now }
    }

    /// push a screen on the current place
    func go(_ route: Route) { paths[place, default: []].append(route) }
    func back() { if !(paths[place] ?? []).isEmpty { paths[place]?.removeLast() } }
    /// another place, optionally with a screen on top of its root
    func go(to p: Place, _ route: Route? = nil) {
        withAnimation(.move) { place = p }
        if let route { paths[p] = [route] }
    }
    /// home from anywhere, for someone who has just signed out or deleted the account
    func leave() { go(to: .home); paths = [:] }
    /// pressing the current place again goes back to its root
    func pick(_ p: Place) { if p == place { path(p).wrappedValue = [] } else { withAnimation(.move) { place = p } } }

    func openStudio(_ start: StudioStart) { studio = start; CutDesk.shared.take(start); go(to: .edity); paths[.edity] = [] }

    /// an address of the website; false when the app has no screen for it
    @discardableResult
    func open(_ url: URL) -> Bool {
        var u = url
        if u.scheme == "edity", let host = u.host() { u = URL(string: "/" + host + u.path() + (u.query().map { "?" + $0 } ?? "") + (u.fragment().map { "#" + $0 } ?? ""))! }
        if u.path().hasPrefix("/auth/sign-") {
            Invite.keep(u)
            if Session.shared.signedIn { Task { await Invite.claim() } } else { cover = nil; signIn() }
            return true
        }
        guard let l = Route.of(u) else { return false }
        sheet = nil
        cover = l.cover
        if let s = l.side { workSide = s }
        if let s = l.studio { studio = s; CutDesk.shared.take(s) }
        place = l.place
        paths[l.place] = l.route.map { [$0] } ?? []
        return true
    }
    func open(path: String) { if let u = URL(string: path), !open(u) { UIApplication.shared.open(URL(string: path, relativeTo: Hosts.web) ?? Hosts.web) } }

    /// opens the sign-in sheet; `then` runs once someone has signed in
    func signIn(then: (() -> Void)? = nil) { afterSignIn = then; sheet = .signIn }
    /// runs at once for someone signed in, after the sheet for a guest
    func needAccount(_ work: @escaping () -> Void) { if Session.shared.signedIn { work() } else { signIn(then: work) } }
    func signedIn() { sheet = nil; let next = afterSignIn; afterSignIn = nil; if let next { Task { try? await Task.sleep(for: .milliseconds(350)); next() } } }
    func dropAfterSignIn() { afterSignIn = nil }
}
