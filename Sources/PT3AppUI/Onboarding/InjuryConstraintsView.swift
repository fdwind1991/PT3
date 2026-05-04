#if canImport(SwiftUI)
import SwiftUI

public struct InjuryConstraintsView: View {
    @Binding var injuryNotes: String

    public init(injuryNotes: Binding<String>) {
        _injuryNotes = injuryNotes
    }

    public var body: some View {
        OnboardingStepView(title: "Beperkingen", message: "Geen medische claims. We gebruiken dit om pijnsignalen en oefenkeuze voorzichtiger te behandelen.", systemImage: "cross.case.fill") {
            TextField("Bijv. schouder, elleboog, knie", text: $injuryNotes, axis: .vertical)
                .lineLimit(3...5)
                .textFieldStyle(.roundedBorder)
        }
    }
}
#endif
