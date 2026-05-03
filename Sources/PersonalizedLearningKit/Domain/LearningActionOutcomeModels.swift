import Foundation
import PT3Core
import HypertrophyScienceKit
import AdaptiveTrainingOS

public enum TrainingActionType: String, Codable, CaseIterable, Sendable {
    case addVolume
    case reduceVolume
    case maintainVolume
    case increaseFrequency
    case decreaseFrequency
    case swapExercise
    case keepExercise
    case adjustRIR
    case reduceFailureExposure
    case addLengthenedStimulus
    case reduceAxialLoading
    case addCardioBase
    case addRecoveryWalk
    case deload
    case fullRest
}

public enum GuardrailStatus: String, Codable, CaseIterable, Sendable {
    case notEvaluated
    case allowed
    case downgraded
    case blocked
}

public struct TrainingActionCandidate: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var actionType: TrainingActionType
    public var targetMuscleId: MuscleId?
    public var targetExerciseId: EntityID?
    public var proposedWorkoutId: EntityID?
    public var expectedReward: Double
    public var expectedRisk: Double
    public var guardrailStatus: GuardrailStatus
    public var modelConfidence: Double
    public var reason: String
    public var proposedSetDelta: Int
    public var proposedRIR: Double?
    public var proposedCardioType: CardioPrescriptionType?

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        actionType: TrainingActionType,
        targetMuscleId: MuscleId? = nil,
        targetExerciseId: EntityID? = nil,
        proposedWorkoutId: EntityID? = nil,
        expectedReward: Double,
        expectedRisk: Double,
        guardrailStatus: GuardrailStatus = .notEvaluated,
        modelConfidence: Double,
        reason: String,
        proposedSetDelta: Int = 0,
        proposedRIR: Double? = nil,
        proposedCardioType: CardioPrescriptionType? = nil
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.actionType = actionType
        self.targetMuscleId = targetMuscleId
        self.targetExerciseId = targetExerciseId
        self.proposedWorkoutId = proposedWorkoutId
        self.expectedReward = expectedReward.plClamped(to: -100...100)
        self.expectedRisk = expectedRisk.plClampedScore()
        self.guardrailStatus = guardrailStatus
        self.modelConfidence = modelConfidence.plClamped01()
        self.reason = reason
        self.proposedSetDelta = proposedSetDelta
        self.proposedRIR = proposedRIR
        self.proposedCardioType = proposedCardioType
    }
}

public enum OutcomeWindow: String, Codable, CaseIterable, Sendable {
    case nextSession
    case next48h
    case next7d
    case nextMicrocycle
    case nextMesocycle
}

public enum PerformanceOutcome: String, Codable, CaseIterable, Sendable {
    case improved
    case maintained
    case declined
    case insufficientData
}

public enum FatigueOutcome: String, Codable, CaseIterable, Sendable {
    case low
    case normal
    case high
    case excessive
}

public enum SorenessOutcome: String, Codable, CaseIterable, Sendable {
    case productive
    case excessive
    case absent
    case unknown
}

public enum PainOutcome: String, Codable, CaseIterable, Sendable {
    case none
    case mild
    case concerning
    case severe
}

public enum AdherenceOutcome: String, Codable, CaseIterable, Sendable {
    case completed
    case partiallyCompleted
    case skipped
    case modified
}

public enum CardioInterferenceOutcome: String, Codable, CaseIterable, Sendable {
    case none
    case possible
    case likely
    case unknown
}

