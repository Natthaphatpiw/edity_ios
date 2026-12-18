import SwiftUI

/// One thing read from the server, with the four states every screen has to draw.
///
///     @State private var job = Loader<JobPost> { try await API.get("/v1/market/jobs/\(id)") }
///     Load(job) { j in … } skeleton: { … }
///
/// A list that comes in pages is a `Pages`.
@MainActor @Observable
class Loader<Value> {
    enum Phase { case waiting, failed(String), ready }

    private(set) var value: Value?
    private(set) var phase = Phase.waiting
    @ObservationIgnored var fetch: () async throws -> Value
    @ObservationIgnored private var turn = 0

    init(_ fetch: @escaping () async throws -> Value) { self.fetch = fetch }

    /// reads (again); an older answer never overwrites a newer one, and old content stays while reading
    func load() async {
        turn += 1
        let mine = turn
        if value == nil { phase = .waiting }
        do {
            let v = try await fetch()
            guard mine == turn else { return }
            took(v)
        } catch {
            guard mine == turn, let text = error.thai else { return }
            if value != nil, keeps { Toast.show(text, .bad) } else { value = nil; phase = .failed(text) }
        }
    }

    /// whether what is shown still stands when reading again did not work
    var keeps: Bool { true }

    /// an answer that counts, on its way to the screen
    func took(_ v: Value) { set(v) }

    /// forget what is shown: for a change of filter
    func reset() { value = nil; phase = .waiting }
    func set(_ v: Value) { value = v; phase = .ready }
}

/// Draws a `Loader`: skeleton, error with "ลองใหม่", or the content. Reads when it appears.
struct Load<Value, Content: View, Skeleton: View>: View {
    let loader: Loader<Value>
    @ViewBuilder var content: (Value) -> Content
    @ViewBuilder var skeleton: () -> Skeleton

    init(_ loader: Loader<Value>, @ViewBuilder content: @escaping (Value) -> Content, @ViewBuilder skeleton: @escaping () -> Skeleton) {
        self.loader = loader
        self.content = content
        self.skeleton = skeleton
    }

    var body: some View {
        Group {
            if let v = loader.value { content(v) }
            else if case .failed(let text) = loader.phase { Trouble(text: text) { Task { await loader.load() } } }
            else { skeleton().accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลด") }
        }
        .task { await loader.load() }
    }
}

extension Load where Skeleton == RowSkeleton {
    init(_ loader: Loader<Value>, rows: Int = 4, @ViewBuilder content: @escaping (Value) -> Content) { self.init(loader, content: content) { RowSkeleton(rows: rows) } }
}
