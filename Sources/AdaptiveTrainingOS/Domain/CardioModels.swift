import Foundation
import PT3Core
import HypertrophyScienceKit

public enum AdaptiveTrend: String, Codable, CaseIterable, Sendable {
    case improving
    case stable
    case declining
    case noisy
    case insufficientData
}

public enum CardioConditioningStatus: String, Codable, CaseIterable, Sendable {
    case poor
    case belowTarget
    case adequate
    case good
    case excellent
    case unknown
}

public enum CardioPrescriptionType: String, Codable, CaseIterable, Sendable {
    case walk
    case inclineWalk
    case cycling
    case easyRun
    case rower
    case intervals
    case recoveryWalk
}

public enum CardioPrescriptionGoal: String, Codable, CaseIterable, Sendable {
    case recovery
    case aerobicBase
    case workCapacity
    case fatLossSupport
    case healthMinimum
    case deloadSupport
}

public enum CardioTimingPreference: String, Codable, CaseIterable, Sendable {
    case morning
    case afterResistance
    case separateBy3hPlus
    case evening
    case flexible
}

public enum HeartRateZoneMethod: String, Codable, CaseIterable, Sendable {
    case userManual
    case appleHealth
    case heartRateReserve
    case maxHeartRateEstimate
    case historicalWorkoutModel
    case insufficientData
}

public enum InterferenceRecommendation: String, Codable, CaseIterable, Sendable {
    case safe
    case acceptable
    case separateFromLegs
    case reduceDuration
    case reduceIntensity
    case avoidToday
}

public struct CardioStatusSnapshot: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var date: Date
    public var vo2Max: Double?
    public var vo2MaxTrend: AdaptiveTrend
    public var restingHeartRate: Double?
    public var restingHeartRateTrend: AdaptiveTrend
    public var walkingHeartRateAverage: Double?
    public var walkingHeartRateTrend: AdaptiveTrend
    public var heartRateRecovery: Double?
    public var hrvSDNN: Double?
    public var hrvTrend: AdaptiveTrend
    public var weeklyZone1Minutes: Double
    public var weeklyZone2Minutes: Double
    public var weeklyZone3Minutes: Double
    public var weeklyZone4Minutes: Double
    public var weeklyZone5Minutes: Double
    public var weeklySteps: Int
    public var averageDailySteps: Int
    public var activeEnergy: Double?
    public var cardioLoad7d: Double
    public var cardioLoad28d: Double
    public var aerobicBaseScore: Double
    public var conditioningStatus: CardioConditioningStatus
    public var confidence: Double
    public var notes: String

    public init(
        userId: EntityID,
        date: Date = Date(),
        vo2Max: Double? = nil,
        vo2MaxTrend: AdaptiveTrend = .insufficientData,
        restingHeartRate: Double? = nil,
        restingHeartRateTrend: AdaptiveTrend = .insufficientData,
        walkingHeartRateAverage: Double? = nil,
        walkingHeartRateTrend: AdaptiveTrend = .insufficientData,
        heartRateRecovery: Double? = nil,
        hrvSDNN: Double? = nil,
        hrvTrend: AdaptiveTrend = .insufficientData,
        weeklyZone1Minutes: Double = 0,
        weeklyZone2Minutes: Double = 0,
        weeklyZone3Minutes: Double = 0,
        weeklyZone4Minutes: Double = 0,
        weeklyZone5Minutes: Double = 0,
        weeklySteps: Int = 0,
        averageDailySteps: Int = 0,
        activeEnergy: Double? = nil,
        cardioLoad7d: Double = 0,
        cardioLoad28d: Double = 0,
        aerobicBaseScore: Double = 0,
        conditioningStatus: CardioConditioningStatus = .unknown,
        confidence: Double = 0,
        notes: String = ""
    ) {
        self.userId = userId
        self.date = date
        self.vo2Max = vo2Max
        self.vo2MaxTrend = vo2MaxTrend
        self.restingHeartRate = restingHeartRate
        self.restingHeartRateTrend = restingHeartRateTrend
        self.walkingHeartRateAverage = walkingHeartRateAverage
        self.walkingHeartRateTrend = walkingHeartRateTrend
        self.heartRateRecovery = heartRateRecovery
        self.hrvSDNN = hrvSDNN
        self.hrvTrend = hrvTrend
        self.weeklyZone1Minutes = max(0, weeklyZone1Minutes)
        self.weeklyZone2Minutes = max(0, weeklyZone2Minutes)
        self.weeklyZone3Minutes = max(0, weeklyZone3Minutes)
        self.weeklyZone4Minutes = max(0, weeklyZone4Minutes)
        self.weeklyZone5Minutes = max(0, weeklyZone5Minutes)
        self.weeklySteps = max(0, weeklySteps)
        self.averageDailySteps = max(0, averageDailySteps)
        self.activeEnergy = activeEnergy
        self.cardioLoad7d = cardioLoad7d.adaptiveClampedScore()
        self.cardioLoad28d = cardioLoad28d.adaptiveClampedScore()
        self.aerobicBaseScore = aerobicBaseScore.adaptiveClampedScore()
        self.conditioningStatus = conditioningStatus
        self.confidence = confidence.adaptiveClamped01()
        self.notes = notes
    }

    public var zone12Minutes: Double {
        weeklyZone1Minutes + weeklyZone2Minutes
    }
}

