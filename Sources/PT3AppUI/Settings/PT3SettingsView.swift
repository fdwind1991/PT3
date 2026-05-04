#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct PT3SettingsView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        Form {
            Section("Profiel") {
                LabeledContent("Naam", value: environment.profile.name)
                LabeledContent("Doel", value: environment.profile.goal.rawValue)
                LabeledContent("Split", value: "PPL A/B")
                NavigationLink {
                    ProfileSettingsView(
                        profile: environment.profile,
                        healthKitImporter: environment.profileHealthKitImporter
                    ) { profile in
                        environment.completeOnboarding(profile: profile)
                    }
                } label: {
                    Label("Profiel en trainingsnormen", systemImage: "person.crop.circle")
                }
            }

            Section("Bibliotheek") {
                NavigationLink {
                    ExerciseLibraryView(seed: environment.seed)
                } label: {
                    Label("Oefeningen zoeken", systemImage: "magnifyingglass")
                }
            }

            Section("Privacy") {
                NavigationLink {
                    if let accountSyncManager = environment.accountSyncManager {
                        AccountSyncSettingsView(service: accountSyncManager)
                    } else {
                        AccountSyncSettingsView(service: PT3NoOpAccountSyncManager())
                    }
                } label: {
                    Label("Account en workout sync", systemImage: "lock.icloud")
                }
                Toggle("Health data alleen lokaal gebruiken", isOn: Binding(
                    get: { environment.privacySettings.useHealthDataLocallyOnly },
                    set: { environment.privacySettings.useHealthDataLocallyOnly = $0 }
                ))
                Toggle("Health data synchroniseren", isOn: Binding(
                    get: { environment.privacySettings.allowHealthDataSync },
                    set: { environment.privacySettings.allowHealthDataSync = $0 }
                ))
                Toggle("Workouts naar HealthKit schrijven", isOn: Binding(
                    get: { environment.privacySettings.allowWorkoutWriteToHealthKit },
                    set: { environment.privacySettings.allowWorkoutWriteToHealthKit = $0 }
                ))
            }

            Section("Data") {
                NavigationLink {
                    StrongImportSettingsView(environment: environment)
                } label: {
                    Label("Strong importeren", systemImage: "tray.and.arrow.down")
                }
                Button {
                } label: {
                    Label("Export voorbereiden", systemImage: "square.and.arrow.up")
                }
                Button(role: .destructive) {
                } label: {
                    Label("Lokale data verwijderen", systemImage: "trash")
                }
            }
        }
        .navigationTitle("Instellingen")
    }
}
#endif
