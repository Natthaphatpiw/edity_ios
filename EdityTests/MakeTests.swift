import CoreGraphics
import Foundation
import Testing
@testable import Edity

/// The making area: answers of the AI as they are read, and the parts that must come out as on the website.
@MainActor
struct MakeTests {
    private func read<T: Decodable>(_ json: String) throws -> T { try JSONDecoder().decode(T.self, from: Data(json.utf8)) }
    private func questions() throws -> CutQuestions { CutQuestions(try read(MakeFixtures.clarify), products: [ConfirmProduct(key: "k", brand: "Senae", name: "senae' 02", at: 3)]) }

    @Test func compiledProjectIsRead() throws {
        let a: JSONValue = try read(MakeFixtures.compiled)
        let p = try #require(a["project"]?.decoded(Project.self)), s = try #require(a["stats"]?.decoded(CompileStats.self))
        #expect(p.clips.count == 6)
        #expect(Set(p.clips.map(\.type)) == ["video", "text", "audio"])
        #expect(s.originalDuration == 20 && s.finalDuration == 15 && s.texts == 2)
        // sent back for a change, it keeps its clips and loses only what the server does not need
        let again = try #require(EditStep.slim(p).decoded(Project.self))
        #expect(again.clips == p.clips)
        #expect(again.assets.allSatisfy { $0.thumbnail == nil })
    }

    @Test func questionsStartOnTheRecommendedAnswer() throws {
        let q = try questions()
        #expect(q.shown.map(\.id) == ["q_img", "q_often", "q_look", "q_sfx", "q_must"])
        #expect(q.said(q.shown[0]) == "ใส่")
        #expect(q.said(q.shown[3]) == "45% พอดี")
        #expect(q.said(q.shown[4]) == "ราคา, ชื่อรุ่น")
        #expect(q.reply.answers["q_sfx"]?.number == 45)
    }

    @Test func questionsFollowEachOther() throws {
        let q = try questions()
        q.pick(q.ask.questions[0], "no")
        #expect(!q.shown.contains { $0.id == "q_often" })
        // the white one went with the pictures: the answer moves to what is still offered
        let look = q.ask.questions[2]
        #expect(q.offered(look).map(\.id) == ["a"])
        #expect(q.answer(look)?.first == "a")
        #expect(q.preview(look, q.offered(look)[0]) == "/b.jpg")
        #expect(q.reply.answers["q_often"] == nil)
    }

    @Test func ownWordsGoBackBesideTheAnswers() throws {
        let q = try questions(), look = q.ask.questions[2], must = q.ask.questions[4]
        q.pick(look, CutQuestions.own)
        #expect(q.reply.answers["q_look"]?.list?.first?.string == "b")
        q.typed["q_look"] = "ฟ้าอ่อน"; q.typed["q_must"] = "โลโก้"; q.flip(must, "price")
        let r = q.reply
        #expect(r.answers["q_look"]?.list?.first?.string == CutQuestions.own)
        #expect(r.custom == ["q_look": "ฟ้าอ่อน", "q_must": "โลโก้"])
        #expect(r.answers["q_must"]?.list?.compactMap(\.string) == ["name"])
        #expect(r.products.first?.name == "senae' 02")
        #expect(q.skipped.products.isEmpty && q.skipped.answers["q_must"]?.list?.count == 2)
    }

    @Test func typedAccentsFindTheirLetter() {
        #expect(TypedAccents.fix("senae' lip").result == "senaé lip")
        #expect(TypedAccents.fix("don't").pairs.isEmpty)
        #expect(TypedAccents.fix("'rose'").pairs.isEmpty)
        #expect(TypedAccents.label(TypedAccents.fix("cafe' man~ana").pairs) == "e' เป็น é, n~ เป็น ñ")
    }

    @Test func silencesAreFoundWhereTheWebsiteFindsThem() {
        // three seconds of tone with one of quiet in the middle
        let sound = (0..<SoundSignals.rate * 3).map { i in i / SoundSignals.rate == 1 ? Float(0.0001) : Float(0.4 * sin(Double(i) * 0.07)) }
        let s = SoundSignals.measure(sound)
        #expect(s.silences == [.init(start: 1, end: 2)])
        #expect(s.audioIssue == nil && s.peaks.count == 150)
        #expect(SoundSignals.measure(sound.map { $0 / 5000 }).audioIssue == .noAudio)
        #expect(SoundSignals.measure(sound.map { $0 / 20 }).audioIssue == .tooQuiet)
    }

