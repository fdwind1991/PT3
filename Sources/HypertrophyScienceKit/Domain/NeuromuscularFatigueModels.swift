import Foundation
import PT3Core

public enum FatigueTrendSignal: String, Codable, CaseIterable, Sendable {
    case favorable
    case neutral
    case mildlyNegative
    case negative
    case severelyNegative

    public var penaltyScore: Double {
        switch self {
        case .favorable: return 0
        case .neutral: return 8
        case .mildlyNegative: return 28
        case .negative: return 55
        case .severelyNegative: return 80
        }
    }

    public var isMeaningfullyNegative: Bool {
        self == .negative || self == .severelyNegative
    }
}

public enum NeuromuscularFatigueClassification: String, Codable, CaseIterable, Sendable {
    case low
    case normal
    case elevated
    case high
    case excessive
}

public enum NeuromuscularFatigueAction: String, Codable, CaseIterable, Sendable {
    case noChange
    case extendRest
    case reduceFailureExposure
    case reduceAxialLoading
    case replaceHighNeuralDemandExercise
    case reduceVolume
    case deload
}

public struct NeuromuscularFatigueProfile: Codable, Equatable, Sendable {
    public var date: Date
    public var globalNeuromuscularFatigueScore: Double
    public var centralFatigueProxyScore: Double
    public var peripheralFatigueScore: Double
    public var systemicFatigueScore: Double
    public var axialFatigueScore: Double
    public var lumbarFatigueScore: Double
    public var psychologicalStrainScore: Double
    public var highLoadExposureScore: Double
    public var failureExposureScore: Double
    public var sessionDensityScore: Double
    public var confidence: Double
    public var explanation: String
    public var detectedSignals: [String]

    public init(
        date: Date = Date(),
        globalNeuromuscularFatigueScore: Double,
        centralFatigueProxyScore: Double,
        peripheralFatigueScore: Double,
        systemicFatigueScore: Double,
        axialFatigueScore: Double,
        lumbarFatigueScore: Double,
        psychologicalStrainScore: Double,
        highLoadExposureScore: Double,
        failureExposureScore: Double,
        sessionDensityScore: Double,
        confidence: Double,
        explanation: String,
        detectedSignals: [String]
    ) {
        self.date = date
        self.globalNeuromuscularFatigueScore = globalNeuromuscularFatigueScore.hsClampedScore()
        self.centralFatigueProxyScore = centralFatigueProxyScore.hsClampedScore()
        self.peripheralFatigueScore = peripheralFatigueScore.hsClampedScore()
        self.systemicFatigueScore = systemicFatigueScore.hsClampedScore()
        self.axialFatigueScore = axialFatigueScore.hsClampedScore()
        self.lumbarFatigueScore = lumbarFatigueScore.hsClampedScore()
        self.psychologicalStrainScore = psychologicalStrainScore.hsClampedScore()
        self.highLoadExposureScore = highLoadExposureScore.hsClampedScore()
        self.failureExposureScore = failureExposureScore.hsClampedScore()
        self.sessionDensityScore = sessionDensityScore.hsClampedScore()
        self.confidence = confidence.hsClamped01()
        self.explanation = explanation
        self.detectedSignals = detectedSignals.hsUniquedPreservingOrder()
    }
}

public struct ExerciseNeuralDemandProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID { exerciseId }
    public var exerciseId: EntityID
    public var neuralDemand: Double
    public var skillDemand: Double
    public var coordinationDemand: Double
    public var axialDemand: Double
    public var bracingDemand: Double
    public var highLoadSuitability: Double
    public var failureRiskMultiplier: Double
    public var systemicCostMultiplier: Double

    public init(
        exerciseId: EntityID,
        neuralDemand: Double,
        skillDemand: Double,
        coordinationDemand: Double,
        axialDemand: Double,
        bracingDemand: Double,
        highLoadSuitability: Double,
        failureRiskMultiplier: Double,
        systemicCostMultiplier: Double
    ) {
        self.exerciseId = exerciseId
        self.neuralDemand = neuralDemand.hsClamped(to: 0...10)
        self.skillDemand = skillDemand.hsClamped(to: 0...10)
        self.coordinationDemand = coordinationDemand.hsClamped(to: 0...10)
        self.axialDemand = axialDemand.hsClamped(to: 0...10)
        self.bracingDemand = bracingDemand.hsClamped(to: 0...10)
        self.highLoadSuitability = highLoadSuitability.hsClamped(to: 0...10)
        self.failureRiskMultiplier = failureRiskMultiplier.hsClamped(to: 0...3)
        self.systemicCostMultiplier = systemicCostMultiplier.hsClamped(to: 0...3)
    }
}

