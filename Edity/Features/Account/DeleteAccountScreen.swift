import SwiftUI

/// Deleting the account for good: what goes, what stays, what has to be finished first, then a word typed by hand.
struct DeleteAccountScreen: View {
    @State private var word = ""
    @State private var problem: APIError?
    @State private var done = false
    @State private var open: [Order] = []
    private static let asked = "ลบบัญชี"
    private static let closed: Set<OrderStatus> = [.completed, .cancelled, .refunded]

    var body: some View {
        Screen("ลบบัญชี") {
            if done { finished } else { form }
        } bottom: {
            if !done {
                ActionButton("ลบบัญชีถาวร", busy: "กำลังลบ", style: .deleteLarge) { try await remove() }.disabled(word.trimmingCharacters(in: .whitespaces) != Self.asked)
            }
        }
        .task { await look() }
    }

    @ViewBuilder private var form: some View {
        Card {
            CardHead("ลบบัญชีถาวร", sub: "ลบโปรไฟล์ คลิปในคลัง และทุกอย่างที่ Edity จำไว้ กู้คืนไม่ได้")
            Points([
                "โปรไฟล์ พอร์ต บริการ ประกาศงาน คลิปในคลัง แพลนเนอร์ เทมเพลต และสไตล์ของคุณถูกลบ",
                "เครดิตและแพ็กเกจที่เหลืออยู่ใช้ต่อไม่ได้",
                "งานที่จบแล้ว คลิปที่ส่งให้ผู้จ้าง และหลักฐานการเงินยังเก็บไว้ โดยไม่มีชื่อคุณ",
                "ใช้อีเมลเดิมสมัครใหม่ได้ แต่ไม่ได้เครดิตต้อนรับอีก",
            ])
        }
        Card {
            CardHead("ก่อนลบบัญชี", sub: "งานต้องจบหรือยกเลิกให้หมด และไม่มีเงินที่รอโอนหรือสลิปที่กำลังตรวจ")
            // a rehearsal with a sample creator is in the list too, but does not stand in the way
            if !open.isEmpty { Rows(open) { o in Row(o.title, sub: Labels.orderStatus[o.status], action: { Router.shared.go(.order(o.id)) }) } }
        }
        Card {
            TextInput("พิมพ์ “\(Self.asked)” เพื่อยืนยัน", text: $word).textInputAutocapitalization(.never).autocorrectionDisabled()
            if let problem { Note(problem.message, .bad) }
        }
    }

    private var finished: some View {
        EmptyNote(.shield, "ลบบัญชีแล้ว", "ออกจากระบบทุกอุปกรณ์แล้ว ถ้าอยากกลับมา ใช้อีเมลเดิมสมัครใหม่ได้", button: "ไปหน้าแรก") {
            Router.shared.leave()
        }
    }

    /// the server decides; this only shows beforehand what is still open
    private func look() async {
        guard let page: Paged<Order> = try? await API.get("/v1/market/orders") else { return }
        open = page.items.filter { !Self.closed.contains($0.status) }
    }

    private func remove() async throws {
        problem = nil
        do {
            try await API.tell("POST", "/v1/me/delete", ["confirm": "DELETE"])
            withAnimation(.move) { done = true }
            Haptic.done()
            // the server has already closed every session of this account
            Session.shared.ended()
        } catch let e as APIError where e.status == 400 {
            problem = e
            Haptic.failed()
            if e.code == "orders" { await look() }
        }
    }
}
