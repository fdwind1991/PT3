import Foundation
import PT3Core
import HypertrophyScienceKit

public enum DailyTrainingType: String, Codable, CaseIterable, Sendable {
    case hypertrophyPrimary
    case hypertrophySecondary
    case weakPointSpecialization
    case cardioBase
    case cardioRecovery
    case cardioIntervals
    case activeRecovery
    case mobilityRecovery
    case deloadSession
    case fullRest
    case unscheduledOptional
}

public enum TrainingDecisionConfidence: String, Codable, CaseIterable, Sendable {
    case low
    case moderate
    case high
}

public enum TrainingDayPriority: String, Codable, CaseIterable, Sendable {
    case mustDo
    case recommended
    case optional
    case avoid
    case blocked
}

public enum AdaptiveSplitMode: String, Codable, CaseIterable, Sendable {
    case bootstrapPPL
    case adaptivePPL
    case musclePriorityRotation
    case fullAdaptive
    case deload
    case recoveryOnly
}

public enum TrainingOpportunityKind: String, Codable, CaseIterable, Sendable {
    case push
    case pull
    case quadGlute
    case hamstringGlute
    case upperAccessory
    case lowerAccessory
    case weakPoint
    case cardioBase
    case recoveryWalk
    case mobility
    case fullRest
    case deload
}

public enum ExerciseProfileKind: String, Codable, CaseIterable, Sendable {
    case stableMachineCable
    case lowAxial
    case lowJointStress
    case lengthenedBiased
    case shortenedBiased
    case tricepsSparing
    case lowNeuromuscularCost
    case highIsolation
    case avoidHighSkill
}

public struct ExerciseProfilePreference: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var kind: ExerciseProfileKind
    public var targetMuscle: MuscleId?
    public var reason: String

    public init(id: String = UUID().uuidString, kind: ExerciseProfileKind, targetMuscle: MuscleId? = nil, reason: String) {
        self.id = id
        self.kind = kind
        self.targetMuscle = targetMuscle
        self.reason = reason
    }
}

public enum RecoveryAction: String, Codable, CaseIterable, Sendable {
    case recoveryWalk
    case mobility
    case fullRest
    case deload
    case extendRestTimers
    case reduceFailureExposure
    case reduceAxialLoading
}

public struct DailyTrainingDecision: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var selectedTrainingType: DailyTrainingType
    public var priority: TrainingDayPriority
    public var confidence: TrainingDecisionConfidence
    public var readinessClassification: ReadinessClassification
    public var recommendedWorkoutId: EntityID?
    public var recommendedCardioPrescriptionId: EntityID?
    public var recommendedRecoveryAction: RecoveryAction?
    public var blockedMuscles: [MuscleId]
    public var priorityMuscles: [MuscleId]
    public var avoidExercises: [EntityID]
    public var preferredExerciseProfiles: [ExerciseProfilePreference]
    public var expectedStimulus: Double
    public var expectedFatigueCost: Double
    public var interferenceRisk: Double
    public var explanation: String
    public var acceptedByUser: Bool
    public var completed: Bool
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        selectedTrainingType: DailyTrainingType,
        priority: TrainingDayPriority,
        confidence: TrainingDecisionConfidence,
        readinessClassification: ReadinessClassification,
        recommendedWorkoutId: EntityID? = nil,
        recommendedCardioPrescriptionId: EntityID? = nil,
        recommendedRecoveryAction: RecoveryAction? = nil,
        blockedMuscles: [MuscleId] = [],
        priorityMuscles: [MuscleId] = [],
        avoidExercises: [EntityID] = [],
        preferredExerciseProfiles: [ExerciseProfilePreference] = [],
        expectedStimulus: Double,
        expectedFatigueCost: Double,
        interferenceRisk: Double,
        explanation: String,
        acceptedByUser: Bool = false,
        completed: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.selectedTrainingType = selectedTrainingType
        self.priority = priority
        self.confidence = confidence
        self.readinessClassification = readinessClassification
        self.recommendedWorkoutId = recommendedWorkoutId
        self.recommendedCardioPrescriptionId = recommendedCardioPrescriptionId
        self.recommendedRecoveryAction = recommendedRecoveryAction
        self.blockedMuscles = blockedMuscles.adaptiveUniquedPreservingOrder()
        self.priorityMuscles = priorityMuscles.adaptiveUniquedPreservingOrder()
        self.avoidExercises = avoidExercises.adaptiveUniquedPreservingOrder()
        self.preferredExerciseProfiles = preferredExerciseProfiles
        self.expectedStimulus = expectedStimulus.adaptiveClampedScore()
        self.expectedFatigueCost = expectedFatigueCost.adaptiveClampedScore()
        self.interferenceRisk = interferenceRisk.adaptiveClampedScore()
        self.explanation = explanation
        self.acceptedByUser = acceptedByUser
        self.completed = completed
        self.createdAt = createdAt
    }
}

