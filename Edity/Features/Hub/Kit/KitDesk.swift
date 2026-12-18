import Observation
import SwiftUI

/// What the media kit screen reads and changes: the page as it is, the choices being made, and who came.
@MainActor @Observable
final class KitDesk {
    struct Page { var profile: HubProfile; var kit: PublicMediaKit?; var services: [CreatorService] = [] }
    static let mostClips = 6

    let page: Loader<Page>
    let radar: Loader<BrandViewRadar>
    let asks = Pages<Paged<MediaInquiry>>("/v1/mediakit/hub/inquiries")
    var draft = MediaKitConfig.standard
    private(set) var saved = MediaKitConfig.standard

    init() {
        page = Loader { throw CancellationError() }
        radar = Loader { try await API.get("/v1/mediakit/hub/radar") }
        page.fetch = { [weak self] in guard let self else { throw CancellationError() }; return try await self.read() }
    }

    var kit: PublicMediaKit? { page.value?.kit }
    var dirty: Bool { draft != saved }
    var fresh: Int { Int(radar.value?.inquiriesNew ?? 0) }

    func load() async {
        async let a: Void = page.load(), b: Void = radar.load(), c: Void = asks.load()
        _ = await (a, b, c)
    }

    private func read() async throws -> Page {
        let profile: HubProfile = try await API.get("/v1/hub/profile")
        guard let cr = profile.creator else { return Page(profile: profile) }
        if radar.value == nil { Task { await radar.load() } }
        let handle = cr.handle.addingPercentEncoding(withAllowedCharacters: .alphanumerics.union(.init(charactersIn: "-_."))) ?? cr.handle
        async let services: Paged<CreatorService> = API.get("/v1/hub/services")
        let kit: PublicMediaKit = try await API.get("/v1/mediakit/\(handle)")
        // coming back from another screen must not undo choices that are not saved yet
        if !dirty { saved = kit.creator.mediaKit ?? .standard; draft = saved }
        return Page(profile: profile, kit: kit, services: try await services.items)
    }

    private struct Answer: Decodable { let mediaKit: MediaKitConfig }
    func save() async throws {
        var c = draft
        c.featuredIds = featured
        let a: Answer = try await API.send("PUT", "/v1/mediakit/hub/config", c)
        saved = a.mediaKit; draft = a.mediaKit
        // the tick of the button comes first, the page behind it can follow
        Task { await page.load() }
    }

    // MARK: clips

    var clips: [PortfolioItem] { kit?.creator.portfolio.filter { !($0.id ?? "").isEmpty } ?? [] }
    /// the picked ones that still exist, in the order they were pressed
    var featured: [String] { draft.featuredIds.filter { id in clips.contains { $0.id == id } } }
    func toggle(_ id: String) { draft.featuredIds = featured.contains(id) ? featured.filter { $0 != id } : Array((featured + [id]).prefix(Self.mostClips)) }

    // MARK: the page as it would come back from the server with these choices

    var shown: PublicMediaKit? {
        guard var k = kit else { return nil }
        let cr = k.creator, typed = cr.platforms.filter { $0.avgViews > 0 }, own = k.avgViewsFrom != "none"
        let avg = own ? k.avgViewsComputed : typed.isEmpty ? 0 : (typed.reduce(0) { $0 + $1.avgViews } / Double(typed.count)).rounded()
        k.creator.mediaKit = draft
        k.services = draft.showRateCard ? cards(cr) : []
        k.avgViewsComputed = draft.showStats ? avg : 0
        k.avgViewsFrom = !draft.showStats || avg == 0 ? "none" : own ? k.avgViewsFrom : "platforms"
        k.totalFollowers = draft.showStats ? cr.platforms.reduce(0) { $0 + $1.followers } : 0
        let picked = draft.featuredIds.compactMap { id in cr.portfolio.first { $0.id == id } }
        k.topClips = picked.isEmpty ? Array(cr.portfolio.sorted { $0.views > $1.views }.prefix(Self.mostClips)) : picked
        return k
    }

    private func cards(_ cr: PublicMediaKitCreator) -> [ServiceCard] {
        (page.value?.services ?? []).filter { $0.status == "published" && !$0.removed }.map { s in
            var c = ServiceCard()
            c.id = s.id; c.creatorId = s.creatorId; c.title = s.title; c.category = s.category; c.platforms = s.platforms; c.cover = s.cover; c.description = s.description
            c.packages = s.packages; c.rating = s.rating; c.reviewCount = s.reviewCount; c.orders = s.orders; c.status = s.status
            c.startingPrice = s.packages.map(\.price).min() ?? 0
            return c
        }
    }

    // MARK: inquiries

    func mark(_ q: MediaInquiry, _ status: String) {
        guard q.status != status else { return }
        func put(_ s: String) { asks.change { if let at = $0.firstIndex(where: { $0.id == q.id }) { $0[at].status = s } } }
        put(status)
        Task {
            do {
                try await API.tell("PATCH", "/v1/mediakit/hub/inquiries/\(q.id)", JSONValue.object(["status": .string(status)]))
                await radar.load()
                await Waiting.shared.load(force: true)
            } catch { put(q.status); Problem.show(error) }
        }
    }
}
