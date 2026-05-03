#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct RecoveryDashboardView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        List {
            Section {
                ReadinessCard(score: environment.readiness.score, recommendation: environment.readiness.recommendation)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Signalen") {
                if let hrv = environment.recoveryMetric.hrvSDNN {
                    LabeledContent("HRV SDNN", value: String(format: "%.0f ms", hrv))
                }
                if let rhr = environment.recoveryMetric.restingHeartRate {
                    LabeledContent("Rusthartslag", value: String(format: "%.0f bpm", rhr))
                }
                if let sleep = environment.recoveryMetric.sleepDurationHours {
                    LabeledContent("Slaap", value: String(format: "%.1f uur", sleep))
                }
                if let soreness = environment.recoveryMetric.sorenessScore {
                    LabeledContent("Spierpijn", value: String(format: "%.0f/10", soreness))
                }
            }

            Section("Uitleg") {
                ForEach(environment.readiness.contributors, id: \.name) { contributor in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(contributor.name)
                            Spacer()
                            Text("\(Int(contributor.score))")
                                .foregroundStyle(.secondary)
                        }
                        Text(contributor.explanation)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Herstel")
    }
}
#endif