    @Test func progressNeverStepsBack() {
        var e = EasedProgress(), last = 0.0, now = Date.now
        for real in [0.0, 0.1, 0.4, 0.3, 0.9, 0.2, 1] { for _ in 0..<20 { now += 0.2; e.tick(to: real, moving: true, at: now); #expect(e.shown >= last); last = e.shown } }
        #expect(last < 1)
    }

    @Test func waitingLinesSayWhatIsDone() {
        var steps = [CutStep(name: .signals, state: .done), CutStep(name: .refine, state: .done), CutStep(name: .analyze, state: .running), CutStep(name: .plan)]
        #expect(CutLine.all(steps, rendering: false).map(\.state) == [.done, .running, .waiting, .waiting])
        for i in steps.indices { steps[i].state = .done }
        #expect(CutLine.all(steps, rendering: true).last?.state == .running)
    }

    @Test func orderBecomesTheWebsitesWords() {
        var o = CutOrder()
        o.brief = " ตัดสั้น ๆ "; o.length = 30; o.vibe = "teen-fast"
        #expect(o.firstPrompt.hasPrefix("ตัดสั้น ๆ\nแพลตฟอร์ม: TikTok / Reels (อัตราส่วน 9:16)\nสไตล์ที่เลือก: teen-fast"))
        #expect(o.firstPrompt.hasSuffix("ความยาวเป้าหมาย: ประมาณ 30 วินาที"))
        o.mode = .reference
        #expect(!o.firstPrompt.contains("สไตล์ที่เลือก") && o.missing == .reference)
        o.brief = ""
        #expect(o.firstPrompt == "ความยาวเป้าหมาย: ประมาณ 30 วินาที")
    }

    @Test func statusAndPricesAreRead() throws {
        let s: AIStatus = try read(MakeFixtures.status), t = try #require(s.credits?.typical)
        #expect(t.tiers?["balanced"]?.clip == 20 && s.images?.openai == false)
        #expect(CutCost.extra(t.pictures, 3) == 3 && CutCost.extra(t.overlays, 0) == 0 && CutCost.extra(t.overlays, 4) == 8)
    }

    @Test func aMissingKeyIsNotShown() {
        #expect(APIError(status: 503, message: "ยังไม่ได้ตั้งค่า GEMINI_API_KEY").thai == "AI ปิดใช้งานชั่วคราว ลองใหม่ภายหลัง")
        #expect(APIError(status: 404, message: "ไม่พบภาพ").thai == "ไม่พบภาพ")
    }

    @Test func templatesAreRead() throws {
        let t: ShelfTemplate = try read(MakeFixtures.template)
        #expect(t.locked && t.saved && t.cost == 12)
        #expect(t.template.spec.slots.map(\.duration) == [2.5, 4])
        var others: [ShelfTemplate] = []
        for i in 0..<5 { var o = t; o.template.id = "o\(i)"; o.template.cover = "/x.jpg"; others.append(o) }
        let mixed = ShelfTemplate.mixed([t, t] + others).map { $0.template.cover }
        #expect(mixed.count == 7 && mixed[0] != "/x.jpg" && mixed[1] == "/x.jpg" && mixed[4] != "/x.jpg")
    }

    @Test func onlyTheWhiteAroundAPictureIsCutAway() throws {
        // white paper, a dark ring, white inside it
        let c = try #require(CGContext(data: nil, width: 20, height: 20, bitsPerComponent: 8, bytesPerRow: 80, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        for (v, r) in [(1.0, 0), (0.1, 5), (1.0, 8)] { c.setFillColor(CGColor(srgbRed: v, green: v, blue: v, alpha: 1)); c.fill(CGRect(x: r, y: r, width: 20 - 2 * r, height: 20 - 2 * r)) }
        let drawn = try #require(c.makeImage()), out = try #require(PictureWork.cutWhite(drawn))
        let d = try #require(out.dataProvider?.data as Data?), row = out.bytesPerRow
        #expect(d[3] == 0)
        #expect(d[10 * row + 10 * 4 + 3] == 255)
        #expect(d[6 * row + 6 * 4 + 3] == 255)
    }
}
