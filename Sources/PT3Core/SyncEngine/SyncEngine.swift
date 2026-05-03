import Foundation

public enum SyncEntityType: String, Codable, Sendable {
    case userProfile
    case exercise
    case workoutPlan
    case workoutSession
    case workoutSet
    case recoveryMetric
    case analyticsSnapshot
    case plateauEvent
    case coachRecommendation
}

public struct SyncEnvelope: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var entityType: SyncEntityType
    public var clientGeneratedId: EntityID
    public var updatedAt: Date
    public var deletedAt: Date?
    public var payload: Data

    public init(
        id: EntityID = UUID().uuidString,
        entityType: SyncEntityType,
        clientGeneratedId: EntityID,
        updatedAt: Date,
        deletedAt: Date? = nil,
        payload: Data
    ) {
        self.id = id
        self.entityType = entityType
        self.clientGeneratedId = clientGeneratedId
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
        self.payload = payload
    }
}

public struct SyncBatchRequest: Codable, Equatable, Sendable {
    public var clientId: EntityID
    public var since: Date?
    public var writes: [SyncEnvelope]

    public init(clientId: EntityID, since: Date? = nil, writes: [SyncEnvelope]) {
        self.clientId = clientId
        self.since = since
        self.writes = writes
    }
}

public struct SyncBatchResponse: Codable, Equatable, Sendable {
    public var acceptedIds: [EntityID]
    public var serverChanges: [SyncEnvelope]
    public var serverTime: Date

    public init(acceptedIds: [EntityID], serverChanges: [SyncEnvelope], serverTime: Date = Date()) {
        self.acceptedIds = acceptedIds
        self.serverChanges = serverChanges
        self.serverTime = serverTime
    }
}

public protocol SyncService: Sendable {
    func syncBatch(_ request: SyncBatchRequest, authToken: String) async throws -> SyncBatchResponse
}

public enum SyncError: Error, Equatable {
    case missingAuthToken
    case encodingFailed
}

public actor PendingSyncQueue {
    private var writes: [SyncEnvelope] = []

    public init() {}

    public func enqueue(_ envelope: SyncEnvelope) {
        writes.append(envelope)
    }

    public func pendingWrites() -> [SyncEnvelope] {
        writes
    }

    public func removeAccepted(ids: [EntityID]) {
        let accepted = Set(ids)
        writes.removeAll { accepted.contains($0.id) }
    }
}

public struct SyncEngine: Sendable {
    private let service: any SyncService
    private let queue: PendingSyncQueue
    private let clientId: EntityID
    private let tokenProvider: @Sendable () async -> String?

    public init(
        service: any SyncService,
        queue: PendingSyncQueue = PendingSyncQueue(),
        clientId: EntityID,
        tokenProvider: @escaping @Sendable () async -> String?
    ) {
        self.service = service
        self.queue = queue
        self.clientId = clientId
        self.tokenProvider = tokenProvider
    }

    public func enqueue<T: Encodable & Sendable>(
        entity: T,
        entityType: SyncEntityType,
        metadata: SyncMetadata
    ) async throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let payload = try encoder.encode(entity)
        await queue.enqueue(SyncEnvelope(
            entityType: entityType,
            clientGeneratedId: metadata.clientGeneratedId,
            updatedAt: metadata.updatedAt,
            deletedAt: metadata.deletedAt,
            payload: payload
        ))
    }

    @discardableResult
    public func flush(since: Date? = nil) async throws -> SyncBatchResponse {
        guard let token = await tokenProvider() else { throw SyncError.missingAuthToken }
        let writes = await queue.pendingWrites()
        let response = try await service.syncBatch(
            SyncBatchRequest(clientId: clientId, since: since, writes: writes),
            authToken: token
        )
        await queue.removeAccepted(ids: response.acceptedIds)
        return response
    }
}

public struct SyncConflictResolver: Sendable {
    public init() {}

    public func resolveWorkoutSession(local: WorkoutSession, remote: WorkoutSession) -> WorkoutSession {
        if local.syncMetadata.deletedAt != nil { return local }
        if remote.syncMetadata.deletedAt != nil { return remote }

        var winner = local.syncMetadata.updatedAt >= remote.syncMetadata.updatedAt ? local : remote
        let mergedExercises = mergeExercises(local: local.exercises, remote: remote.exercises)
        winner.exercises = mergedExercises.sorted { $0.order < $1.order }
        winner.heartRateSamples = mergeHeartRateSamples(local: local.heartRateSamples, remote: remote.heartRateSamples)
        winner.syncMetadata.updatedAt = max(local.syncMetadata.updatedAt, remote.syncMetadata.updatedAt)
        return winner
    }

    private func mergeExercises(local: [WorkoutExercise], remote: [WorkoutExercise]) -> [WorkoutExercise] {
        var byID = Dictionary(uniqueKeysWithValues: remote.map { ($0.id, $0) })
        for localExercise in local {
            if var remoteExercise = byID[localExercise.id] {
                remoteExercise.actualSets = mergeSets(local: localExercise.actualSets, remote: remoteExercise.actualSets)
                    .sorted { $0.setNumber < $1.setNumber }
                byID[localExercise.id] = remoteExercise
            } else {
                byID[localExercise.id] = localExercise
            }
        }
        return Array(byID.values)
    }

    private func mergeSets(local: [WorkoutSet], remote: [WorkoutSet]) -> [WorkoutSet] {
        var byID = Dictionary(uniqueKeysWithValues: remote.map { ($0.id, $0) })
        for localSet in local {
            if let remoteSet = byID[localSet.id] {
                byID[localSet.id] = localSet.syncMetadata.updatedAt >= remoteSet.syncMetadata.updatedAt ? localSet : remoteSet
            } else {
                byID[localSet.id] = localSet
            }
        }
        return Array(byID.values)
    }

    private func mergeHeartRateSamples(local: [HeartRateSample], remote: [HeartRateSample]) -> [HeartRateSample] {
        (local + remote)
            .reduce(into: [Date: HeartRateSample]()) { result, sample in
                result[sample.timestamp] = sample
            }
            .values
            .sorted { $0.timestamp < $1.timestamp }
    }
}
