import SwiftUI

/// How hard a password is to guess, by the website's own count, so the same password reads the same in both places.
/// It only advises: the server's rule is the length alone.
enum PasswordStrength: Int {
    case weak = 1, fair, good, strong

    var word: String { switch self { case .weak: "เดาง่าย"; case .fair: "พอใช้"; case .good: "ดี"; case .strong: "แข็งแรง" } }
    var colour: Color { switch self { case .weak: .alert; case .fair: .star; case .good: .sky; case .strong: .good } }

    private static let runs = ["abcdefghijklmnopqrstuvwxyz", "0123456789", "qwertyuiop"].flatMap { [$0, String($0.reversed())] }
        .flatMap { r in let c = Array(r); return (0...(c.count - 4)).map { String(c[$0..<$0 + 4]) } }

    /// nil while nothing is typed
    init?(_ password: String) {
        guard !password.isEmpty else { return nil }
        let length = password.utf16.count
        guard length >= 8 else { self = .weak; return }
        var score = 1 + (length >= 12 ? 1 : 0) + (length >= 16 ? 1 : 0)
        let units = Array(password.utf16)
        let small = units.contains { (97...122).contains($0) }, large = units.contains { (65...90).contains($0) }, digit = units.contains { (48...57).contains($0) }
        let other = units.contains { !(97...122).contains($0) && !(65...90).contains($0) && !(48...57).contains($0) }
        let kinds = [small, large, digit, other].count { $0 }
        score += kinds == 4 ? 2 : kinds == 3 ? 1 : 0
        if Set(password.unicodeScalars).count <= 2 { score -= 2 }
        let low = password.lowercased()
        if Self.runs.contains(where: low.contains) { score -= 1 }
        self = score >= 4 ? .strong : score == 3 ? .good : score == 2 ? .fair : .weak
    }
}

/// four bars under a new password, and the word for them
struct PasswordMeter: View {
    let password: String
    var body: some View {
        if let s = PasswordStrength(password) {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) { ForEach(1..<5) { i in Capsule().fill(i <= s.rawValue ? s.colour : .n200).frame(height: 4) } }.animation(.move, value: s)
                Text("ความแข็งแรงของรหัสผ่าน: \(Text(s.word).font(.app(.small, .medium)).foregroundStyle(.ink))").font(.app(.small)).foregroundStyle(.ink2)
            }
            .accessibilityElement(children: .combine)
        }
    }
}