public struct TrainingOpportunity: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var date: Date
    public var candidateType: TrainingOpportunityKind
    public var targetMuscles: [MuscleId]
    public var estimatedHypertrophyValue: Double
    public var estimatedRecoveryCost: Double
    public var estimatedInterferenceRisk: Double
    public var estimatedAdherenceCost: Double
    public var readinessFit: Double
    public var priorityScore: Double
    public var confidence: Double
    public var reason: String
    public var contraindications: [String]

    public init(
        id: EntityID = UUID().uuidString,
        date: Date = Date(),
        candidateType: TrainingOpportunityKind,
        targetMuscles: [MuscleId],
        estimatedHypertrophyValue: Double,
        estimatedRecoveryCost: Double,
        estimatedInterferenceRisk: Double,
        estimatedAdherenceCost: Double,
        readinessFit: Double,
        priorityScore: Double,
        confidence: Double,
        reason: String,
        contraindications: [String] = []
    ) {
        self.id = id
        self.date = date
        self.candidateType = candidateType
        self.targetMuscles = targetMuscles.adaptiveUniquedPreservingOrder()
        self.estimatedHypertrophyValue = estimatedHypertrophyValue.adaptiveClampedScore()
        self.estimatedRecoveryCost = estimatedRecoveryCost.adaptiveClampedScore()
        self.estimatedInterferenceRisk = estimatedInterferenceRisk.adaptiveClampedScore()
        self.estimatedAdherenceCost = estimatedAdherenceCost.adaptiveClampedScore()
        self.readinessFit = readinessFit.adaptiveClampedScore()
        self.priorityScore = priorityScore.adaptiveClampedScore()
        self.confidence = confidence.adaptiveClamped01()
        self.reason = reason
        self.contraindications = contraindications
    }
}

public struct WeeklyFrequencyTarget: Codable, Equatable, Sendable {
    public var muscleId: MuscleId
    public var minimum: Int
    public var preferred: Int
    public var maximum: Int
    public var current: Int
    public var confidence: Double

    public init(muscleId: MuscleId, minimum: Int = 1, preferred: Int = 2, maximum: Int = 3, current: Int = 0, confidence: Double = 0.5) {
        self.muscleId = muscleId
        self.minimum = max(0, minimum)
        self.preferred = max(minimum, preferred)
        self.maximum = max(preferred, maximum)
        self.current = max(0, current)
        self.confidence = confidence.adaptiveClamped01()
    }
}

public struct AdaptiveSplitState: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var currentMode: AdaptiveSplitMode
    public var bootstrapStartDate: Date
    public var weeksOfData: Int
    public var minimumDataReached: Bool
    public var muscleFrequencyMap: [MuscleId: WeeklyFrequencyTarget]
    public var currentSpecializationMuscles: [MuscleId]
    public var suppressedMuscles: [MuscleId]
    public var recoveryLimitedMuscles: [MuscleId]
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        currentMode: AdaptiveSplitMode = .bootstrapPPL,
        bootstrapStartDate: Date = Date(),
        weeksOfData: Int = 0,
        minimumDataReached: Bool = false,
        muscleFrequencyMap: [MuscleId: WeeklyFrequencyTarget] = [:],
        currentSpecializationMuscles: [MuscleId] = [],
        suppressedMuscles: [MuscleId] = [],
        recoveryLimitedMuscles: [MuscleId] = [],
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.currentMode = currentMode
        self.bootstrapStartDate = bootstrapStartDate
        self.weeksOfData = max(0, weeksOfData)
        self.minimumDataReached = minimumDataReached
        self.muscleFrequencyMap = muscleFrequencyMap
        self.currentSpecializationMuscles = currentSpecializationMuscles.adaptiveUniquedPreservingOrder()
        self.suppressedMuscles = suppressedMuscles.adaptiveUniquedPreservingOrder()
        self.recoveryLimitedMuscles = recoveryLimitedMuscles.adaptiveUniquedPreservingOrder()
        self.lastUpdated = lastUpdated
    }
}

