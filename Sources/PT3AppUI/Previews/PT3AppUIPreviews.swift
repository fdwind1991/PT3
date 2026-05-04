#if canImport(SwiftUI) && DEBUG
import SwiftUI
import PT3Core

private enum PT3PreviewStates {
    static let highToday = DailyCoachUIState(
        greeting: "Hi Folkert,",
        headline: "Sterke dag voor push",
        message: "Je signalen ondersteunen een normale sessie. Houd techniek strak en verhoog alleen waar de setkwaliteit goed blijft.",
        trainingType: .hypertrophyPrimary,
        readinessState: .high,
        readinessScore: 86,
        primaryAction: PrimaryActionUIState(title: "Start training", subtitle: "Push A · upper chest, lateral delts", symbol: PT3Symbols.start, actionKind: .hypertrophyPrimary),
        recommendationChips: [
            RecommendationChipUIState(title: "Training", symbol: PT3Symbols.train, tintKind: .hypertrophyPrimary),
            RecommendationChipUIState(title: "Geen extra failure", symbol: "minus.circle", tintKind: .hypertrophySecondary)
        ],
        signalSummaries: [
            SignalSummaryUIState(title: "Herstel", value: "86", explanation: "stabiel", symbol: PT3Symbols.recovery, tintKind: .hypertrophyPrimary),
            SignalSummaryUIState(title: "Cardio basis", value: "ok", explanation: "onderhoud", symbol: PT3Symbols.cardio, tintKind: .cardioBase)
        ],
        whyBullets: ["Upper chest en side delts passen bij de planning.", "Geen tekenen van globale overbelasting."],
        confidenceLabel: "Confidence: hoog",
        priorityMuscles: ["Upper chest", "Lateral delt", "Triceps long head"],
        visualState: "Hoog"
    )

    static let lowToday = DailyCoachUIState(
        greeting: "Hi Folkert,",
        headline: "Wandeling boven extra volume",
        message: "Een lage intensiteit wandeling houdt ritme en herstel in beweging zonder extra zware setstress.",
        trainingType: .recoveryWalk,
        readinessState: .low,
        readinessScore: 41,
        primaryAction: PrimaryActionUIState(title: "Start herstelwandeling", subtitle: "20-35 min · makkelijk kunnen praten", symbol: PT3Symbols.walk, actionKind: .recoveryWalk),
        recommendationChips: [
            RecommendationChipUIState(title: "Herstelwandeling", symbol: PT3Symbols.walk, tintKind: .recoveryWalk),
            RecommendationChipUIState(title: "Geen failure", symbol: "minus.circle", tintKind: .deload)
        ],
        signalSummaries: [
            SignalSummaryUIState(title: "Herstel", value: "41", explanation: "hoog belast", symbol: PT3Symbols.recovery, tintKind: .recoveryWalk),
            SignalSummaryUIState(title: "Neuromusculair", value: "hoog", explanation: "multi-signal", symbol: PT3Symbols.signal, tintKind: .deload)
        ],
        whyBullets: ["Quads hebben nog recovery debt.", "Slaap en sessie-RPE vragen om lagere belasting."],
        confidenceLabel: "Confidence: voorzichtig",
        priorityMuscles: ["Recovery", "Cardio basis"],
        visualState: "Laag"
    )

    static let fullRestToday = DailyCoachUIState(
        greeting: "Hi Folkert,",
        headline: "Herstel eerst, groei later",
        message: "Een zware sessie levert vandaag waarschijnlijk weinig extra op. Kies rust en beoordeel morgen opnieuw.",
        trainingType: .fullRest,
        readinessState: .fullRest,
        readinessScore: 18,
        primaryAction: PrimaryActionUIState(title: "Bekijk waarom rust beter is", subtitle: "Geen zware prikkel vandaag", symbol: PT3Symbols.recovery, actionKind: .fullRest),
        recommendationChips: [
            RecommendationChipUIState(title: "Volledige rust", symbol: PT3Symbols.recovery, tintKind: .fullRest)
        ],
        signalSummaries: [
            SignalSummaryUIState(title: "Herstel", value: "18", explanation: "blokkerend", symbol: PT3Symbols.warning, tintKind: .fullRest)
        ],
        whyBullets: ["Meerdere herstelindicatoren wijzen dezelfde kant op.", "Full rest is vandaag een actieve keuze."],
        confidenceLabel: "Confidence: medium",
        priorityMuscles: ["Rust"],
        visualState: "Rust"
    )

