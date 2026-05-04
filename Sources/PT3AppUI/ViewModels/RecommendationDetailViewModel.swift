#if canImport(SwiftUI)
import Foundation
import PT3Core

public struct RecommendationDetailViewModel {
    public init() {}

    public func state(for recommendation: CoachRecommendation) -> RecommendationDetailUIState {
        let signals = Array(recommendation.explanation
            .split(separator: ".")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(4))

        return RecommendationDetailUIState(
            title: recommendation.title,
            shortExplanation: recommendation.explanation,
            detectedSignals: signals.isEmpty ? ["Meerdere trainings- en herstelsignalen zijn gewogen."] : signals,
            expectedEffect: expectedEffect(for: recommendation.type),
            risk: risk(for: recommendation.type),
            confidence: recommendation.priority <= 1 ? "hoog" : "medium",
            evidenceGrade: evidenceGrade(for: recommendation.type),
            alternativeActions: alternatives(for: recommendation.type)
        )
    }

    private func expectedEffect(for type: CoachRecommendationType) -> String {
        switch type {
        case .volumeAdjustment: "Betere stimulus/fatigue balans zonder blind volume te stapelen."
        case .exerciseSubstitution: "Zelfde doelspier, lagere limiter of beter resistance profile."
        case .deload: "Herstelbelasting verlagen en setkwaliteit herstellen."
        case .lightDay: "Training behouden met minder systemische kost."
        case .restTimerAdjustment: "Prestatieverlies beperken voordat load wordt verlaagd."
        case .techniqueFocus: "Meer betrouwbare stimulus door betere ROM en techniek."
        }
    }

    private func risk(for type: CoachRecommendationType) -> String {
        switch type {
        case .volumeAdjustment: "Te veel verhogen kan recovery debt opstapelen; gebruiker bevestigt altijd."
        case .exerciseSubstitution: "Nieuwe oefening heeft een korte inwerkperiode."
        case .deload, .lightDay: "Te licht programmeren kan stimulus tijdelijk verlagen, maar is omkeerbaar."
        case .restTimerAdjustment: "Langere rust kost tijd maar beschermt setkwaliteit."
        case .techniqueFocus: "Load kan tijdelijk lager zijn."
        }
    }

    private func evidenceGrade(for type: CoachRecommendationType) -> String {
        switch type {
        case .volumeAdjustment, .deload, .lightDay: "moderateMetaAnalysis"
        case .exerciseSubstitution, .techniqueFocus: "biomechanicsModel"
        case .restTimerAdjustment: "expertHeuristic"
        }
    }

    private func alternatives(for type: CoachRecommendationType) -> [String] {
        switch type {
        case .volumeAdjustment: ["Behoud volume", "Verplaats sets", "Kies lagere fatigue oefening"]
        case .exerciseSubstitution: ["Kies alternatief", "Houd huidige oefening", "Maak variant lichter"]
        case .deload: ["Volledige rust", "Recovery walk", "Lichte techniekdag"]
        case .lightDay: ["Schrap optionele sets", "Geen failure", "Machines/kabels"]
        case .restTimerAdjustment: ["+30 sec rust", "Load behouden", "Volgende set evalueren"]
        case .techniqueFocus: ["Tempo verlagen", "ROM bewaken", "Pain score loggen"]
        }
    }
}
#endif
