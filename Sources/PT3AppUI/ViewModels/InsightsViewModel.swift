#if canImport(SwiftUI)
import Foundation
import PT3Core

public struct InsightsViewModel {
    private let environment: PT3AppEnvironment

    @MainActor
    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    @MainActor
    public var state: InsightUIState {
        let setCount = environment.sessions.flatMap(\.exercises).flatMap(\.actualSets).count
        let recoveryValue = "\(Int(environment.readiness.score))"
        let effectiveSets = environment.analytics.snapshots.reduce(0) { $0 + $1.effectiveSets }
        let muscleCards = environment.analytics.snapshots.prefix(8).map { snapshot in
            InsightCardUIState(
                title: muscleName(snapshot.muscleId),
                value: String(format: "%.1f", snapshot.effectiveSets),
                message: statusText(snapshot.status),
                symbol: PT3Symbols.muscle,
                tintKind: tintKind(snapshot.status)
            )
        }

        return InsightUIState(
            weeklySummary: [
                InsightCardUIState(title: "Trainingen", value: "\(environment.sessions.count)", message: "afgerond deze week", symbol: "calendar.badge.checkmark", tintKind: .hypertrophyPrimary),
                InsightCardUIState(title: "Sets", value: "\(setCount)", message: "gelogde werksets", symbol: "checklist", tintKind: .hypertrophyPrimary),
                InsightCardUIState(title: "Effective sets", value: String(format: "%.0f", effectiveSets), message: "spier-specifiek gewogen", symbol: PT3Symbols.signal, tintKind: .weakPoint),
                InsightCardUIState(title: "Herstel", value: recoveryValue, message: "readiness vandaag", symbol: PT3Symbols.recovery, tintKind: environment.readiness.score >= 65 ? .hypertrophyPrimary : .recoveryWalk)
            ],
            muscleCards: muscleCards,
            recoveryCards: [
                InsightCardUIState(title: "HRV", value: environment.recoveryMetric.hrvSDNN.map { "\(Int($0)) ms" } ?? "geen data", message: "ondersteunend, niet beslissend", symbol: "heart.text.square", tintKind: .recoveryWalk),
                InsightCardUIState(title: "Slaap", value: environment.recoveryMetric.sleepDurationHours.map { String(format: "%.1f u", $0) } ?? "geen data", message: "herstelsignaal", symbol: "bed.double.fill", tintKind: .recoveryWalk),
                InsightCardUIState(title: "Spierpijn", value: environment.recoveryMetric.sorenessScore.map { "\(Int($0))/10" } ?? "geen data", message: "lokale belasting", symbol: "figure.cooldown", tintKind: .deload)
            ],
            cardioCards: [
                InsightCardUIState(title: "Cardio basis", value: "opbouw", message: "wandelen blijft laag-interference", symbol: PT3Symbols.cardio, tintKind: .cardioBase),
                InsightCardUIState(title: "Interference", value: "laag", message: "geen zware legs-conflict gepland", symbol: "arrow.triangle.2.circlepath", tintKind: .cardioBase)
            ],
            learningCards: [
                InsightCardUIState(title: "Leerzekerheid", value: "medium", message: "meer logs maken volume-response persoonlijker", symbol: PT3Symbols.confidence, tintKind: .hypertrophySecondary),
                InsightCardUIState(title: "Patroon", value: "defaults", message: "nog geen black-box aanpassing", symbol: "checkmark.shield", tintKind: .recoveryWalk)
            ]
        )
    }

    private func muscleName(_ muscleId: EntityID) -> String {
        environment.seed.muscles.first(where: { $0.id == muscleId })?.name ?? muscleId
    }

    private func statusText(_ status: AnalyticsStatus) -> String {
        switch status {
        case .undertrained: "onder target"
        case .optimal: "productief"
        case .high: "hoog"
        case .excessive: "excessief"
        }
    }

    private func tintKind(_ status: AnalyticsStatus) -> PT3TrainingTypeUI {
        switch status {
        case .undertrained: .weakPoint
        case .optimal: .hypertrophyPrimary
        case .high: .hypertrophySecondary
        case .excessive: .deload
        }
    }
}
#endif
