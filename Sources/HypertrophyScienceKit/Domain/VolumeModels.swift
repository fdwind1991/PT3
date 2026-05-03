import Foundation
import PT3Core

public enum MuscleTargetStatus: String, Codable, CaseIterable, Sendable {
    case underdosed
    case productive
    case high
    case excessive
    case recoveryLimited
}

public enum PerformanceTrend: String, Codable, CaseIterable, Sendable {
    case improving
    case stable
    case declining
    case noisy
    case insufficientData
}

public struct WeeklyMuscleTarget: Identifiable, Codable, Equatable, Sendable {
    public var id: MuscleId { muscleId }
    public var muscleId: MuscleId
    public var minimumEffectiveSets: Double
    public var adaptiveTargetMin: Double
    public var adaptiveTargetMax: Double
    public var maximumRecoverableSets: Double
    public var frequencyTarget: Int
    public var perSessionSoftCap: Double
    public var perSessionHardCap: Double
    public var lengthenedStimulusTargetRatio: Double
    public var directIsolationNeed: Double
    public var currentStatus: MuscleTargetStatus

    public init(
        muscleId: MuscleId,
        minimumEffectiveSets: Double,
        adaptiveTargetMin: Double,
        adaptiveTargetMax: Double,
        maximumRecoverableSets: Double,
        frequencyTarget: Int,
        perSessionSoftCap: Double,
        perSessionHardCap: Double,
        lengthenedStimulusTargetRatio: Double,
        directIsolationNeed: Double,
        currentStatus: MuscleTargetStatus = .productive
    ) {
        self.muscleId = muscleId
        self.minimumEffectiveSets = minimumEffectiveSets
        self.adaptiveTargetMin = adaptiveTargetMin
        self.adaptiveTargetMax = adaptiveTargetMax
        self.maximumRecoverableSets = maximumRecoverableSets
        self.frequencyTarget = frequencyTarget
        self.perSessionSoftCap = perSessionSoftCap
        self.perSessionHardCap = perSessionHardCap
        self.lengthenedStimulusTargetRatio = lengthenedStimulusTargetRatio.hsClamped01()
        self.directIsolationNeed = directIsolationNeed.hsClamped01()
        self.currentStatus = currentStatus
    }
}

public struct MuscleSessionVolume: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var muscleId: MuscleId
    public var date: Date
    public var effectiveSets: Double
    public var fractionalSets: Double
    public var localFatigue: Double
    public var systemicFatigue: Double

    public init(
        id: String = UUID().uuidString,
        muscleId: MuscleId,
        date: Date,
        effectiveSets: Double,
        fractionalSets: Double,
        localFatigue: Double,
        systemicFatigue: Double
    ) {
        self.id = id
        self.muscleId = muscleId
        self.date = date
        self.effectiveSets = effectiveSets
        self.fractionalSets = fractionalSets
        self.localFatigue = localFatigue
        self.systemicFatigue = systemicFatigue
    }
}

public struct MuscleVolumeSummary: Identifiable, Codable, Equatable, Sendable {
    public var id: MuscleId { muscleId }
    public var muscleId: MuscleId
    public var directSets: Double
    public var indirectSets: Double
    public var fractionalSets: Double
    public var effectiveSets: Double
    public var lengthenedEffectiveSets: Double
    public var shortenedEffectiveSets: Double
    public var fatigueScore: Double
    public var recoveryDebt: Double
    public var averageRIR: Double?
    public var failureExposure: Double
    public var advancedMethodExposure: Double
    public var jointStressExposure: Double
    public var performanceTrend: PerformanceTrend
    public var status: MuscleTargetStatus
    public var target: WeeklyMuscleTarget
    public var sessions: [MuscleSessionVolume]

