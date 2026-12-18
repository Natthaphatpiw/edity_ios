import Foundation

/// One order as the server tells it to one of its two sides. Every action answers with a new one.
struct OrderRoom: Decodable {
    struct Brief: Decodable {
        var title: String?
        var body: String?
        var goal: String?
        var evergreen: Bool?
        var threeHooks: Bool?
        var details: [String: JSONValue]?
        var structured: StructuredBrief { StructuredBrief(details) }
        var isEmpty: Bool { (body ?? "").isEmpty && structured.isEmpty && evergreen != true && threeHooks != true }
    }
    struct Contact: Decodable { var line: String?; var phone: String?; var email: String? }

    var order: Order
    var party: OrderParty?
    /// a sample creator: the buyer presses both sides' buttons to see how an order runs
    var actingAsDemoCreator: Bool
    /// no money is taken for this order
    var freePay: Bool
    /// what the buyer pays, baht
    var payable: Double
    /// what the creator receives, baht
    var creatorNet: Double
    var creator: CreatorProfile?
    var brief: Brief?
    var contact: Contact?
    /// `order.messages` is the newest end of the conversation: where the messages before it start, and how many there are
    var messagesPage: PageInfo?

    var isBuyer: Bool { party == .buyer }
    var canCreator: Bool { party == .creator || actingAsDemoCreator }
    /// the person at the other end
    var other: String { isBuyer ? order.creatorName : order.buyerName }
}

extension Order {
    /// Steps from payment to the end. An ad-only clip has no posting step.
    var path: [OrderStatus] { needsPost == false ? [.awaitingPayment, .inProgress, .draftSubmitted, .completed] : [.awaitingPayment, .inProgress, .draftSubmitted, .draftApproved, .posted, .completed] }
    /// where the order stands on that path; nil once it left it (cancelled, disputed, refunded)
    var stage: Int? { path.firstIndex(of: status == .revisionRequested ? .draftSubmitted : status) }

    var isLive: Bool { ![.completed, .cancelled, .refunded].contains(status) }
    var canDispute: Bool { [.inProgress, .draftSubmitted, .revisionRequested, .draftApproved, .posted].contains(status) }

    /// The creator owes a TikTok ad code only when the clip is posted on their own channel. An ad-only clip is run from the file itself.
    var needsSpark: Bool { (sparkAdsDays ?? 0) > 0 && needsPost != false }
    var missesSpark: Bool { needsSpark && (sparkCode ?? "").isEmpty }
    var missesProject: Bool { editableHandoff == true && hasProject != true }
    /// things the brand paid for that have not arrived, in words; empty when nothing is missing
    var owed: String { [missesSpark ? "รหัสโฆษณา" : nil, missesProject ? "ไฟล์โปรเจกต์" : nil].compactMap { $0 }.joined(separator: "และ") }

    var draft: OrderDelivery? { deliveries.last { $0.kind == "draft" } }
    var post: OrderDelivery? { deliveries.last { $0.kind == "post" } }
    var termsOpen: Bool { !(termsText ?? "").isEmpty }

    var tone: Tag.Tone { switch status { case .awaitingPayment: .warn; case .completed: .good; case .cancelled, .refunded: .plain; case .disputed: .bad; default: .sky } }
}

extension OrderDelivery {
    /// a draft sent through the review room, where comments are pinned to moments
    var reviewToken: String? { link.hasPrefix("/review/") ? String(link.dropFirst("/review/".count)) : nil }
    /// a clip kept by Edity plays in the app; everything else is a link
    var isClip: Bool {
        guard let u = Hosts.media(link), ["mp4", "mov", "webm", "m4v"].contains(u.pathExtension.lowercased()) else { return false }
        return isStored
    }
    var isStored: Bool { link.hasPrefix("/v1/") || (Hosts.media(link)?.host() ?? "").hasSuffix(".blob.vercel-storage.com") || Hosts.media(link)?.host() == Hosts.api.host() }
}
