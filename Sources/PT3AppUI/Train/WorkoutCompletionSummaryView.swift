#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct WorkoutCompletionSummaryView: View {
    var session: WorkoutSession
    var finish: () -> Void

    public init(session: WorkoutSession, finish: @escaping () -> Void) {
        self.session = session
        self.finish = finish
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 12) {
                Text("Afronden")
                    .font(PT3Typography.sectionTitle)
                Text("Geloggede sets: \(session.exercises.flatMap(\.actualSets).count). Na afronden worden volume, herstelschuld en aanbevelingen opnieuw berekend.")
                    .foregroundStyle(PT3Colors.textSecondary)
                PT3SecondaryButton("Training afronden", systemImage: "checkmark.seal.fill", action: finish)
            }
        }
    }
}
#endif