public struct CardioPrescription: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var type: CardioPrescriptionType
    public var goal: CardioPrescriptionGoal
    public var durationMinutes: Int
    public var targetHeartRateMin: Int?
    public var targetHeartRateMax: Int?
    public var targetZone: Int?
    public var targetRPE: ClosedDurationRange
    public var preferredTiming: CardioTimingPreference
    public var interferenceRisk: Double
    public var lowerBodyFatigueRisk: Double
    public var explanation: String
    public var watchInstructions: String
    public var hapticAlertsEnabled: Bool
    public var completed: Bool

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        type: CardioPrescriptionType,
        goal: CardioPrescriptionGoal,
        durationMinutes: Int,
        targetHeartRateMin: Int? = nil,
        targetHeartRateMax: Int? = nil,
        targetZone: Int? = nil,
        targetRPE: ClosedDurationRange,
        preferredTiming: CardioTimingPreference,
        interferenceRisk: Double,
        lowerBodyFatigueRisk: Double,
        explanation: String,
        watchInstructions: String,
        hapticAlertsEnabled: Bool = true,
        completed: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.type = type
        self.goal = goal
        self.durationMinutes = max(1, durationMinutes)
        self.targetHeartRateMin = targetHeartRateMin
        self.targetHeartRateMax = targetHeartRateMax
        self.targetZone = targetZone
        self.targetRPE = targetRPE
        self.preferredTiming = preferredTiming
        self.interferenceRisk = interferenceRisk.adaptiveClampedScore()
        self.lowerBodyFatigueRisk = lowerBodyFatigueRisk.adaptiveClampedScore()
        self.explanation = explanation
        self.watchInstructions = watchInstructions
        self.hapticAlertsEnabled = hapticAlertsEnabled
        self.completed = completed
    }
}

public struct InterferenceRiskProfile: Codable, Equatable, Sendable {
    public var cardioType: CardioPrescriptionType
    public var intensityZone: Int
    public var durationMinutes: Int
    public var proximityToLegTrainingHours: Double?
    public var lowerBodyMuscleDamageRisk: Double
    public var glycogenDemand: Double
    public var systemicFatigueCost: Double
    public var interferenceRiskScore: Double
    public var recommendation: InterferenceRecommendation

    public init(
        cardioType: CardioPrescriptionType,
        intensityZone: Int,
        durationMinutes: Int,
        proximityToLegTrainingHours: Double? = nil,
        lowerBodyMuscleDamageRisk: Double,
        glycogenDemand: Double,
        systemicFatigueCost: Double,
        interferenceRiskScore: Double,
        recommendation: InterferenceRecommendation
    ) {
        self.cardioType = cardioType
        self.intensityZone = max(1, min(5, intensityZone))
        self.durationMinutes = max(1, durationMinutes)
        self.proximityToLegTrainingHours = proximityToLegTrainingHours
        self.lowerBodyMuscleDamageRisk = lowerBodyMuscleDamageRisk.adaptiveClampedScore()
        self.glycogenDemand = glycogenDemand.adaptiveClampedScore()
        self.systemicFatigueCost = systemicFatigueCost.adaptiveClampedScore()
        self.interferenceRiskScore = interferenceRiskScore.adaptiveClampedScore()
        self.recommendation = recommendation
    }
}

