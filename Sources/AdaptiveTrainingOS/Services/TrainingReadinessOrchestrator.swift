import Foundation
import HypertrophyScienceKit

public struct TrainingReadinessSummary: Codable, Equatable, Sendable {
    public var readinessDecision: ReadinessDecision
    public var neuromuscularProfile: NeuromuscularFatigueProfile
    public var neuromuscularDecision: NeuromuscularFatigueDecision
    public var cardioStatus: CardioStatusSnapshot
    public var workCapacity: WorkCapacityProfile?
    public var blockedSignals: [String]
    public var confidence: Double

    public init(
        readinessDecision: ReadinessDecision,
        neuromuscularProfile: NeuromuscularFatigueProfile,
        neuromuscularDecision: NeuromuscularFatigueDecision,
        cardioStatus: CardioStatusSnapshot,
        workCapacity: WorkCapacityProfile? = nil,
        blockedSignals: [String],
        confidence: Double
    ) {
        self.readinessDecision = readinessDecision
        self.neuromuscularProfile = neuromuscularProfile
        self.neuromuscularDecision = neuromuscularDecision
        self.cardioStatus = cardioStatus
        self.workCapacity = workCapacity
        self.blockedSignals = blockedSignals.adaptiveUniquedPreservingOrder()
        self.confidence = confidence.adaptiveClamped01()
    }
}

public struct TrainingReadinessOrchestrator: Sendable {
    public var recoveryReadinessService: RecoveryReadinessService
    public var neuromuscularFatigueService: NeuromuscularFatigueService
    public var cardioConditioningService: CardioConditioningService
    public var workCapacityService: WorkCapacityService

    public init(
        recoveryReadinessService: RecoveryReadinessService = RecoveryReadinessService(),
        neuromuscularFatigueService: NeuromuscularFatigueService = NeuromuscularFatigueService(),
        cardioConditioningService: CardioConditioningService = CardioConditioningService(),
        workCapacityService: WorkCapacityService = WorkCapacityService()
    ) {
        self.recoveryReadinessService = recoveryReadinessService
        self.neuromuscularFatigueService = neuromuscularFatigueService
        self.cardioConditioningService = cardioConditioningService
        self.workCapacityService = workCapacityService
    }

    public func summarize(
        recoveryContext: RecoveryContext,
        neuromuscularInput: NeuromuscularFatigueInput,
        cardioInput: CardioConditioningInput,
        workCapacityInput: WorkCapacityInput? = nil
    ) -> TrainingReadinessSummary {
        let readiness = recoveryReadinessService.calculateDecision(context: recoveryContext)
        let neuromuscularProfile = neuromuscularFatigueService.profile(for: neuromuscularInput)
        let neuromuscularDecision = neuromuscularFatigueService.decision(for: neuromuscularInput)
        let cardio = cardioConditioningService.makeSnapshot(from: cardioInput)
        let workCapacity = workCapacityInput.map { workCapacityService.makeProfile(from: $0) }
        let confidenceValues = [readiness.confidence, neuromuscularProfile.confidence, cardio.confidence, workCapacity?.confidence].compactMap { $0 }

        var signals = readiness.blockingSignals + neuromuscularProfile.detectedSignals
        if cardio.conditioningStatus == .belowTarget || cardio.conditioningStatus == .poor {
            signals.append("cardio baseline onder target")
        }
        if workCapacity?.trend == .declining {
            signals.append("work capacity trend daalt")
        }

        return TrainingReadinessSummary(
            readinessDecision: readiness,
            neuromuscularProfile: neuromuscularProfile,
            neuromuscularDecision: neuromuscularDecision,
            cardioStatus: cardio,
            workCapacity: workCapacity,
            blockedSignals: signals,
            confidence: confidenceValues.adaptiveAverage ?? 0.4
        )
    }
}
