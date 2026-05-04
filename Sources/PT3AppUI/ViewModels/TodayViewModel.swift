#if canImport(SwiftUI)
import Foundation
import PT3Core

public struct TodayViewModel {
    private let environment: PT3AppEnvironment

    @MainActor
    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    @MainActor
    public var state: DailyCoachUIState {
        Self.makeState(
            profile: environment.profile,
            day: environment.todayDay,
            readiness: environment.readiness,
            recoveryMetric: environment.recoveryMetric,
            analytics: environment.analytics,
            recommendations: environment.recommendations,
            seed: environment.seed
        )
    }

    public static func makeState(
        profile: UserProfile,
        day: WorkoutTemplateDay,
        readiness: ReadinessResult,
        recoveryMetric: RecoveryMetric,
        analytics: MuscleAnalyticsResult,
        recommendations: [CoachRecommendation],
        seed: ExerciseLibrarySeed
    ) -> DailyCoachUIState {
        let readinessState = readinessState(for: readiness.score)
        let trainingType = trainingType(for: readinessState, dayType: day.dayType, recommendations: recommendations)
        let muscles = priorityMuscleNames(for: day, analytics: analytics, seed: seed)
        let headline = headline(for: trainingType, dayType: day.dayType, muscles: muscles)
        let message = message(for: trainingType, readiness: readiness, recoveryMetric: recoveryMetric)
        let primaryAction = primaryAction(for: trainingType, dayType: day.dayType, muscles: muscles)
        let chips = recommendationChips(for: trainingType, readinessState: readinessState, recommendations: recommendations)
        let signals = signalSummaries(readiness: readiness, recoveryMetric: recoveryMetric, analytics: analytics)
        let bullets = whyBullets(trainingType: trainingType, readiness: readiness, recoveryMetric: recoveryMetric, analytics: analytics, muscles: muscles)

        return DailyCoachUIState(
            greeting: "Hi \(profile.name),",
            headline: headline,
            message: message,
            trainingType: trainingType,
            readinessState: readinessState,
            readinessScore: readiness.score,
            primaryAction: primaryAction,
            recommendationChips: chips,
            signalSummaries: signals,
            whyBullets: bullets,
            confidenceLabel: readiness.score >= 70 ? "Confidence: hoog" : readiness.score >= 50 ? "Confidence: medium" : "Confidence: voorzichtig",
            priorityMuscles: muscles,
            visualState: readinessState.labelNL
        )
    }

    public static func readinessState(for score: Double) -> PT3ReadinessStateUI {
        switch score {
        case 82...100: .high
        case 65..<82: .normal
        case 50..<65: .caution
        case 35..<50: .low
        case 25..<35: .deload
        default: .fullRest
        }
    }

    private static func trainingType(for readinessState: PT3ReadinessStateUI, dayType: WorkoutDayType, recommendations: [CoachRecommendation]) -> PT3TrainingTypeUI {
        if readinessState == .fullRest { return .fullRest }
        if readinessState == .deload { return .deload }
        if readinessState == .low { return .recoveryWalk }
        if recommendations.contains(where: { $0.type == .lightDay || $0.type == .deload }) { return .hypertrophySecondary }
        if dayType == .rest { return .recoveryWalk }
        return .hypertrophyPrimary
    }

    private static func headline(for trainingType: PT3TrainingTypeUI, dayType: WorkoutDayType, muscles: [String]) -> String {
        switch trainingType {
        case .hypertrophyPrimary:
            if dayType == .pullA || dayType == .pullB { return "Goede dag voor rug en biceps" }
            if dayType == .legsA || dayType == .legsB { return "Sterke dag voor benen" }
            return "Sterke dag voor push"
        case .hypertrophySecondary:
            return "Vandaag slimmer, niet zwaarder"
        case .weakPoint:
            return "\(muscles.first ?? "Achterblijvende spieren") zijn prioriteit"
        case .cardioBase:
            return "Cardio basis zonder ruis"
        case .recoveryWalk:
            return "Wandeling boven extra volume"
        case .deload:
            return "Deload-achtige dag aanbevolen"
        case .fullRest:
            return "Herstel eerst, groei later"
        }
    }

    private static func message(for trainingType: PT3TrainingTypeUI, readiness: ReadinessResult, recoveryMetric: RecoveryMetric) -> String {
        switch trainingType {
        case .hypertrophyPrimary:
            return "Je signalen ondersteunen een normale sessie. Houd techniek strak en verhoog alleen waar de setkwaliteit goed blijft."
        case .hypertrophySecondary:
            return "Train de doelspieren, maar schrap extra failure en kies stabiele varianten als de setkwaliteit zakt."
        case .weakPoint:
            return "Een korte specialisatieprikkel past vandaag beter dan nog meer algemene vermoeidheid."
        case .cardioBase:
            return "Rustige cardio ondersteunt work capacity zonder je hypertrofieprikkel te verdringen."
        case .recoveryWalk:
            return "Een lage intensiteit wandeling houdt ritme en herstel in beweging zonder extra zware setstress."
        case .deload:
            return "Meerdere signalen wijzen op hoge herstelbelasting. Verlaag volume en laat failure vandaag liggen."
        case .fullRest:
            return "Een zware sessie levert vandaag waarschijnlijk weinig extra op. Kies rust en beoordeel morgen opnieuw."
        }
    }