    static let workout = WorkoutUIState(
        title: "Push A",
        targetMuscles: ["Upper chest", "Lateral delt", "Triceps"],
        exercises: [
            WorkoutExerciseUIState(id: "incline_db", title: "Incline Dumbbell Press", subtitle: "Incline dumbbell press", target: "3x 8-12 · RIR 2", muscleBadges: ["Upper chest", "Anterior delt"], profileBadges: ["Lengthened", "Hoge fatigue"], warning: nil, completedSets: 1, targetSets: 3),
            WorkoutExerciseUIState(id: "cable_lateral", title: "Cable Lateral Raise", subtitle: "Cable lateral raise", target: "4x 12-20 · RIR 1", muscleBadges: ["Lateral delt"], profileBadges: ["Lengthened", "Low fatigue"], warning: nil, completedSets: 0, targetSets: 4)
        ],
        currentExercise: WorkoutExerciseUIState(id: "incline_db", title: "Incline Dumbbell Press", subtitle: "Incline dumbbell press", target: "3x 8-12 · RIR 2", muscleBadges: ["Upper chest"], profileBadges: ["Lengthened"], warning: nil, completedSets: 1, targetSets: 3),
        restTimer: RestTimerUIState(seconds: 180, reason: "Langer door zware compound en RPE 8."),
        suggestedLoad: "32 kg dumbbells",
        previousPerformance: "Vorige keer: 30 kg x 10 @ RIR 2",
        warnings: [],
        substitutions: ["Low-Incline Machine Press"]
    )

    static let recommendation = RecommendationDetailUIState(
        title: "Vervang RDL tijdelijk",
        shortExplanation: "Hamstrings hebben stimulus nodig, maar lumbar fatigue is nu de limiter.",
        detectedSignals: ["Hamstrings recovery debt hoog", "Lumbar fatigue verhoogd", "RIR 0 exposure laatste week", "Seated leg curl lagere systemische kost"],
        expectedEffect: "Behoud hamstringstimulus met lagere herstelbelasting.",
        risk: "Minder hip-hinge specificiteit voor vier weken.",
        confidence: "medium",
        evidenceGrade: "biomechanicsModel",
        alternativeActions: ["Lying leg curl", "Volume omlaag", "Huidige oefening behouden"]
    )
}

struct PT3TodayCardPreviews: PreviewProvider {
    static var previews: some View {
        Group {
            previewCard("Today high") { TodayHeroCard(state: PT3PreviewStates.highToday) }
            previewCard("Today low") { TodayHeroCard(state: PT3PreviewStates.lowToday) }
            previewCard("Today full rest") { TodayHeroCard(state: PT3PreviewStates.fullRestToday) }
        }
    }
}

struct PT3TrainPreviews: PreviewProvider {
    static var previews: some View {
        previewCard("Train Push") {
            VStack(alignment: .leading, spacing: 16) {
                WorkoutStartCard(state: PT3PreviewStates.workout) {}
                WorkoutRestTimerView(state: PT3PreviewStates.workout.restTimer)
                ForEach(PT3PreviewStates.workout.exercises) { exercise in
                    PT3WorkoutExerciseCard(exercise: exercise)
                }
            }
        }
    }
}

struct PT3InsightsAndDetailPreviews: PreviewProvider {
    static var previews: some View {
        Group {
            previewCard("Insights normal") {
                InsightOverviewCard(cards: [
                    InsightCardUIState(title: "Effectieve sets", value: "74", message: "Binnen microcycle target", symbol: PT3Symbols.muscle, tintKind: .hypertrophyPrimary),
                    InsightCardUIState(title: "Cardio", value: "82 min", message: "Lage interference", symbol: PT3Symbols.cardio, tintKind: .cardioBase)
                ])
            }
            RecommendationDetailView(state: PT3PreviewStates.recommendation)
                .previewDisplayName("Recommendation detail")
            CardioPrescriptionView(state: CardioPrescriptionViewModel().recoveryWalk(readinessScore: 42, heartRateZoneConfidence: 0.2))
                .previewDisplayName("Cardio fallback")
        }
    }
}

private func previewCard<Content: View>(_ name: String, @ViewBuilder content: () -> Content) -> some View {
    ScrollView {
        content()
            .padding(20)
    }
    .pt3ScreenBackground()
    .previewDisplayName(name)
}
#endif
