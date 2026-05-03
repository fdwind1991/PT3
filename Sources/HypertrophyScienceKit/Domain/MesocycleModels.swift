import Foundation
import PT3Core

public enum MesocycleAdjustmentType: String, Codable, CaseIterable, Sendable {
    case addSets
    case removeSets
    case maintain
    case redistributeVolume
    case substituteExercise
    case deload
    case blockAdvancedMethods
    case adjustFailureExposure
    case adjustFrequency
}

public struct PlannedExerciseAdjustment: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var type: MesocycleAdjustmentType
    public var muscleId: MuscleId?
    public var exerciseId: EntityID?
    public var setDelta: Int
    public var volumeMultiplier: Double
    public var rirFloor: Double?
    public var explanation: String

    public init(
        id: String = UUID().uuidString,
        type: MesocycleAdjustmentType,
        muscleId: MuscleId? = nil,
        exerciseId: EntityID? = nil,
        setDelta: Int = 0,
        volumeMultiplier: Double = 1,
        rirFloor: Double? = nil,
        explanation: String
    ) {
        self.id = id
        self.type = type
        self.muscleId = muscleId
        self.exerciseId = exerciseId
        self.setDelta = setDelta
        self.volumeMultiplier = volumeMultiplier
        self.rirFloor = rirFloor
        self.explanation = explanation
    }
}

public struct MesocycleAdjustmentPlan: Codable, Equatable, Sendable {
    public var weekNumber: Int
    public var adjustments: [PlannedExerciseAdjustment]
    public var recommendations: [CoachRecommendation]
    public var confidence: Double

    public init(
        weekNumber: Int,
        adjustments: [PlannedExerciseAdjustment],
        recommendations: [CoachRecommendation],
        confidence: Double
    ) {
        self.weekNumber = weekNumber
        self.adjustments = adjustments
        self.recommendations = recommendations
        self.confidence = confidence.hsClamped01()
    }
}
