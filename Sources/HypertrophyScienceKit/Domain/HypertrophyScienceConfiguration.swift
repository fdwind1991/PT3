import Foundation
import PT3Core

public struct HypertrophyScienceConfiguration: Codable, Equatable, Sendable {
    public var stimulus: StimulusThresholds
    public var volume: VolumeThresholds
    public var readiness: ReadinessThresholds
    public var plateau: PlateauThresholds
    public var substitution: SubstitutionThresholds
    public var mesocycle: MesocycleThresholds
    public var advancedMethods: AdvancedMethodThresholds
    public var neuromuscularFatigue: NeuromuscularFatigueThresholds

    public init(
        stimulus: StimulusThresholds = StimulusThresholds(),
        volume: VolumeThresholds = VolumeThresholds(),
        readiness: ReadinessThresholds = ReadinessThresholds(),
        plateau: PlateauThresholds = PlateauThresholds(),
        substitution: SubstitutionThresholds = SubstitutionThresholds(),
        mesocycle: MesocycleThresholds = MesocycleThresholds(),
        advancedMethods: AdvancedMethodThresholds = AdvancedMethodThresholds(),
        neuromuscularFatigue: NeuromuscularFatigueThresholds = NeuromuscularFatigueThresholds()
    ) {
        self.stimulus = stimulus
        self.volume = volume
        self.readiness = readiness
        self.plateau = plateau
        self.substitution = substitution
        self.mesocycle = mesocycle
        self.advancedMethods = advancedMethods
        self.neuromuscularFatigue = neuromuscularFatigue
    }

    public static let advancedNatural = HypertrophyScienceConfiguration()
}

public struct StimulusThresholds: Codable, Equatable, Sendable {
    public var proximityMultipliers: [Int: Double]
    public var rirAboveFiveMultiplier: Double
    public var unknownRIRMultiplier: Double
    public var warmupMultiplier: Double
    public var painPenaltyLow: Double
    public var painPenaltyModerate: Double
    public var painPenaltyHigh: Double
    public var painPenaltySevere: Double
    public var severePainThreshold: Double
    public var advancedMethodFatigueMultiplier: Double

    public init(
        proximityMultipliers: [Int: Double] = [0: 1.00, 1: 0.95, 2: 0.90, 3: 0.80, 4: 0.60, 5: 0.40],
        rirAboveFiveMultiplier: Double = 0.20,
        unknownRIRMultiplier: Double = 0.80,
        warmupMultiplier: Double = 0.05,
        painPenaltyLow: Double = 1.00,
        painPenaltyModerate: Double = 0.85,
        painPenaltyHigh: Double = 0.60,
        painPenaltySevere: Double = 0.25,
        severePainThreshold: Double = 7,
        advancedMethodFatigueMultiplier: Double = 1.2
    ) {
        self.proximityMultipliers = proximityMultipliers
        self.rirAboveFiveMultiplier = rirAboveFiveMultiplier
        self.unknownRIRMultiplier = unknownRIRMultiplier
        self.warmupMultiplier = warmupMultiplier
        self.painPenaltyLow = painPenaltyLow
        self.painPenaltyModerate = painPenaltyModerate
        self.painPenaltyHigh = painPenaltyHigh
        self.painPenaltySevere = painPenaltySevere
        self.severePainThreshold = severePainThreshold
        self.advancedMethodFatigueMultiplier = advancedMethodFatigueMultiplier
    }
}

public struct VolumeThresholds: Codable, Equatable, Sendable {
    public var largeMuscleTargetMin: Double
    public var largeMuscleTargetMax: Double
    public var smallMuscleTargetMin: Double
    public var smallMuscleTargetMax: Double
    public var perSessionSoftCap: Double
    public var perSessionHardCap: Double
    public var defaultFrequency: Int
    public var laggingFrequency: Int
    public var defaultLengthenedTargetRatio: Double
    public var recoveryDebtHighThreshold: Double

    public init(
        largeMuscleTargetMin: Double = 10,
        largeMuscleTargetMax: Double = 18,
        smallMuscleTargetMin: Double = 8,
        smallMuscleTargetMax: Double = 16,
        perSessionSoftCap: Double = 8,
        perSessionHardCap: Double = 12,
        defaultFrequency: Int = 2,
        laggingFrequency: Int = 3,
        defaultLengthenedTargetRatio: Double = 0.35,
        recoveryDebtHighThreshold: Double = 55
    ) {
        self.largeMuscleTargetMin = largeMuscleTargetMin
        self.largeMuscleTargetMax = largeMuscleTargetMax
        self.smallMuscleTargetMin = smallMuscleTargetMin
        self.smallMuscleTargetMax = smallMuscleTargetMax
        self.perSessionSoftCap = perSessionSoftCap
        self.perSessionHardCap = perSessionHardCap
        self.defaultFrequency = defaultFrequency
        self.laggingFrequency = laggingFrequency
        self.defaultLengthenedTargetRatio = defaultLengthenedTargetRatio
        self.recoveryDebtHighThreshold = recoveryDebtHighThreshold
    }

