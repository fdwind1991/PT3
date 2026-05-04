#if canImport(SwiftUI)
import Foundation
import SwiftUI
import PT3Core

public enum PT3TrainingTypeUI: String, Equatable, Sendable {
    case hypertrophyPrimary
    case hypertrophySecondary
    case weakPoint
    case cardioBase
    case recoveryWalk
    case deload
    case fullRest

    public var labelNL: String {
        switch self {
        case .hypertrophyPrimary: "Training"
        case .hypertrophySecondary: "Lichte training"
        case .weakPoint: "Prioriteit"
        case .cardioBase: "Cardio basis"
        case .recoveryWalk: "Herstelwandeling"
        case .deload: "Deload"
        case .fullRest: "Volledige rust"
        }
    }

    public var symbol: String {
        switch self {
        case .hypertrophyPrimary, .hypertrophySecondary, .weakPoint: PT3Symbols.train
        case .cardioBase: PT3Symbols.cardio
        case .recoveryWalk: PT3Symbols.walk
        case .deload, .fullRest: PT3Symbols.recovery
        }
    }

    public var tint: Color {
        switch self {
        case .hypertrophyPrimary, .hypertrophySecondary, .weakPoint: PT3Colors.accentEnergy
        case .cardioBase: PT3Colors.accentCardio
        case .recoveryWalk: PT3Colors.accentRecovery
        case .deload: PT3Colors.accentWarning
        case .fullRest: PT3Colors.accentRecovery
        }
    }
}

public enum PT3ReadinessStateUI: String, Equatable, Sendable {
    case high
    case normal
    case caution
    case low
    case deload
    case fullRest

    public var labelNL: String {
        switch self {
        case .high: "Hoog"
        case .normal: "Normaal"
        case .caution: "Voorzichtig"
        case .low: "Laag"
        case .deload: "Deload"
        case .fullRest: "Rust"
        }
    }

    public var tint: Color {
        switch self {
        case .high: PT3Colors.accentSuccess
        case .normal: PT3Colors.accentEnergy
        case .caution: PT3Colors.accentWarning
        case .low: PT3Colors.accentRecovery
        case .deload: PT3Colors.accentWarning
        case .fullRest: PT3Colors.accentRecovery
        }
    }
}

public struct PrimaryActionUIState: Equatable, Sendable {
    public var title: String
    public var subtitle: String
    public var symbol: String
    public var actionKind: PT3TrainingTypeUI

    public init(title: String, subtitle: String, symbol: String, actionKind: PT3TrainingTypeUI) {
        self.title = title
        self.subtitle = subtitle
        self.symbol = symbol
        self.actionKind = actionKind
    }
}

public struct RecommendationChipUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var symbol: String
    public var tintKind: PT3TrainingTypeUI

    public init(id: String = UUID().uuidString, title: String, symbol: String, tintKind: PT3TrainingTypeUI) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.tintKind = tintKind
    }
}

public struct SignalSummaryUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var value: String
    public var explanation: String
    public var symbol: String
    public var tintKind: PT3TrainingTypeUI

    public init(id: String = UUID().uuidString, title: String, value: String, explanation: String, symbol: String, tintKind: PT3TrainingTypeUI) {
        self.id = id
        self.title = title
        self.value = value
        self.explanation = explanation
        self.symbol = symbol
        self.tintKind = tintKind
    }
}

public struct DailyCoachUIState: Equatable, Sendable {
    public var greeting: String
    public var headline: String
    public var message: String
    public var trainingType: PT3TrainingTypeUI
    public var readinessState: PT3ReadinessStateUI
    public var readinessScore: Double
    public var primaryAction: PrimaryActionUIState
    public var recommendationChips: [RecommendationChipUIState]
    public var signalSummaries: [SignalSummaryUIState]
    public var whyBullets: [String]
    public var confidenceLabel: String
    public var priorityMuscles: [String]
    public var visualState: String

    public init(
        greeting: String,
        headline: String,
        message: String,
        trainingType: PT3TrainingTypeUI,
        readinessState: PT3ReadinessStateUI,
        readinessScore: Double,
        primaryAction: PrimaryActionUIState,
        recommendationChips: [RecommendationChipUIState],
        signalSummaries: [SignalSummaryUIState],
        whyBullets: [String],
        confidenceLabel: String,
        priorityMuscles: [String],
        visualState: String
    ) {
        self.greeting = greeting
        self.headline = headline
        self.message = message
        self.trainingType = trainingType
        self.readinessState = readinessState
        self.readinessScore = readinessScore
        self.primaryAction = primaryAction
        self.recommendationChips = recommendationChips
        self.signalSummaries = signalSummaries
        self.whyBullets = Array(whyBullets.prefix(4))
        self.confidenceLabel = confidenceLabel
        self.priorityMuscles = priorityMuscles
        self.visualState = visualState
    }
}

