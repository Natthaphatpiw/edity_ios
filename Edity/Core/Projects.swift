import Foundation
import Observation

/// Editor projects kept on this phone. The media of a project are files in `MediaFile.folder`, found by asset id:
/// `url` in the JSON stays empty for them, so the same JSON opens on the web and in the Android app.
@MainActor @Observable
final class Projects {
    static let shared = Projects()

    struct Card: Codable, Identifiable, Hashable { let id: String; var name: String; var changed: Date; var duration: Double; var cover: Data? }

    private(set) var cards: [Card] = []
    private let folder: URL = { let u = URL.applicationSupportDirectory.appending(path: "projects"); try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true); return u }()
    private var index: URL { folder.appending(path: "index.json") }

    init() { cards = (try? JSONDecoder().decode([Card].self, from: Data(contentsOf: index))) ?? [] }

    var last: Card? { cards.max { $0.changed < $1.changed } }

    func open(_ id: String) -> Project? { (try? Data(contentsOf: folder.appending(path: "\(id).json"))).flatMap { try? JSONDecoder().decode(Project.self, from: $0) } }

    func save(_ p: Project, cover: Data? = nil) {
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
        let mine = Set(open(id)?.assets.map(\.id) ?? [])
        cards.removeAll { $0.id == id }
        try? FileManager.default.removeItem(at: folder.appending(path: "\(id).json"))
        writeIndex()
        let others = Set(cards.flatMap { open($0.id)?.assets.map(\.id) ?? [] })
        for a in mine.subtracting(others) { if let f = Self.file(a) { try? FileManager.default.removeItem(at: f) } }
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
