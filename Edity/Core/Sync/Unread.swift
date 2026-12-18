import Foundation

/// What a newer Edity wrote into a project and this app does not know. It is kept, and goes back where it was with every save:
/// a project that passes through this phone must not lose anything on the way.
indirect enum Unread {
    /// a field the app has never heard of, as it came
    case whole(Any)
    case fields([String: Unread])
    /// rows of a list, told apart by their id
    case rows([String: Unread])

    /// nil when the app knows everything in it, as it nearly always does
    static func parts(of raw: Data) -> Unread? {
        guard let all = try? JSONSerialization.jsonObject(with: raw), let p = try? JSONDecoder().decode(Project.self, from: raw), let read = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(p)) else { return nil }
        return rest(all, read)
    }

    private static func rest(_ all: Any, _ read: Any) -> Unread? {
        if let all = all as? [String: Any], let read = read as? [String: Any] {
            var out: [String: Unread] = [:]
            for (k, v) in all { if let r = read[k] { out[k] = rest(v, r) } else if !(v is NSNull) { out[k] = .whole(v) } }
            return out.isEmpty ? nil : .fields(out)
        }
        guard let all = named(all), let read = named(read) else { return nil }
        let out = all.compactMapValues { row in (row["id"] as? String).flatMap { read[$0] }.flatMap { rest(row, $0) } }
        return out.isEmpty ? nil : .rows(out)
    }
    private static func named(_ list: Any) -> [String: [String: Any]]? {
        guard let rows = list as? [[String: Any]] else { return nil }
        return Dictionary(rows.compactMap { r in (r["id"] as? String).map { ($0, r) } }) { a, _ in a }
    }

    func put(into json: Data) -> Data? {
        (try? JSONSerialization.jsonObject(with: json)).flatMap { try? JSONSerialization.data(withJSONObject: put(into: $0)) }
    }
    /// what was taken away here since stays away
    private func put(into mine: Any) -> Any {
        switch self {
        case .whole(let v): return v
        case .fields(let parts):
            guard var o = mine as? [String: Any] else { return mine }
            for (k, part) in parts { if let has = o[k] { o[k] = part.put(into: has) } else if case .whole(let v) = part { o[k] = v } }
            return o
        case .rows(let parts):
            guard let rows = mine as? [[String: Any]] else { return mine }
            return rows.map { r in (r["id"] as? String).flatMap { parts[$0] }.map { $0.put(into: r) } ?? r }
        }
    }
}