public struct WorkoutExerciseUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var subtitle: String
    public var target: String
    public var muscleBadges: [String]
    public var profileBadges: [String]
    public var warning: String?
    public var completedSets: Int
    public var targetSets: Int

    public init(id: String, title: String, subtitle: String, target: String, muscleBadges: [String], profileBadges: [String], warning: String?, completedSets: Int, targetSets: Int) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.target = target
        self.muscleBadges = muscleBadges
        self.profileBadges = profileBadges
        self.warning = warning
        self.completedSets = completedSets
        self.targetSets = targetSets
    }
}

public struct RestTimerUIState: Equatable, Sendable {
    public var seconds: Int
    public var reason: String
    public var isWarning: Bool

    public init(seconds: Int, reason: String, isWarning: Bool = false) {
        self.seconds = seconds
        self.reason = reason
        self.isWarning = isWarning
    }
}

public struct WorkoutUIState: Equatable, Sendable {
    public var title: String
    public var targetMuscles: [String]
    public var exercises: [WorkoutExerciseUIState]
    public var currentExercise: WorkoutExerciseUIState?
    public var restTimer: RestTimerUIState
    public var suggestedLoad: String
    public var previousPerformance: String
    public var warnings: [String]
    public var substitutions: [String]

    public init(title: String, targetMuscles: [String], exercises: [WorkoutExerciseUIState], currentExercise: WorkoutExerciseUIState?, restTimer: RestTimerUIState, suggestedLoad: String, previousPerformance: String, warnings: [String], substitutions: [String]) {
        self.title = title
        self.targetMuscles = targetMuscles
        self.exercises = exercises
        self.currentExercise = currentExercise
        self.restTimer = restTimer
        self.suggestedLoad = suggestedLoad
        self.previousPerformance = previousPerformance
        self.warnings = warnings
        self.substitutions = substitutions
    }
}

public struct InsightCardUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var value: String
    public var message: String
    public var symbol: String
    public var tintKind: PT3TrainingTypeUI

    public init(id: String = UUID().uuidString, title: String, value: String, message: String, symbol: String, tintKind: PT3TrainingTypeUI) {
        self.id = id
        self.title = title
        self.value = value
        self.message = message
        self.symbol = symbol
        self.tintKind = tintKind
    }
}

public struct InsightUIState: Equatable, Sendable {
    public var weeklySummary: [InsightCardUIState]
    public var muscleCards: [InsightCardUIState]
    public var recoveryCards: [InsightCardUIState]
    public var cardioCards: [InsightCardUIState]
    public var learningCards: [InsightCardUIState]

    public init(weeklySummary: [InsightCardUIState], muscleCards: [InsightCardUIState], recoveryCards: [InsightCardUIState], cardioCards: [InsightCardUIState], learningCards: [InsightCardUIState]) {
        self.weeklySummary = weeklySummary
        self.muscleCards = muscleCards
        self.recoveryCards = recoveryCards
        self.cardioCards = cardioCards
        self.learningCards = learningCards
    }
}

public enum ExerciseLibraryFilter: String, CaseIterable, Identifiable, Equatable, Sendable {
    case all
    case lowFatigue
    case lengthened
    case machineCable
    case jointFriendly
    case highNeuralDemand

    public var id: String { rawValue }

    public var labelNL: String {
        switch self {
        case .all: "Alles"
        case .lowFatigue: "Lage fatigue"
        case .lengthened: "Lengthened"
        case .machineCable: "Machine/kabel"
        case .jointFriendly: "Gewrichtsvriendelijk"
        case .highNeuralDemand: "Hoge neural load"
        }
    }
}

public struct ExerciseLibraryRowUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var subtitle: String
    public var badges: [String]
    public var fatigueLabel: String
    public var confidenceLabel: String
}

public struct RecommendationDetailUIState: Equatable, Sendable {
    public var title: String
    public var shortExplanation: String
    public var detectedSignals: [String]
    public var expectedEffect: String
    public var risk: String
    public var confidence: String
    public var evidenceGrade: String
    public var alternativeActions: [String]
}

public struct CardioPrescriptionUIState: Equatable, Sendable {
    public var title: String
    public var goal: String
    public var duration: String
    public var intensity: String
    public var timing: String
    public var interferenceRisk: String
    public var watchInstructions: String
    public var usesTalkTestFallback: Bool
}
#endif
