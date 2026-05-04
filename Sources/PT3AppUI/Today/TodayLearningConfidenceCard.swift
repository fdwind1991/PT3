#if canImport(SwiftUI)
import SwiftUI

public struct TodayLearningConfidenceCard: View {
    var label: String

    public init(label: String) {
        self.label = label
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.accentRecovery.opacity(0.10)) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Leerzekerheid", systemImage: PT3Symbols.confidence)
                    .font(PT3Typography.sectionTitle)
                Text(label)
                    .font(PT3Typography.metricSmall)
                Text("PT 3.0 gebruikt persoonlijke patronen alleen als calibratie bovenop evidence rules. Bij twijfel blijven defaults conservatief.")
                    .foregroundStyle(PT3Colors.textSecondary)
            }
        }
    }
}
#endif
