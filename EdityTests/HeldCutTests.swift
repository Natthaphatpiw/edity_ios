import Foundation
import Testing
@testable import Edity

// the requests lie in the folder of the account that is signed in
extension MediaFolder {
/// A request to the AI that was cut short: what is written down, and that going on never asks (or pays) for a step twice.
@Suite(.serialized) @MainActor
struct HeldCutTests {
    /// Stands in for the server: jobs by id, and every call that was made.
    private final class Server {
        var jobs: [String: String] = [:], calls: [String] = [], bodies: [JSONValue] = [], resume = true
        var posts: Int { calls.count { $0.hasPrefix("POST") } }
        func answer(_ r: URLRequest) -> (status: Int, json: String)? {
            guard let path = r.url?.path(), path.hasPrefix("/v1/ai/") else { return nil }
            if path == "/v1/ai/status" { return (200, #"{"configured":true,"queue":true,"resume":\#(resume)}"#) }
            calls.append("\(r.httpMethod!) \(path)")
            if r.httpMethod == "POST", path == "/v1/ai/jobs" {
                bodies.append((try? JSONDecoder().decode(JSONValue.self, from: r.httpBody ?? Data())) ?? .null)
                let id = "job_\(jobs.count + 1)"
                jobs[id] = #"{"status":"running"}"#
                return (202, #"{"id":"\#(id)","status":"queued"}"#)
            }
            if r.httpMethod == "DELETE" { return (200, "{}") }
            return jobs[String(path.dropFirst("/v1/ai/jobs/".count))].map { (200, $0) } ?? (404, #"{"error":"not found"}"#)
        }
    }
    private func serve(_ test: (Server) async throws -> Void) async throws {
        let s = Server()
        API.stand = { s.answer($0) }
        await AI.shared.load(force: true)
        try await test(s)
        s.resume = false
        API.stand = nil
        await AI.shared.load(force: true)
    }
    private func kept(_ jobs: [String: String], since: Date = .now) -> AIRun.Kept { .init(id: "run_test", projectId: "prj", jobs: jobs, since: since) }
    private func until(_ ready: () -> Bool) async throws { for _ in 0..<100 where !ready() { try await Task.sleep(for: .milliseconds(50)) } }

    @Test func aStepGoesOnAfterTheAppWasClosed() async throws {
        try await serve { s in
            let run = AIRun(kept([:]))
            let first = Task { try await AIStage.run("plan", ["a": 1], in: run) }
            try await until { run.job("plan") != nil }
            // the job is written down before anything is waited for, with its name and its project
            #expect(run.job("plan") == "job_1")
            #expect(s.bodies.first?["step"]?.string == "plan" && s.bodies.first?["projectId"]?.string == "prj")
            run.leaving = true
            first.cancel()
            _ = await first.result
            #expect(!s.calls.contains { $0.hasPrefix("DELETE") })

            s.jobs["job_1"] = #"{"status":"done","result":{"script":7}}"#
            let again = AIRun(try JSONDecoder().decode(AIRun.Kept.self, from: JSONEncoder().encode(run.kept)))
            #expect(try await AIStage.run("plan", ["a": 1], in: again)["script"]?.number == 7)
            #expect(s.posts == 1)
        }
    }

    @Test func stoppingItStopsTheJob() async throws {
        try await serve { s in
            let run = AIRun(kept([:]))
            let t = Task { try await AIStage.run("plan", [:], in: run) }
            try await until { run.job("plan") != nil }
            t.cancel()
            _ = await t.result
            try await until { s.calls.contains("DELETE /v1/ai/jobs/job_1") }
            #expect(s.calls.contains("DELETE /v1/ai/jobs/job_1"))
        }
    }

    @Test func onlyAFailedStepIsDoneAgain() async throws {
        try await serve { s in
            s.jobs["job_1"] = #"{"status":"failed","error":"x"}"#
            let run = AIRun(kept(["plan": "job_1"]))
            let t = Task { try await AIStage.run("plan", [:], in: run) }
            try await until { run.job("plan") == "job_2" }
            s.jobs["job_2"] = #"{"status":"done","result":{"script":1}}"#
            #expect(try await t.value["script"]?.number == 1)
            #expect(s.posts == 1)
        }
    }

    @Test func whatTheServerLetGoOfIsNotBoughtAgainByItself() async throws {
        try await serve { s in
            let run = AIRun(kept(["plan": "job_9", "upload:a": "job_8"]))
            await #expect { try await AIStage.run("plan", [:], in: run) } throws: { $0.api?.expired == true && $0.stopsCut }
            #expect(s.posts == 0)
            // handing a clip over costs nothing: that is simply done again
            let upload = try await AIStage.earlier("upload:a", in: run, free: true)
            #expect(upload == nil)
        }
    }

    @Test func aServerThatCannotResumeIsNotAskedAgain() async throws {
        try await serve { s in
            s.resume = false
            await AI.shared.load(force: true)
            await #expect { try await AIStage.run("plan", [:], in: AIRun(kept(["refine": "job_1"]))) } throws: { $0.api?.offline == true }
            #expect(s.posts == 0)
        }
    }

    @Test func whatIsWrittenDownComesBack() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        var clip = MediaFile(id: "ast_1", url: MediaFile.folder.appending(path: "ast_1.mp4"), kind: .video, name: "รีวิว.mp4")
        (clip.duration, clip.width, clip.height, clip.hasAudio) = (12, 1080, 1920, true)
        var order = CutOrder()
        order.clips = [clip]; order.brief = "ตัดให้กระชับ"; order.tier = .balanced
        let work = CutWork(order)
        let shelf = HeldCuts(folder)
        shelf.save(HeldCut(run: work.run.kept, work: work.kept, job: .revise("ซับใหญ่ขึ้น")), HeldCuts.studio)
        shelf.save(HeldCut(run: kept(["revise": "job_1"]), words: "ซับใหญ่ขึ้น", stopped: .failed("x"), selection: ["c1"], time: 2), "prj")

        // the app was closed
        let next = HeldCuts(folder), h = try #require(next.open(HeldCuts.studio)), k = try #require(h.work)
        #expect(next.states == [HeldCuts.studio: .going, "prj": .failed("x")])
        #expect(h.job == .revise("ซับใหญ่ขึ้น") && h.run.id == work.run.id)
        // the file is found again by its name: the folder of an app moves when the app is updated
        #expect(k.order.clips == [clip] && k.order.brief == order.brief && k.order.tier == .balanced)
        #expect(CutWork(k, run: AIRun(h.run)).project == work.project)
        #expect(next.holds("ast_1") && !next.holds("ast_2"))
        #expect(next.open("prj")?.selection == ["c1"])
        next.drop("prj")
        #expect(HeldCuts(folder).states["prj"] == nil)
    }

    @Test func howItStandsIsSaid() {
        func job(_ id: String, _ step: String, _ status: String) -> AIJob { var j = AIJob(); (j.id, j.step, j.status) = (id, step, status); return j }
        let h = HeldCut(run: kept(["upload:a": "j0", "refine": "j1", "review": "j2"]))
        #expect(h.state == .going)
        #expect(HeldCuts.state(of: h, AIJobList(jobs: [job("j2", "review", "running"), job("j1", "refine", "done")])) == .going)
        #expect(HeldCuts.state(of: h, AIJobList(jobs: [job("j2", "review", "done"), job("j1", "refine", "done")])) == .ready)
        // the hand-off of the clip is gone, which costs nothing; a paid step that is gone ends it
        #expect(HeldCuts.state(of: h, AIJobList(jobs: [job("j2", "review", "done")])) == .expired)
        #expect(HeldCut(run: kept(["plan": "j1"], since: .now.addingTimeInterval(-8 * 86_400))).state == .expired)
        #expect(HeldCut(run: kept(["plan": "j1"]), stopped: .credits).state == .credits)
        #expect(HeldCut(run: kept(["plan": "j1"], since: .now.addingTimeInterval(-8 * 86_400)), job: .render).state == .ready)
        for s in [HeldState.going, .ready, .failed(""), .credits, .expired, .offline] { #expect(s.action != nil) }
        #expect(HeldState.lost.action == nil)
    }

    @Test func everyRequestHasARunOfItsOwn() {
        let work = CutWork(CutOrder()), first = work.run
        var written = 0
        first.changed = { written += 1 }
        first.started("plan", "job_1")
        work.begin()
        #expect(work.run.id != first.id && !work.run.begun)
        work.run.started("plan", "job_2")
        #expect(written == 2)
        first.started("review")
        #expect(written == 2)
    }
}
}
