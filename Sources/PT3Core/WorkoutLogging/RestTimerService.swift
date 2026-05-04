import Foundation

public struct RestTimerInput: Sendable {
    public var exercise: Exercise
    public var setType: SetType
    public var targetRepRange: ClosedRange<Int>
    public var lastRPE: Double?
    public var readinessScore: Double?
    public var isMetabolicBlock: Bool

    public init(
        exercise: Exercise,
        setType: SetType,
        targetRepRange: ClosedRange<Int>,
        lastRPE: Double? = nil,
        readinessScore: Double? = nil,
        isMetabolicBlock: Bool = false
    ) {
        self.exercise = exercise
        self.setType = setType
        self.targetRepRange = targetRepRange
        self.lastRPE = lastRPE
        self.readinessScore = readinessScore
        self.isMetabolicBlock = isMetabolicBlock
    }
}

public struct RestTimerRecommendation: Equatable, Sendable {
    public var seconds: Int
    public var reason: String
    public var hapticCheckpoints: [Int]

    public init(seconds: Int, reason: String, hapticCheckpoints: [Int] = [10, 0]) {
        self.seconds = seconds
        self.reason = reason
        self.hapticCheckpoints = hapticCheckpoints
    }
}

public struct RestTimerConfiguration: Equatable, Sendable {
    public var shoulderIsolationMaxFatigueCost: Int

    public init(shoulderIsolationMaxFatigueCost: Int = 3) {
        self.shoulderIsolationMaxFatigueCost = shoulderIsolationMaxFatigueCost
    }

    public static let standard = RestTimerConfiguration()
}

public struct RestTimerService: Sendable {
    private let configuration: RestTimerConfiguration

    public init(configuration: RestTimerConfiguration = .standard) {
        self.configuration = configuration
    }

    public func recommendation(for input: RestTimerInput) -> RestTimerRecommendation {
        var seconds = baseRestSeconds(exercise: input.exercise, repRange: input.targetRepRange)
        var reasons: [String] = []

        switch input.setType {
        case .warmup:
            seconds = min(seconds, 90)
            reasons.append("warm-up set")
        case .topSet, .failureSet:
            seconds += 45
            reasons.append("zware set")
        case .dropSet, .restPause, .myoRep:
            seconds = min(seconds, 60)
            reasons.append("intensiteitstechniek")
        case .lengthenedPartial:
            seconds = max(seconds, 90)
            reasons.append("lengthened partials vragen controle")
        case .cluster:
            seconds = 30
            reasons.append("cluster protocol")
        case .working, .backOff:
            break
        }

        if let rpe = input.lastRPE, rpe >= 9 {
            seconds += 30
            reasons.append("hoge RPE")
        }
        if let readiness = input.readinessScore, readiness < 55 {
            seconds += input.exercise.fatigueCost >= 6 ? 60 : 30
            reasons.append("lage readiness")
        }
        if input.isMetabolicBlock {
            seconds = min(seconds, 75)
            reasons.append("metabolisch blok")
        }

        seconds = clampToPracticalBounds(seconds, exercise: input.exercise)
        return RestTimerRecommendation(
            seconds: seconds,
            reason: reasons.isEmpty ? "standaard voor oefening en reprange" : reasons.joined(separator: ", "),
            hapticCheckpoints: [10, 0, -30]
        )
    }

    public func baseRestSeconds(exercise: Exercise, repRange: ClosedRange<Int>) -> Int {
        let lowReps = repRange.lowerBound <= 6
        let compound = isCompound(exercise)
        if compound && exercise.fatigueCost >= 7 {
            return lowReps ? 240 : 210
        }
        if compound {
            return lowReps ? 180 : 150
        }
        if exercise.category == .conditioning {
            return 60
        }
        return repRange.upperBound >= 15 ? 75 : 90
    }

    private func isCompound(_ exercise: Exercise) -> Bool {
        if exercise.category == .shoulders && exercise.fatigueCost <= configuration.shoulderIsolationMaxFatigueCost && exercise.primaryMuscles.count <= 1 {
            return false
        }

        return switch exercise.movementPattern {
        case .horizontalPush, .verticalPush, .verticalPull, .horizontalPull, .hinge, .squat, .lunge, .hipThrust, .carry:
            true
        default:
            false
        }
    }

    private func clampToPracticalBounds(_ seconds: Int, exercise: Exercise) -> Int {
        if exercise.fatigueCost >= 7 {
            return min(max(seconds, 180), 300)
        }
        if isCompound(exercise) {
            return min(max(seconds, 120), 240)
        }
        return min(max(seconds, 45), 150)
    }
}
