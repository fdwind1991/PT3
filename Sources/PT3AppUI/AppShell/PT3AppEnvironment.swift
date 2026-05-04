#if canImport(SwiftUI)
import Foundation
import Observation
import PT3Core
import SupabaseSyncKit

@MainActor
@Observable
public final class PT3AppEnvironment {
    public var profile: UserProfile
    public var plan: WorkoutPlan
    public var sessions: [WorkoutSession]
    public var recoveryMetric: RecoveryMetric
    public var readiness: ReadinessResult
    public var analytics: MuscleAnalyticsResult
    public var recommendations: [CoachRecommendation]
    public var privacySettings: PrivacySettings
    public var currentSession: WorkoutSession?

    public let seed: ExerciseLibrarySeed
    private let recoveryEngine = RecoveryEngine()
    private let analyticsService = MuscleAnalyticsService()
    private let plateauDetector = PlateauDetector()
    private let coachService = AdaptiveCoachService()
    public let syncStatusProvider: (any SyncStatusProviding)?
    public let accountSyncManager: (any PT3AccountSyncManaging)?
    public let profileHealthKitImporter: any HealthKitProfileImporting
    private let loggingService: WorkoutLoggingService
    private let syncLifecycleHandler: any PT3SyncLifecycleHandling

    public init(
        seed: ExerciseLibrarySeed = ExerciseSeedData.makeSeed(),
        syncLifecycleHandler: any PT3SyncLifecycleHandling = PT3NoOpSyncLifecycleHandler(),
        syncStatusProvider: (any SyncStatusProviding)? = nil,
        accountSyncManager: (any PT3AccountSyncManaging)? = nil,
        profileHealthKitImporter: any HealthKitProfileImporting = UnavailableHealthKitProfileImportService(),
        loggingService: WorkoutLoggingService = WorkoutLoggingService()
    ) {
        self.seed = seed
        self.syncLifecycleHandler = syncLifecycleHandler
        self.syncStatusProvider = syncStatusProvider
        self.accountSyncManager = accountSyncManager
        self.profileHealthKitImporter = profileHealthKitImporter
        self.loggingService = loggingService
        let initialProfile = UserProfile(
            name: "Atleet",
            bodyweightKg: 82,
            trainingExperience: .advanced,
            goal: .hypertrophy,
            preferredSplit: .pplAB
        )
        let initialPlan = PPLABTemplateGenerator().makeDefaultPlan(request: ProgramTemplateRequest(userId: initialProfile.id))
        let initialSessions: [WorkoutSession] = []
        let initialRecoveryMetric = RecoveryMetric(
            userId: initialProfile.id,
            hrvSDNN: 54,
            restingHeartRate: 52,
            sleepDurationHours: 7.2,
            sleepQuality: 8,
            sorenessScore: 3,
            stressScore: 3,
            subjectiveReadiness: 8,
            acuteChronicWorkloadRatio: 1.05,
            previousSessionPerformance: 0.92
        )
        let initialReadiness = RecoveryEngine().calculateReadiness(
            metric: initialRecoveryMetric,
            baseline: RecoveryBaseline(hrvSDNN: 56, restingHeartRate: 51)
        )
        let initialAnalytics = MuscleAnalyticsResult(
            snapshots: [],
            balanceReport: MuscleBalanceReport(
                pushPullRatio: 1,
                upperLowerRatio: 1,
                anteriorPosteriorRatio: 1,
                quadHamstringRatio: 1,
                upperChestToMidLowerChestRatio: 1,
                sideDeltToFrontDeltRatio: 1,
                gastrocToSoleusRatio: 1,
                bicepsToTricepsRatio: 1
            )
        )
        profile = initialProfile
        plan = initialPlan
        sessions = initialSessions
        recoveryMetric = initialRecoveryMetric
        readiness = initialReadiness
        analytics = initialAnalytics
        recommendations = []
        privacySettings = PrivacySettings()
        currentSession = nil
        recalculate()
    }

    public func recoverSyncOnAppLaunch() async {
        await syncLifecycleHandler.recoverOnAppLaunch()
    }

    public func recoverSyncOnAppResume() async {
        await syncLifecycleHandler.recoverOnAppResume()
    }

    public func prepareSyncForAppBackground() async {
        await syncLifecycleHandler.prepareForAppBackground()
    }

    public func syncStatusSnapshot() async -> SyncStatusSnapshot? {
        await syncStatusProvider?.snapshot(now: Date())
    }

    public var todayDay: WorkoutTemplateDay {
        let weekday = Calendar.current.component(.weekday, from: Date())
        let order = weekday == 1 ? 0 : weekday - 1
        return plan.templateDays.first(where: { $0.order == order }) ?? plan.templateDays.first!
    }

    public func completeOnboarding(profile newProfile: UserProfile) {
        profile = newProfile
        plan = PPLABTemplateGenerator().makeDefaultPlan(request: ProgramTemplateRequest(userId: newProfile.id))
        recoveryMetric.userId = newProfile.id
        recalculate()
    }

