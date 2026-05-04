import Foundation

public struct StrengthClassificationResult: Codable, Equatable, Sendable {
    public var strengthLevel: StrengthLevel
    public var bodyMassRelativeStrength: Double?
    public var normalizedScore: Double?
    public var confidence: Double
    public var evidenceGrade: String
    public var explanation: String

    public init(
        strengthLevel: StrengthLevel,
        bodyMassRelativeStrength: Double?,
        normalizedScore: Double?,
        confidence: Double,
        evidenceGrade: String = "expertHeuristic",
        explanation: String
    ) {
        self.strengthLevel = strengthLevel
        self.bodyMassRelativeStrength = bodyMassRelativeStrength
        self.normalizedScore = normalizedScore.map { $0.pt3Clamped(to: 0...100) }
        self.confidence = confidence.pt3Clamped01()
        self.evidenceGrade = evidenceGrade
        self.explanation = explanation
    }
}

public protocol StrengthStandardsProvider: Sendable {
    func classify(
        e1RMKg: Double,
        bodyMassKg: Double?,
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand
    ) -> StrengthClassificationResult

    func normalizedScore(
        e1RMKg: Double,
        bodyMassKg: Double,
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand
    ) -> Double

    func confidence(
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        bodyMassKg: Double?
    ) -> Double
}

public struct HeuristicStrengthStandardsProvider: StrengthStandardsProvider {
    public var configuration: StrengthNormalizationConfiguration

    public init(configuration: StrengthNormalizationConfiguration = .standard) {
        self.configuration = configuration
    }

    public func classify(
        e1RMKg: Double,
        bodyMassKg: Double?,
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand
    ) -> StrengthClassificationResult {
        guard let bodyMassKg, bodyMassKg >= configuration.minimumBodyMassKg else {
            return StrengthClassificationResult(
                strengthLevel: .unknown,
                bodyMassRelativeStrength: nil,
                normalizedScore: nil,
                confidence: 0.12,
                explanation: "Lichaamsgewicht ontbreekt; PT 3.0 kan kracht nog niet eerlijk bodyweight-relative normaliseren."
            )
        }

        let ratio = max(0, e1RMKg) / bodyMassKg
        let score = normalizedScore(
            e1RMKg: e1RMKg,
            bodyMassKg: bodyMassKg,
            movementPattern: movementPattern,
            trainingNormSex: trainingNormSex,
            ageBand: ageBand
        )
        let bands = bands(for: movementPattern, trainingNormSex: trainingNormSex)
        let level: StrengthLevel
        switch ratio {
        case ..<bands.novice:
            level = .novice
        case bands.novice..<bands.beginner:
            level = .beginner
        case bands.beginner..<bands.intermediate:
            level = .intermediate
        case bands.intermediate..<bands.advanced:
            level = .advanced
        case bands.advanced...:
            level = ratio >= bands.elite ? .elite : .advanced
        default:
            level = .unknown
        }

        let normText = trainingNormSex == .unspecified ? "zonder ingevulde trainingsnorm" : "met \(trainingNormSex.rawValue)-trainingsnorm"
        return StrengthClassificationResult(
            strengthLevel: level,
            bodyMassRelativeStrength: ratio,
            normalizedScore: score,
            confidence: confidence(movementPattern: movementPattern, trainingNormSex: trainingNormSex, bodyMassKg: bodyMassKg),
            explanation: "Heuristische classificatie op basis van e1RM/lichaamsgewicht \(normText). Dit is geen exact percentiel en wordt later door jouw trainingsdata overschreven."
        )
    }

    public func normalizedScore(
        e1RMKg: Double,
        bodyMassKg: Double,
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand
    ) -> Double {
        let ratio = max(0, e1RMKg) / max(configuration.minimumBodyMassKg, bodyMassKg)
        let bands = bands(for: movementPattern, trainingNormSex: trainingNormSex)
        guard bands.elite > 0 else { return 0 }
        let rawScore = ratio / bands.elite * 100
        let ageModifier: Double
        switch ageBand {
        case .under18, .sixtyFivePlus:
            ageModifier = 0.94
        case .fiftyFiveToSixtyFour:
            ageModifier = 0.97
        default:
            ageModifier = 1
        }
        return (rawScore * ageModifier).pt3Clamped(to: 0...100)
    }

