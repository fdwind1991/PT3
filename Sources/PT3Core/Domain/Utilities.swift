import Foundation

extension Double {
    func clamped01() -> Double {
        min(max(self, 0), 1)
    }

    func clampedScore() -> Double {
        min(max(self, 0), 100)
    }
}

extension String {
    var pt3Slug: String {
        lowercased()
            .replacingOccurrences(of: "&", with: " and ")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }
}

extension Array where Element: Hashable {
    func uniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