public struct NeuromuscularFatigueInput: Codable, Equatable, Sendable {
    public var date: Date
    public var completedWorkoutsLast7Days: Int
    public var completedWorkoutsLast14Days: Int
    public var highLoadSetsLast7Days: Int
    public var compoundSetsLast7Days: Int
    public var setsToFailureLast7Days: Int
    public var axialLoadedSetsLast7Days: Int
    public var heavyHingeSetsLast7Days: Int
    public var heavySquatSetsLast7Days: Int
    public var sessionRPEAverage: Double?
    public var sleepTrend: FatigueTrendSignal
    public var hrvTrend: FatigueTrendSignal
    public var restingHeartRateTrend: FatigueTrendSignal
    public var subjectiveReadiness: Double?
    public var motivationScore: Double?
    public var performanceDropsAcrossMuscles: [MuscleId: Double]
    public var sorenessByMuscle: [MuscleId: Double]
    public var painScores: [String: Double]

    public init(
        date: Date = Date(),
        completedWorkoutsLast7Days: Int,
        completedWorkoutsLast14Days: Int,
        highLoadSetsLast7Days: Int,
        compoundSetsLast7Days: Int,
        setsToFailureLast7Days: Int,
        axialLoadedSetsLast7Days: Int,
        heavyHingeSetsLast7Days: Int,
        heavySquatSetsLast7Days: Int,
        sessionRPEAverage: Double? = nil,
        sleepTrend: FatigueTrendSignal = .neutral,
        hrvTrend: FatigueTrendSignal = .neutral,
        restingHeartRateTrend: FatigueTrendSignal = .neutral,
        subjectiveReadiness: Double? = nil,
        motivationScore: Double? = nil,
        performanceDropsAcrossMuscles: [MuscleId: Double] = [:],
        sorenessByMuscle: [MuscleId: Double] = [:],
        painScores: [String: Double] = [:]
    ) {
        self.date = date
        self.completedWorkoutsLast7Days = max(0, completedWorkoutsLast7Days)
        self.completedWorkoutsLast14Days = max(0, completedWorkoutsLast14Days)
        self.highLoadSetsLast7Days = max(0, highLoadSetsLast7Days)
        self.compoundSetsLast7Days = max(0, compoundSetsLast7Days)
        self.setsToFailureLast7Days = max(0, setsToFailureLast7Days)
        self.axialLoadedSetsLast7Days = max(0, axialLoadedSetsLast7Days)
        self.heavyHingeSetsLast7Days = max(0, heavyHingeSetsLast7Days)
        self.heavySquatSetsLast7Days = max(0, heavySquatSetsLast7Days)
        self.sessionRPEAverage = sessionRPEAverage?.hsClamped(to: 0...10)
        self.sleepTrend = sleepTrend
        self.hrvTrend = hrvTrend
        self.restingHeartRateTrend = restingHeartRateTrend
        self.subjectiveReadiness = subjectiveReadiness?.hsClamped(to: 0...10)
        self.motivationScore = motivationScore?.hsClamped(to: 0...10)
        self.performanceDropsAcrossMuscles = performanceDropsAcrossMuscles.mapValues { $0.hsClamped(to: 0...1) }
        self.sorenessByMuscle = sorenessByMuscle.mapValues { $0.hsClamped(to: 0...10) }
        self.painScores = painScores.mapValues { $0.hsClamped(to: 0...10) }
    }
}

public struct NeuromuscularFatigueDecision: Codable, Equatable, Sendable {
    public var classification: NeuromuscularFatigueClassification
    public var action: NeuromuscularFatigueAction
    public var explanation: String
    public var confidence: Double

    public init(
        classification: NeuromuscularFatigueClassification,
        action: NeuromuscularFatigueAction,
        explanation: String,
        confidence: Double
    ) {
        self.classification = classification
        self.action = action
        self.explanation = explanation
        self.confidence = confidence.hsClamped01()
    }
}

public struct NeuromuscularExerciseSubstitution: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(currentExerciseId)-\(replacementExerciseId)" }
    public var currentExerciseId: EntityID
    public var replacementExerciseId: EntityID
    public var targetMuscleId: MuscleId?
    public var reason: String
    public var avoidsFullBodyDeload: Bool

    public init(
        currentExerciseId: EntityID,
        replacementExerciseId: EntityID,
        targetMuscleId: MuscleId?,
        reason: String,
        avoidsFullBodyDeload: Bool
    ) {
        self.currentExerciseId = currentExerciseId
        self.replacementExerciseId = replacementExerciseId
        self.targetMuscleId = targetMuscleId
        self.reason = reason
        self.avoidsFullBodyDeload = avoidsFullBodyDeload
    }
}
