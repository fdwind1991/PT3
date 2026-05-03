import Foundation
import PT3Core

public struct ExerciseBiomechanicsSeedRecord: Identifiable, Codable, Equatable, Sendable {
    public var id: String { exerciseId }
    public var exerciseId: String
    public var resistanceProfile: SeedResistanceProfile
    public var hardestPosition: SeedHardestPosition
    public var muscleLengthBias: SeedMuscleLengthBias
    public var loadedLengthPosition: SeedMuscleLengthBias
    public var strengthCurveMatch: StrengthCurveMatchSeed
    public var momentArmProfile: MomentArmProfileSeed
    public var lineOfPull: CableLineOfPullSeed?
    public var stabilityDemand: Double
    public var axialLoading: Double
    public var lowerBackFatigue: Double
    public var gripLimitation: Double
    public var skillRequirement: Double
    public var setupComplexity: Double
    public var targetMuscleIsolation: Double
    public var stimulusPotential: Double
    public var stretchMediatedHypertrophyPotential: Double
    public var fatigueCostLocal: Double
    public var fatigueCostSystemic: Double
    public var stimulusToFatigueEstimate: Double
    public var progressionSuitability: ProgressionSuitability
    public var overloadPrecision: ProgressionSuitability
    public var jointStressShoulder: Double
    public var jointStressElbow: Double
    public var jointStressWrist: Double
    public var jointStressHip: Double
    public var jointStressKnee: Double
    public var jointStressAnkle: Double
    public var jointStressLumbar: Double
    public var likelyLimitingFactor: SeedLimitingFactor
    public var neuralDemand: Double
    public var centralFatigueProxyCost: Double
    public var axialFatigueCost: Double
    public var bracingDemand: Double
    public var highLoadFailureRisk: Double
    public var psychologicalDemand: Double
    public var sessionPlacementPreference: SessionPlacementPreference
    public var avoidWhenNeuromuscularFatigueHigh: Bool
    public var preferredWhenNeuromuscularFatigueHigh: Bool
    public var confidence: Double
    public var evidenceGrade: ExerciseSeedEvidenceGrade
    public var evidenceTags: [EvidenceTag]
    public var uncertaintyNotes: String
    public var lastReviewedYear: Int
    public var needsHumanReview: Bool

    public var maximumJointStress: Double {
        [
            jointStressShoulder,
            jointStressElbow,
            jointStressWrist,
            jointStressHip,
            jointStressKnee,
            jointStressAnkle,
            jointStressLumbar
        ].max() ?? 0
    }

