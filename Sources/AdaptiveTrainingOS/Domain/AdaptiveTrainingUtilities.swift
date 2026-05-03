import Foundation

extension Double {
    func adaptiveClamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }

    func adaptiveClamped01() -> Double {
        adaptiveClamped(to: 0...1)
    }

    func adaptiveClampedScore() -> Double {
        adaptiveClamped(to: 0...100)
    }
}

extension Collection where Element == Double {
    var adaptiveAverage: Double? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / Double(count)
    }
}

extension Array where Element: Hashable {
    func adaptiveUniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

