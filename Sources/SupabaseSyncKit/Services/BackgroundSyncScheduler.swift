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

public enum BackgroundSyncRegistrationStatus: Equatable, Sendable {
    case registered
    case partiallyRegistered
    case unavailable
    case failed(String)
}

public protocol BackgroundSyncScheduling: Sendable {
    func registerLaunchHandlers(operation: @escaping @Sendable (SyncDrainReason) async -> Bool) -> BackgroundSyncRegistrationStatus
    func scheduleIfNeeded(context: BackgroundSyncContext, earliestBeginDate: Date?) async -> BackgroundSyncScheduleStatus
    func cancelAll() async
}

public extension BackgroundSyncScheduling {
    func registerLaunchHandlers(operation: @escaping @Sendable (SyncDrainReason) async -> Bool) -> BackgroundSyncRegistrationStatus {
        .unavailable
    }
}

public enum BackgroundSyncTaskIdentifiers {
    public static let refresh = "com.pt3.sync.refresh"
    public static let processing = "com.pt3.sync.processing"
}

public actor NoOpBackgroundSyncScheduler: BackgroundSyncScheduling {
    public init() {}

    public nonisolated func registerLaunchHandlers(operation: @escaping @Sendable (SyncDrainReason) async -> Bool) -> BackgroundSyncRegistrationStatus {
        .unavailable
    }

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
    private let lock = NSLock()
    private var didRegister = false

    public init(scheduler: BGTaskScheduler = .shared) {
        self.scheduler = scheduler
    }

    public func registerLaunchHandlers(operation: @escaping @Sendable (SyncDrainReason) async -> Bool) -> BackgroundSyncRegistrationStatus {
        lock.lock()
        defer { lock.unlock() }
        guard !didRegister else { return .registered }

        let refreshRegistered = scheduler.register(forTaskWithIdentifier: BackgroundSyncTaskIdentifiers.refresh, using: nil) { task in
            guard let task = task as? BGAppRefreshTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handleAppRefreshTask(task) {
                await operation(.backgroundRefresh)
            }
        }

        let processingRegistered = scheduler.register(forTaskWithIdentifier: BackgroundSyncTaskIdentifiers.processing, using: nil) { task in
            guard let task = task as? BGProcessingTask else {
                task.setTaskCompleted(success: false)
                return
            }
            self.handleProcessingTask(task) {
                await operation(.backgroundRefresh)
            }
        }

        didRegister = refreshRegistered || processingRegistered
        switch (refreshRegistered, processingRegistered) {
        case (true, true):
            return .registered
        case (true, false), (false, true):
            return .partiallyRegistered
        case (false, false):
            return .failed("BGTaskScheduler registration failed.")
        }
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

    public func handleProcessingTask(_ task: BGProcessingTask, operation: @escaping @Sendable () async -> Bool) {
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
