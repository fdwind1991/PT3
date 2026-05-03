import Foundation
import PT3Core

public enum HypertrophySetType: String, Codable, CaseIterable, Sendable {
    case warmup
    case working
    case topSet
    case backOff
    case dropSet
    case restPause
    case myoRepActivation
    case myoRepMini
    case lengthenedPartial
    case cluster
    case failureSet

    public init(coreSetType: PT3Core.SetType) {
        switch coreSetType {
        case .warmup: self = .warmup
        case .working: self = .working
        case .topSet: self = .topSet
        case .backOff: self = .backOff
        case .dropSet: self = .dropSet
        case .restPause: self = .restPause
        case .myoRep: self = .myoRepMini
        case .lengthenedPartial: self = .lengthenedPartial
        case .cluster: self = .cluster
        case .failureSet: self = .failureSet
        }
    }
}

public enum RegionalBias: String, Codable, CaseIterable, Sendable {
    case upper
    case mid
    case lower
    case medial
    case lateral
    case longHead
    case shortHead
    case clavicular
    case sternal
    case gastrocnemius
    case soleus
    case lats
    case upperBack
    case none
    case unknown
}

public enum LimitingFactorRisk: String, Codable, CaseIterable, Sendable, Hashable {
    case targetMuscle
    case grip
    case stability
    case cardio
    case lowerBack
    case jointStress
    case skill
}

public struct ExerciseStimulusProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(exerciseId)-\(muscleId)-\(role.rawValue)" }
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var role: PT3Core.MuscleRole
    public var contributionCoefficient: Double
    public var directnessCoefficient: Double
    public var lengthenedStimulusCoefficient: Double
    public var shortenedStimulusCoefficient: Double
    public var regionalBias: RegionalBias
    public var fatigueCostLocal: Double
    public var fatigueCostSystemic: Double
    public var limitingFactorRisk: LimitingFactorRisk

    public init(
        exerciseId: EntityID,
        muscleId: MuscleId,
        role: PT3Core.MuscleRole,
        contributionCoefficient: Double,
        directnessCoefficient: Double,
        lengthenedStimulusCoefficient: Double,
        shortenedStimulusCoefficient: Double,
        regionalBias: RegionalBias = .none,
        fatigueCostLocal: Double,
        fatigueCostSystemic: Double,
        limitingFactorRisk: LimitingFactorRisk = .targetMuscle
    ) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.role = role
        self.contributionCoefficient = contributionCoefficient.hsClamped01()
        self.directnessCoefficient = directnessCoefficient.hsClamped01()
        self.lengthenedStimulusCoefficient = lengthenedStimulusCoefficient.hsClamped01()
        self.shortenedStimulusCoefficient = shortenedStimulusCoefficient.hsClamped01()
        self.regionalBias = regionalBias
        self.fatigueCostLocal = fatigueCostLocal.hsClamped(to: 0...10)
        self.fatigueCostSystemic = fatigueCostSystemic.hsClamped(to: 0...10)
        self.limitingFactorRisk = limitingFactorRisk
    }
}

public struct SetStimulusInput: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(exerciseId)-\(muscleId)-\(completedAt.timeIntervalSince1970)-\(reps)" }
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var setType: HypertrophySetType
    public var loadKg: Double
    public var reps: Int
    public var rir: Double?
    public var rpe: Double?
    public var tempoEccentric: Double
    public var tempoConcentric: Double
    public var romQualityScore: Double
    public var techniqueScore: Double
    public var painScore: Double
    public var isWarmup: Bool
    public var isLengthenedPartial: Bool
    public var isDropSet: Bool
    public var isRestPause: Bool
    public var isMyoRep: Bool
    public var restSeconds: Int
    public var completedAt: Date

    public init(
        exerciseId: EntityID,
        muscleId: MuscleId,
        setType: HypertrophySetType,
        loadKg: Double,
        reps: Int,
        rir: Double?,
        rpe: Double? = nil,
        tempoEccentric: Double = 2,
        tempoConcentric: Double = 1,
        romQualityScore: Double,
        techniqueScore: Double,
        painScore: Double,
        isWarmup: Bool = false,
        isLengthenedPartial: Bool = false,
        isDropSet: Bool = false,
        isRestPause: Bool = false,
        isMyoRep: Bool = false,
        restSeconds: Int,
        completedAt: Date = Date()
    ) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.setType = setType
        self.loadKg = loadKg
        self.reps = reps
        self.rir = rir
        self.rpe = rpe
        self.tempoEccentric = tempoEccentric
        self.tempoConcentric = tempoConcentric
        self.romQualityScore = romQualityScore.hsClamped01()
        self.techniqueScore = techniqueScore.hsClamped01()
        self.painScore = painScore.hsClamped(to: 0...10)
        self.isWarmup = isWarmup
        self.isLengthenedPartial = isLengthenedPartial
        self.isDropSet = isDropSet
        self.isRestPause = isRestPause
        self.isMyoRep = isMyoRep
        self.restSeconds = restSeconds
        self.completedAt = completedAt
    }
}

public struct SetStimulusOutput: Identifiable, Codable, Equatable, Sendable {
    public var id: String { "\(muscleId)-\(completedAt.timeIntervalSince1970)-\(effectiveSetScore)" }
    public var muscleId: MuscleId
    public var completedAt: Date
    public var directSetEquivalent: Double
    public var fractionalSetEquivalent: Double
    public var effectiveSetScore: Double
    public var lengthenedEffectiveSetScore: Double
    public var shortenedEffectiveSetScore: Double
    public var localFatigueScore: Double
    public var systemicFatigueScore: Double
    public var jointStressScore: Double
    public var confidence: Double
    public var limitingFactorFlags: [LimitingFactorRisk]
    public var explanation: String

    public init(
        muscleId: MuscleId,
        completedAt: Date,
        directSetEquivalent: Double,
        fractionalSetEquivalent: Double,
        effectiveSetScore: Double,
        lengthenedEffectiveSetScore: Double,
        shortenedEffectiveSetScore: Double,
        localFatigueScore: Double,
        systemicFatigueScore: Double,
        jointStressScore: Double,
        confidence: Double,
        limitingFactorFlags: [LimitingFactorRisk],
        explanation: String
    ) {
        self.muscleId = muscleId
        self.completedAt = completedAt
        self.directSetEquivalent = directSetEquivalent
        self.fractionalSetEquivalent = fractionalSetEquivalent
        self.effectiveSetScore = effectiveSetScore
        self.lengthenedEffectiveSetScore = lengthenedEffectiveSetScore
        self.shortenedEffectiveSetScore = shortenedEffectiveSetScore
        self.localFatigueScore = localFatigueScore
        self.systemicFatigueScore = systemicFatigueScore
        self.jointStressScore = jointStressScore
        self.confidence = confidence.hsClamped01()
        self.limitingFactorFlags = limitingFactorFlags.hsUniquedPreservingOrder()
        self.explanation = explanation
    }
}

public struct ScoredSetStimulus: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var exerciseId: EntityID
    public var muscleId: MuscleId
    public var input: SetStimulusInput
    public var profile: ExerciseStimulusProfile
    public var biomechanics: ExerciseBiomechanics?
    public var output: SetStimulusOutput

    public init(
        id: String = UUID().uuidString,
        exerciseId: EntityID,
        muscleId: MuscleId,
        input: SetStimulusInput,
        profile: ExerciseStimulusProfile,
        biomechanics: ExerciseBiomechanics?,
        output: SetStimulusOutput
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.input = input
        self.profile = profile
        self.biomechanics = biomechanics
        self.output = output
    }
}
