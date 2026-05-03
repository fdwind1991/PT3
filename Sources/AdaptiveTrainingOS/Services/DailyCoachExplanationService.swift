import Foundation
import HypertrophyScienceKit

public struct DailyCoachExplanationService: Sendable {
    public init() {}

    public func explain(
        selectedType: DailyTrainingType,
        opportunity: TrainingOpportunity?,
        context: AdaptiveTrainingContext,
        blockedMuscles: [String],
        preferredProfiles: [ExerciseProfilePreference]
    ) -> String {
        var parts: [String] = []
        switch selectedType {
        case .fullRest:
            parts.append("Vandaag levert een zware sessie waarschijnlijk weinig extra spiergroei op.")
        case .cardioRecovery, .activeRecovery:
            parts.append("Vandaag is doelgerichte lage belasting de beste training.")
        case .deloadSession:
            parts.append("Vandaag past een deload-prikkel beter dan normale progressie.")
        case .cardioBase:
            parts.append("Cardio ondersteunt hier je bodybuilding door je cardio baseline en work capacity te verbeteren.")
        case .weakPointSpecialization:
            parts.append("Een korte specialisatiesessie heeft de beste stimulus-kosten verhouding.")
        case .hypertrophyPrimary, .hypertrophySecondary:
            parts.append("Hypertrofie blijft vandaag de hoogste opbrengstprikkel binnen acceptabele herstelkosten.")
        case .cardioIntervals:
            parts.append("Intervals zijn alleen gekozen omdat de cardio baseline en herstelstatus dit toelaten.")
        case .mobilityRecovery:
            parts.append("Mobiliteit en lage intensiteit houden routine zonder extra herstelbelasting.")
        case .unscheduledOptional:
            parts.append("Training is optioneel; er is geen sterke prikkel die vandaag moet gebeuren.")
        }

        parts.append("Readiness: \(context.readinessDecision.classification.rawValue), neuromusculaire herstelbelasting: \(Int(context.neuromuscularProfile.globalNeuromuscularFatigueScore))/100.")

        if let opportunity {
            parts.append(opportunity.reason)
        }
        if !blockedMuscles.isEmpty {
            parts.append("Geblokkeerde spieren: \(blockedMuscles.joined(separator: ", ")).")
        }
        if context.cardioStatus.conditioningStatus == .belowTarget || context.cardioStatus.conditioningStatus == .poor {
            parts.append("Cardio baseline staat onder target; cardio blijft laag interfererend en bodybuilding-first.")
        }
        if context.neuromuscularProfile.systemicFatigueScore >= 70 {
            parts.append("Bij hoge systemische vermoeidheid geen extra volume toevoegen; kies stabielere oefeningen of herstel.")
        }
        if !preferredProfiles.isEmpty {
            let profileText = preferredProfiles.map(\.kind.rawValue).adaptiveUniquedPreservingOrder().joined(separator: ", ")
            parts.append("Voorkeursprofielen: \(profileText).")
        }
        parts.append("Geen enkele beslissing gebruikt HRV, volume of tonnage als losse waarheid.")
        return parts.joined(separator: " ")
    }
}

