#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ProfileSettingsView: View {
    public var profile: UserProfile

    public init(profile: UserProfile) {
        self.profile = profile
    }

    public var body: some View {
        Form {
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
    }
}
#endif
