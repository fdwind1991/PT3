import Foundation
import PT3Core

public typealias MuscleId = EntityID

extension Double {
    func hsClamped(to range: ClosedRange<Double>) -> Double {
        min(max(self, range.lowerBound), range.upperBound)
    }

    func hsClamped01() -> Double {
        hsClamped(to: 0...1)
    }

    func hsClampedScore() -> Double {
        hsClamped(to: 0...100)
    }
}

extension Array where Element: Hashable {
    func hsUniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension Collection where Element == Double {
    var hsAverage: Double? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / Double(count)
    }
}
