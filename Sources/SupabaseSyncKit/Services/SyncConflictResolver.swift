import Foundation
import PT3Core

public struct SupabaseSyncConflictResolver: Sendable {
    public init() {}

    public func resolveScalar<Value: Codable & Equatable & Sendable>(
        local: SyncConflictRecord<Value>,
        remote: SyncConflictRecord<Value>
    ) -> SyncConflictResolution<SyncConflictRecord<Value>> {
        if let localDeletedAt = local.deletedAt, localDeletedAt >= remote.updatedAt {
            return SyncConflictResolution(value: local, warnings: ["Local soft delete is newer than the remote update."])
        }
        if let remoteDeletedAt = remote.deletedAt, remoteDeletedAt >= local.updatedAt {
            return SyncConflictResolution(value: remote, warnings: ["Remote soft delete is newer than the local update."])
        }
        if local.updatedAt > remote.updatedAt {
            return SyncConflictResolution(value: local)
        }
        if remote.updatedAt > local.updatedAt {
            return SyncConflictResolution(value: remote)
        }
        if local.value != remote.value {
            return SyncConflictResolution(value: local, warnings: ["Equal timestamps with different values; kept local value for user review."])
        }
        return SyncConflictResolution(value: local)
    }

    public func mergeWorkoutSets(local: [WorkoutSet], remote: [WorkoutSet]) -> SyncConflictResolution<[WorkoutSet]> {
        var mergedByClientId: [EntityID: WorkoutSet] = [:]
        var warnings: [String] = []

        for set in local {
            mergedByClientId[set.syncMetadata.clientGeneratedId] = set
        }

        for remoteSet in remote {
            let key = remoteSet.syncMetadata.clientGeneratedId
            guard let localSet = mergedByClientId[key] else {
                mergedByClientId[key] = remoteSet
                continue
            }

            let localRecord = SyncConflictRecord(value: localSet, updatedAt: localSet.syncMetadata.updatedAt, deletedAt: localSet.syncMetadata.deletedAt)
            let remoteRecord = SyncConflictRecord(value: remoteSet, updatedAt: remoteSet.syncMetadata.updatedAt, deletedAt: remoteSet.syncMetadata.deletedAt)
            let resolution = resolveScalar(local: localRecord, remote: remoteRecord)
            mergedByClientId[key] = resolution.value.value
            warnings.append(contentsOf: resolution.warnings)
        }

        let ordered = mergedByClientId.values.sorted {
            if $0.workoutExerciseId != $1.workoutExerciseId { return $0.workoutExerciseId < $1.workoutExerciseId }
            return $0.setNumber < $1.setNumber
        }
        return SyncConflictResolution(value: ordered, warnings: warnings)
    }
}
