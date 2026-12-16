import SwiftUI

/// Help from Edity offered inside a form: what it can do, one button, and the answer under it.
struct OfferBox<Content: View>: View {
    let text: String
    let button: String
    let busyTitle: String
    let action: () async throws -> Void
    @ViewBuilder var content: Content
    init(_ text: String, button: String, busy: String, action: @escaping () async throws -> Void, @ViewBuilder content: () -> Content = { EmptyView() }) { self.text = text; self.button = button; busyTitle = busy; self.action = action; self.content = content() }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(text).font(.app(.small)).foregroundStyle(.ink).frame(maxWidth: .infinity, alignment: .leading)
            // off the card, so the button stands out white on the sky
            ActionButton(button, busy: busyTitle, style: .line, work: action).environment(\.inCard, false)
            content
        }
        .padding(16).background(.noteSky, in: .rect(cornerRadius: 16, style: .continuous))
    }
}

/// `POST /v1/ai-tools/bio-coach`: Edity's own formula for a first price, free; with `useAi` also a written introduction, for credits.
struct Coach: Decodable {
    struct Rates: Decodable { var organic, ugc, sparkAds30d, threeHooksBundle: Double }
    let rateCard: Rates
    var tagline: String?
    var bio: String?
    /// said wherever these prices are shown
    static let note = "สูตรประเมินของ Edity ไม่ใช่ราคากลางของตลาด ใช้เป็นจุดเริ่มแล้วปรับตามงานจริง"

    static func ask(niche: String, followers: Double, avgViews: Double, style: String = "", useAi: Bool) async throws -> Coach {
        try await API.send("POST", "/v1/ai-tools/bio-coach", JSONValue.object(["niche": .string(niche), "followers": .number(followers), "avgViews": .number(avgViews), "style": .string(style), "useAi": .bool(useAi)]), timeout: 120)
    }
}
