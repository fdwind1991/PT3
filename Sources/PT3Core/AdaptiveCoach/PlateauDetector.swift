import Foundation

public struct ExerciseExposure: Equatable, Sendable {
    public var sessionId: EntityID
    public var exerciseId: EntityID
    public var date: Date
    public var bestEstimatedOneRepMax: Double
    public var bestRepsAtLoad: Int
    public var averageRIR: Double?
    public var completedWorkingSets: Int

    public init(
        sessionId: EntityID,
        exerciseId: EntityID,
        date: Date,
        bestEstimatedOneRepMax: Double,
        bestRepsAtLoad: Int,
        averageRIR: Double?,
        completedWorkingSets: Int
    ) {
        self.sessionId = sessionId
        self.exerciseId = exerciseId
        self.date = date
        self.bestEstimatedOneRepMax = bestEstimatedOneRepMax
        self.bestRepsAtLoad = bestRepsAtLoad
        self.averageRIR = averageRIR
        self.completedWorkingSets = completedWorkingSets
    }
}

public struct PlateauDetector: Sendable {
    public init() {}

    public func detectPlateaus(
        userId: EntityID,
        sessions: [WorkoutSession],
        exercisesByID: [EntityID: Exercise],
        analytics: [MuscleAnalyticsSnapshot] = [],
        minExposures: Int = 4
    ) -> [PlateauEvent] {
        let exposures = Dictionary(grouping: makeExposures(from: sessions), by: \.exerciseId)
        return exposures.compactMap { exerciseId, exposureList in
            guard let exercise = exercisesByID[exerciseId] else { return nil }
            return detectPlateau(
                userId: userId,
                exercise: exercise,
                exposures: exposureList,
                analytics: analytics,
                minExposures: minExposures
            )
        }
    }

    public func detectPlateau(
        userId: EntityID,
        exercise: Exercise,
        exposures: [ExerciseExposure],
        analytics: [MuscleAnalyticsSnapshot] = [],
        minExposures: Int = 4
    ) -> PlateauEvent? {
        let recent = exposures.sorted { $0.date < $1.date }.suffix(max(3, minExposures))
        guard recent.count >= minExposures else { return nil }
        guard recent.allSatisfy({ $0.completedWorkingSets >= 2 }) else { return nil }

        let rirValues = recent.compactMap(\.averageRIR)
        guard rirValues.count >= minExposures - 1 else { return nil }
        let averageRIR = rirValues.reduce(0, +) / Double(rirValues.count)
        guard averageRIR <= 4.5 else { return nil }

        let e1rms = recent.map(\.bestEstimatedOneRepMax)
        guard let first = e1rms.first, let best = e1rms.max(), first > 0 else { return nil }
        let progress = (best - first) / first
        let regression = ((e1rms.last ?? first) - first) / first
        guard progress < 0.015 && regression < 0.01 else { return nil }

        let primarySnapshot = exercise.primaryMuscles.compactMap { id in analytics.first { $0.muscleId == id } }.max { $0.recoveryDebt < $1.recoveryDebt }
        let volumeContext: String
        let recommendationType: CoachRecommendationType
        var confidence = 0.68

        if let primarySnapshot {
            switch primarySnapshot.status {
            case .excessive, .high:
                volumeContext = "volume/herstelschuld voor \(primarySnapshot.muscleId) is hoog"
                recommendationType = .deload
                confidence += 0.12
            case .undertrained:
                volumeContext = "volume voor \(primarySnapshot.muscleId) zit laag"
                recommendationType = .volumeAdjustment
                confidence += 0.08
            case .optimal:
                volumeContext = "volume zit rond target; oefeningsrotatie of resistance profile is logischer dan blind volume verhogen"
                recommendationType = .exerciseSubstitution
            }
        } else {
            volumeContext = "er is nog weinig spiercontext beschikbaar"
            recommendationType = .exerciseSubstitution
        }

        let reason = "\(exercise.canonicalName) stagneert \(recent.count) sessies: e1RM-progressie \(String(format: "%.1f", progress * 100))%, gemiddelde RIR \(String(format: "%.1f", averageRIR)), \(volumeContext)."

        return PlateauEvent(
            userId: userId,
            exerciseId: exercise.id,
            muscleId: exercise.primaryMuscles.first,
            reason: reason,
            confidence: confidence,
            recommendationType: recommendationType
        )
    }

    public func makeExposures(from sessions: [WorkoutSession]) -> [ExerciseExposure] {
        sessions.flatMap { session in
            session.exercises.compactMap { workoutExercise -> ExerciseExposure? in
                let workingSets = workoutExercise.actualSets.filter {
                    $0.completedAt != nil && $0.setType != .warmup
                }
                guard !workingSets.isEmpty else { return nil }
                let bestE1RM = workingSets.map(\.estimatedOneRepMax).max() ?? 0
                let heaviestLoad = workingSets.map(\.loadKg).max() ?? 0
                let repsAtHeaviest = workingSets.filter { $0.loadKg == heaviestLoad }.map(\.reps).max() ?? 0
                let rirValues = workingSets.compactMap(\.rir)
                return ExerciseExposure(
                    sessionId: session.id,
                    exerciseId: workoutExercise.exerciseId,
                    date: session.startedAt,
                    bestEstimatedOneRepMax: bestE1RM,
                    bestRepsAtLoad: repsAtHeaviest,
                    averageRIR: rirValues.isEmpty ? nil : rirValues.reduce(0, +) / Double(rirValues.count),
                    completedWorkingSets: workingSets.count
                )
            }
        }
    }
}
