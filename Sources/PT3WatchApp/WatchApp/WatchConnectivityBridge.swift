import Foundation
import PT3Core

public protocol WatchWorkoutSyncing: Sendable {
    func send(session: WorkoutSession) async throws
}

#if canImport(WatchConnectivity)
import WatchConnectivity

public final class WatchConnectivityBridge: NSObject, WatchWorkoutSyncing, WCSessionDelegate, @unchecked Sendable {
    private let encoder = JSONEncoder()

    public override init() {
        super.init()
        if WCSession.isSupported() {
            WCSession.default.delegate = self
            WCSession.default.activate()
        }
    }

    public func send(session: WorkoutSession) async throws {
        let data = try encoder.encode(session)
        if WCSession.default.isReachable {
            WCSession.default.sendMessageData(data, replyHandler: nil)
        } else {
            try WCSession.default.updateApplicationContext(["pendingWorkoutSession": data])
        }
    }

    public func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {}

    #if os(iOS)
    public func sessionDidBecomeInactive(_ session: WCSession) {}
    public func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
#else
public struct WatchConnectivityBridge: WatchWorkoutSyncing {
    public init() {}
    public func send(session: WorkoutSession) async throws {}
}
#endif
