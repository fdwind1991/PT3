import Foundation
import PT3Core

public enum SafeAuthSyncStatus: String, Codable, Equatable, Sendable {
    case offlineOnly
    case unauthenticated
    case authenticated
    case tokenExpired
    case syncDisabled
    case restoring
    case error

    public init(authState: AuthSyncState) {
        switch authState {
        case .offlineOnly: self = .offlineOnly
        case .unauthenticated: self = .unauthenticated
        case .authenticated: self = .authenticated
        case .tokenExpired: self = .tokenExpired
        case .syncDisabled: self = .syncDisabled
        case .restoring: self = .restoring
        case .error: self = .error
        }
    }
}

public struct SyncStatusSnapshot: Equatable, Sendable {
    public var pendingCount: Int
    public var inFlightCount: Int
    public var failedCount: Int
    public var blockedByAuthCount: Int
    public var blockedByConsentCount: Int
    public var lastSuccessfulSyncAt: Date?
    public var lastFailedSyncAt: Date?
    public var lastErrorCode: String?
    public var syncEnabled: Bool
    public var authState: SafeAuthSyncStatus
    public var backgroundSchedulingAvailable: Bool
    public var nextRetryAt: Date?

    public init(
        pendingCount: Int = 0,
        inFlightCount: Int = 0,
        failedCount: Int = 0,
        blockedByAuthCount: Int = 0,
        blockedByConsentCount: Int = 0,
        lastSuccessfulSyncAt: Date? = nil,
        lastFailedSyncAt: Date? = nil,
        lastErrorCode: String? = nil,
        syncEnabled: Bool = false,
        authState: SafeAuthSyncStatus = .syncDisabled,
        backgroundSchedulingAvailable: Bool = false,
        nextRetryAt: Date? = nil
    ) {
        self.pendingCount = pendingCount
        self.inFlightCount = inFlightCount
        self.failedCount = failedCount
        self.blockedByAuthCount = blockedByAuthCount
        self.blockedByConsentCount = blockedByConsentCount
        self.lastSuccessfulSyncAt = lastSuccessfulSyncAt
        self.lastFailedSyncAt = lastFailedSyncAt
        self.lastErrorCode = lastErrorCode
        self.syncEnabled = syncEnabled
        self.authState = authState
        self.backgroundSchedulingAvailable = backgroundSchedulingAvailable
        self.nextRetryAt = nextRetryAt
    }
}

public protocol SyncStatusProviding: Sendable {
    func snapshot(now: Date) async -> SyncStatusSnapshot
}

public struct SyncStatusProvider: SyncStatusProviding {
    private let queueRepository: any LocalSyncQueueRepository
    private let batchRunStore: (any SyncBatchRunStore)?
    private let errorLogStore: (any SyncErrorLogStore)?
    private let authProvider: any SupabaseAuthStateProviding
    private let syncEnabledProvider: @Sendable () async -> Bool
    private let backgroundSchedulingAvailableProvider: @Sendable () -> Bool

    public init(
        queueRepository: any LocalSyncQueueRepository,
        batchRunStore: (any SyncBatchRunStore)? = nil,
        errorLogStore: (any SyncErrorLogStore)? = nil,
        authProvider: any SupabaseAuthStateProviding,
        syncEnabledProvider: @escaping @Sendable () async -> Bool,
        backgroundSchedulingAvailableProvider: @escaping @Sendable () -> Bool = { false }
    ) {
        self.queueRepository = queueRepository
        self.batchRunStore = batchRunStore
        self.errorLogStore = errorLogStore
        self.authProvider = authProvider
        self.syncEnabledProvider = syncEnabledProvider
        self.backgroundSchedulingAvailableProvider = backgroundSchedulingAvailableProvider
    }

    public func snapshot(now: Date = Date()) async -> SyncStatusSnapshot {
        let counts = await queueRepository.countByStatus()
        let authState = await authProvider.currentAuthState()
        let userId = authState.userId
        let recentRuns: [LocalSyncBatchRun]
        if let userId {
            recentRuns = await batchRunStore?.recentRuns(userId: userId, limit: 20) ?? []
        } else {
            recentRuns = []
        }
        let failedRuns = recentRuns.filter { $0.status == .failed }
        let recentErrors = await errorLogStore?.recentErrors(userId: userId, limit: 1) ?? []
        let nextRetryAt = await queueRepository.allItems()
            .filter { $0.status == .waitingForRetry && $0.nextAttemptAt >= now }
            .map(\.nextAttemptAt)
            .min()

        return SyncStatusSnapshot(
            pendingCount: counts[.pending, default: 0] + counts[.waitingForRetry, default: 0],
            inFlightCount: counts[.inFlight, default: 0],
            failedCount: counts[.failed, default: 0],
            blockedByAuthCount: counts[.blockedByAuth, default: 0],
            blockedByConsentCount: counts[.blockedByConsent, default: 0],
            lastSuccessfulSyncAt: recentRuns.first(where: { $0.status == .succeeded })?.finishedAt,
            lastFailedSyncAt: failedRuns.first?.finishedAt,
            lastErrorCode: recentErrors.first?.errorCode ?? failedRuns.first?.errorCode,
            syncEnabled: await syncEnabledProvider(),
            authState: SafeAuthSyncStatus(authState: authState),
            backgroundSchedulingAvailable: backgroundSchedulingAvailableProvider(),
            nextRetryAt: nextRetryAt
        )
    }
}
