import Foundation

#if os(iOS) && canImport(BackgroundTasks)
import BackgroundTasks
#endif

public enum NetworkReachabilityState: String, Codable, Equatable, Sendable {
    case unknown
    case available
    case unavailable
}

public protocol NetworkReachabilityProviding: Sendable {
    func currentState() async -> NetworkReachabilityState
}

public struct StaticNetworkReachabilityProvider: NetworkReachabilityProviding {
    private let state: NetworkReachabilityState

    public init(state: NetworkReachabilityState = .unknown) {
        self.state = state
    }

    public func currentState() async -> NetworkReachabilityState {
        state
    }
}

public struct BackgroundSyncContext: Equatable, Sendable {
    public var pendingWorkCount: Int
    public var syncEnabled: Bool
    public var authState: AuthSyncState

    public init(pendingWorkCount: Int, syncEnabled: Bool, authState: AuthSyncState) {
        self.pendingWorkCount = pendingWorkCount
        self.syncEnabled = syncEnabled
        self.authState = authState
    }
}

public enum BackgroundSyncScheduleStatus: Equatable, Sendable {
    case scheduled
    case skippedNoPendingWork
    case skippedSyncDisabled
    case skippedUnauthenticated
    case unavailable
    case failed(String)
}

public protocol BackgroundSyncScheduling: Sendable {
    func scheduleIfNeeded(context: BackgroundSyncContext, earliestBeginDate: Date?) async -> BackgroundSyncScheduleStatus
    func cancelAll() async
}

public enum BackgroundSyncTaskIdentifiers {
    public static let refresh = "com.pt3.sync.refresh"
    public static let processing = "com.pt3.sync.processing"
}

public actor NoOpBackgroundSyncScheduler: BackgroundSyncScheduling {
    public init() {}

    public func scheduleIfNeeded(context: BackgroundSyncContext, earliestBeginDate: Date? = nil) async -> BackgroundSyncScheduleStatus {
        guard context.pendingWorkCount > 0 else { return .skippedNoPendingWork }
        guard context.syncEnabled else { return .skippedSyncDisabled }
        guard context.authState.userId != nil else { return .skippedUnauthenticated }
        return .unavailable
    }

    public func cancelAll() async {}
}

#if os(iOS) && canImport(BackgroundTasks)
@available(iOS 13.0, *)
public final class IOSBackgroundSyncScheduler: BackgroundSyncScheduling, @unchecked Sendable {
    private let scheduler: BGTaskScheduler

    public init(scheduler: BGTaskScheduler = .shared) {
        self.scheduler = scheduler
    }

    public func scheduleIfNeeded(context: BackgroundSyncContext, earliestBeginDate: Date? = nil) async -> BackgroundSyncScheduleStatus {
        guard context.pendingWorkCount > 0 else { return .skippedNoPendingWork }
        guard context.syncEnabled else { return .skippedSyncDisabled }
        guard context.authState.userId != nil else { return .skippedUnauthenticated }

        let request = BGAppRefreshTaskRequest(identifier: BackgroundSyncTaskIdentifiers.refresh)
        request.earliestBeginDate = earliestBeginDate
        do {
            try scheduler.submit(request)
            return .scheduled
        } catch {
            return .failed(String(describing: error))
        }
    }

    public func cancelAll() async {
        scheduler.cancel(taskRequestWithIdentifier: BackgroundSyncTaskIdentifiers.refresh)
        scheduler.cancel(taskRequestWithIdentifier: BackgroundSyncTaskIdentifiers.processing)
    }

    public func handleAppRefreshTask(_ task: BGAppRefreshTask, operation: @escaping @Sendable () async -> Bool) {
        let work = Task {
            let success = await operation()
            task.setTaskCompleted(success: success)
        }
        task.expirationHandler = {
            work.cancel()
            task.setTaskCompleted(success: false)
        }
    }
}
#endif