    public func isLargeMuscle(_ muscleId: MuscleId) -> Bool {
        [
            MuscleID.upperChest, MuscleID.midPec, MuscleID.lowerPec,
            MuscleID.latsUpper, MuscleID.latsLower, MuscleID.rhomboids, MuscleID.midTraps,
            MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius,
            MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus,
            MuscleID.gluteMax
        ].contains(muscleId)
    }
}

public struct ReadinessThresholds: Codable, Equatable, Sendable {
    public var highScore: Double
    public var normalScore: Double
    public var cautionScore: Double
    public var lowScore: Double
    public var lowHRVZScore: Double
    public var highRHRDelta: Double
    public var poorSleepHours: Double
    public var poorSleepEfficiency: Double
    public var highSoreness: Double
    public var highPain: Double
    public var aggressiveWeightLossPercent: Double
    public var highTrainingMonotony: Double

    public init(
        highScore: Double = 85,
        normalScore: Double = 70,
        cautionScore: Double = 55,
        lowScore: Double = 42,
        lowHRVZScore: Double = -1.0,
        highRHRDelta: Double = 5,
        poorSleepHours: Double = 6,
        poorSleepEfficiency: Double = 0.78,
        highSoreness: Double = 7,
        highPain: Double = 5,
        aggressiveWeightLossPercent: Double = 0.5,
        highTrainingMonotony: Double = 2.0
    ) {
        self.highScore = highScore
        self.normalScore = normalScore
        self.cautionScore = cautionScore
        self.lowScore = lowScore
        self.lowHRVZScore = lowHRVZScore
        self.highRHRDelta = highRHRDelta
        self.poorSleepHours = poorSleepHours
        self.poorSleepEfficiency = poorSleepEfficiency
        self.highSoreness = highSoreness
        self.highPain = highPain
        self.aggressiveWeightLossPercent = aggressiveWeightLossPercent
        self.highTrainingMonotony = highTrainingMonotony
    }
}

public struct PlateauThresholds: Codable, Equatable, Sendable {
    public var minimumExerciseExposures: Int
    public var minimumMuscleExposures: Int
    public var minimumAdherence: Double
    public var maxE1RMImprovementForPlateau: Double
    public var maxRepsAtLoadImprovementForPlateau: Double
    public var rirReliabilityMinimum: Double
    public var oneBadSessionIsNormalVariationLimit: Int

    public init(
        minimumExerciseExposures: Int = 4,
        minimumMuscleExposures: Int = 5,
        minimumAdherence: Double = 0.85,
        maxE1RMImprovementForPlateau: Double = 0.01,
        maxRepsAtLoadImprovementForPlateau: Double = 0.02,
        rirReliabilityMinimum: Double = 0.60,
        oneBadSessionIsNormalVariationLimit: Int = 1
    ) {
        self.minimumExerciseExposures = minimumExerciseExposures
        self.minimumMuscleExposures = minimumMuscleExposures
        self.minimumAdherence = minimumAdherence
        self.maxE1RMImprovementForPlateau = maxE1RMImprovementForPlateau
        self.maxRepsAtLoadImprovementForPlateau = maxRepsAtLoadImprovementForPlateau
        self.rirReliabilityMinimum = rirReliabilityMinimum
        self.oneBadSessionIsNormalVariationLimit = oneBadSessionIsNormalVariationLimit
    }
}

public struct SubstitutionThresholds: Codable, Equatable, Sendable {
    public var minimumCandidateScore: Double
    public var highPainScore: Double
    public var highStabilityDemand: Double
    public var lowLengthenedStimulusRatio: Double
    public var acceptableJointStressBuffer: Double

    public init(
        minimumCandidateScore: Double = 0.45,
        highPainScore: Double = 5,
        highStabilityDemand: Double = 7,
        lowLengthenedStimulusRatio: Double = 0.25,
        acceptableJointStressBuffer: Double = 1
    ) {
        self.minimumCandidateScore = minimumCandidateScore
        self.highPainScore = highPainScore
        self.highStabilityDemand = highStabilityDemand
        self.lowLengthenedStimulusRatio = lowLengthenedStimulusRatio
        self.acceptableJointStressBuffer = acceptableJointStressBuffer
    }
}

