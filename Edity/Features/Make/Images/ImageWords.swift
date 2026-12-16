import Foundation

/// The image studio's ready-made words, the website's own (`components/studio/AIImageStudio.tsx`).
enum ImageWords {
    struct Starter: Identifiable { let label: String, prompt: String, style: String, aspect: String; var id: String { label } }
    static let starters = [
        Starter(label: "หยดเซรั่มบนกระจก", prompt: "ภาพโคลสอัพหยดเซรั่มใสบนแผ่นกระจกใส แสงแดดธรรมชาติส่องผ่าน มินิมอลโทนอุ่นคลีน", style: "editorial-photo", aspect: "3:4"),
        Starter(label: "กุหลาบกับราสป์เบอร์รี (ไดคัท)", prompt: "ดอกกุหลาบชมพูอ่อนคู่กับผลราสป์เบอร์รีสด มีหยดน้ำเล็กน้อย ถ่ายสตูดิโอคมชัด", style: "product-cutout", aspect: "1:1"),
        Starter(label: "โต๊ะเครื่องแป้งยามเช้า", prompt: "โต๊ะเครื่องแป้งไม้สีอ่อนข้างหน้าต่าง แสงเช้านุ่ม มีกระจกกลมและผ้าขนหนูสีครีม ไม่มีคน", style: "mood-scene", aspect: "9:16"),
        Starter(label: "สติกเกอร์ฟองสบู่", prompt: "ก้อนเมฆสีขาวนุ่ม ๆ คู่กับฟองสบู่ใสและขวดแป้งสีพาสเทล ลายเส้นมินิมอลน่ารัก", style: "cute-sticker", aspect: "1:1"),
    ]
    /// what people ask for most on a product photo or a picture already made
    static let edits = [
        "ตัดพื้นหลังออก ให้เป็นพื้นขาวสะอาด",
        "เปลี่ยนพื้นหลังเป็นโต๊ะหินอ่อนสีขาว แสงธรรมชาติ",
        "ลบตัวหนังสือและของรกรอบ ๆ ออก",
        "ปรับแสงให้สว่างนุ่มขึ้น สีผิวเป็นธรรมชาติ",
    ]
    static let aspects = [("1:1", "1:1 จัตุรัส", "วางกลางจอหรือมุมจอ"), ("3:4", "3:4 แนวตั้ง", "การ์ดแนวตั้ง Lemon8"), ("9:16", "9:16 เต็มจอ", "เต็มจอ TikTok และ Reels"), ("4:3", "4:3 แนวนอน", "ฉากกว้าง บรรยากาศ")]
    /// the styles that come without a background
    static let cutouts: Set = ["product-cutout", "cute-sticker", "3d-clean"]
    static let makers = ["gemini": "Gemini", "openai": "OpenAI", "upload": "รูปของคุณ", "library": "คลังภาพฟรี"]
    static func ratio(_ a: String) -> Double { let p = a.split(separator: ":").compactMap { Double($0) }; return p.count == 2 && p[1] > 0 ? p[0] / p[1] : 1 }
}
