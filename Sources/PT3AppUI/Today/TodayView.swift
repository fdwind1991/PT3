#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct TodayView: View {
    private var environment: PT3AppEnvironment
    private var onStartTraining: () -> Void
    private var onOpenSettings: () -> Void
    private var onOpenLibrary: () -> Void
    @State private var selectedRecommendation: CoachRecommendation?
    @State private var showCardio = false

    public init(
        environment: PT3AppEnvironment,
        onStartTraining: @escaping () -> Void,
        onOpenSettings: @escaping () -> Void,
        onOpenLibrary: @escaping () -> Void
    ) {
        self.environment = environment
        self.onStartTraining = onStartTraining
        self.onOpenSettings = onOpenSettings
        self.onOpenLibrary = onOpenLibrary
    }

    public var body: some View {
        let state = TodayViewModel(environment: environment).state
        PT3Screen {
            VStack(alignment: .leading, spacing: PT3Spacing.sectionSpacing) {
                TodayHeader(
                    greeting: state.greeting,
                    onOpenSettings: onOpenSettings,
                    onOpenLibrary: onOpenLibrary
                )

                TodayHeroCard(state: state)
                    .accessibilitySortPriority(3)

                DailyReadinessPathView(state: state)

                TodayPrimaryActionCard(state: state) {
                    handlePrimaryAction(state.primaryAction)
                }

                DailyRecommendationStrip(chips: state.recommendationChips)

                TodaySignalSummaryCard(signals: state.signalSummaries)

                TodayMusclePriorityCard(muscles: state.priorityMuscles)

                TodayCardioCard {
                    showCardio = true
                }

                TodayLearningConfidenceCard(label: state.confidenceLabel)

                PT3Card {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Waarom dit advies?")
                            .font(PT3Typography.sectionTitle)
                        ForEach(state.whyBullets, id: \.self) { bullet in
                            PT3SignalRow(
                                title: bullet,
                                value: "",
                                explanation: "",
                                systemImage: "checkmark.circle.fill",
                                tint: state.trainingType.tint
                            )
                        }
                    }
                }

                if let recommendation = environment.recommendations.first {
                    Button {
                        selectedRecommendation = recommendation
                    } label: {
                        PT3CoachMessageCard(
                            title: recommendation.title,
                            message: recommendation.explanation,
                            tint: PT3Colors.accentRecovery
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Bekijk aanbeveling \(recommendation.title)")
                }
            }
        }
        .sheet(item: $selectedRecommendation) { recommendation in
            RecommendationDetailView(state: RecommendationDetailViewModel().state(for: recommendation))
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showCardio) {
            CardioPrescriptionView(state: CardioPrescriptionViewModel().recoveryWalk(
                readinessScore: environment.readiness.score,
                heartRateZoneConfidence: 0.30
            ))
            .presentationDetents([.medium])
        }
    }

    private func handlePrimaryAction(_ action: PrimaryActionUIState) {
        switch action.actionKind {
        case .hypertrophyPrimary, .hypertrophySecondary, .weakPoint, .deload:
            environment.startWorkout(day: environment.todayDay)
            onStartTraining()
        case .cardioBase, .recoveryWalk:
            showCardio = true
        case .fullRest:
            break
        }
    }
}

struct TodayHeader: View {
    var greeting: String
    var onOpenSettings: () -> Void
    var onOpenLibrary: () -> Void

    var body: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text(greeting)
                    .font(PT3Typography.heroSubtitle)
                    .foregroundStyle(PT3Colors.textSecondary)
                Text(Date.now, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(PT3Typography.caption)
                    .foregroundStyle(PT3Colors.textTertiary)
            }
            Spacer()
            Button(action: onOpenLibrary) {
                Image(systemName: PT3Symbols.library)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .background(PT3Colors.surfaceSecondary, in: Circle())
            .accessibilityLabel("Oefeningenbibliotheek")

            Button(action: onOpenSettings) {
                Image(systemName: PT3Symbols.profile)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .background(PT3Colors.surfaceSecondary, in: Circle())
            .accessibilityLabel("Profiel en instellingen")
        }
        .foregroundStyle(PT3Colors.textPrimary)
    }
}
#endif