public struct HeartRateZoneModel: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var zone1Min: Int
    public var zone1Max: Int
    public var zone2Min: Int
    public var zone2Max: Int
    public var zone3Min: Int
    public var zone3Max: Int
    public var zone4Min: Int
    public var zone4Max: Int
    public var zone5Min: Int
    public var zone5Max: Int
    public var method: HeartRateZoneMethod
    public var confidence: Double
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        zone1Min: Int,
        zone1Max: Int,
        zone2Min: Int,
        zone2Max: Int,
        zone3Min: Int,
        zone3Max: Int,
        zone4Min: Int,
        zone4Max: Int,
        zone5Min: Int,
        zone5Max: Int,
        method: HeartRateZoneMethod,
        confidence: Double,
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.zone1Min = zone1Min
        self.zone1Max = zone1Max
        self.zone2Min = zone2Min
        self.zone2Max = zone2Max
        self.zone3Min = zone3Min
        self.zone3Max = zone3Max
        self.zone4Min = zone4Min
        self.zone4Max = zone4Max
        self.zone5Min = zone5Min
        self.zone5Max = zone5Max
        self.method = method
        self.confidence = confidence.adaptiveClamped01()
        self.lastUpdated = lastUpdated
    }

    public static func insufficientData(userId: EntityID, date: Date = Date()) -> HeartRateZoneModel {
        HeartRateZoneModel(
            userId: userId,
            zone1Min: 0,
            zone1Max: 0,
            zone2Min: 0,
            zone2Max: 0,
            zone3Min: 0,
            zone3Max: 0,
            zone4Min: 0,
            zone4Max: 0,
            zone5Min: 0,
            zone5Max: 0,
            method: .insufficientData,
            confidence: 0.1,
            lastUpdated: date
        )
    }
}

public struct CardioConditioningInput: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var date: Date
    public var vo2Max: Double?
    public var vo2MaxTrend: AdaptiveTrend
    public var vo2MaxSamples: Int
    public var restingHeartRate: Double?
    public var restingHeartRateDelta28d: Double?
    public var walkingHeartRateAverage: Double?
    public var walkingHeartRateDelta28d: Double?
    public var heartRateRecovery: Double?
    public var hrvSDNN: Double?
    public var hrvTrend: AdaptiveTrend
    public var weeklyZoneMinutes: [Int: Double]
    public var weeklySteps: Int
    public var activeEnergy: Double?
    public var cardioLoad7d: Double
    public var cardioLoad28d: Double
    public var dataDays: Int

    public init(
        userId: EntityID,
        date: Date = Date(),
        vo2Max: Double? = nil,
        vo2MaxTrend: AdaptiveTrend = .insufficientData,
        vo2MaxSamples: Int = 0,
        restingHeartRate: Double? = nil,
        restingHeartRateDelta28d: Double? = nil,
        walkingHeartRateAverage: Double? = nil,
        walkingHeartRateDelta28d: Double? = nil,
        heartRateRecovery: Double? = nil,
        hrvSDNN: Double? = nil,
        hrvTrend: AdaptiveTrend = .insufficientData,
        weeklyZoneMinutes: [Int: Double] = [:],
        weeklySteps: Int = 0,
        activeEnergy: Double? = nil,
        cardioLoad7d: Double = 0,
        cardioLoad28d: Double = 0,
        dataDays: Int = 0
    ) {
        self.userId = userId
        self.date = date
        self.vo2Max = vo2Max
        self.vo2MaxTrend = vo2MaxTrend
        self.vo2MaxSamples = max(0, vo2MaxSamples)
        self.restingHeartRate = restingHeartRate
        self.restingHeartRateDelta28d = restingHeartRateDelta28d
        self.walkingHeartRateAverage = walkingHeartRateAverage
        self.walkingHeartRateDelta28d = walkingHeartRateDelta28d
        self.heartRateRecovery = heartRateRecovery
        self.hrvSDNN = hrvSDNN
        self.hrvTrend = hrvTrend
        self.weeklyZoneMinutes = weeklyZoneMinutes.mapValues { max(0, $0) }
        self.weeklySteps = max(0, weeklySteps)
        self.activeEnergy = activeEnergy
        self.cardioLoad7d = cardioLoad7d.adaptiveClampedScore()
        self.cardioLoad28d = cardioLoad28d.adaptiveClampedScore()
        self.dataDays = max(0, dataDays)
    }
}