    public func startWorkout(day: WorkoutTemplateDay? = nil) {
        let templateDay = day ?? todayDay
        let session = PPLABTemplateGenerator().makeSession(from: templateDay, userId: profile.id)
        currentSession = session
        Task { [loggingService] in
            _ = await loggingService.create(session: session)
        }
    }

    public func completeSet(
        workoutExerciseId: EntityID,
        loadKg: Double,
        reps: Int,
        rir: Double,
        painScore: Double = 0,
        techniqueScore: Double = 9,
        romQualityScore: Double = 9
    ) {
        guard let session = currentSession,
              let workoutExercise = session.exercises.first(where: { $0.id == workoutExerciseId }),
              let exercise = seed.exercisesByID[workoutExercise.exerciseId]
        else { return }

        let setNumber = workoutExercise.actualSets.count + 1
        let rest = RestTimerService().recommendation(for: RestTimerInput(
            exercise: exercise,
            setType: .working,
            targetRepRange: workoutExercise.targetRepRangeMin...workoutExercise.targetRepRangeMax,
            lastRPE: max(0, 10 - rir),
            readinessScore: readiness.score
        )).seconds

        let updatedSession = loggingService.completeSet(
            in: session,
            input: SetCompletionInput(
                workoutExerciseId: workoutExerciseId,
                setNumber: setNumber,
                setType: .working,
                loadKg: loadKg,
                reps: reps,
                targetReps: workoutExercise.targetRepRangeMax,
                rir: rir,
                rpe: max(0, 10 - rir),
                painScore: painScore,
                techniqueScore: techniqueScore,
                romQualityScore: romQualityScore
            ),
            restSeconds: rest
        )
        currentSession = updatedSession
        if let createdSet = updatedSession.exercises
            .first(where: { $0.id == workoutExerciseId })?
            .actualSets
            .last(where: { $0.setNumber == setNumber }) {
            Task { [loggingService, userId = updatedSession.userId] in
                _ = await loggingService.persistCreatedSet(createdSet, userId: userId)
            }
        }
    }

    public func finishWorkout() {
        guard let currentSession else { return }
        let finished = loggingService.finish(session: currentSession)
        sessions.append(finished)
        self.currentSession = nil
        recalculate()
        Task { [loggingService] in
            _ = await loggingService.persistFinishedSession(finished)
        }
    }

    @discardableResult
    public func applyImportedWorkoutSessions(_ importedSessions: [WorkoutSession]) -> PT3ImportedWorkoutApplyResult {
        let existingSessionIDs = Set(sessions.map(\.id))
        let newSessions = importedSessions.filter { !existingSessionIDs.contains($0.id) }
        sessions.append(contentsOf: newSessions)
        sessions.sort { $0.startedAt < $1.startedAt }

        if !newSessions.isEmpty {
            recalculate()
        }

        return PT3ImportedWorkoutApplyResult(
            addedSessionCount: newSessions.count,
            skippedDuplicateSessionCount: importedSessions.count - newSessions.count,
            addedSetCount: newSessions.reduce(0) { total, session in
                total + session.exercises.reduce(0) { $0 + $1.actualSets.count }
            }
        )
    }

    public func recalculate() {
        readiness = recoveryEngine.calculateReadiness(
            metric: recoveryMetric,
            baseline: RecoveryBaseline(hrvSDNN: 56, restingHeartRate: 51)
        )
        let end = Date()
        let start = Calendar.current.date(byAdding: .day, value: -7, to: end) ?? end
        analytics = analyticsService.calculate(
            userId: profile.id,
            sessions: sessions + [currentSession].compactMap { $0 },
            exercisesByID: seed.exercisesByID,
            muscleMapsByExerciseID: seed.muscleMapsByExerciseID,
            muscles: seed.muscles,
            dateRange: start...end,
            readinessScore: readiness.score
        )
        let plateaus = plateauDetector.detectPlateaus(
            userId: profile.id,
            sessions: sessions,
            exercisesByID: seed.exercisesByID,
            analytics: analytics.snapshots
        )
        recommendations = coachService.recommendations(for: AdaptiveCoachInput(
            userId: profile.id,
            readiness: readiness,
            analytics: analytics.snapshots,
            plateauEvents: plateaus,
            exercisesByID: seed.exercisesByID,
            allExercises: seed.exercises,
            availableEquipment: profile.availableEquipment
        ))
    }
}

public struct PT3ImportedWorkoutApplyResult: Equatable, Sendable {
    public var addedSessionCount: Int
    public var skippedDuplicateSessionCount: Int
    public var addedSetCount: Int

    public init(addedSessionCount: Int, skippedDuplicateSessionCount: Int, addedSetCount: Int) {
        self.addedSessionCount = addedSessionCount
        self.skippedDuplicateSessionCount = skippedDuplicateSessionCount
        self.addedSetCount = addedSetCount
    }
}
#endif