    private static func primaryAction(for trainingType: PT3TrainingTypeUI, dayType: WorkoutDayType, muscles: [String]) -> PrimaryActionUIState {
        switch trainingType {
        case .hypertrophyPrimary, .hypertrophySecondary, .weakPoint:
            return PrimaryActionUIState(
                title: "Start training",
                subtitle: "\(dayType.displayNameNL) · \(muscles.prefix(2).joined(separator: ", "))",
                symbol: PT3Symbols.start,
                actionKind: trainingType
            )
        case .cardioBase:
            return PrimaryActionUIState(title: "Start cardio basis", subtitle: "30-40 min · lage aerobe zone", symbol: PT3Symbols.cardio, actionKind: .cardioBase)
        case .recoveryWalk:
            return PrimaryActionUIState(title: "Start herstelwandeling", subtitle: "20-35 min · makkelijk kunnen praten", symbol: PT3Symbols.walk, actionKind: .recoveryWalk)
        case .deload:
            return PrimaryActionUIState(title: "Bekijk lichte sessie", subtitle: "Volume omlaag · geen failure", symbol: PT3Symbols.recovery, actionKind: .deload)
        case .fullRest:
            return PrimaryActionUIState(title: "Bekijk waarom rust beter is", subtitle: "Geen zware prikkel vandaag", symbol: PT3Symbols.recovery, actionKind: .fullRest)
        }
    }

    private static func recommendationChips(for trainingType: PT3TrainingTypeUI, readinessState: PT3ReadinessStateUI, recommendations: [CoachRecommendation]) -> [RecommendationChipUIState] {
        var chips: [RecommendationChipUIState] = [
            RecommendationChipUIState(title: trainingType.labelNL, symbol: trainingType.symbol, tintKind: trainingType),
            RecommendationChipUIState(title: readinessState.labelNL, symbol: PT3Symbols.signal, tintKind: trainingType),
            RecommendationChipUIState(title: "HRV niet solo", symbol: "heart.slash", tintKind: .recoveryWalk)
        ]
        if readinessState == .low || readinessState == .deload {
            chips.append(RecommendationChipUIState(title: "Geen failure", symbol: "minus.circle", tintKind: .deload))
        }
        chips += recommendations.prefix(3).map {
            RecommendationChipUIState(title: $0.title, symbol: "sparkles", tintKind: .hypertrophySecondary)
        }
        return chips
    }

    private static func signalSummaries(readiness: ReadinessResult, recoveryMetric: RecoveryMetric, analytics: MuscleAnalyticsResult) -> [SignalSummaryUIState] {
        let recoveryText = readiness.score >= 65 ? "stabiel" : readiness.score >= 45 ? "voorzichtig" : "hoog belast"
        let undertrained = analytics.snapshots.filter { $0.status == .undertrained }.count
        let highDebt = analytics.snapshots.filter { $0.recoveryDebt > 18 }.count
        let sleep = recoveryMetric.sleepDurationHours.map { String(format: "%.1f u", $0) } ?? "geen data"

        return [
            SignalSummaryUIState(title: "Herstel", value: "\(Int(readiness.score))", explanation: recoveryText, symbol: PT3Symbols.recovery, tintKind: readiness.score >= 65 ? .hypertrophyPrimary : .recoveryWalk),
            SignalSummaryUIState(title: "Spierstatus", value: "\(undertrained)", explanation: "onder target", symbol: PT3Symbols.muscle, tintKind: .weakPoint),
            SignalSummaryUIState(title: "Slaap", value: sleep, explanation: "ondersteunend signaal", symbol: "bed.double.fill", tintKind: .recoveryWalk),
            SignalSummaryUIState(title: "Herstelschuld", value: "\(highDebt)", explanation: "spieren met hogere debt", symbol: PT3Symbols.signal, tintKind: highDebt > 0 ? .deload : .hypertrophyPrimary),
            SignalSummaryUIState(title: "Leerzekerheid", value: readiness.score >= 70 ? "hoog" : "medium", explanation: "meer logs maakt dit persoonlijker", symbol: PT3Symbols.confidence, tintKind: .cardioBase)
        ]
    }

    private static func whyBullets(trainingType: PT3TrainingTypeUI, readiness: ReadinessResult, recoveryMetric: RecoveryMetric, analytics: MuscleAnalyticsResult, muscles: [String]) -> [String] {
        var bullets: [String] = []
        if !muscles.isEmpty { bullets.append("\(muscles.prefix(2).joined(separator: " en ")) zijn de logische doelspieren.") }
        if readiness.score < 55 { bullets.append("Je globale herstelbelasting vraagt om minder failure exposure.") }
        if let soreness = recoveryMetric.sorenessScore, soreness >= 5 { bullets.append("Spierpijn is verhoogd; setkwaliteit krijgt prioriteit.") }
        if analytics.snapshots.contains(where: { $0.recoveryDebt > 18 }) { bullets.append("Sommige spieren hebben nog recovery debt.") }
        if bullets.count < 4 { bullets.append("HRV wordt alleen samen met slaap, prestatie en soreness gewogen.") }
        return bullets
    }

    private static func priorityMuscleNames(for day: WorkoutTemplateDay, analytics: MuscleAnalyticsResult, seed: ExerciseLibrarySeed) -> [String] {
        let targetNames = day.targetMuscles.compactMap { id in
            seed.muscles.first(where: { $0.id == id })?.name
        }
        if !targetNames.isEmpty { return Array(targetNames.prefix(4)) }
        let undertrained = analytics.snapshots
            .filter { $0.status == .undertrained }
            .prefix(4)
            .compactMap { snapshot in seed.muscles.first(where: { $0.id == snapshot.muscleId })?.name }
        return Array(undertrained)
    }
}
#endif
