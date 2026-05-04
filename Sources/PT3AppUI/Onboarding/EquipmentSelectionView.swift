#if canImport(SwiftUI)
import SwiftUI

public struct EquipmentSelectionView: View {
    public init() {}

    public var body: some View {
        OnboardingStepView(title: "Equipment", message: "Voor de preview gebruiken we een volledige gym. Later kun je dit per locatie opslaan.", systemImage: "dumbbell.fill") {
            FlowLayout(items: ["Barbell", "Dumbbell", "Cable", "Machine", "Smith", "Bodyweight"]) { item in
                PT3Chip(item, systemImage: "checkmark", tint: PT3Colors.accentRecovery)
            }
        }
    }
}
#endif
