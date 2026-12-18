import SwiftUI

/// One answer of a list that comes in pages. An answer with more in it than `Paged` (counts, the packs on sale) is its own type.
protocol ListPage: Decodable, Sendable {
    associatedtype Item: Identifiable & Sendable where Item.ID == String
    var items: [Item] { get set }
    /// where the next page starts; nil on the last one
    var nextCursor: String? { get }
    /// how many there are in all, on every page
    var total: Double { get set }
}

extension Paged: ListPage where T: Identifiable, T.ID == String {}
extension OrdersPage: ListPage {}

extension ListPage {
    /// this page with the rows before it in front; a row that moved down meanwhile is not shown twice
    func after(_ rows: [Item]) -> Self {
        var p = self
        let have = Set(rows.map(\.id))
        p.items = rows + items.filter { !have.contains($0.id) }
        return p
    }
}

/// A list read a page at a time: the first page with `load()`, like any `Loader`, the next ones with `more()` as the end comes near.
///
///     @State private var jobs = Pages<Paged<JobPost>>("/v1/market/jobs")
///     Load(jobs) { page in Rows(page.items) { … }; MoreRows(jobs) }
@MainActor @Observable
final class Pages<P: ListPage>: Loader<P> {
    enum Tail: Equatable { case rest, busy, failed(String) }
    typealias Query = [String: String?]

    /// how the reading of the next page stands
    private(set) var tail = Tail.rest
    private(set) var query: Query
    @ObservationIgnored private let size: Int
    @ObservationIgnored private let read: (Query) async throws -> P
    /// the rows on screen answer an older question; the new answer is on its way
    private(set) var stale = false

    /// `first`: a page that came with something else, such as the reviews of a service
    init(_ query: Query = [:], size: Int = 24, first: P? = nil, read: @escaping (Query) async throws -> P) {
        self.query = query; self.size = size; self.read = read
        super.init { throw CancellationError() }
        fetch = { [weak self] in guard let self else { throw CancellationError() }; return try await self.top() }
        if let first { set(first) }
    }
    convenience init(_ path: String, _ query: Query = [:], size: Int = 24, first: P? = nil) {
        self.init(query, size: size, first: first) { try await API.get(path, $0) }
    }

    var items: [P.Item] { value?.items ?? [] }
    /// how many there are in all, loaded or not
    var total: Int { Int(value?.total ?? 0) }
    var left: Bool { value?.nextCursor != nil }

    /// another question: the rows on screen stay until its answer is here (`reset()` takes them away at once)
    func ask(_ q: Query) { if q != query { query = q; stale = true } }

    override func load() async { tail = .rest; await super.load() }
    /// rows of another question are no answer to this one
    override var keeps: Bool { !stale }
    override func took(_ v: P) { stale = false; tail = .rest; super.took(v) }
    override func reset() { stale = true; tail = .rest; super.reset() }

    func more() async {
        guard let cursor = value?.nextCursor, tail != .busy, !stale else { return }
        tail = .busy
        // another answer took the place of the rows this page follows: it is of no use any more
        var here: Bool { value?.nextCursor == cursor }
        do {
            let next = try await page(size, cursor)
            guard here, let v = value else { return }
            tail = .rest
            set(next.after(v.items))
        } catch {
            guard here else { return }
            if error.api?.code == "cursor" {
                // the list is in another order by now: from the top again
                stale = true
                await load()
                if here { tail = .failed(error.thai ?? "") }
            } else if let text = error.thai { tail = .failed(text) } else { tail = .rest }
        }
    }

    /// changes the rows that are here: one was added, renamed, removed
    func change(_ edit: (inout [P.Item]) -> Void) {
        guard var v = value else { return }
        let n = v.items.count
        edit(&v.items)
        v.total = max(0, v.total + Double(v.items.count - n))
        set(v)
    }

    /// every row, for a file, a menu or a sum; what is on screen stays as it is
    func all() async throws -> [P.Item] {
        var got = value
        while got == nil || got?.nextCursor != nil { got = try await page(100, got?.nextCursor).after(got?.items ?? []) }
        return got?.items ?? []
    }

    /// as many rows as there were on screen, so a fresh look does not take the place away from under the reader
    private func top() async throws -> P {
        let want = stale ? size : max(size, items.count)
        var got = try await page(want, nil)
        // one answer holds only so many
        while got.items.count < want, let c = got.nextCursor { got = try await page(want - got.items.count, c).after(got.items) }
        return got
    }

