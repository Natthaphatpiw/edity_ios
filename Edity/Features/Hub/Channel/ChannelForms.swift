import SwiftUI

/// The three numbers of a TikTok profile, and which profile they are from.
struct ChannelNumbersDraft {
    var account = "", followers: Double?, likes: Double?, videos: Double?
    /// the button was pressed: what is missing is said under its field
    var tried = false
    init(_ s: ChannelStats? = nil) {
        account = s?.url ?? s?.profile?.url ?? ""
        (followers, likes, videos) = (s?.latest?.followers ?? s?.profile?.followers, s?.latest?.likes, s?.latest?.videos)
    }

    var badAccount: String? { account.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "ใส่ลิงก์โปรไฟล์หรือชื่อบัญชี" : nil }
    var badFollowers: String? { followers == nil ? "ใส่จำนวนผู้ติดตาม" : nil }

    func send() async throws -> ChannelStats {
        guard badAccount == nil, badFollowers == nil else { throw Unready() }
        await Undo.shared.settle()
        return try await API.send("PUT", "/v1/hub/channel", ChannelInput(account: account.trimmingCharacters(in: .whitespacesAndNewlines), followers: followers, likes: likes, videos: videos))
    }
}

struct ChannelNumbersFields: View {
    @Binding var draft: ChannelNumbersDraft
    var body: some View {
        TextInput("ลิงก์โปรไฟล์ TikTok หรือชื่อบัญชี", text: $draft.account, prompt: "tiktok.com/@name", error: draft.tried ? draft.badAccount : nil, limit: 300) { draft.badAccount }.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
        NumberInput("ผู้ติดตาม", given: $draft.followers, unit: "คน", error: draft.tried ? draft.badFollowers : nil) { draft.badFollowers }
        NumberInput("ถูกใจทั้งหมด (ไม่บังคับ)", given: $draft.likes, unit: "ครั้ง")
        NumberInput("จำนวนคลิป (ไม่บังคับ)", given: $draft.videos, unit: "คลิป")
    }
}

struct ChannelNumbersSheet: View {
    @State var draft: ChannelNumbersDraft
    let saved: (ChannelStats) -> Void
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        Panel("ตัวเลขวันนี้", "ดูได้ที่หน้าโปรไฟล์ TikTok ของคุณ") {
            ChannelNumbersFields(draft: $draft)
            ActionButton("บันทึก", busy: "กำลังบันทึก") { draft.tried = true; saved(try await draft.send()); dismiss() }
        }
        .inSheet()
    }
}

/// A clip by its link. With `clip`, the numbers of one that is there.
struct ChannelClipForm: View {
    let clip: ChannelClip?
    let saved: (ChannelStats) -> Void
    let delete: (ChannelClip) -> Void
    @State private var url: String
    @State private var title: String
    @State private var posted: String?
    @State private var views: Double?
    @State private var likes: Double?
    @State private var comments: Double?
    @State private var shares: Double?
    @State private var tried = false
    @Environment(\.dismiss) private var dismiss

    init(clip: ChannelClip?, saved: @escaping (ChannelStats) -> Void, delete: @escaping (ChannelClip) -> Void) {
        self.clip = clip; self.saved = saved; self.delete = delete
        _url = State(initialValue: clip?.url ?? ""); _title = State(initialValue: clip?.title ?? "")
        _posted = State(initialValue: clip?.postedAt.map { String($0.prefix(10)) })
        _views = State(initialValue: clip?.views); _likes = State(initialValue: clip?.likes); _comments = State(initialValue: clip?.comments); _shares = State(initialValue: clip?.shares)
    }

    static func badLink(_ s: String) -> String? {
        let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? "วางลิงก์คลิปก่อน" : t.range(of: "tiktok\\.com/", options: [.regularExpression, .caseInsensitive]) == nil ? "ใส่ลิงก์ของคลิปใน TikTok" : nil
    }
    private var badViews: String? { views == nil ? "ใส่ยอดดู" : nil }

    var body: some View {
        NavigationStack {
            Screen(clip == nil ? "เพิ่มคลิป" : "แก้ตัวเลขของคลิป", closes: true) {
                Card(spacing: 18) {
                    if clip == nil {
                        TextInput("ลิงก์คลิป", text: $url, prompt: "https://www.tiktok.com/@name/video/…", help: "ดูตัวเลขได้ในแอป TikTok ที่หน้าคลิปของคุณ", error: tried ? Self.badLink(url) : nil, limit: 500) { Self.badLink(url) }.keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
                    }
                    Beside(alignment: .top) { NumberInput("ยอดดู", given: $views, error: tried ? badViews : nil) { badViews }; NumberInput("ถูกใจ", given: $likes) }
                    Beside(alignment: .top) { NumberInput("ความคิดเห็น", given: $comments); NumberInput("แชร์", given: $shares) }
                    TextInput("ชื่อคลิป", text: $title, prompt: "ไม่บังคับ", help: "เว้นไว้ได้ Edity อ่านจากลิงก์ให้", limit: 150)
                    DayInput("วันที่โพสต์", day: $posted, empty: "ไม่บังคับ", to: .now)
                }
                if let clip { Button("ลบคลิปนี้") { dismiss(); delete(clip) }.buttonStyle(.danger) }
            } bottom: {
                ActionButton(clip == nil ? "เพิ่มคลิป" : "บันทึก", busy: "กำลังบันทึก") {
                    tried = true
                    guard Self.badLink(url) == nil, badViews == nil else { throw Unready() }
                    let name = title.trimmingCharacters(in: .whitespacesAndNewlines)
                    await Undo.shared.settle()
                    saved(try await API.send("PUT", "/v1/hub/channel/clips", ChannelClipInput(url: url.trimmingCharacters(in: .whitespacesAndNewlines), title: name.isEmpty ? nil : name, postedAt: posted, views: views, likes: likes, comments: comments, shares: shares)))
                    dismiss()
                }
            }
        }
        .inSheet().presentationDragIndicator(.visible).presentationCornerRadius(32)
    }
}
