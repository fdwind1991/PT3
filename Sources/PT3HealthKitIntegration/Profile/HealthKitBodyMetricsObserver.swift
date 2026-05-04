import Foundation
import PT3Core

public protocol HealthKitBodyMetricsObserving: Sendable {
    func observeBodyMassChangesIfEnabled(profile: UserProfile, onChange: @Sendable @escaping (BodyMetricsSnapshot) -> Void) async
    func stopObservingBodyMassChanges() async
}

public actor HealthKitBodyMetricsObserver: HealthKitBodyMetricsObserving {
    private var isObserving = false

    public init() {}

    public func observeBodyMassChangesIfEnabled(profile: UserProfile, onChange: @Sendable @escaping (BodyMetricsSnapshot) -> Void) async {
        guard profile.bodyMassAutoSyncEnabled else {
            isObserving = false
            return
        }
        isObserving = true
    }

    public func stopObservingBodyMassChanges() async {
        isObserving = false
    }
}
