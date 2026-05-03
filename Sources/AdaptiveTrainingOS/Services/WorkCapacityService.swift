import Foundation

public struct WorkCapacityService: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func makeProfile(from input: WorkCapacityInput) -> WorkCapacityProfile {
        let performanceDropScore = (1 - min(1, input.intraSessionPerformanceDrop / configuration.workCapacity.excessivePerformanceDrop)) * 25
        let restScore = input.averageRestTimeEfficiency * 20
        let recoveryScore = input.postSessionRecoveryQuality * 0.22
        let cardioScore = input.cardioStatus.aerobicBaseScore * 0.18
        let volumeScore = input.volumeToleranceScore * 0.18
        let rpePenalty = max(0, input.sessionRPEAverage - 7.5) * 5
        let hrRecoveryBonus = input.heartRateRecoveryBetweenSets.map { min(8, max(0, ($0 - 12) / 3)) } ?? 0

        let score = (performanceDropScore + restScore + recoveryScore + cardioScore + volumeScore + hrRecoveryBonus - rpePenalty).adaptiveClampedScore()
        let trend: AdaptiveTrend
        if input.intraSessionPerformanceDrop > configuration.workCapacity.excessivePerformanceDrop || input.postSessionRecoveryQuality < configuration.workCapacity.poorPostSessionRecovery {
            trend = .declining
        } else if score >= 70 {
            trend = .improving
        } else {
            trend = .stable
        }
        let confidence = min(0.9, Double(input.dataPoints) / Double(configuration.workCapacity.highConfidenceDataPoints) * 0.75 + 0.15)

        return WorkCapacityProfile(
            userId: input.userId,
            score: score,
            trend: trend,
            averageSessionDurationTolerance: estimatedSessionDurationTolerance(score: score, input: input),
            restTimeEfficiency: input.averageRestTimeEfficiency,
            intraSessionPerformanceDrop: input.intraSessionPerformanceDrop,
            postSessionRecoveryQuality: input.postSessionRecoveryQuality,
            cardioSupportScore: input.cardioStatus.aerobicBaseScore,
            confidence: confidence
        )
    }

    private func estimatedSessionDurationTolerance(score: Double, input: WorkCapacityInput) -> Double {
        let base = 55 + score * 0.45
        let rpeAdjustment = input.sessionRPEAverage > 8 ? -10.0 : 0.0
        return max(35, base + rpeAdjustment)
    }
}
