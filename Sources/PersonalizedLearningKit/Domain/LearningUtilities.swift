import Foundation

extension Double {
    func plClamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }

    func plClamped01() -> Double {
        plClamped(to: 0...1)
    }

    func plClampedScore() -> Double {
        plClamped(to: 0...100)
    }
}

extension Collection where Element == Double {
    var plAverage: Double {
        guard !isEmpty else { return 0 }
        return reduce(0, +) / Double(count)
    }
}

extension Array where Element: Hashable {
    func plUniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
