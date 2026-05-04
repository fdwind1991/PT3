#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct HealthKitProfileImportView: View {
    @Bindable private var viewModel: ProfileSetupViewModel
    private let importer: any HealthKitProfileImporting

    public init(
        viewModel: ProfileSetupViewModel,
        importer: any HealthKitProfileImporting = UnavailableHealthKitProfileImportService()
    ) {
        self.viewModel = viewModel
        self.importer = importer
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Apple Gezondheid")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text("We kunnen gewicht, lengte en enkele profielgegevens ophalen. Jij kiest wat we overnemen.")
                    .font(PT3Typography.body)
                    .foregroundStyle(PT3Colors.textSecondary)
                if let imported = viewModel.importedProfile {
                    importedRows(imported)
                    PT3PrimaryButton("Overnemen wat is aangevinkt", systemImage: "checkmark") {
                        viewModel.acceptImportedFields()
                    }
                } else {
                    PT3StatusBadge("Import start alleen na jouw actie", color: PT3Colors.accentRecovery, systemImage: "lock")
                    PT3SecondaryButton(
                        viewModel.isImportingHealthKitProfile ? "Importeren..." : "Importeer uit Apple Gezondheid",
                        systemImage: "heart.text.square"
                    ) {
                        Task {
                            await viewModel.requestHealthKitImport(using: importer)
                        }
                    }
                    if let error = viewModel.healthKitImportError {
                        Text(error)
                            .font(PT3Typography.caption)
                            .foregroundStyle(PT3Colors.accentWarning)
                    }
                    Text("Na import kies je veld voor veld wat PT 3.0 overneemt.")
                        .font(PT3Typography.caption)
                        .foregroundStyle(PT3Colors.textTertiary)
                }
            }
        }
    }

    @ViewBuilder
    private func importedRows(_ imported: HealthKitImportedProfile) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Toggle("Geslacht voor training: \(imported.biologicalSex.rawValue)", isOn: $viewModel.acceptedHealthKitFields.biologicalSex)
            Toggle("Geboortejaar", isOn: $viewModel.acceptedHealthKitFields.birthYear)
            Toggle("Lengte", isOn: $viewModel.acceptedHealthKitFields.height)
            Toggle("Gewicht", isOn: $viewModel.acceptedHealthKitFields.bodyMass)
            if !imported.missingFields.isEmpty {
                Text("Ontbreekt: \(imported.missingFields.joined(separator: ", "))")
                    .font(PT3Typography.caption)
                    .foregroundStyle(PT3Colors.textTertiary)
            }
        }
    }
}
#endif
