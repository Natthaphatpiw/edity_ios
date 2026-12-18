import Foundation
import Testing
@testable import Edity

/// A job written as a post: what counts as finished, what an old post fills in, what is sent.
@MainActor struct JobPostTests {
    private func ready() -> JobDraft {
        let d = JobDraft(from: nil)
        d.f.brandName = "ร้านทดสอบ"
        d.f.title = "หาครีเอเตอร์รีวิวสบู่"
        d.f.body = "อยากได้คลิปถ่ายในห้องน้ำจริง เห็นฟองชัด ๆ"
        d.f.product = "สบู่ขมิ้น"
        d.f.budgetMax = 1500
        return d
    }

    @Test func theFirstWrongFieldIsTheFirstOnTheScreen() {
        let d = JobDraft(from: nil)
        #expect(d.check() == .brandName && d.bad[.title] == "เขียนอย่างน้อย 8 ตัวอักษร" && d.bad[.body] == "เขียนอย่างน้อย 20 ตัวอักษร")
        #expect(Set(d.bad.keys) == [.brandName, .title, .body, .product, .budget])
        // what was said follows the typing
        d.f.title = "หาครีเ"
        #expect(d.bad[.title] == "สั้นไป เขียนอีก 2 ตัวอักษร")
        d.f.title = "หาครีเอเตอร์"
        #expect(d.bad[.title] == nil && d.bad[.body] != nil)
        #expect(ready().check() == nil)
    }

