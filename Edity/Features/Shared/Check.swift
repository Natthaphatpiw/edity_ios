import Foundation

/// The rules a typed value has to meet, and the sentence under the field when it does not. An empty field is never wrong here:
/// whether it has to be filled in is for the form to say.
enum Check {
    static func tidy(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
    static func email(_ s: String) -> Bool { tidy(s).wholeMatch(of: /[^\s@]+@[^\s@]+\.[^\s@]{2,}/) != nil }

    static func emailProblem(_ s: String) -> String? { tidy(s).isEmpty || email(s) ? nil : "อีเมลยังไม่ครบ เช่น name@gmail.com" }
    /// a Thai number has 9 or 10 digits, one with its country up to 15
    static func phoneProblem(_ s: String) -> String? { let n = s.filter(\.isNumber).count; return n == 0 || (9...15).contains(n) ? nil : "เบอร์โทรยังไม่ครบ ใส่เลข 9 ถึง 10 หลัก" }
    /// with or without its https://, which is put in front when it is sent
    static func linkProblem(_ s: String) -> String? { let t = tidy(s); return t.isEmpty || t.wholeMatch(of: /(?:https?:\/\/)?[^\s<>"'\/:@]+\.[^\s<>"'\/:@]{2,}(?:[:\/?#][^\s<>"']*)?/) != nil ? nil : "ลิงก์นี้ยังไม่ครบ คัดลอกมาวางทั้งลิงก์" }
    /// the server's own rule for the name in a profile's address
    static func handleProblem(_ s: String) -> String? { s.isEmpty || s.wholeMatch(of: /[a-z0-9][a-z0-9._]{2,23}/) != nil ? nil : "ใช้ได้เฉพาะ a-z ตัวเลข จุด และขีดล่าง ยาว 3 ถึง 24 ตัว" }
    /// the website's words for a text that has to be longer
    static func tooShort(_ s: String, _ least: Int) -> String? {
        let n = s.trimmingCharacters(in: .whitespacesAndNewlines).length
        return n >= least ? nil : n == 0 ? "เขียนอย่างน้อย \(least) ตัวอักษร" : "สั้นไป เขียนอีก \(least - n) ตัวอักษร"
    }
    static func short(_ s: String, _ least: Int, _ say: String) -> String? { s.trimmingCharacters(in: .whitespacesAndNewlines).length < least ? say : nil }
}