    public init(
        muscleId: MuscleId,
        directSets: Double,
        indirectSets: Double,
        fractionalSets: Double,
        effectiveSets: Double,
        lengthenedEffectiveSets: Double,
        shortenedEffectiveSets: Double,
        fatigueScore: Double,
        recoveryDebt: Double,
        averageRIR: Double?,
        failureExposure: Double,
        advancedMethodExposure: Double,
        jointStressExposure: Double,
        performanceTrend: PerformanceTrend,
        status: MuscleTargetStatus,
        target: WeeklyMuscleTarget,
        sessions: [MuscleSessionVolume]
    ) {
        self.muscleId = muscleId
        self.directSets = directSets
        self.indirectSets = indirectSets
        self.fractionalSets = fractionalSets
        self.effectiveSets = effectiveSets
        self.lengthenedEffectiveSets = lengthenedEffectiveSets
        self.shortenedEffectiveSets = shortenedEffectiveSets
        self.fatigueScore = fatigueScore
        self.recoveryDebt = recoveryDebt
        self.averageRIR = averageRIR
        self.failureExposure = failureExposure
        self.advancedMethodExposure = advancedMethodExposure
        self.jointStressExposure = jointStressExposure
        self.performanceTrend = performanceTrend
        self.status = status
        self.target = target
        self.sessions = sessions
    }

    public var lengthenedStimulusRatio: Double {
        guard effectiveSets > 0 else { return 0 }
        return lengthenedEffectiveSets / effectiveSets
    }
}

public struct MuscleBalanceRatios: Codable, Equatable, Sendable {
    public var pushPull: Double
    public var chestBack: Double
    public var anteriorLateralPosteriorDelt: [String: Double]
    public var upperChestMidLowerChest: Double
    public var bicepsTriceps: Double
    public var quadHamstring: Double
    public var quadGlute: Double
    public var gastrocSoleus: Double
    public var upperBackLats: Double
    public var spinalErectorFatigueToBackStimulus: Double
    public var adductorsAbductors: Double
    public var absDirectToBracingOnly: Double

    public init(
        pushPull: Double,
        chestBack: Double,
        anteriorLateralPosteriorDelt: [String: Double],
        upperChestMidLowerChest: Double,
        bicepsTriceps: Double,
        quadHamstring: Double,
        quadGlute: Double,
        gastrocSoleus: Double,
        upperBackLats: Double,
        spinalErectorFatigueToBackStimulus: Double,
        adductorsAbductors: Double,
        absDirectToBracingOnly: Double
    ) {
        self.pushPull = pushPull
        self.chestBack = chestBack
        self.anteriorLateralPosteriorDelt = anteriorLateralPosteriorDelt
        self.upperChestMidLowerChest = upperChestMidLowerChest
        self.bicepsTriceps = bicepsTriceps
        self.quadHamstring = quadHamstring
        self.quadGlute = quadGlute
        self.gastrocSoleus = gastrocSoleus
        self.upperBackLats = upperBackLats
        self.spinalErectorFatigueToBackStimulus = spinalErectorFatigueToBackStimulus
        self.adductorsAbductors = adductorsAbductors
        self.absDirectToBracingOnly = absDirectToBracingOnly
    }
}

public struct WeeklyMuscleVolumeReport: Codable, Equatable, Sendable {
    public var weekStart: Date
    public var weekEnd: Date
    public var summaries: [MuscleVolumeSummary]
    public var balanceRatios: MuscleBalanceRatios
    public var systemicFatigue: Double
    public var confidence: Double

    public init(
        weekStart: Date,
        weekEnd: Date,
        summaries: [MuscleVolumeSummary],
        balanceRatios: MuscleBalanceRatios,
        systemicFatigue: Double,
        confidence: Double
    ) {
        self.weekStart = weekStart
        self.weekEnd = weekEnd
        self.summaries = summaries
        self.balanceRatios = balanceRatios
        self.systemicFatigue = systemicFatigue
        self.confidence = confidence.hsClamped01()
    }

    public func summary(for muscleId: MuscleId) -> MuscleVolumeSummary? {
        summaries.first { $0.muscleId == muscleId }
    }
}
