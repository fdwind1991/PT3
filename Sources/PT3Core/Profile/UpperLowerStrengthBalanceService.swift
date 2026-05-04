import Foundation

public struct UpperLowerStrengthBalanceService: Sendable {
    public var configuration: StrengthBalanceConfiguration

    public init(configuration: StrengthBalanceConfiguration = .standard) {
        self.configuration = configuration
    }

    public func evaluate(profiles: [MovementPattern: MovementStrengthProfile]) -> UpperLowerStrengthBalance {
        let upperProfiles = profiles.filter { $0.value.upperLowerCategory == .upper }
        let lowerProfiles = profiles.filter { $0.value.upperLowerCategory == .lower }
        guard upperProfiles.count >= configuration.minimumUpperPatterns,
              lowerProfiles.count >= configuration.minimumLowerPatterns
        else {
            return UpperLowerStrengthBalance(
                status: .unknown,
                confidence: 0.18,
                explanation: "Nog onvoldoende press/pull en squat/hinge baselines voor een betrouwbare upper/lower analyse."
            )
        }

        let upperIndex = averageScore(for: [.horizontalPush, .verticalPush, .verticalPull, .horizontalPull], profiles: profiles)
        let lowerIndex = averageScore(for: [.squat, .hinge, .hipThrust, .kneeFlexion, .kneeExtension], profiles: profiles)
        let pressingIndex = averageScore(for: [.horizontalPush, .verticalPush], profiles: profiles)
        let pullingIndex = averageScore(for: [.verticalPull, .horizontalPull], profiles: profiles)
        let squatIndex = profiles[.squat]?.sexBodyweightNormalizedScore
        let hingeIndex = profiles[.hinge]?.sexBodyweightNormalizedScore
        let posteriorChainIndex = averageScore(for: [.hinge, .hipThrust, .kneeFlexion], profiles: profiles)
        let bodyweightRelativeIndex = profiles.values.compactMap(\.bodyMassRelativeStrength).pt3Average
        let confidence = balanceConfidence(profiles: profiles, upperIndex: upperIndex, lowerIndex: lowerIndex)

        let status = status(
            upperIndex: upperIndex,
            lowerIndex: lowerIndex,
            pressingIndex: pressingIndex,
            pullingIndex: pullingIndex,
            posteriorChainIndex: posteriorChainIndex,
            squatIndex: squatIndex,
            hingeIndex: hingeIndex
        )
        return UpperLowerStrengthBalance(
            upperStrengthIndex: upperIndex,
            lowerStrengthIndex: lowerIndex,
            posteriorChainIndex: posteriorChainIndex,
            pressingIndex: pressingIndex,
            pullingIndex: pullingIndex,
            squatPatternIndex: squatIndex,
            hingePatternIndex: hingeIndex,
            bodyweightRelativeIndex: bodyweightRelativeIndex,
            status: status,
            confidence: confidence,
            explanation: explanation(for: status, profiles: profiles)
        )
    }

    private func averageScore(for patterns: [MovementPattern], profiles: [MovementPattern: MovementStrengthProfile]) -> Double? {
        patterns.compactMap { profiles[$0]?.sexBodyweightNormalizedScore }.pt3Average
    }

    private func balanceConfidence(profiles: [MovementPattern: MovementStrengthProfile], upperIndex: Double?, lowerIndex: Double?) -> Double {
        guard upperIndex != nil, lowerIndex != nil else { return 0.2 }
        var confidence = profiles.values.map(\.confidence).pt3Average ?? 0.25
        if profiles[.verticalPull] == nil && profiles[.horizontalPull] == nil {
            confidence -= configuration.missingPullConfidencePenalty
        }
        if profiles[.hinge] == nil {
            confidence -= configuration.missingHingeConfidencePenalty
        }
        return confidence.pt3Clamped01()
    }

    private func status(
        upperIndex: Double?,
        lowerIndex: Double?,
        pressingIndex: Double?,
        pullingIndex: Double?,
        posteriorChainIndex: Double?,
        squatIndex: Double?,
        hingeIndex: Double?
    ) -> UpperLowerStrengthBalanceStatus {
        guard let upperIndex, let lowerIndex else { return .unknown }
        if let pressingIndex, let pullingIndex, pullingIndex < pressingIndex * (1 - configuration.laggingThresholdRatio) {
            return .pullingLagging
        }
        if let pressingIndex, let pullingIndex, pressingIndex < pullingIndex * (1 - configuration.laggingThresholdRatio) {
            return .pressingLagging
        }
        if let posteriorChainIndex, let squatIndex, posteriorChainIndex < squatIndex * (1 - configuration.laggingThresholdRatio) {
            return .posteriorChainLagging
        }
        if lowerIndex > upperIndex * (1 + configuration.dominantThresholdRatio) {
            return .lowerDominant
        }
        if upperIndex > lowerIndex * (1 + configuration.dominantThresholdRatio) {
            return .upperDominant
        }
        if let hingeIndex, let squatIndex, hingeIndex < squatIndex * (1 - configuration.laggingThresholdRatio) {
            return .posteriorChainLagging
        }
        return .balanced
    }

    private func explanation(for status: UpperLowerStrengthBalanceStatus, profiles: [MovementPattern: MovementStrengthProfile]) -> String {
        switch status {
        case .unknown:
            return "Nog onvoldoende profiel- of krachtdata voor een betrouwbare balansanalyse."
        case .balanced:
            return "Je upper/lower krachtindices liggen dicht bij elkaar. Dit blijft een startsignaal; echte trainingsrespons blijft leidend."
        case .upperDominant:
            return "Je upper-body krachtindex ligt duidelijk hoger dan je lower-body index. Dit is een contextsignaal, geen automatische programmakeuze."
        case .lowerDominant:
            return "Je lower-body krachtindex ligt duidelijk hoger dan je upper-body index. Voeg meer trek- en pressdata toe voor meer zekerheid."
        case .posteriorChainLagging:
            return "Je hinge/posterior-chain baseline blijft achter bij je squat/lower-body profiel. Confidence hangt af van beschikbare hinge-data."
        case .pressingLagging:
            return "Je pressing baseline blijft achter bij je pulling baseline. Dit signaal kan later helpen bij prioriteiten."
        case .pullingLagging:
            return "Je pulling baseline blijft achter bij je pressing baseline. Voeg een row of pulldown baseline toe voor betere analyse."
        }
    }
}

private extension Array where Element == Double {
    var pt3Average: Double? {
        guard !isEmpty else { return nil }
        return reduce(0, +) / Double(count)
    }
}