public struct RollingMicrocycle: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var startDate: Date
    public var expectedLengthDays: Int
    public var actualLengthDays: Int?
    public var targetMusclePriorities: [MuscleId]
    public var completedStimuli: [MuscleId: Double]
    public var missedStimuli: [MuscleId: Double]
    public var cardioLoad: Double
    public var recoveryDays: Int
    public var adaptationSummary: String

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        startDate: Date = Date(),
        expectedLengthDays: Int = 7,
        actualLengthDays: Int? = nil,
        targetMusclePriorities: [MuscleId] = [],
        completedStimuli: [MuscleId: Double] = [:],
        missedStimuli: [MuscleId: Double] = [:],
        cardioLoad: Double = 0,
        recoveryDays: Int = 0,
        adaptationSummary: String = ""
    ) {
        self.id = id
        self.userId = userId
        self.startDate = startDate
        self.expectedLengthDays = max(1, expectedLengthDays)
        self.actualLengthDays = actualLengthDays
        self.targetMusclePriorities = targetMusclePriorities.adaptiveUniquedPreservingOrder()
        self.completedStimuli = completedStimuli
        self.missedStimuli = missedStimuli
        self.cardioLoad = cardioLoad.adaptiveClampedScore()
        self.recoveryDays = max(0, recoveryDays)
        self.adaptationSummary = adaptationSummary
    }
}

public struct AdaptiveTrainingContext: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var date: Date
    public var splitState: AdaptiveSplitState
    public var readinessDecision: ReadinessDecision
    public var neuromuscularProfile: NeuromuscularFatigueProfile
    public var neuromuscularDecision: NeuromuscularFatigueDecision
    public var weeklyVolumeReport: WeeklyMuscleVolumeReport
    public var cardioStatus: CardioStatusSnapshot
    public var workCapacity: WorkCapacityProfile?
    public var heartRateZones: HeartRateZoneModel?
    public var recoveryContext: RecoveryContext?
    public var previousPlannedPPLDay: WorkoutDayType?
    public var previousLegTrainingDate: Date?
    public var nextKnownLegTrainingDate: Date?
    public var consecutiveHighLoadDays: Int
    public var adherenceScore: Double
    public var availableTimeMinutes: Int?
    public var userEnergyPhase: EnergyPhase
    public var priorityMusclesOverride: [MuscleId]
    public var profileContext: AdaptiveProfileContext?

    public init(
        userId: EntityID,
        date: Date = Date(),
        splitState: AdaptiveSplitState,
        readinessDecision: ReadinessDecision,
        neuromuscularProfile: NeuromuscularFatigueProfile,
        neuromuscularDecision: NeuromuscularFatigueDecision,
        weeklyVolumeReport: WeeklyMuscleVolumeReport,
        cardioStatus: CardioStatusSnapshot,
        workCapacity: WorkCapacityProfile? = nil,
        heartRateZones: HeartRateZoneModel? = nil,
        recoveryContext: RecoveryContext? = nil,
        previousPlannedPPLDay: WorkoutDayType? = nil,
        previousLegTrainingDate: Date? = nil,
        nextKnownLegTrainingDate: Date? = nil,
        consecutiveHighLoadDays: Int = 0,
        adherenceScore: Double = 0.8,
        availableTimeMinutes: Int? = nil,
        userEnergyPhase: EnergyPhase = .unknown,
        priorityMusclesOverride: [MuscleId] = [],
        profileContext: AdaptiveProfileContext? = nil
    ) {
        self.userId = userId
        self.date = date
        self.splitState = splitState
        self.readinessDecision = readinessDecision
        self.neuromuscularProfile = neuromuscularProfile
        self.neuromuscularDecision = neuromuscularDecision
        self.weeklyVolumeReport = weeklyVolumeReport
        self.cardioStatus = cardioStatus
        self.workCapacity = workCapacity
        self.heartRateZones = heartRateZones
        self.recoveryContext = recoveryContext
        self.previousPlannedPPLDay = previousPlannedPPLDay
        self.previousLegTrainingDate = previousLegTrainingDate
        self.nextKnownLegTrainingDate = nextKnownLegTrainingDate
        self.consecutiveHighLoadDays = max(0, consecutiveHighLoadDays)
        self.adherenceScore = adherenceScore.adaptiveClamped01()
        self.availableTimeMinutes = availableTimeMinutes
        self.userEnergyPhase = userEnergyPhase
        self.priorityMusclesOverride = priorityMusclesOverride.adaptiveUniquedPreservingOrder()
        self.profileContext = profileContext
    }
}
