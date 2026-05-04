import Foundation

public protocol SyncConsentStateStorage: Sendable {
    func loadConsentState() async throws -> SyncConsentState?
    func saveConsentState(_ state: SyncConsentState) async throws
}

public actor InMemorySyncConsentStateStorage: SyncConsentStateStorage {
    private var state: SyncConsentState?

    public init(state: SyncConsentState? = nil) {
        self.state = state
    }

    public func loadConsentState() async throws -> SyncConsentState? {
        state
    }

    public func saveConsentState(_ state: SyncConsentState) async throws {
        self.state = state
    }
}

public actor UserDefaultsSyncConsentStateStorage: SyncConsentStateStorage {
    private let defaults: UserDefaults
    private let key: String

    public init(defaults: UserDefaults = .standard, key: String = "pt3.sync.consent.state") {
        self.defaults = defaults
        self.key = key
    }

    public func loadConsentState() async throws -> SyncConsentState? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try JSONDecoder().decode(SyncConsentState.self, from: data)
    }

    public func saveConsentState(_ state: SyncConsentState) async throws {
        let data = try JSONEncoder().encode(state)
        defaults.set(data, forKey: key)
    }
}

public actor SyncConsentStateStore {
    private var state: SyncConsentState
    private let storage: (any SyncConsentStateStorage)?

    public init(initialState: SyncConsentState = .privacyFirstDefault, storage: (any SyncConsentStateStorage)? = nil) {
        self.state = initialState
        self.storage = storage
    }

    public func currentConsentState() async -> SyncConsentState {
        state
    }

    @discardableResult
    public func restoreConsentState() async -> SyncConsentState {
        guard let storage else { return state }
        do {
            if let stored = try await storage.loadConsentState() {
                state = stored
            }
        } catch {
            state = .privacyFirstDefault
        }
        return state
    }

    public func updateConsentState(_ state: SyncConsentState) async {
        self.state = state
        try? await storage?.saveConsentState(state)
    }

    public func updateConsentState(_ mutation: @Sendable (inout SyncConsentState) -> Void) async {
        var updated = state
        mutation(&updated)
        await updateConsentState(updated)
    }
}
