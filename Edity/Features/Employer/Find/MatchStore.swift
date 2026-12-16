import Observation
import SwiftUI

/// The last answer of "ให้ AI ช่วยหา", kept on this phone, so going to a profile and back does not lose it.
@MainActor @Observable
final class MatchStore {
    static let shared = MatchStore()
    struct Kept: Codable { var uid: String; var request: MatchRequest; var answer: MatchResponse }
    private var kept: Kept?
    @ObservationIgnored private let file = URL.cachesDirectory.appending(path: "match.json")

    init() { kept = (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(Kept.self, from: $0) } }

    /// the answer of the account that is signed in now
    var last: Kept? { kept.flatMap { $0.uid == Session.shared.user?.id ? $0 : nil } }

    func find(_ r: MatchRequest) async throws {
        guard let me = Session.shared.user?.id else { throw APIError(status: 401, message: "เข้าสู่ระบบก่อนใช้งาน", code: "signin") }
        let a: MatchResponse = try await API.send("POST", "/v1/employer/match", r, timeout: 90)
        kept = Kept(uid: me, request: r, answer: a)
        try? JSONEncoder().encode(kept).write(to: file, options: .completeFileProtection)
    }
    func clear() { kept = nil; try? FileManager.default.removeItem(at: file) }
}

enum MatchLimits {
    static let briefMin = 20, briefMax = 1500
    static let followers = [("", "ไม่กำหนด"), ("1000", "1 พันขึ้นไป"), ("10000", "1 หมื่นขึ้นไป"), ("50000", "5 หมื่นขึ้นไป"), ("100000", "1 แสนขึ้นไป")]
    static let examples = [
        ("เซรั่มสำหรับผิวแพ้ง่าย", "ขายเซรั่มวิตามินซีสำหรับผิวแพ้ง่าย ลูกค้าเป็นผู้หญิงวัยทำงานอายุ 25-34 อยากได้คลิปรีวิวใช้จริง 7 วัน พูดตรง ๆ ลง TikTok พร้อมปักตะกร้า"),
        ("ขนมคลีนส่งทั่วประเทศ", "ร้านขนมคลีนโปรตีนสูง ส่งทั่วประเทศ ลูกค้าเป็นคนออกกำลังกายและคนคุมน้ำหนัก อยากได้คลิปแกะกล่องชิมจริง บอกรสชาติตามจริง ยาวไม่เกิน 45 วินาที"),
        ("ที่นอนสัตว์เลี้ยง", "ขายที่นอนสัตว์เลี้ยงถอดซักได้ ลูกค้าเป็นคนเลี้ยงหมาแมวในคอนโด อยากได้คลิปเล่าเรื่องน้องใช้จริงที่บ้าน โทนอบอุ่น ลง Instagram และ TikTok"),
    ]
}

/// the choices of a label list for a menu, with a first line that means "any"
func anyOr(_ any: String, _ labels: LabelMap, leaving: Set<String> = []) -> [(String, String)] { [("", any)] + labels.items.filter { !leaving.contains($0.id) }.map { ($0.id, $0.label) } }
