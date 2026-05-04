#if canImport(SwiftUI)
import SwiftUI

public struct BootstrapPlanIntroView: View {
    public init() {}

    public var body: some View {
        PT3CoachMessageCard(
            title: "PPL x2 is je startpunt",
            message: "Na genoeg data kan PT 3.0 trainingsdagen schuiven op basis van spierherstel, readiness, cardio en respons.",
            tint: PT3Colors.accentEnergy
        )
    }
}
#endif