public struct TrainingOutcomeLabel: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var linkedActionCandidateId: EntityID?
    public var linkedWorkoutSessionId: EntityID?
    public var outcomeWindow: OutcomeWindow
    public var performanceOutcome: PerformanceOutcome
    public var fatigueOutcome: FatigueOutcome
    public var sorenessOutcome: SorenessOutcome
    public var painOutcome: PainOutcome
    public var adherenceOutcome: AdherenceOutcome
    public var cardioInterferenceOutcome: CardioInterferenceOutcome
    public var subjectiveOutcomeScore: Double
    public var compositeRewardScore: Double
    public var confidence: Double
    public var labelGeneratedAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        linkedActionCandidateId: EntityID? = nil,
        linkedWorkoutSessionId: EntityID? = nil,
        outcomeWindow: OutcomeWindow,
        performanceOutcome: PerformanceOutcome,
        fatigueOutcome: FatigueOutcome,
        sorenessOutcome: SorenessOutcome,
        painOutcome: PainOutcome,
        adherenceOutcome: AdherenceOutcome,
        cardioInterferenceOutcome: CardioInterferenceOutcome,
        subjectiveOutcomeScore: Double,
        compositeRewardScore: Double,
        confidence: Double,
        labelGeneratedAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.linkedActionCandidateId = linkedActionCandidateId
        self.linkedWorkoutSessionId = linkedWorkoutSessionId
        self.outcomeWindow = outcomeWindow
        self.performanceOutcome = performanceOutcome
        self.fatigueOutcome = fatigueOutcome
        self.sorenessOutcome = sorenessOutcome
        self.painOutcome = painOutcome
        self.adherenceOutcome = adherenceOutcome
        self.cardioInterferenceOutcome = cardioInterferenceOutcome
        self.subjectiveOutcomeScore = subjectiveOutcomeScore.plClamped(to: 0...10)
        self.compositeRewardScore = compositeRewardScore.plClamped(to: -100...100)
        self.confidence = confidence.plClamped01()
        self.labelGeneratedAt = labelGeneratedAt
    }
}

public enum GuardrailDecision: String, Codable, CaseIterable, Sendable {
    case allowed
    case downgraded
    case blocked
}

public struct GuardrailResult: Codable, Equatable, Sendable {
    public var decision: GuardrailDecision
    public var reason: String
    public var replacementAction: TrainingActionCandidate?
    public var explanation: String

    public init(decision: GuardrailDecision, reason: String, replacementAction: TrainingActionCandidate? = nil, explanation: String) {
        self.decision = decision
        self.reason = reason
        self.replacementAction = replacementAction
        self.explanation = explanation
    }
}

public struct ContextualBanditState: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(userId)-\(actionType.rawValue)-\(contextClusterId)" }
    public var userId: EntityID
    public var actionType: TrainingActionType
    public var contextClusterId: String
    public var posteriorMeanReward: Double
    public var posteriorVariance: Double
    public var timesSelected: Int
    public var timesSucceeded: Int
    public var timesFailed: Int
    public var lastSelectedAt: Date?
    public var confidence: Double

    public init(
        userId: EntityID,
        actionType: TrainingActionType,
        contextClusterId: String,
        posteriorMeanReward: Double = 0,
        posteriorVariance: Double = 1,
        timesSelected: Int = 0,
        timesSucceeded: Int = 0,
        timesFailed: Int = 0,
        lastSelectedAt: Date? = nil,
        confidence: Double = 0.1
    ) {
        self.userId = userId
        self.actionType = actionType
        self.contextClusterId = contextClusterId
        self.posteriorMeanReward = posteriorMeanReward.plClamped(to: -100...100)
        self.posteriorVariance = max(0.001, posteriorVariance)
        self.timesSelected = max(0, timesSelected)
        self.timesSucceeded = max(0, timesSucceeded)
        self.timesFailed = max(0, timesFailed)
        self.lastSelectedAt = lastSelectedAt
        self.confidence = confidence.plClamped01()
    }
}

public struct PredictionAuditRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var predictionType: String
    public var inputFeatureSnapshotId: EntityID
    public var modelVersion: String
    public var predictedOutcome: String
    public var confidence: Double
    public var recommendedAction: TrainingActionType
    public var guardrailsApplied: [String]
    public var userAccepted: Bool
    public var actualOutcomeId: EntityID?
    public var predictionError: Double?
    public var explanation: String
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        predictionType: String,
        inputFeatureSnapshotId: EntityID,
        modelVersion: String,
        predictedOutcome: String,
        confidence: Double,
        recommendedAction: TrainingActionType,
        guardrailsApplied: [String],
        userAccepted: Bool,
        actualOutcomeId: EntityID? = nil,
        predictionError: Double? = nil,
        explanation: String,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.predictionType = predictionType
        self.inputFeatureSnapshotId = inputFeatureSnapshotId
        self.modelVersion = modelVersion
        self.predictedOutcome = predictedOutcome
        self.confidence = confidence.plClamped01()
        self.recommendedAction = recommendedAction
        self.guardrailsApplied = guardrailsApplied.plUniquedPreservingOrder()
        self.userAccepted = userAccepted
        self.actualOutcomeId = actualOutcomeId
        self.predictionError = predictionError
        self.explanation = explanation
        self.createdAt = createdAt
    }
}

