import SwiftUI

/// The account's own invite link, and what it brought.
struct InviteFriends: View {
    @State private var mine = Loader<ReferralSummary> { try await API.get("/v1/referrals/me") }

    var body: some View {
        Card {
            CardHead("ชวนเพื่อนมาใช้ Edity")
            Load(mine) { r in
                VStack(alignment: .leading, spacing: 12) {
                    Text("เพื่อนสมัครผ่านลิงก์นี้และยืนยันอีเมล คุณกับเพื่อนได้คนละ \(Int(r.bonusCredits)) เครดิต รับได้สูงสุด \(Int(r.maxReferrals)) คน").foregroundStyle(.ink2)
                    Text((r.rewardedCount > 0 ? "ชวนสำเร็จ \(Int(r.rewardedCount)) คน ได้แล้ว \(Int(r.totalCreditsEarned)) เครดิต" : "ยังไม่มีเพื่อนที่สมัครครบขั้นตอน") + (r.pendingCount > 0 ? " รอยืนยันอีเมล \(Int(r.pendingCount)) คน" : "")).foregroundStyle(.ink)
                    Flow(spacing: 8) {
                        if let u = URL(string: r.link) { ShareLink(item: u) { Text("ส่งลิงก์ชวนเพื่อน") }.buttonStyle(.line) }
                        Button("คัดลอกลิงก์") { copy(r.link) }.buttonStyle(.line)
                    }
                }
                .font(.app(.small))
            } skeleton: { Bone(height: 84, radius: 16) }
        }
    }
}
