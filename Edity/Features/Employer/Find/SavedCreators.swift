import Observation
import SwiftUI

/// Keeps a creator for later. The same person can be on screen twice, so what was just pressed is remembered here
/// and every star for that person follows it.
@MainActor @Observable
final class SavedCreators {
    static let shared = SavedCreators()
    private var changed: [String: Bool] = [:]

    private func key(_ id: String) -> String { (Session.shared.user?.id ?? "") + ":" + id }
    func has(_ c: CreatorCard) -> Bool { changed[key(c.id)] ?? c.saved ?? false }

    /// the kept answer of the AI can be older than a star pressed on the website
    func sync(_ creators: [CreatorCard]) async {
        guard !creators.isEmpty, let page: Paged<CreatorCard> = try? await API.get("/v1/employer/saved") else { return }
        let kept = Set(page.items.map(\.id))
        for c in creators { changed[key(c.id)] = kept.contains(c.id) }
    }

    /// the star changes at once and goes back if the server says no
    func toggle(_ c: CreatorCard) {
        Router.shared.needAccount { [self] in
            let next = !has(c), k = key(c.id)
            changed[k] = next
            Haptic.tap()
            Task {
                do { try await API.tell(next ? "PUT" : "DELETE", "/v1/employer/saved/\(c.id)") } catch {
                    changed[k] = !next
                    if let e = error.api, e.needsSignIn { Problem.show(e) } else { Toast.show("\(next ? "เก็บ" : "เอาออก")ไม่สำเร็จ \(error.thai ?? "")", .bad) }
                }
            }
        }
    }
}

struct SaveStar: View {
    let creator: CreatorCard
    @State private var saved = SavedCreators.shared
    var body: some View {
        let on = saved.has(creator)
        Button { saved.toggle(creator) } label: {
            Image(systemName: on ? "star.fill" : "star").font(.system(size: 18, weight: .medium)).foregroundStyle(on ? .ink : .muted).frame(width: 44, height: 44).contentShape(.rect)
        }
        .buttonStyle(Press())
        .accessibilityLabel(on ? "เอา \(creator.name) ออกจากที่เก็บไว้" : "เก็บ \(creator.name) ไว้ก่อน")
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct SaveButton: View {
    let creator: CreatorCard
    @State private var saved = SavedCreators.shared
    var body: some View {
        let on = saved.has(creator)
        Button(on ? "เก็บไว้แล้ว" : "เก็บไว้ก่อน", systemImage: on ? "star.fill" : "star") { saved.toggle(creator) }.buttonStyle(.lineSmall).accessibilityAddTraits(on ? .isSelected : [])
    }
}
