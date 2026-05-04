#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ProfileSettingsView: View {
    @State private var isEditingProfile = false
    public var profile: UserProfile
    private let healthKitImporter: any HealthKitProfileImporting
    private let onSave: (UserProfile) -> Void

    public init(
        profile: UserProfile,
        healthKitImporter: any HealthKitProfileImporting = UnavailableHealthKitProfileImportService(),
        onSave: @escaping (UserProfile) -> Void = { _ in }
    ) {
        self.profile = profile
        self.healthKitImporter = healthKitImporter
        self.onSave = onSave
    }

    public var body: some View {
        Form {
            Section {
                Button {
                    isEditingProfile = true
                } label: {
                    Label("Profiel aanpassen", systemImage: "pencil")
                }
                Text("Je kunt alles overslaan of later wijzigen. Trainingsnormen worden alleen gebruikt voor kracht-normalisatie.")
                    .foregroundStyle(.secondary)
            }
            Section("Basisgegevens") {
                LabeledContent("Naam", value: profile.displayName)
                LabeledContent("Trainingsniveau", value: profile.trainingExperience.rawValue)
                LabeledContent("Doel", value: profile.primaryGoal.rawValue)
            }
            Section("Geslacht/trainingsnormen") {
                LabeledContent("Genderidentiteit", value: profile.genderIdentity?.rawValue ?? "niet ingevuld")
                LabeledContent("Trainingsnorm", value: profile.trainingNormSex.rawValue)
                Text("Alleen gebruikt voor krachtlevel-normalisatie, niet voor een man/vrouw schema.")
            }
            Section("HealthKit") {
                LabeledContent("Profiel-sync", value: profile.healthKitProfileSyncEnabled ? "aan" : "uit")
                LabeledContent("Gewicht auto-sync", value: profile.bodyMassAutoSyncEnabled ? "aan" : "uit")
            }
        }
        .navigationTitle("Profiel")
        .sheet(isPresented: $isEditingProfile) {
            ProfileSetupFlowView(
                initialProfile: profile,
                healthKitImporter: healthKitImporter,
                onSave: onSave
            )
        }
    }
}
#endif
