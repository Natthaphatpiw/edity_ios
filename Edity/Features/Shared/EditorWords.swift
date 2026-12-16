import Foundation

/// A request on its way into the editor's chat with Edity: the comments of a client, to be worked through. The editor takes it once when it opens.
@MainActor enum EditorWords {
    private static var waiting: String?
    static func give(_ text: String) { waiting = text }
    static func take() -> String? { defer { waiting = nil }; return waiting }
}
