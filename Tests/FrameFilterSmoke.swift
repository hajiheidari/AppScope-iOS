import Foundation
import CoreGraphics

@main
struct FrameFilterSmoke {
    static func main() {
        func line(_ name: String, x: CGFloat = 0.19, y: CGFloat, w: CGFloat = 0.3) -> TextLine {
            TextLine(text: name, confidence: 0.9, bounds: CGRect(x: x, y: y, width: w, height: 0.025))
        }
        let rows = [
            line("App Library", x: 0.15, y: 0.91),
            line("Canva", y: 0.75), line("ChatGPT", y: 0.67),
            line("Lightroom", y: 0.59), line("Remini", y: 0.51),
            line("App Library", x: 0.03, y: 0.41), line("private@example.com", y: 0.33)
        ]
        let found = Set(FrameFilter.extract(rows).map(\.text))
        precondition(found == Set(["Canva", "ChatGPT", "Lightroom", "Remini"]), "Unexpected rows: \(found)")
        precondition(FrameFilter.extract(Array(rows.dropFirst())).isEmpty, "No list header/index should reject frame")
        precondition(AppCatalog.topic(for: "lightroom")?.title == "Photo editing")
        precondition(AppCatalog.topic(for: "remíni")?.tags.contains("AI tools") == true)
        precondition(AppCatalog.topic(for: "unlisted_example") == nil)
        precondition(NameNormalizer.key("  CHATGPT  ") == "chatgpt")
        print("PASS: synthetic frame filtering and catalog lookup. Real-device OCR still required.")
    }
}
