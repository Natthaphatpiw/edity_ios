import Foundation

// Forgiving decoding: the server may add fields and values at any time, and an old app must keep working.

/// A value list from the server. Known values are static members; an unknown one stays as its text.
protocol LooseText: RawRepresentable, Codable, Hashable, Sendable, Identifiable, ExpressibleByStringLiteral, CustomStringConvertible where RawValue == String {
    init(rawValue: String)
}

extension LooseText {
    init(stringLiteral value: String) { self.init(rawValue: value) }
    var description: String { rawValue }
    var id: String { rawValue }
}

extension KeyedDecodingContainer {
    @_disfavoredOverload func loose<T: Decodable>(_ key: Key) -> T? { (try? decodeIfPresent(T.self, forKey: key)) ?? nil }

    /// a list keeps the rows it can read
    func loose<T: Decodable>(_ key: Key) -> [T]? {
        guard let rows = (try? decodeIfPresent([Lossy<T>].self, forKey: key)) ?? nil else { return nil }
        return rows.compactMap(\.value)
    }
}

private struct Lossy<T: Decodable>: Decodable {
    let value: T?
    init(from decoder: Decoder) throws { value = try? decoder.singleValueContainer().decode(T.self) }
}

/// Any JSON, for the parts the app only carries around.
enum JSONValue: Codable, Hashable, Sendable {
    case null, bool(Bool), number(Double), string(String), list([JSONValue]), object([String: JSONValue])

    init(from decoder: Decoder) throws {
        let c = try decoder.singleValueContainer()
        if c.decodeNil() { self = .null }
        else if let v = try? c.decode(Bool.self) { self = .bool(v) }
        else if let v = try? c.decode(Double.self) { self = .number(v) }
        else if let v = try? c.decode(String.self) { self = .string(v) }
        else if let v = try? c.decode([JSONValue].self) { self = .list(v) }
        else { self = .object(try c.decode([String: JSONValue].self)) }
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.singleValueContainer()
        switch self {
        case .null: try c.encodeNil()
        case .bool(let v): try c.encode(v)
        case .number(let v): try c.encode(v)
        case .string(let v): try c.encode(v)
        case .list(let v): try c.encode(v)
        case .object(let v): try c.encode(v)
        }
    }

    var string: String? { if case .string(let v) = self { v } else { nil } }
    var number: Double? { if case .number(let v) = self { v } else { nil } }
    var bool: Bool? { if case .bool(let v) = self { v } else { nil } }
    var list: [JSONValue]? { if case .list(let v) = self { v } else { nil } }
    var object: [String: JSONValue]? { if case .object(let v) = self { v } else { nil } }
    subscript(key: String) -> JSONValue? { object?[key] }

    /// the same JSON read as a type of ours, and back
    func decoded<T: Decodable>(_ type: T.Type = T.self) -> T? { (try? JSONEncoder().encode(self)).flatMap { try? JSONDecoder().decode(T.self, from: $0) } }
    init?<T: Encodable>(encoding value: T) {
        guard let d = try? JSONEncoder().encode(value), let v = try? JSONDecoder().decode(JSONValue.self, from: d) else { return nil }
        self = v
    }
}

extension JSONValue: ExpressibleByStringLiteral, ExpressibleByBooleanLiteral, ExpressibleByFloatLiteral, ExpressibleByIntegerLiteral, ExpressibleByArrayLiteral, ExpressibleByDictionaryLiteral, ExpressibleByNilLiteral {
    init(stringLiteral v: String) { self = .string(v) }
    init(booleanLiteral v: Bool) { self = .bool(v) }
    init(floatLiteral v: Double) { self = .number(v) }
    init(integerLiteral v: Int) { self = .number(Double(v)) }
    init(arrayLiteral v: JSONValue...) { self = .list(v) }
    init(dictionaryLiteral v: (String, JSONValue)...) { self = .object(Dictionary(v) { $1 }) }
    init(nilLiteral: ()) { self = .null }
}

/// Words for the keys the server sends, in the website's order.
struct LabelMap: Sendable {
    struct Item: Identifiable, Hashable, Sendable { let id: String; let label: String }
    let items: [Item]
    private let byKey: [String: String]

    init(_ rows: [(String, String)]) {
        items = rows.map { Item(id: $0.0, label: $0.1) }
        byKey = Dictionary(rows) { a, _ in a }
    }

    subscript(key: String) -> String { byKey[key] ?? key }
    subscript(key: some LooseText) -> String { byKey[key.rawValue] ?? key.rawValue }
    func has(_ key: String) -> Bool { byKey[key] != nil }
}

/// The lists of the API answer `{ items, nextCursor, total }`: one page, where the next one starts (nil on the last)
/// and how many rows there are in all. Read them with `Pages`.
struct Paged<T: Decodable & Sendable>: Decodable, Sendable {
    var items: [T] = []
    var nextCursor: String?
    var total: Double = 0
    enum CodingKeys: CodingKey { case items, nextCursor, total }
    init(_ items: [T], _ page: PageInfo? = nil) { self.items = items; nextCursor = page?.nextCursor; total = page?.total ?? Double(items.count) }
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        items = c.loose(.items) ?? []
        nextCursor = c.loose(.nextCursor)
        total = c.loose(.total) ?? Double(items.count)
    }
}