    public func confidence(
        movementPattern: MovementPattern,
        trainingNormSex: TrainingNormSex,
        bodyMassKg: Double?
    ) -> Double {
        var confidence = configuration.heuristicProviderBaseConfidence
        if bodyMassKg != nil { confidence += 0.1 }
        if trainingNormSex != .unspecified { confidence += 0.08 }
        if configuration.strengthBandsByPattern[movementPattern] == nil { confidence -= 0.14 }
        return confidence.pt3Clamped01()
    }

    private func bands(for movementPattern: MovementPattern, trainingNormSex: TrainingNormSex) -> StrengthRatioBands {
        let bands = configuration.strengthBandsByPattern[movementPattern]
            ?? StrengthRatioBands(novice: 0.30, beginner: 0.50, intermediate: 0.75, advanced: 1.00, elite: 1.25)
        return bands.adjusted(for: trainingNormSex, configuration: configuration)
    }
}

public struct StrengthLevelService: Sendable {
    public var provider: any StrengthStandardsProvider
    public var configuration: StrengthNormalizationConfiguration

    public init(
        provider: (any StrengthStandardsProvider)? = nil,
        configuration: StrengthNormalizationConfiguration = .standard
    ) {
        self.configuration = configuration
        self.provider = provider ?? HeuristicStrengthStandardsProvider(configuration: configuration)
    }

    public func makeMovementProfile(
        from entry: StrengthBaselineEntry,
        bodyMassKg: Double?,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand = .unknown
    ) -> MovementStrengthProfile {
        let classification = provider.classify(
            e1RMKg: entry.estimatedOneRepMaxKg,
            bodyMassKg: bodyMassKg ?? entry.bodyMassKgAtEntry,
            movementPattern: entry.movementPattern,
            trainingNormSex: trainingNormSex,
            ageBand: ageBand
        )
        let sourceConfidence = confidence(for: entry.source)
        let combinedConfidence = min(sourceConfidence, classification.confidence + 0.12).pt3Clamped01()
        return MovementStrengthProfile(
            userId: entry.userId,
            movementPattern: entry.movementPattern,
            representativeExerciseId: entry.exerciseId,
            bestEstimatedOneRepMaxKg: entry.estimatedOneRepMaxKg,
            bestLoadKg: entry.loadKg,
            bestReps: entry.reps,
            bodyMassRelativeStrength: classification.bodyMassRelativeStrength,
            strengthLevel: classification.strengthLevel,
            sexBodyweightNormalizedScore: classification.normalizedScore,
            upperLowerCategory: category(for: entry.movementPattern),
            confidence: combinedConfidence,
            lastUpdated: entry.createdAt
        )
    }

    public func makeBestProfiles(
        from entries: [StrengthBaselineEntry],
        bodyMassKg: Double?,
        trainingNormSex: TrainingNormSex,
        ageBand: AgeBand = .unknown
    ) -> [MovementPattern: MovementStrengthProfile] {
        let grouped = Dictionary(grouping: entries, by: \.movementPattern)
        return grouped.reduce(into: [MovementPattern: MovementStrengthProfile]()) { partial, item in
            let best = item.value.max { $0.estimatedOneRepMaxKg < $1.estimatedOneRepMaxKg }
            if let best {
                partial[item.key] = makeMovementProfile(
                    from: best,
                    bodyMassKg: bodyMassKg,
                    trainingNormSex: trainingNormSex,
                    ageBand: ageBand
                )
            }
        }
    }

    public func confidence(for source: StrengthBaselineSource) -> Double {
        switch source {
        case .manual:
            configuration.manualBaselineConfidence
        case .workoutHistory:
            configuration.workoutHistoryConfidence
        case .imported:
            configuration.importedBaselineConfidence
        case .estimated:
            configuration.estimatedBaselineConfidence
        }
    }

    public func category(for movementPattern: MovementPattern) -> UpperLowerCategory {
        switch movementPattern {
        case .horizontalPush, .verticalPush, .verticalPull, .horizontalPull, .fly, .pullover, .elbowFlexion, .elbowExtension, .wristFlexion, .wristExtension, .grip:
            return .upper
        case .squat, .hinge, .lunge, .kneeExtension, .kneeFlexion, .hipThrust, .hipAbduction, .hipAdduction, .calfRaise, .tibialisRaise:
            return .lower
        case .carry, .trunkFlexion, .antiExtension, .antiRotation, .rotation:
            return .fullBody
        case .conditioning:
            return .unknown
        }
    }
}