    private func page(_ limit: Int, _ cursor: String?) async throws -> P {
        try await read(query.merging(["limit": String(limit), "cursor": cursor]) { $1 })
    }
}

/// Every row of a list that comes in pages, for a calendar or a sum that has to have them all.
/// `first`: the page that came inside another answer, the rest follows it.
@MainActor func everyRow<T: Decodable & Sendable & Identifiable>(_ path: String, first: Paged<T>? = nil) async throws -> [T] where T.ID == String {
    var got = first
    while got == nil || got?.nextCursor != nil {
        let next: Paged<T> = try await API.get(path, ["limit": "100", "cursor": got?.nextCursor])
        got = next.after(got?.items ?? [])
    }
    return got?.items ?? []
}

/// Stands after the last row of a list while there is more: it reads the next page as it comes near, says when that
/// did not work, and is gone once every row is here. With `taps` it waits to be asked, for a list with other things below it;
/// with `across` it stands at the end of a strip that scrolls sideways.
/// The caller decides whether it is there, and not a body that may be empty: a lazy stack that is off screen counts such a
/// child as none, and then cuts the last rows off.
@MainActor @ViewBuilder func MoreRows<P: ListPage>(_ pages: Pages<P>, taps: Bool = false, across: Bool = false) -> some View {
    if let cursor = pages.value?.nextCursor { NextPageRow(pages: pages, cursor: cursor, taps: taps, across: across) }
}

private struct NextPageRow<P: ListPage>: View {
    let pages: Pages<P>, cursor: String
    let taps: Bool, across: Bool
    @State private var near = false

    private struct Turn: Hashable { let cursor: String, rests: Bool }

    var body: some View {
        Group {
            if case .failed(let text) = pages.tail {
                VStack(spacing: 10) {
                    Text(across ? "โหลดต่อไม่ได้" : "โหลดต่อไม่ได้ \(text)").font(.app(.small)).foregroundStyle(.ink2).multilineTextAlignment(.center)
                    Button("ลองใหม่", action: read).buttonStyle(.line)
                }
            } else if taps, pages.tail == .rest {
                Button("ดูเพิ่มอีก \(Fmt.number(Double(pages.total - pages.items.count)))", action: read).buttonStyle(.line).accessibilityLabel("ดูเพิ่ม แสดงอยู่ \(pages.items.count) จาก \(pages.total)")
            } else {
                HStack(spacing: 10) { ProgressView(); if !across { Text("กำลังโหลดเพิ่ม").font(.app(.small)).foregroundStyle(.ink2) } }.accessibilityElement(children: .ignore).accessibilityLabel("กำลังโหลดเพิ่ม")
            }
        }
        .padding(across ? .horizontal : .vertical, 8).frame(minWidth: 76, maxWidth: across ? nil : .infinity, minHeight: 60)
        // reaches up over the last rows, so the next page is asked for before they are read to the end
        .overlay(alignment: across ? .trailing : .bottom) { if !taps { Color.clear.frame(width: across ? 400 : nil, height: across ? nil : 700).onScrollVisibilityChange(threshold: 0.001) { near = $0; if $0 { soon() } }.allowsHitTesting(false).accessibilityHidden(true) } }
        .onChange(of: Turn(cursor: cursor, rests: pages.tail == .rest && !pages.stale)) { soon() }
    }

    /// A page that has just come pushes this out of view, which takes a moment to be noticed. Asked for by what happens, and
    /// not by a `task(id:)` that has `near` in its id: while a list is flung, "out" and "in again" can be one change to SwiftUI.
    private func soon() {
        Task {
            try? await Task.sleep(for: .milliseconds(80))
            if near, pages.tail == .rest { await pages.more() }
        }
    }
    /// not tied to the row: it may leave the screen while the page is on its way
    private func read() { Task { await pages.more() } }
}

/// How many there are in all, above a list that says it nowhere else.
@MainActor @ViewBuilder func HowMany(_ n: Int, _ unit: String) -> some View {
    if n > 0 { Text("\(Fmt.number(Double(n))) \(unit)").font(.app(.small)).monospacedDigit().foregroundStyle(.ink2).padding(.horizontal, 4) }
}
