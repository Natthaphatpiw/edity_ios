import Foundation
import Testing
@testable import Edity

// inside the other suite: both answer in the server's place, so they must not run at the same time
extension MediaFolder.HeldCutTests {
/// The smaller AI tools after the app was closed: a request goes on under its own run, and nothing is asked (or paid) for twice.
@Suite(.serialized) @MainActor
struct Tools {
    /// Stands in for the server: each step of a run is done once and its answer is kept.
    private final class Server {
        var done: [String: String] = [:], runs: [String] = [], gone: [String] = [], status = 200, jobs: [String: String] = [:], resume = true
        /// answers that really were made
        var made = 0
        func answer(_ r: URLRequest) -> (status: Int, json: String)? {
            guard let path = r.url?.path(), path.hasPrefix("/v1/ai") else { return nil }
            if path == "/v1/ai/status" { return (200, #"{"configured":true,"queue":false,"resume":\#(resume)}"#) }
            if path.hasPrefix("/v1/ai/jobs") {
                if r.httpMethod == "DELETE" { gone.append(String(path.dropFirst("/v1/ai/jobs/".count))); return (200, "{}") }
                if path == "/v1/ai/jobs" { return (200, #"{"jobs":[\#(jobs.map { #"{"id":"\#($0)","status":"\#($1)"}"# }.joined(separator: ","))],"keepDays":7}"#) }
                return (404, #"{"error":"not found"}"#)
            }
            let run = r.value(forHTTPHeaderField: "X-Edity-Run") ?? "", step = r.value(forHTTPHeaderField: "X-Edity-Step") ?? ""
            runs.append(run)
            guard status == 200 else { return (status, #"{"error":"ไม่สำเร็จ","code":"\#(status == 402 ? "credits" : status == 410 ? "expired" : "x")"}"#) }
            if let was = done["\(run)/\(step)"] { return (200, was) }
            made += 1
            done["\(run)/\(step)"] = #"{"n":\#(made)}"#
            return (200, done["\(run)/\(step)"]!)
        }
    }
    private final class Shelf { var got: [Double] = [], hold = false }
    private struct Record: Codable { var run: AIRun.Kept; var ask: String; var stopped: ToolStop? }
    private static let name = "test-tool"

    private func serve(_ test: (Server, Shelf) async throws -> Void) async throws {
        let s = Server()
        API.stand = { s.answer($0) }
        ToolShelf.drop(Self.name)
        await AI.shared.load(force: true)
        try await test(s, Shelf())
        ToolShelf.drop(Self.name)
        s.resume = false
        await AI.shared.load(force: true)
        API.stand = nil
    }
    /// the tool as a fresh start of the app has it
    private func tool(_ shelf: Shelf) -> HeldTool<String> {
        HeldTool(Self.name) { _, run in
            let a = try await AIStage.ask("/v1/ai-tools/hooks", [:], in: run, step: "hooks")
            // the app is closed before the answer is put away
            while shelf.hold { try await Task.sleep(for: .milliseconds(20)) }
            shelf.got.append(a["n"]?.number ?? 0)
        }
    }
    private var record: Record? { ToolShelf.read(Self.name) }
    private func until(_ ready: () -> Bool) async throws { for _ in 0..<100 where !ready() { try await Task.sleep(for: .milliseconds(30)) } }

    @Test func itGoesOnAfterTheAppWasClosed() async throws {
        try await serve { s, shelf in
            shelf.hold = true
            let first = tool(shelf)
            first.begin("ลิปสีชมพู")
            try await until { s.made == 1 }
            // written down with its run, before anything came back
            #expect(record?.ask == "ลิปสีชมพู" && record?.run.id == s.runs.first && record?.run.jobs["hooks"] != nil)
            first.leave()
            #expect(record != nil && !first.busy && s.gone.isEmpty)

            shelf.hold = false
            let next = tool(shelf)
            #expect(next.open(true) && next.resumed && next.recalled == "ลิปสีชมพู")
            try await until { !shelf.got.isEmpty }
            // the same run, the answer that was paid for, once
            #expect(shelf.got == [1] && s.made == 1 && Set(s.runs).count == 1)
            try await until { !next.busy }
            #expect(record == nil && next.stopped == nil)
            #expect(!tool(shelf).open(true))
        }
    }

    @Test func aFailureIsShownOnceAndTriedAgainUnderTheSameRun() async throws {
        try await serve { s, shelf in
            s.status = 502
            let t = tool(shelf)
            t.begin("a")
            try await until { t.stopped != nil }
            #expect(t.stopped == .failed("ไม่สำเร็จ") && record == nil && !t.busy)
            s.status = 200
            t.again()
            try await until { !shelf.got.isEmpty }
            #expect(Set(s.runs).count == 1 && s.made == 1)
        }
    }

    @Test func withoutCreditsItWaitsForThePerson() async throws {
        try await serve { s, shelf in
            s.status = 402
            let t = tool(shelf)
            var dry = 0
            t.dry = { dry += 1 }
            t.begin("a")
            try await until { t.stopped != nil }
            #expect(t.stopped == .credits && dry == 1 && record?.stopped == .credits)
            s.status = 200
            // the app was closed: it is shown, and does not start by itself
            let next = tool(shelf)
            #expect(next.open(true) && next.stopped == .credits && !next.busy && next.recalled == "a")
            #expect(s.runs.count == 1)
            next.again()
            try await until { !shelf.got.isEmpty }
            #expect(Set(s.runs).count == 1)
        }
    }

    @Test func whatExpiredIsBoughtAgainOnlyWhenAsked() async throws {
        try await serve { s, shelf in
            ToolShelf.write(Record(run: .init(id: "run_old", jobs: ["hooks": ""], since: .now.addingTimeInterval(-8 * 86_400)), ask: "a"), Self.name)
            let t = tool(shelf)
            #expect(t.open(true))
            try await until { t.stopped != nil }
            #expect(t.stopped == .expired && s.runs.isEmpty)
            #expect(tool(shelf).open(true) && s.runs.isEmpty)
            t.again()
            try await until { !shelf.got.isEmpty }
            #expect(s.runs.count == 1 && s.runs[0] != "run_old")
        }
    }

    @Test func withoutTheServerItWaitsAndGoesOnByItself() async throws {
        try await serve { s, shelf in
            s.status = 200
            s.resume = false
            await AI.shared.load(force: true)
            ToolShelf.write(Record(run: .init(id: "run_mine", jobs: ["hooks": ""]), ask: "a"), Self.name)
            let t = tool(shelf)
            t.open(true)
            try await until { t.stopped != nil }
            // asking a server that does not know the run would pay for it again
            #expect(t.stopped == .offline && s.runs.isEmpty && record?.stopped == nil && record != nil)
            // trying again without it changes nothing, and still says what it was
            t.again()
            try await until { t.stopped != nil }
            #expect(t.stopped == .offline && t.recalled == "a" && s.runs.isEmpty && record != nil)
            s.resume = true
            await AI.shared.load(force: true)
            let next = tool(shelf)
            next.open(true)
            try await until { !shelf.got.isEmpty }
            #expect(s.runs == ["run_mine"])
        }
    }

    @Test func givingUpStopsTheJob() async throws {
        try await serve { s, shelf in
            shelf.hold = true
            s.jobs = ["job_1": "running", "job_2": "done"]
            let t = tool(shelf)
            t.begin("a")
            try await until { s.made == 1 }
            t.giveUp()
            #expect(record == nil && !t.busy && t.stopped == nil)
            try await until { !s.gone.isEmpty }
            #expect(s.gone == ["job_1"])
        }
    }

    @Test func theSameQuestionGoesOnAndAnotherOneIsNew() async throws {
        try await serve { s, shelf in
            s.status = 502
            let t = tool(shelf)
            t.begin("a")
            try await until { t.stopped != nil }
            t.begin("a")
            try await until { s.runs.count == 2 && t.stopped != nil }
            #expect(s.runs[0] == s.runs[1])
            t.begin("b")
            try await until { s.runs.count == 3 && t.stopped != nil }
            #expect(s.runs[2] != s.runs[0])
        }
    }

    @Test func aServerThatCannotResumeGetsNoStepsAndNothingIsWrittenDown() async throws {
        try await serve { s, shelf in
            s.resume = false
            await AI.shared.load(force: true)
            shelf.hold = true
            let t = tool(shelf)
            t.begin("a")
            try await until { s.made == 1 }
            #expect(record == nil)
            #expect(s.done.keys.allSatisfy { $0.hasSuffix("/") })
            shelf.hold = false
            try await until { !shelf.got.isEmpty }
            #expect(shelf.got == [1])
        }
    }

    @Test func aFailureThereCanBeTriedAgainToo() async throws {
        try await serve { s, shelf in
            (s.resume, s.status) = (false, 502)
            await AI.shared.load(force: true)
            let t = tool(shelf)
            t.begin("a")
            try await until { t.stopped != nil }
            #expect(t.stopped == .failed("ไม่สำเร็จ"))
            s.status = 200
            t.again()
            try await until { !shelf.got.isEmpty }
            #expect(shelf.got == [1])
        }
    }

    @Test func whyItStopped() {
        #expect(ToolStop(APIError(status: 410, message: "x", code: "expired")) == .expired)
        #expect(ToolStop(APIError(status: 402, message: "x", code: "credits")) == .credits)
        #expect(ToolStop(APIError(status: 401, message: "x")) == .signIn && ToolStop(APIError(status: 0, message: "x")) == .offline)
        #expect(ToolStop(APIError(status: 502, message: "วาดไม่ได้")) == .failed("วาดไม่ได้"))
        #expect(ToolStop.offline.waits && ToolStop.signIn.waits && !ToolStop.credits.waits && !ToolStop.expired.waits)
    }
}
}
