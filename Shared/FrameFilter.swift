import Foundation
import CoreGraphics

struct TextLine {
    let text: String
    let confidence: Double
    let bounds: CGRect // Vision coordinates: normalized, bottom-left origin.
}

enum FrameFilter {
    // Conservative, English-language App Library alphabetical list heuristic.
    // This does not prove that a frame belongs to App Library.
    static func extract(_ lines: [TextLine]) -> [TextLine] {
        let normalized = lines.map { line in
            TextLine(text: NameNormalizer.clean(line.text), confidence: line.confidence, bounds: line.bounds)
        }
        // Search field/header at the top, or visible A-Z index on the right.
        let hasHeader = normalized.contains {
            $0.bounds.midY > 0.77 && NameNormalizer.key($0.text) == "app library"
        }
        let alphabet = Set("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        let rightLetters = normalized.filter {
            $0.bounds.minX > 0.87 && $0.bounds.width < 0.13
        }.flatMap { line in
            line.text.uppercased().filter { alphabet.contains($0) }
        }
        let hasIndex = Set(rightLetters).count >= 4

        guard hasHeader || hasIndex else { return [] }

        let rows = normalized.filter { line in
            let b = line.bounds
            let s = line.text
            let key = NameNormalizer.key(s)
            return b.minX >= 0.065 && b.minX <= 0.36 &&
                b.maxX < 0.93 && b.midY > 0.075 && b.midY < 0.85 &&
                b.height >= 0.010 && b.height <= 0.072 &&
                (s.count >= 2 || AppCatalog.topic(for: s) != nil) && s.count <= 48 &&
                line.confidence >= 0.32 &&
                s.contains(where: { $0.isLetter }) &&
                !["app library", "search", "cancel", "done", "recently added", "suggestions"].contains(key) &&
                !s.contains("@") && !s.contains("://")
        }
        guard rows.count >= 3 else { return [] }

        // Real app labels share a left edge beside the icons. Keep the dominant cluster.
        let anchor = rows.max { a, b in
            rows.filter { abs($0.bounds.minX - a.bounds.minX) < 0.035 }.count <
            rows.filter { abs($0.bounds.minX - b.bounds.minX) < 0.035 }.count
        }!
        let aligned = rows.filter { abs($0.bounds.minX - anchor.bounds.minX) < 0.035 }
            .sorted { $0.bounds.midY > $1.bounds.midY }
        guard aligned.count >= 3 else { return [] }
        // Reject horizontal grids and text blocks whose rows overlap.
        let separations = zip(aligned, aligned.dropFirst()).map { $0.0.bounds.midY - $0.1.bounds.midY }
        guard separations.filter({ $0 > 0.032 && $0 < 0.15 }).count >= 2 else { return [] }
        return aligned
    }
}