    @Test func everyChipThatCanBeWrongIsFound() {
        // all that is not in the post's own card or folded away has a chip to open
        let typed: Set<JobDraft.Spot> = [.brandName, .title, .body], folded: Set<JobDraft.Spot> = [.deliverables, .referenceUrl]
        for s in JobDraft.order { #expect((JobPart.holding(s) == nil) == (typed.contains(s) || folded.contains(s))) }
        #expect(Set(JobDraft.order).count == 9)
    }

    @Test func moneyIsAskedForWhereMoneyIsPaid() {
        let d = ready()
        d.f.budgetMax = 0
        #expect(d.problems[.budget] != nil)
        d.pick(.barter)
        #expect(d.problems[.budget] == nil && d.f.sendsProduct && d.f.dealType == .barter)
        d.pick(.ugcAds)
        #expect(d.f.adDays == 30 && d.f.dealType == .paid)
        d.f.monthly = true
        #expect(d.f.dealType == .retainer && d.problems[.budget] != nil)
        (d.f.budgetMin, d.f.budgetMax) = (3000, 1000)
        #expect(d.problems[.budget] == "งบต่ำสุดมากกว่างบสูงสุด สลับตัวเลขให้ถูก")
    }

    @Test func anOldPostFillsWhatItSaid() {
        let d = ready()
        d.f.sellingPoints = "ซึมไว"
        d.f.followerMin = 800
        let mine = d.f
        d.fill(from: JobTextDraft(title: "", body: "ตามหาคนรีวิวกาแฟดริป ส่งให้ฟรี 2 ถุง", category: .food, platforms: [], deliverables: ["คลิป 1 คลิป", "รูป 3 รูป"], budgetMin: 1500, budgetMax: 2500, creatorsWanted: 3, followerMin: nil, due: "2020-01-01", dealType: nil, sendsProduct: true))
        #expect(d.read && d.f.title == mine.title && d.f.body.hasPrefix("ตามหา") && d.f.category == .food && d.f.platforms == [.tiktok])
        #expect(d.f.deliverables == "คลิป 1 คลิป\nรูป 3 รูป" && d.f.budgetMin == 1500 && d.f.budgetMax == 2500 && d.f.creatorsWanted == 3)
        // not said, or a day that is over: as it was
        #expect(d.f.followerMin == 800 && d.f.due == mine.due && d.f.sellingPoints == "ซึมไว" && d.f.sendsProduct)
        d.undo()
        #expect(d.f == mine && !d.read && d.before == nil)
        d.fill(from: JobTextDraft(dealType: .barter))
        #expect(d.f.goal == .barter && d.f.sendsProduct && d.f.dealType == .barter)
    }

    @Test func thePreviewIsTheCardOfTheFeed() {
        let d = JobDraft(from: nil)
        #expect(d.preview.title == "หัวข้อประกาศ" && d.preview.brandName == "ชื่อร้านหรือแบรนด์" && d.preview.isOpen)
        let r = ready()
        r.f.budgetMin = 900
        #expect(r.preview.title == r.f.title && r.preview.budget == "฿900–1,500" && r.preview.brandName == "ร้านทดสอบ" && r.preview.dealType == .paid)
        #expect(JobPart.budget.value(r) == "฿900–1,500" && JobPart.budget.value(d) == "ยังไม่ได้ใส่" && JobPart.followers.value(d) == "ไม่กำหนด")
        r.f.followerMin = 5000
        #expect(JobPart.followers.value(r) == "\(Fmt.count(5000)) ขึ้นไป")
    }

    @Test func fourPicturesAndNoMore() throws {
        var old = JobPost()
        old.images = ["/v1/files/1.jpg", "/v1/files/2.jpg", "/v1/files/3.jpg"]
        let d = JobDraft(from: old)
        #expect(d.room == 1 && d.waiting == nil)
        let files = try (0..<2).map { i in
            let u = FileManager.default.temporaryDirectory.appending(path: "post-\(UUID().uuidString).jpg")
            try Data([UInt8(i)]).write(to: u)
            return MediaFile(id: "p\(i)", url: u, kind: .image, name: "รูป.jpg")
        }
        d.add(files)
        // there is room for one of the two, and that one is on its way
        #expect(d.pictures.count == 4 && d.room == 0 && d.waiting?.hasPrefix("รูปยังอัปโหลดไม่เสร็จ") == true)
        d.drop(d.pictures[3])
        d.drop(d.pictures[0])
        #expect(d.pictures.map(\.address) == ["/v1/files/2.jpg", "/v1/files/3.jpg"] && d.waiting == nil)
    }

    @Test func aTextIsAsLongAsTheServerSays() {
        // six letters to the eye, eleven to the server, which cuts at its own count
        #expect("ที่นี่ดีมาก".length == 11 && "ที่นี่ดีมาก".cut(20) == "ที่นี่ดีมาก")
        #expect("ที่นี่ดีมาก".cut(4) == "ที่" && "ที่นี่ดีมาก".cut(3) == "ที่" && "ที่นี่".cut(2) == "" && "a👍🏽b".cut(3) == "a" && "".cut(5) == "")
        let long = String(repeating: "ที่", count: 900)
        #expect(long.cut(1500).length == 1500 && Check.tooShort("ที่ดี", 8) == "สั้นไป เขียนอีก 3 ตัวอักษร")
    }

    @Test func aPostIsAsOldAsItIs() {
        let now = Fmt.date("2026-12-18T10:00:00.000Z")!
        #expect(Fmt.ago("2026-12-18T09:59:30.000Z", now: now) == "เมื่อสักครู่" && Fmt.ago("2026-12-18T09:15:00.000Z", now: now) == "45 นาทีที่แล้ว")
        #expect(Fmt.ago("2026-12-18T06:10:00.000Z", now: now) == "3 ชม. ที่แล้ว" && Fmt.ago("2026-12-17T08:00:00.000Z", now: now) == "เมื่อวาน")
        #expect(Fmt.ago("2026-12-14T08:00:00.000Z", now: now) == "4 วันที่แล้ว" && Fmt.ago("2026-12-01T08:00:00.000Z", now: now) == Fmt.thai("2026-12-01") && Fmt.ago(nil) == "")
        // a clock that runs a little ahead
        #expect(Fmt.ago("2026-12-18T10:00:20.000Z", now: now) == "เมื่อสักครู่")
    }
}

// inside the other suite: both answer in the server's place, so they must not run at the same time
extension MediaFolder.HeldCutTests {
@Suite(.serialized) @MainActor
struct Posting {
    @Test func aPostIsSentWithItsPictures() async throws {
        var old = JobPost()
        old.title = "หาครีเอเตอร์รีวิวสบู่"
        old.images = ["/v1/files/1.jpg", "/v1/files/2.jpg"]
        let d = JobDraft(from: old)
        d.f.referenceUrl = "tiktok.com/@a/video/1"
        (d.f.budgetMin, d.f.budgetMax) = (700, 0)
        var sent: [String: Any] = [:]
        API.stand = { r in
            sent = (r.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) } as? [String: Any]) ?? [:]
            return (200, #"{"job":{"id":"job_new"}}"#)
        }
        defer { API.stand = nil }
        let id = try await d.post().id
        #expect(id == "job_new" && sent["images"] as? [String] == old.images && sent["title"] as? String == old.title)
        #expect(sent["referenceUrl"] as? String == "https://tiktok.com/@a/video/1" && sent["budgetMax"] as? Double == 700)
    }

    @Test func anOldPostIsReadAsOnePieceOfWork() async throws {
        var runs: [String?] = []
        API.stand = { r in runs.append(r.value(forHTTPHeaderField: "X-Edity-Run")); return (200, #"{"draft":{"title":"หาคนรีวิวกาแฟ","category":"food","budgetMax":2500}}"#) }
        defer { API.stand = nil }
        struct Answer: Decodable { let draft: JobTextDraft }
        let a: Answer = try await API.send("POST", "/v1/ai-tools/job-from-text", ["text": "x"], run: "run_1", headers: ["X-Edity-Step": "job-text"])
        #expect(a.draft.category == .food && a.draft.budgetMax == 2500 && a.draft.platforms.isEmpty && a.draft.due == nil)
        #expect(runs == ["run_1"])
    }
}
}
