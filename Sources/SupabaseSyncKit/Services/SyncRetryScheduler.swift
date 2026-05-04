import Foundation

public struct SyncRetryScheduler: Sendable {
    public var configuration: SupabaseSyncConfiguration

    public init(configuration: SupabaseSyncConfiguration = .standard) {
        self.configuration = configuration
    }

    public func nextAttemptDate(afterAttemptCount attemptCount: Int, from now: Date = Date()) -> Date {
        let exponent = max(0, attemptCount - 1)
        let multiplier = pow(2.0, Double(exponent))
        let delay = min(configuration.maxRetryDelaySeconds, configuration.baseRetryDelaySeconds * multiplier)
        return now.addingTimeInterval(delay)
    }

    public func shouldStopRetrying(afterAttemptCount attemptCount: Int) -> Bool {
        attemptCount >= configuration.maxAttempts
    }
}
