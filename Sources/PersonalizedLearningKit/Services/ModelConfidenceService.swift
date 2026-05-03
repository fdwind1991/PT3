import Foundation

public enum PersonalizationConfidenceBand: String, Codable, CaseIterable, Sendable {
    case low
    case moderate
    case good
    case high
}

public struct ModelConfidenceInput: Codable, Equatable, Sendable {
    public var dataPoints: Int
    public var minimumDataPoints: Int
    public var outcomeConsistency: Double
    public var recencyScore: Double
    public var missingDataRatio: Double
    public var rirReliability: RIRReliabilityClassification
    public var healthKitAvailability: Double
    public var adherenceScore: Double
    public var measurementQuality: Double

    public init(
        dataPoints: Int,
        minimumDataPoints: Int,
        outcomeConsistency: Double,
        recencyScore: Double = 0.7,
        missingDataRatio: Double = 0,
        rirReliability: RIRReliabilityClassification = .unknown,
        healthKitAvailability: Double = 0.5,
        adherenceScore: Double = 0.7,
        measurementQuality: Double = 0.7
    ) {
        self.dataPoints = max(0, dataPoints)
        self.minimumDataPoints = max(1, minimumDataPoints)
        self.outcomeConsistency = outcomeConsistency.plClamped01()
        self.recencyScore = recencyScore.plClamped01()
        self.missingDataRatio = missingDataRatio.plClamped01()
        self.rirReliability = rirReliability
        self.healthKitAvailability = healthKitAvailability.plClamped01()
        self.adherenceScore = adherenceScore.plClamped01()
        self.measurementQuality = measurementQuality.plClamped01()
    }
}

public struct ModelConfidenceResult: Codable, Equatable, Sendable {
    public var score: Double
    public var band: PersonalizationConfidenceBand
    public var explanation: String

    public init(score: Double, band: PersonalizationConfidenceBand, explanation: String) {
        self.score = score.plClamped01()
        self.band = band
        self.explanation = explanation
    }
}

public struct ModelConfidenceService: Sendable {
    public var configuration: PersonalizedLearningConfiguration

    public init(configuration: PersonalizedLearningConfiguration = .standard) {
        self.configuration = configuration
    }

    public func confidence(for input: ModelConfidenceInput) -> ModelConfidenceResult {
        let dataRatio = (Double(input.dataPoints) / Double(input.minimumDataPoints * 2)).plClamped01()
        let rirPenalty = rirPenalty(for: input.rirReliability)
        let score = (
            dataRatio * 0.28
            + input.outcomeConsistency * 0.22
            + input.recencyScore * 0.14
            + input.adherenceScore * 0.12
            + input.measurementQuality * 0.12
            + input.healthKitAvailability * 0.06
            + (1 - input.missingDataRatio) * 0.06
            - rirPenalty
        ).plClamped01()
        return ModelConfidenceResult(
            score: score,
            band: band(for: score),
            explanation: explanation(score: score, input: input)
        )
    }

    private func rirPenalty(for reliability: RIRReliabilityClassification) -> Double {
        switch reliability {
        case .reliable: return 0
        case .moderate: return 0.04
        case .unknown: return 0.08
        case .unreliable: return 0.16
        }
    }

    private func band(for score: Double) -> PersonalizationConfidenceBand {
        if score < configuration.thresholds.lowConfidence { return .low }
        if score < configuration.thresholds.moderateConfidence { return .moderate }
        if score < configuration.thresholds.goodConfidence { return .good }
        return .high
    }

    private func explanation(score: Double, input: ModelConfidenceInput) -> String {
        if input.dataPoints < input.minimumDataPoints {
            return "Nog onvoldoende persoonlijke datapunten; evidence-informed defaults blijven leidend."
        }
        if input.missingDataRatio > 0.35 {
            return "Confidence is beperkt doordat een deel van de relevante signalen ontbreekt."
        }
        if input.rirReliability == .unreliable {
            return "RIR-invoer lijkt wisselend; performance trend en sessie-RPE krijgen meer gewicht."
        }
        return "Confidence gebaseerd op datavolume, consistentie, recente metingen, adherence en meetkwaliteit."
    }
}

public struct RIRReliabilityService: Sendable {
    public init() {}

    public func evaluate(_ input: RIRReliabilityInput) -> RIRReliabilityModel {
        guard input.predictedReps.count >= 3, input.predictedReps.count == input.actualReps.count else {
            return RIRReliabilityModel(
                classification: .unknown,
                score: 35,
                confidenceImpact: 0.55,
                suggestedRIRWeight: 0.45,
                explanation: "Te weinig vergelijkbare sets om RIR-betrouwbaarheid stevig te beoordelen."
            )
        }

        let errors = zip(input.predictedReps, input.actualReps).map { abs($0 - $1) }
        let averageError = errors.plAverage
        let repErrorPenalty = averageError * 11
        let mismatchPenalty = input.rpeRIRMismatchAverage * 5
        let repeatedLoadPenalty = input.repeatedLoadVariation * 28
        let unexplainedPenalty = input.unexplainedPerformanceVariation * 28
        let calibrationBonus = Double(min(input.failureExposureCalibrationCount, 4)) * 4
        let baseScore = 100 - repErrorPenalty - mismatchPenalty - repeatedLoadPenalty - unexplainedPenalty + calibrationBonus
        let score = baseScore.plClampedScore()
        let classification: RIRReliabilityClassification
        if score >= 75 {
            classification = .reliable
        } else if score >= 55 {
            classification = .moderate
        } else {
            classification = .unreliable
        }
        return RIRReliabilityModel(
            classification: classification,
            score: score,
            confidenceImpact: (score / 100).plClamped01(),
            suggestedRIRWeight: suggestedRIRWeight(for: classification),
            explanation: "RIR reliability gebruikt reps-voorspelling, RPE/RIR-match en variatie bij vergelijkbare loads."
        )
    }

    private func suggestedRIRWeight(for classification: RIRReliabilityClassification) -> Double {
        switch classification {
        case .reliable: return 1
        case .moderate: return 0.65
        case .unreliable: return 0.35
        case .unknown: return 0.45
        }
    }
}
