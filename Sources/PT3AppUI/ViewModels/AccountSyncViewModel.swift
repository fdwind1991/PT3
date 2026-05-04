#if canImport(SwiftUI)
import Foundation
import Observation
import SupabaseSyncKit

@MainActor
@Observable
public final class AccountSyncViewModel {
    public var email: String = ""
    public var password: String = ""
    public private(set) var isLoading = false
    public private(set) var errorMessage: String?
    public private(set) var state: PT3AccountSyncRuntimeState

    private let service: any PT3AccountSyncManaging

    public init(service: any PT3AccountSyncManaging) {
        self.service = service
        self.state = PT3AccountSyncRuntimeState(
            syncAvailable: false,
            authState: .syncDisabled,
            consent: .privacyFirstDefault
        )
    }

    public var canSubmitSignIn: Bool {
        state.syncAvailable && !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && !password.isEmpty && !isLoading
    }

    public var isAuthenticated: Bool {
        state.isAuthenticated
    }

    public var accountStatusTitle: String {
        guard state.syncAvailable else { return "Sync niet geconfigureerd" }
        switch state.authState {
        case .authenticated:
            return "Ingelogd"
        case .unauthenticated:
            return "Niet ingelogd"
        case .tokenExpired:
            return "Sessie verlopen"
        case .restoring:
            return "Sessie herstellen"
        case .syncDisabled, .offlineOnly:
            return "Sync uitgeschakeld"
        case .error:
            return "Accountstatus onbekend"
        }
    }

    public var accountStatusMessage: String {
        guard state.syncAvailable else {
            return "PT 3.0 blijft lokaal werken. Voeg Supabase-config toe om account-sync te gebruiken."
        }
        switch state.authState {
        case .authenticated:
            return "Workout sync kan alleen lopen voor onderdelen waarvoor jij toestemming geeft."
        case .unauthenticated:
            return "Log in om workout sync te activeren. Zonder account blijft alles lokaal bruikbaar."
        case .tokenExpired:
            return "Log opnieuw in om pending workout sync te hervatten."
        case .restoring:
            return "We controleren je lokale sessie zonder workout logging te blokkeren."
        case .syncDisabled, .offlineOnly:
            return "Remote sync staat uit. Je kunt blijven trainen en later synchroniseren."
        case .error:
            return "Controleer je sessie of log opnieuw in. Er worden geen tokens getoond."
        }
    }

    public var workoutSyncEnabled: Bool {
        state.consent.workoutSyncEnabled
    }

    public var healthKitDerivedSyncEnabled: Bool {
        state.consent.healthKitDerivedSyncEnabled
    }

    public var personalizationCloudSyncEnabled: Bool {
        state.consent.personalizationCloudSyncEnabled
    }

    public var canEditSyncConsent: Bool {
        state.syncAvailable && state.isAuthenticated && !isLoading
    }

    public func load() async {
        isLoading = true
        errorMessage = nil
        state = await service.loadState()
        isLoading = false
    }

    public func signIn() async {
        guard canSubmitSignIn else { return }
        isLoading = true
        errorMessage = nil
        do {
            state = try await service.signIn(
                email: email.trimmingCharacters(in: .whitespacesAndNewlines),
                password: password
            )
            password = ""
        } catch {
            errorMessage = "Inloggen lukte niet. Controleer je gegevens en probeer opnieuw."
        }
        isLoading = false
    }

    public func signOut() async {
        isLoading = true
        errorMessage = nil
        state = await service.signOut()
        password = ""
        isLoading = false
    }

    public func setWorkoutSyncEnabled(_ enabled: Bool) async {
        await updateConsent {
            await service.setWorkoutSyncEnabled(enabled)
        }
    }

    public func setHealthKitDerivedSyncEnabled(_ enabled: Bool) async {
        await updateConsent {
            await service.setHealthKitDerivedSyncEnabled(enabled)
        }
    }

    public func setPersonalizationCloudSyncEnabled(_ enabled: Bool) async {
        await updateConsent {
            await service.setPersonalizationCloudSyncEnabled(enabled)
        }
    }

    private func updateConsent(_ update: () async -> PT3AccountSyncRuntimeState) async {
        guard canEditSyncConsent else { return }
        isLoading = true
        errorMessage = nil
        state = await update()
        isLoading = false
    }
}
#endif
