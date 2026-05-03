#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct TodayDashboardView: View {
    private var environment: PT3AppEnvironment
    @Binding private var selectedTab: PT3Tab

    public init(environment: PT3AppEnvironment, selectedTab: Binding<PT3Tab>) {
        self.environment = environment
        _selectedTab = selectedTab
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(environment.todayDay.dayType.displayNameNL)
                        .font(.largeTitle.bold())
                    Text("Vandaag")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ReadinessCard(score: environment.readiness.score, recommendation: environment.readiness.recommendation)

                VStack(alignment: .leading, spacing: 12) {
                    Text("Training")
                        .font(.headline)
                    ForEach(environment.todayDay.exercises.prefix(5)) { item in
                        if let exercise = environment.seed.exercisesByID[item.exerciseId] {
                            HStack(spacing: 12) {
                                Image(systemName: "circle.fill")
                                    .font(.system(size: 8))
                                    .foregroundStyle(.tint)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(exercise.canonicalName)
                                        .font(.body.weight(.medium))
                                    Text("\(item.targetSets)x \(item.targetRepRangeMin)-\(item.targetRepRangeMax), RIR \(item.targetRIR, specifier: "%.0f")")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))

                if let topRecommendation = environment.recommendations.first {
                    RecommendationCard(recommendation: topRecommendation)
                }

                Button {
                    environment.startWorkout(day: environment.todayDay)
                    selectedTab = .workout
                } label: {
                    Label("Start workout", systemImage: "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            }
            .padding()
        }
        .navigationTitle("PT 3.0")
    }
}

struct ReadinessCard: View {
    var score: Double
    var recommendation: String

    var body: some View {
        HStack(spacing: 16) {
            Gauge(value: score, in: 0...100) {
                Text("Readiness")
            } currentValueLabel: {
                Text("\(Int(score))")
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(score < 55 ? .orange : .green)

            VStack(alignment: .leading, spacing: 4) {
                Text("Readiness")
                    .font(.headline)
                Text(recommendation)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}

struct RecommendationCard: View {
    var recommendation: CoachRecommendation

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label(recommendation.title, systemImage: "sparkles")
                .font(.headline)
            Text(recommendation.explanation)
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
        .accessibilityElement(children: .combine)
    }
}
#endif
