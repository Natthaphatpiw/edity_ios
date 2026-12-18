import Foundation
import Testing
@testable import Edity

/// Tests that need the media folder to stay where it is: it belongs to the account that is signed in, and there is one
/// for the whole app, like the projects and the AI requests beside it. One of these at a time, or an account changes in the
/// middle of somebody else's export. Everything that reads or writes there belongs in here.
@Suite(.serialized) struct MediaFolder {}

extension MediaFolder {
struct AccountDraftTests {
    @MainActor @Test func separateAccountsAndGuest() throws {
        let a = UUID().uuidString, b = UUID().uuidString
        let id = "project-" + UUID().uuidString, asset = "asset-" + UUID().uuidString
        let prior = Session.shared.user?.id
        defer {
            Projects.select(prior)
            for who in [a,b] {
                let path = URL.applicationSupportDirectory.appending(path: "drafts/\(Projects.key(for: who))")
                try? FileManager.default.removeItem(at: path)
            }
        }
        Projects.select(a)
        let first = Projects.shared
        first.save(Project(id: id, name: "ร่าง A"), cover: Data([1]))
        try Data([1]).write(to: MediaFile.folder.appending(path: "\(asset).jpg"))
        Projects.select(nil)
        #expect(Projects.shared.open(id) == nil)
        #expect(Projects.file(asset) == nil)
        Projects.select(b)
        #expect(Projects.shared.last == nil)
        #expect(Projects.shared.open(id) == nil)
        #expect(Projects.file(asset) == nil)
        Projects.shared.save(Project(id: id, name: "ร่าง B"), cover: Data([2]))
        try Data([2]).write(to: MediaFile.folder.appending(path: "\(asset).jpg"))
        first.save(Project(id: id, name: "A ล่าสุด"))
        #expect(Projects.shared.open(id)?.name == "ร่าง B")
        #expect(Projects.shared.last?.cover == Data([2]))
        #expect(try Data(contentsOf: #require(Projects.file(asset))) == Data([2]))
        Projects.shared.delete(id)
        Projects.select(a)
        #expect(Projects.shared.open(id)?.name == "A ล่าสุด")
        #expect(Projects.shared.last?.cover == Data([1]))
        #expect(try Data(contentsOf: #require(Projects.file(asset))) == Data([1]))
        #expect(Projects.shared.open("../index") == nil)
    }
}
}
