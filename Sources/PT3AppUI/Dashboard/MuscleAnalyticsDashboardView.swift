#if canImport(SwiftUI)
import SwiftUI
import PT3Core
#if canImport(Charts)
import Charts
#endif

public struct MuscleAnalyticsDashboardView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                BalanceStrip(report: environment.analytics.balanceReport)

                #if canImport(Charts)
                Chart(environment.analytics.snapshots.prefix(12)) { snapshot in
                    BarMark(
                        x: .value("Sets", snapshot.effectiveSets),
                        y: .value("Spier", shortName(snapshot.muscleId))
                    )
                    .foregroundStyle(color(for: snapshot.status))

                    RuleMark(x: .value("Minimum", snapshot.targetSetRangeMin))
                        .foregroundStyle(.secondary)
                }
                .frame(minHeight: 320)
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
                #endif

                ForEach(environment.analytics.snapshots.prefix(16)) { snapshot in
                    MuscleSnapshotRow(snapshot: snapshot)
                }
            }
            .padding()
        }
        .navigationTitle("Spieranalytics")
    }

    private func shortName(_ muscleId: EntityID) -> String {
        environment.seed.muscles.first(where: { $0.id == muscleId })?.name ?? muscleId
    }

    private func color(for status: AnalyticsStatus) -> Color {
        switch status {
        case .undertrained: .blue
        case .optimal: .green
        case .high: .orange
        case .excessive: .red
        }
    }
}

struct MuscleSnapshotRow: View {
    var snapshot: MuscleAnalyticsSnapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(snapshot.muscleId)
                    .font(.headline)
                    .lineLimit(1)
                Spacer()
                Text(snapshot.status.rawValue)
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.quaternary, in: Capsule())
            }
            HStack {
                MetricPill(title: "Effectief", value: snapshot.effectiveSets)
                MetricPill(title: "Lengthened", value: snapshot.lengthenedSets)
                MetricPill(title: "Debt", value: snapshot.recoveryDebt)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}

struct BalanceStrip: View {
    var report: MuscleBalanceReport

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Balans")
                .font(.headline)
            HStack {
                MetricPill(title: "Push/Pull", value: report.pushPullRatio)
                MetricPill(title: "Quad/Ham", value: report.quadHamstringRatio)
                MetricPill(title: "Bic/Tri", value: report.bicepsToTricepsRatio)
            }
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
    }
}

struct MetricPill: View {
    var title: String
    var value: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value, format: .number.precision(.fractionLength(1)))
                .font(.callout.weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
#endif
