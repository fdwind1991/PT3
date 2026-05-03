#if canImport(SwiftUI)
import SwiftUI
import PT3Core
#if canImport(Charts)
import Charts
#endif

public struct ProgressDashboardView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    MetricTile(title: "Workouts", value: "\(environment.sessions.count)", symbol: "calendar.badge.checkmark")
                    MetricTile(title: "Sets", value: "\(environment.sessions.flatMap(\.exercises).flatMap(\.actualSets).count)", symbol: "checklist")
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("Plateau en advies")
                        .font(.headline)
                    if environment.recommendations.isEmpty {
                        Text("Geen actieve waarschuwingen. Blijf progressie loggen.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(environment.recommendations.prefix(4)) { recommendation in
                            RecommendationCard(recommendation: recommendation)
                        }
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Progressie")
    }
}

struct MetricTile: View {
    var title: String
    var value: String
    var symbol: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: symbol)
                .foregroundStyle(.tint)
            Text(value)
                .font(.title2.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}
#endif
