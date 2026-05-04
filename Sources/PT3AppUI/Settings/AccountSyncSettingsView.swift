#if canImport(SwiftUI)
import SwiftUI
import SupabaseSyncKit

public struct AccountSyncSettingsView: View {
    @State private var viewModel: AccountSyncViewModel

    public init(service: any PT3AccountSyncManaging) {
        _viewModel = State(initialValue: AccountSyncViewModel(service: service))
    }

    public var body: some View {
        Form {
            accountSection
            workoutSyncSection
            sensitiveSyncSection
            statusSection
        }
        .navigationTitle("Account en sync")
        .task {
            await viewModel.load()
        }
    }

    private var accountSection: some View {
        Section {
            Label {
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.accountStatusTitle)
                        .font(.headline)
                    Text(viewModel.accountStatusMessage)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: viewModel.isAuthenticated ? "person.crop.circle.badge.checkmark" : "person.crop.circle")
            }
            .accessibilityElement(children: .combine)

            if !viewModel.isAuthenticated {
                TextField("E-mail", text: $viewModel.email)
                    .autocorrectionDisabled()
                    .disabled(!viewModel.state.syncAvailable || viewModel.isLoading)
                    .accessibilityLabel("E-mail")

                SecureField("Wachtwoord", text: $viewModel.password)
                    .disabled(!viewModel.state.syncAvailable || viewModel.isLoading)
                    .accessibilityLabel("Wachtwoord")

                Button {
                    Task { await viewModel.signIn() }
                } label: {
                    Label(viewModel.isLoading ? "Inloggen..." : "Inloggen", systemImage: "lock.open")
                }
                .disabled(!viewModel.canSubmitSignIn)
                .accessibilityLabel("Inloggen")
            } else {
                Button(role: .destructive) {
                    Task { await viewModel.signOut() }
                } label: {
                    Label("Uitloggen", systemImage: "rectangle.portrait.and.arrow.right")
                }
                .disabled(viewModel.isLoading)
                .accessibilityLabel("Uitloggen")
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(PT3Colors.accentRisk)
                    .accessibilityLabel(error)
            }
        } header: {
            Text("Account")
        } footer: {
            Text("Zonder account blijft workout logging lokaal en direct bruikbaar.")
        }
    }

    private var workoutSyncSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { viewModel.workoutSyncEnabled },
                set: { enabled in Task { await viewModel.setWorkoutSyncEnabled(enabled) } }
            )) {
                Label("Workout sync", systemImage: "arrow.triangle.2.circlepath")
            }
            .disabled(!viewModel.canEditSyncConsent)
            .accessibilityLabel("Workout sync")

            Label {
                Text(viewModel.workoutSyncEnabled ? "Workout sync staat aan" : "Workout sync staat uit")
            } icon: {
                Image(systemName: viewModel.workoutSyncEnabled ? "checkmark.circle.fill" : "pause.circle")
                    .foregroundStyle(viewModel.workoutSyncEnabled ? PT3Colors.accentSuccess : PT3Colors.textTertiary)
            }
            .accessibilityElement(children: .combine)
        } header: {
            Text("Workout sync")
        } footer: {
            Text("Synchroniseert alleen workouts, oefeningen en sets. HealthKit-afgeleide data en personalisatie worden hierdoor niet gedeeld.")
        }
    }

    private var sensitiveSyncSection: some View {
        Section {
            Toggle(isOn: Binding(
                get: { viewModel.healthKitDerivedSyncEnabled },
                set: { enabled in Task { await viewModel.setHealthKitDerivedSyncEnabled(enabled) } }
            )) {
                Label("HealthKit-afgeleide data delen", systemImage: "heart.text.square")
            }
            .disabled(!viewModel.canEditSyncConsent)
            .accessibilityLabel("HealthKit-afgeleide data delen")

            Toggle(isOn: Binding(
                get: { viewModel.personalizationCloudSyncEnabled },
                set: { enabled in Task { await viewModel.setPersonalizationCloudSyncEnabled(enabled) } }
            )) {
                Label("Personalisatie-state delen", systemImage: "slider.horizontal.3")
            }
            .disabled(!viewModel.canEditSyncConsent)
            .accessibilityLabel("Personalisatie-state delen")
        } header: {
            Text("Apart toestemming geven")
        } footer: {
            Text("Deze opties blijven standaard uit en worden niet automatisch aangezet door workout sync.")
        }
    }

    private var statusSection: some View {
        Section("Syncstatus") {
            LabeledContent("Wachtend", value: "\(viewModel.state.status?.pendingCount ?? 0)")
            LabeledContent("Bezig", value: "\(viewModel.state.status?.inFlightCount ?? 0)")
            LabeledContent("Mislukt", value: "\(viewModel.state.status?.failedCount ?? 0)")
            LabeledContent("Geblokkeerd door account", value: "\(viewModel.state.status?.blockedByAuthCount ?? 0)")
            LabeledContent("Geblokkeerd door toestemming", value: "\(viewModel.state.status?.blockedByConsentCount ?? 0)")
            LabeledContent("Laatste fout", value: viewModel.state.status?.lastErrorCode ?? "Geen")
        }
    }
}

#Preview {
    NavigationStack {
        AccountSyncSettingsView(service: PT3NoOpAccountSyncManager())
    }
    .preferredColorScheme(.dark)
}
#endif
