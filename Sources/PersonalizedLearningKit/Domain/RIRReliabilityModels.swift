import Foundation

public enum RIRReliabilityClassification: String, Codable, CaseIterable, Sendable {
    case reliable
    case moderate
    case unreliable
    case unknown
}

public struct RIRReliabilityInput: Codable, Equatable, Sendable {
    public var predictedReps: [Double]
    public var actualReps: [Double]
    public var rpeRIRMismatchAverage: Double
    public var repeatedLoadVariation: Double
    public var unexplainedPerformanceVariation: Double
    public var failureExposureCalibrationCount: Int

    public init(
        predictedReps: [Double] = [],
        actualReps: [Double] = [],
        rpeRIRMismatchAverage: Double = 0,
        repeatedLoadVariation: Double = 0,
        unexplainedPerformanceVariation: Double = 0,
        failureExposureCalibrationCount: Int = 0
    ) {
        self.predictedReps = predictedReps.map { max(0, $0) }
        self.actualReps = actualReps.map { max(0, $0) }
        self.rpeRIRMismatchAverage = rpeRIRMismatchAverage.plClamped(to: 0...10)
        self.repeatedLoadVariation = repeatedLoadVariation.plClamped01()
        self.unexplainedPerformanceVariation = unexplainedPerformanceVariation.plClamped01()
        self.failureExposureCalibrationCount = max(0, failureExposureCalibrationCount)
    }
}

public struct RIRReliabilityModel: Codable, Equatable, Sendable {
    public var classification: RIRReliabilityClassification
    public var score: Double
    public var confidenceImpact: Double
    public var suggestedRIRWeight: Double
    public var explanation: String

    public init(
        classification: RIRReliabilityClassification,
        score: Double,
        confidenceImpact: Double,
        suggestedRIRWeight: Double,
        explanation: String
    ) {
        self.classification = classification
        self.score = score.plClampedScore()
        self.confidenceImpact = confidenceImpact.plClamped01()
        self.suggestedRIRWeight = suggestedRIRWeight.plClamped01()
        self.explanation = explanation
    }
}
