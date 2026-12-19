import SwiftUI
import Testing
import UIKit
@testable import Edity

/// The six digits from the email are handed over once, however fast they arrive.
@MainActor @Suite(.serialized) struct CodeFormTests {
    private final class Got { var codes: [String] = [] }
    /// what the sign-in sheet does with a wrong code: the server answers a little later, the boxes are emptied
    private struct Form: View {
        let got: Got
        @State private var code = ""
        @State private var problem: String?
        var body: some View { CodeBoxes(code: $code, problem: $problem) { digits in got.codes.append(digits); Task { await Task.yield(); problem = "no"; code = "" } } }
    }

    @Test(.timeLimit(.minutes(5))) func everyFullCodeIsSent() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let got = Got(), window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Form(got: got))
        window.makeKeyAndVisible()
        defer { window.isHidden = true }
        try await Task.sleep(for: .milliseconds(800))
        let field = try #require(Self.field(in: window))
        field.becomeFirstResponder()

        var missed: [String] = []
        for n in 0..<200 {
            let code = String(format: "%06d", (n * 7919 + 101_010) % 1_000_000)
            got.codes = []
            switch n % 4 {
            // one key after another, with no time, a frame and a few frames between them
            case 0: for d in code { field.insertText(String(d)) }
            case 1: for d in code { field.insertText(String(d)); try await Task.sleep(for: .milliseconds(6)) }
            case 2: for d in code { field.insertText(String(d)); try await Task.sleep(for: .milliseconds(17)) }
            // a paste, or the keyboard's suggestion
            default: field.insertText(code)
            }
            for _ in 0..<60 where got.codes.isEmpty || field.text != "" { try await Task.sleep(for: .milliseconds(25)) }
            if got.codes != [code] || field.text != "" { missed.append("\(n % 4): \(code) sent \(got.codes) left \(field.text ?? "")"); field.text = ""; field.sendActions(for: .editingChanged); try await Task.sleep(for: .milliseconds(100)) }
        }
        #expect(missed.isEmpty, "\(missed.count) of 200: \(missed.prefix(12))")
    }

    private static func field(in view: UIView) -> UITextField? {
        if let f = view as? UITextField { return f }
        for v in view.subviews { if let f = field(in: v) { return f } }
        return nil
    }
}
