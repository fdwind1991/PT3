import Foundation

public struct RecoveryBaseline: Equatable, Sendable {
    public var hrvSDNN: Double?
    public var restingHeartRate: Double?
    public var sleepDurationHours: Double
    public var chronicWorkload: Double

    public init(
        hrvSDNN: Double? = nil,
        restingHeartRate: Double? = nil,
        sleepDurationHours: Double = 7.5,
        chronicWorkload: Double = 1
    ) {
        self.hrvSDNN = hrvSDNN
        self.restingHeartRate = restingHeartRate
        self.sleepDurationHours = sleepDurationHours
        self.chronicWorkload = chronicWorkload
    }
}

public struct ReadinessContributor: Equatable, Sendable {
    public var name: String
    public var score: Double
    public var weight: Double
    public var explanation: String

    public init(name: String, score: Double, weight: Double, explanation: String) {
        self.name = name
        self.score = score
        self.weight = weight
        self.explanation = explanation
    }
}

public struct ReadinessResult: Equatable, Sendable {
    public var score: Double
    public var recommendation: String
    public var contributors: [ReadinessContributor]

    public init(score: Double, recommendation: String, contributors: [ReadinessContributor]) {
        self.score = score
        self.recommendation = recommendation
        self.contributors = contributors
    }
}

public struct RecoveryEngine: Sendable {
    public init() {}

    public func calculateReadiness(metric: RecoveryMetric, baseline: RecoveryBaseline) -> ReadinessResult {
        var contributors: [ReadinessContributor] = []

        if let hrv = metric.hrvSDNN, let baselineHRV = baseline.hrvSDNN, baselineHRV > 0 {
            let deviation = (hrv - baselineHRV) / baselineHRV
            let score = (70 + deviation * 120).clampedScore()
            contributors.append(ReadinessContributor(
                name: "HRV",
                score: score,
                weight: 0.18,
                explanation: "HRV is \(Int(deviation * 100))% ten opzichte van je baseline."
            ))
        }

        if let resting = metric.restingHeartRate, let baselineRHR = baseline.restingHeartRate, baselineRHR > 0 {
            let deviation = (resting - baselineRHR) / baselineRHR
            let score = (72 - deviation * 170).clampedScore()
            contributors.append(ReadinessContributor(
                name: "Rusthartslag",
                score: score,
                weight: 0.14,
                explanation: "Rusthartslag wijkt \(Int(deviation * 100))% af van baseline."
            ))
        }

        if let sleep = metric.sleepDurationHours {
            let ratio = min(sleep / max(1, baseline.sleepDurationHours), 1.15)
            contributors.append(ReadinessContributor(
                name: "Slaapduur",
                score: (ratio * 82).clampedScore(),
                weight: 0.18,
                explanation: "\(String(format: "%.1f", sleep)) uur slaap ten opzichte van je normale behoefte."
            ))
        }

        if let sleepQuality = metric.sleepQuality {
            contributors.append(ReadinessContributor(
                name: "Slaapkwaliteit",
                score: (sleepQuality * 10).clampedScore(),
                weight: 0.08,
                explanation: "Subjectieve of HealthKit-afgeleide slaapkwaliteit."
            ))
        }

        if let subjective = metric.subjectiveReadiness {
            contributors.append(ReadinessContributor(
                name: "Subjectief",
                score: (subjective * 10).clampedScore(),
                weight: 0.17,
                explanation: "Eigen readiness blijft zwaar meewegen."
            ))
        }

        if let soreness = metric.sorenessScore {
            contributors.append(ReadinessContributor(
                name: "Spierpijn",
                score: (100 - soreness * 10).clampedScore(),
                weight: 0.12,
                explanation: "Hogere spierpijn verlaagt vooral volumeadvies."
            ))
        }

        if let stress = metric.stressScore {
            contributors.append(ReadinessContributor(
                name: "Stress",
                score: (100 - stress * 9).clampedScore(),
                weight: 0.07,
                explanation: "Stress beïnvloedt herstelcapaciteit, maar beslist niet alleen."
            ))
        }

        if let previousPerformance = metric.previousSessionPerformance {
            contributors.append(ReadinessContributor(
                name: "Vorige prestatie",
                score: (previousPerformance * 100).clampedScore(),
                weight: 0.08,
                explanation: "Prestatiekwaliteit uit de vorige sessie."
            ))
        }

        if let acwr = metric.acuteChronicWorkloadRatio {
            let score: Double
            switch acwr {
            case ..<0.75:
                score = 72
            case 0.75...1.25:
                score = 88
            case 1.25...1.5:
                score = 66
            default:
                score = 44
            }
            contributors.append(ReadinessContributor(
                name: "Load ratio",
                score: score,
                weight: 0.08,
                explanation: "Acute:chronic workload ratio is \(String(format: "%.2f", acwr))."
            ))
        }

        guard !contributors.isEmpty else {
            return ReadinessResult(
                score: metric.calculatedReadiness ?? 70,
                recommendation: "Normaal trainen: er is nog niet genoeg hersteldata voor autoregulatie.",
                contributors: []
            )
        }

        let totalWeight = contributors.reduce(0) { $0 + $1.weight }
        let weighted = contributors.reduce(0) { $0 + $1.score * $1.weight } / max(0.01, totalWeight)
        let score = weighted.clampedScore()
        let recommendation: String
        switch score {
        case 85...:
            recommendation = "Zwaarder mag, maar voeg alleen volume toe als een spier onder target zit."
        case 68..<85:
            recommendation = "Normaal trainen."
        case 52..<68:
            recommendation = "Lichter trainen: houd RIR hoger en verleng rust waar nodig."
        default:
            recommendation = "Deload/light day: verlaag volume 20-40% en beperk failure exposure."
        }

        return ReadinessResult(score: score, recommendation: recommendation, contributors: contributors)
    }
}
