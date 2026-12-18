import Foundation
import CryptoKit
import Observation

/// Editor projects kept on this phone. The media of a project are files in `MediaFile.folder`, found by asset id:
/// `url` in the JSON stays empty for them, so the same JSON opens on the web and in the Android app.
@MainActor @Observable
final class Projects {
    // Never associate pre-upgrade unscoped files with an arbitrary next login.
    // Old editor instances keep their own store for delayed saves and covers.
    static private(set) var shared = Projects(key: "guest")

    static func key(for owner: String?) -> String {
        guard let owner else { return "guest" }
        return SHA256.hash(data: Data(owner.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    static func select(_ owner: String?) {
        let next = key(for: owner)
        guard next != shared.key else { return }
        MediaFile.select(next)
        shared = Projects(key: next)
    }

    let key: String

    struct Card: Codable, Identifiable, Hashable { let id: String; var name: String; var changed: Date; var duration: Double; var cover: Data? }

    private(set) var cards: [Card] = []
    private let folder: URL
    /// what น้อง Edity has not finished, kept beside them
    let held: HeldCuts
    private var index: URL { folder.appending(path: "index.json") }

    private init(key: String) {
        self.key = key
        folder = URL.applicationSupportDirectory.appending(path: "drafts/\(key)/projects")
        held = HeldCuts(URL.applicationSupportDirectory.appending(path: "drafts/\(key)/held"))
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        cards = (try? JSONDecoder().decode([Card].self, from: Data(contentsOf: index))) ?? []
    }

    private func valid(_ id: String) -> Bool {
        !id.isEmpty && id != "index" && !id.contains("/") && !id.contains("\\") && !id.contains("\0")
    }

    var last: Card? { cards.max { $0.changed < $1.changed } }

    func open(_ id: String) -> Project? { guard valid(id) else { return nil }; return (try? Data(contentsOf: folder.appending(path: "\(id).json"))).flatMap { try? JSONDecoder().decode(Project.self, from: $0) } }

    func save(_ p: Project, cover: Data? = nil) {
        guard valid(p.id) else { return }
        do {
            let data = try JSONEncoder().encode(p)
            try data.write(to: folder.appending(path: "\(p.id).json"), options: [.atomic, .completeFileProtection])
        } catch {
            Toast.show("บันทึกร่างไม่สำเร็จ ตรวจพื้นที่ว่างในเครื่องแล้วลองอีกครั้ง", .bad)
            return
        }
        let old = cards.first { $0.id == p.id }
        cards.removeAll { $0.id == p.id }
        cards.insert(Card(id: p.id, name: p.name, changed: .now, duration: p.clips.map { $0.start + $0.duration }.max() ?? 0, cover: cover ?? old?.cover), at: 0)
        writeIndex()
    }

    /// removes the project, and every file no other project uses
    func delete(_ id: String) {
        guard self === Self.shared, valid(id) else { return }
        let mine = Set(open(id)?.assets.map(\.id) ?? [])
        cards.removeAll { $0.id == id }
        held.discard(id)
        ToolShelf.discard(PictureMaker.slot(id))
        try? FileManager.default.removeItem(at: folder.appending(path: "\(id).json"))
        writeIndex()
        let others = Set(cards.flatMap { open($0.id)?.assets.map(\.id) ?? [] })
        for a in mine.subtracting(others) where !held.holds(a) { if let f = Self.file(a) { try? FileManager.default.removeItem(at: f) } }
    }

    private func writeIndex() {
        do { try JSONEncoder().encode(cards).write(to: index, options: [.atomic, .completeFileProtection]) }
        catch { Toast.show("อัปเดตรายการร่างไม่ได้ ตรวจพื้นที่ว่างในเครื่อง", .bad) }
    }

    /// the file behind an asset id, whatever its extension
    nonisolated static func file(_ assetId: String) -> URL? {
        (try? FileManager.default.contentsOfDirectory(at: MediaFile.folder, includingPropertiesForKeys: nil))?.first { $0.deletingPathExtension().lastPathComponent == assetId }
    }
}