public struct MesocycleThresholds: Codable, Equatable, Sendable {
    public var addSetIncrement: Int
    public var reduceVolumePercentMin: Double
    public var reduceVolumePercentMax: Double
    public var deloadVolumeModifier: Double
    public var deloadLoadModifier: Double
    public var sorenessPersistenceHours: Double
    public var unexpectedPerformanceDrop: Double

    public init(
        addSetIncrement: Int = 2,
        reduceVolumePercentMin: Double = 0.10,
        reduceVolumePercentMax: Double = 0.30,
        deloadVolumeModifier: Double = 0.50,
        deloadLoadModifier: Double = 0.90,
        sorenessPersistenceHours: Double = 72,
        unexpectedPerformanceDrop: Double = 0.10
    ) {
        self.addSetIncrement = addSetIncrement
        self.reduceVolumePercentMin = reduceVolumePercentMin
        self.reduceVolumePercentMax = reduceVolumePercentMax
        self.deloadVolumeModifier = deloadVolumeModifier
        self.deloadLoadModifier = deloadLoadModifier
        self.sorenessPersistenceHours = sorenessPersistenceHours
        self.unexpectedPerformanceDrop = unexpectedPerformanceDrop
    }
}

public struct AdvancedMethodThresholds: Codable, Equatable, Sendable {
    public var maximumReadinessClassForBlock: ReadinessClassification
    public var maxPainScore: Double
    public var minTechniqueScore: Double
    public var maxVolumeStatus: MuscleTargetStatus

    public init(
        maximumReadinessClassForBlock: ReadinessClassification = .normal,
        maxPainScore: Double = 3,
        minTechniqueScore: Double = 0.85,
        maxVolumeStatus: MuscleTargetStatus = .productive
    ) {
        self.maximumReadinessClassForBlock = maximumReadinessClassForBlock
        self.maxPainScore = maxPainScore
        self.minTechniqueScore = minTechniqueScore
        self.maxVolumeStatus = maxVolumeStatus
    }
}

public struct NeuromuscularFatigueThresholds: Codable, Equatable, Sendable {
    public var elevatedScore: Double
    public var highScore: Double
    public var excessiveScore: Double
    public var multiMuscleDropMinimumCount: Int
    public var meaningfulPerformanceDrop: Double
    public var highSessionRPE: Double
    public var lowReadiness: Double
    public var highPain: Double
    public var highSoreness: Double
    public var highAxialScore: Double
    public var highLumbarScore: Double
    public var centralProxyMinimumSignalsForHigh: Int
    public var hrvOnlyCentralProxyCap: Double
    public var singleMuscleCentralProxyCap: Double
    public var highNeuralDemandThreshold: Double
    public var lowerSystemicDemandThreshold: Double
    public var highFailureRiskThreshold: Double

    public init(
        elevatedScore: Double = 45,
        highScore: Double = 65,
        excessiveScore: Double = 82,
        multiMuscleDropMinimumCount: Int = 2,
        meaningfulPerformanceDrop: Double = 0.05,
        highSessionRPE: Double = 8,
        lowReadiness: Double = 5,
        highPain: Double = 4,
        highSoreness: Double = 7,
        highAxialScore: Double = 65,
        highLumbarScore: Double = 65,
        centralProxyMinimumSignalsForHigh: Int = 3,
        hrvOnlyCentralProxyCap: Double = 45,
        singleMuscleCentralProxyCap: Double = 40,
        highNeuralDemandThreshold: Double = 7,
        lowerSystemicDemandThreshold: Double = 4,
        highFailureRiskThreshold: Double = 7
    ) {
        self.elevatedScore = elevatedScore
        self.highScore = highScore
        self.excessiveScore = excessiveScore
        self.multiMuscleDropMinimumCount = multiMuscleDropMinimumCount
        self.meaningfulPerformanceDrop = meaningfulPerformanceDrop
        self.highSessionRPE = highSessionRPE
        self.lowReadiness = lowReadiness
        self.highPain = highPain
        self.highSoreness = highSoreness
        self.highAxialScore = highAxialScore
        self.highLumbarScore = highLumbarScore
        self.centralProxyMinimumSignalsForHigh = centralProxyMinimumSignalsForHigh
        self.hrvOnlyCentralProxyCap = hrvOnlyCentralProxyCap
        self.singleMuscleCentralProxyCap = singleMuscleCentralProxyCap
        self.highNeuralDemandThreshold = highNeuralDemandThreshold
        self.lowerSystemicDemandThreshold = lowerSystemicDemandThreshold
        self.highFailureRiskThreshold = highFailureRiskThreshold
    }
}
