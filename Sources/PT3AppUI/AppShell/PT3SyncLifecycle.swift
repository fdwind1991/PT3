#if canImport(SwiftUI)
public protocol PT3SyncLifecycleHandling: Sendable {
    func recoverOnAppLaunch() async
    func recoverOnAppResume() async
}

public struct PT3NoOpSyncLifecycleHandler: PT3SyncLifecycleHandling {
    public init() {}

    public func recoverOnAppLaunch() async {}

    public func recoverOnAppResume() async {}
}
#endif
