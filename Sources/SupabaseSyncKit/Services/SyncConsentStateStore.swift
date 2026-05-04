import Foundation

public actor SyncConsentStateStore {
    private var state: SyncConsentState

    public init(initialState: SyncConsentState = .privacyFirstDefault) {
        self.state = initialState
    }

    public func currentConsentState() async -> SyncConsentState {
        state
    }

    public func updateConsentState(_ state: SyncConsentState) async {
        self.state = state
    }
}