    public init(
        exerciseId: String,
        resistanceProfile: SeedResistanceProfile,
        hardestPosition: SeedHardestPosition,
        muscleLengthBias: SeedMuscleLengthBias,
        loadedLengthPosition: SeedMuscleLengthBias,
        strengthCurveMatch: StrengthCurveMatchSeed,
        momentArmProfile: MomentArmProfileSeed,
        lineOfPull: CableLineOfPullSeed?,
        stabilityDemand: Double,
        axialLoading: Double,
        lowerBackFatigue: Double,
        gripLimitation: Double,
        skillRequirement: Double,
        setupComplexity: Double,
        targetMuscleIsolation: Double,
        stimulusPotential: Double,
        stretchMediatedHypertrophyPotential: Double,
        fatigueCostLocal: Double,
        fatigueCostSystemic: Double,
        stimulusToFatigueEstimate: Double,
        progressionSuitability: ProgressionSuitability,
        overloadPrecision: ProgressionSuitability,
        jointStressShoulder: Double,
        jointStressElbow: Double,
        jointStressWrist: Double,
        jointStressHip: Double,
        jointStressKnee: Double,
        jointStressAnkle: Double,
        jointStressLumbar: Double,
        likelyLimitingFactor: SeedLimitingFactor,
        neuralDemand: Double = 5,
        centralFatigueProxyCost: Double = 3,
        axialFatigueCost: Double = 1,
        bracingDemand: Double = 3,
        highLoadFailureRisk: Double = 4,
        psychologicalDemand: Double = 3,
        sessionPlacementPreference: SessionPlacementPreference = .anywhere,
        avoidWhenNeuromuscularFatigueHigh: Bool = false,
        preferredWhenNeuromuscularFatigueHigh: Bool = false,
        confidence: Double,
        evidenceGrade: ExerciseSeedEvidenceGrade,
        evidenceTags: [EvidenceTag],
        uncertaintyNotes: String,
        lastReviewedYear: Int,
        needsHumanReview: Bool
    ) {
        self.exerciseId = exerciseId
        self.resistanceProfile = resistanceProfile
        self.hardestPosition = hardestPosition
        self.muscleLengthBias = muscleLengthBias
        self.loadedLengthPosition = loadedLengthPosition
        self.strengthCurveMatch = strengthCurveMatch
        self.momentArmProfile = momentArmProfile
        self.lineOfPull = lineOfPull
        self.stabilityDemand = stabilityDemand.seedClamped10()
        self.axialLoading = axialLoading.seedClamped10()
        self.lowerBackFatigue = lowerBackFatigue.seedClamped10()
        self.gripLimitation = gripLimitation.seedClamped10()
        self.skillRequirement = skillRequirement.seedClamped10()
        self.setupComplexity = setupComplexity.seedClamped10()
        self.targetMuscleIsolation = targetMuscleIsolation.seedClamped10()
        self.stimulusPotential = stimulusPotential.seedClamped10()
        self.stretchMediatedHypertrophyPotential = stretchMediatedHypertrophyPotential.seedClamped10()
        self.fatigueCostLocal = fatigueCostLocal.seedClamped10()
        self.fatigueCostSystemic = fatigueCostSystemic.seedClamped10()
        self.stimulusToFatigueEstimate = stimulusToFatigueEstimate.seedClamped10()
        self.progressionSuitability = progressionSuitability
        self.overloadPrecision = overloadPrecision
        self.jointStressShoulder = jointStressShoulder.seedClamped10()
        self.jointStressElbow = jointStressElbow.seedClamped10()
        self.jointStressWrist = jointStressWrist.seedClamped10()
        self.jointStressHip = jointStressHip.seedClamped10()
        self.jointStressKnee = jointStressKnee.seedClamped10()
        self.jointStressAnkle = jointStressAnkle.seedClamped10()
        self.jointStressLumbar = jointStressLumbar.seedClamped10()
        self.likelyLimitingFactor = likelyLimitingFactor
        self.neuralDemand = neuralDemand.seedClamped10()
        self.centralFatigueProxyCost = centralFatigueProxyCost.seedClamped10()
        self.axialFatigueCost = axialFatigueCost.seedClamped10()
        self.bracingDemand = bracingDemand.seedClamped10()
        self.highLoadFailureRisk = highLoadFailureRisk.seedClamped10()
        self.psychologicalDemand = psychologicalDemand.seedClamped10()
        self.sessionPlacementPreference = sessionPlacementPreference
        self.avoidWhenNeuromuscularFatigueHigh = avoidWhenNeuromuscularFatigueHigh
        self.preferredWhenNeuromuscularFatigueHigh = preferredWhenNeuromuscularFatigueHigh
        self.confidence = confidence.seedClamped01()
        self.evidenceGrade = evidenceGrade
        self.evidenceTags = evidenceTags
        self.uncertaintyNotes = uncertaintyNotes
        self.lastReviewedYear = lastReviewedYear
        self.needsHumanReview = needsHumanReview
    }
}

public enum StrengthCurveMatchSeed: String, Codable, CaseIterable, Sendable {
    case wellMatched
    case overloadsWeakRange
    case overloadsStrongRange
    case mismatched
    case unknown
}

public enum MomentArmProfileSeed: String, Codable, CaseIterable, Sendable {
    case largestLengthened
    case largestMidRange
    case largestShortened
    case flat
    case variable
    case unknown
}

public enum CableLineOfPullSeed: String, Codable, CaseIterable, Sendable {
    case lowToHigh
    case highToLow
    case horizontal
    case vertical
    case behindBody
    case acrossBody
    case unknown
}

public struct RawBiomechanicsSeedFile: Codable, Equatable, Sendable {
    public var defaultsAreEstimates: Bool
    public var uncertaintyPolicy: String
    public var overrides: [ExerciseBiomechanicsSeedRecord]
}
