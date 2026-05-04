import Foundation

public typealias EntityID = String

public enum TrainingExperience: String, Codable, CaseIterable, Sendable {
    case beginner
    case intermediate
    case advanced
    case elite
    case unknown
}

public enum TrainingGoal: String, Codable, CaseIterable, Sendable {
    case hypertrophy
    case strength
    case recomp
    case maintenance
}

public enum SplitType: String, Codable, CaseIterable, Sendable {
    case pplAB
    case custom
}

public enum WorkoutDayType: String, Codable, CaseIterable, Sendable, Identifiable {
    case pushA
    case pullA
    case legsA
    case pushB
    case pullB
    case legsB
    case custom
    case rest

    public var id: String { rawValue }

    public var displayNameNL: String {
        switch self {
        case .pushA: "Push A"
        case .pullA: "Pull A"
        case .legsA: "Legs A"
        case .pushB: "Push B"
        case .pullB: "Pull B"
        case .legsB: "Legs B"
        case .custom: "Aangepast"
        case .rest: "Rust / herstel"
        }
    }
}

public enum WorkoutSource: String, Codable, CaseIterable, Sendable {
    case iPhone
    case watch
    case imported = "import"
}

public enum SetType: String, Codable, CaseIterable, Sendable {
    case warmup
    case working
    case topSet
    case backOff
    case dropSet
    case restPause
    case myoRep
    case lengthenedPartial
    case cluster
    case failureSet
}

public enum MuscleRole: String, Codable, CaseIterable, Sendable {
    case primary
    case secondary
    case stabilizer
}

public enum MuscleGroup: String, Codable, CaseIterable, Sendable {
    case chest
    case back
    case shoulders
    case biceps
    case triceps
    case forearms
    case quads
    case hamstrings
    case glutes
    case calves
    case adductors
    case abductors
    case abs
    case neck
    case conditioning
}

public enum Equipment: String, Codable, CaseIterable, Sendable, Hashable {
    case barbell
    case dumbbell
    case ezBar
    case cable
    case machine
    case smithMachine
    case bodyweight
    case plateLoaded
    case landmine
    case rings
    case kettlebell
    case cardioMachine
    case sled
    case bands
    case other
}

public enum ExerciseCategory: String, Codable, CaseIterable, Sendable {
    case chest
    case shoulders
    case triceps
    case back
    case biceps
    case forearms
    case quads
    case hamstrings
    case glutes
    case calves
    case core
    case conditioning
}

public enum MovementPattern: String, Codable, CaseIterable, Sendable, Hashable {
    case horizontalPush
    case verticalPush
    case fly
    case verticalPull
    case horizontalPull
    case pullover
    case hinge
    case squat
    case lunge
    case kneeExtension
    case kneeFlexion
    case hipThrust
    case hipAbduction
    case hipAdduction
    case calfRaise
    case tibialisRaise
    case elbowFlexion
    case elbowExtension
    case wristFlexion
    case wristExtension
    case grip
    case trunkFlexion
    case antiExtension
    case antiRotation
    case rotation
    case carry
    case conditioning
}

public enum ResistanceProfile: String, Codable, CaseIterable, Sendable {
    case lengthenedLoaded
    case midRangeLoaded
    case shortenedLoaded
    case constant
    case variable
    case accommodating
}

public enum HardestPosition: String, Codable, CaseIterable, Sendable {
    case lengthened
    case mid
    case shortened
    case lockout
    case bottom
    case top
}

public enum MuscleLengthBias: String, Codable, CaseIterable, Sendable {
    case lengthened
    case neutral
    case shortened
    case mixed
}

public enum StrengthCurve: String, Codable, CaseIterable, Sendable {
    case ascending
    case descending
    case bellShaped
    case flat
    case unknown
}

public enum LimitingFactor: String, Codable, CaseIterable, Sendable {
    case targetMuscle
    case grip
    case lowerBack
    case stability
    case cardio
    case skill
    case jointStress
}

public enum AnalyticsStatus: String, Codable, CaseIterable, Sendable {
    case undertrained
    case optimal
    case high
    case excessive
}

public enum CoachRecommendationType: String, Codable, CaseIterable, Sendable {
    case volumeAdjustment
    case exerciseSubstitution
    case deload
    case lightDay
    case restTimerAdjustment
    case techniqueFocus
}

public enum CoachActionKind: String, Codable, CaseIterable, Sendable {
    case adjustVolume
    case substituteExercise
    case scheduleDeload
    case runLightDay
    case extendRest
    case addTechniqueConstraint
}

public struct SyncMetadata: Codable, Equatable, Sendable {
    public var clientGeneratedId: EntityID
    public var updatedAt: Date
    public var deletedAt: Date?

    public init(clientGeneratedId: EntityID = UUID().uuidString, updatedAt: Date = Date(), deletedAt: Date? = nil) {
        self.clientGeneratedId = clientGeneratedId
        self.updatedAt = updatedAt
        self.deletedAt = deletedAt
    }
}

public struct JointStressScore: Codable, Equatable, Sendable {
    public var shoulder: Double
    public var elbow: Double
    public var wrist: Double
    public var hip: Double
    public var knee: Double
    public var ankle: Double
    public var lumbar: Double

    public init(
        shoulder: Double = 1,
        elbow: Double = 1,
        wrist: Double = 1,
        hip: Double = 1,
        knee: Double = 1,
        ankle: Double = 1,
        lumbar: Double = 1
    ) {
        self.shoulder = shoulder
        self.elbow = elbow
        self.wrist = wrist
        self.hip = hip
        self.knee = knee
        self.ankle = ankle
        self.lumbar = lumbar
    }

    public var maxScore: Double {
        [shoulder, elbow, wrist, hip, knee, ankle, lumbar].max() ?? 1
    }
}

public struct SetTempo: Codable, Equatable, Sendable {
    public var eccentric: Int
    public var pauseLengthened: Int
    public var concentric: Int
    public var pauseShortened: Int

    public init(eccentric: Int = 2, pauseLengthened: Int = 0, concentric: Int = 1, pauseShortened: Int = 0) {
        self.eccentric = eccentric
        self.pauseLengthened = pauseLengthened
        self.concentric = concentric
        self.pauseShortened = pauseShortened
    }

    public var label: String {
        "\(eccentric)-\(pauseLengthened)-\(concentric)-\(pauseShortened)"
    }
}

public struct UserProfile: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var name: String
    public var displayName: String
    public var preferredName: String?
    public var genderIdentity: GenderIdentity?
    public var biologicalSexForTraining: BiologicalSexForTraining
    public var trainingNormSex: TrainingNormSex
    public var sexDataSource: ProfileDataSource
    public var birthYear: Int?
    public var ageBand: AgeBand?
    public var sex: String?
    public var bodyweightKg: Double
    public var currentBodyMassKg: Double?
    public var bodyMassGoalKg: Double?
    public var heightCm: Double?
    public var bodyFatPercentage: Double?
    public var leanBodyMassKg: Double?
    public var preferredUnits: UnitPreference
    public var trainingExperience: TrainingExperience
    public var goal: TrainingGoal
    public var primaryGoal: TrainingGoal
    public var preferredSplit: SplitType
    public var naturalBodybuildingAssumption: Bool
    public var availableEquipment: [Equipment]
    public var injuryConstraints: [String]
    public var profileCompletenessScore: Double
    public var healthKitProfileSyncEnabled: Bool
    public var bodyMassAutoSyncEnabled: Bool
    public var lastHealthKitProfileImportAt: Date?
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        name: String,
        displayName: String? = nil,
        preferredName: String? = nil,
        genderIdentity: GenderIdentity? = nil,
        biologicalSexForTraining: BiologicalSexForTraining = .notSet,
        trainingNormSex: TrainingNormSex = .unspecified,
        sexDataSource: ProfileDataSource = .notSet,
        birthYear: Int? = nil,
        ageBand: AgeBand? = nil,
        sex: String? = nil,
        bodyweightKg: Double,
        currentBodyMassKg: Double? = nil,
        bodyMassGoalKg: Double? = nil,
        heightCm: Double? = nil,
        bodyFatPercentage: Double? = nil,
        leanBodyMassKg: Double? = nil,
        preferredUnits: UnitPreference = .metric,
        trainingExperience: TrainingExperience,
        goal: TrainingGoal,
        primaryGoal: TrainingGoal? = nil,
        preferredSplit: SplitType = .pplAB,
        naturalBodybuildingAssumption: Bool = true,
        availableEquipment: [Equipment] = Equipment.allCases,
        injuryConstraints: [String] = [],
        profileCompletenessScore: Double = 0,
        healthKitProfileSyncEnabled: Bool = false,
        bodyMassAutoSyncEnabled: Bool = false,
        lastHealthKitProfileImportAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.displayName = displayName ?? name
        self.preferredName = preferredName
        self.genderIdentity = genderIdentity
        self.biologicalSexForTraining = biologicalSexForTraining
        self.trainingNormSex = trainingNormSex
        self.sexDataSource = sexDataSource
        self.birthYear = birthYear
        self.ageBand = ageBand ?? birthYear.map { AgeBand.fromBirthYear($0) }
        self.sex = sex
        self.bodyweightKg = bodyweightKg
        self.currentBodyMassKg = currentBodyMassKg ?? bodyweightKg
        self.bodyMassGoalKg = bodyMassGoalKg
        self.heightCm = heightCm
        self.bodyFatPercentage = bodyFatPercentage
        self.leanBodyMassKg = leanBodyMassKg
        self.preferredUnits = preferredUnits
        self.trainingExperience = trainingExperience
        self.goal = goal
        self.primaryGoal = primaryGoal ?? goal
        self.preferredSplit = preferredSplit
        self.naturalBodybuildingAssumption = naturalBodybuildingAssumption
        self.availableEquipment = availableEquipment
        self.injuryConstraints = injuryConstraints
        self.profileCompletenessScore = min(max(profileCompletenessScore, 0), 100)
        self.healthKitProfileSyncEnabled = healthKitProfileSyncEnabled
        self.bodyMassAutoSyncEnabled = bodyMassAutoSyncEnabled
        self.lastHealthKitProfileImportAt = lastHealthKitProfileImportAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct Muscle: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var name: String
    public var group: MuscleGroup
    public var region: String
    public var parentMuscleId: EntityID?

    public init(id: EntityID, name: String, group: MuscleGroup, region: String, parentMuscleId: EntityID? = nil) {
        self.id = id
        self.name = name
        self.group = group
        self.region = region
        self.parentMuscleId = parentMuscleId
    }
}

public struct Exercise: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var canonicalName: String
    public var displayNameNL: String
    public var aliases: [String]
    public var equipment: [Equipment]
    public var category: ExerciseCategory
    public var movementPattern: MovementPattern
    public var primaryMuscles: [EntityID]
    public var secondaryMuscles: [EntityID]
    public var stabilizers: [EntityID]
    public var resistanceProfile: ResistanceProfile
    public var hardestPosition: HardestPosition
    public var muscleLengthBias: MuscleLengthBias
    public var strengthCurve: StrengthCurve
    public var primaryJointActions: [String]
    public var limitingFactor: LimitingFactor
    public var fatigueCost: Int
    public var stimulusPotential: Int
    public var stretchMediatedHypertrophyPotential: Int
    public var jointStress: JointStressScore
    public var substitutionGroupId: EntityID
    public var instructions: [String]
    public var cues: [String]
    public var contraindications: [String]
    public var createdAt: Date
    public var updatedAt: Date

    public init(
        id: EntityID,
        canonicalName: String,
        displayNameNL: String,
        aliases: [String] = [],
        equipment: [Equipment],
        category: ExerciseCategory,
        movementPattern: MovementPattern,
        primaryMuscles: [EntityID],
        secondaryMuscles: [EntityID] = [],
        stabilizers: [EntityID] = [],
        resistanceProfile: ResistanceProfile,
        hardestPosition: HardestPosition,
        muscleLengthBias: MuscleLengthBias,
        strengthCurve: StrengthCurve,
        primaryJointActions: [String],
        limitingFactor: LimitingFactor,
        fatigueCost: Int,
        stimulusPotential: Int,
        stretchMediatedHypertrophyPotential: Int,
        jointStress: JointStressScore = JointStressScore(),
        substitutionGroupId: EntityID,
        instructions: [String] = [],
        cues: [String] = [],
        contraindications: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.canonicalName = canonicalName
        self.displayNameNL = displayNameNL
        self.aliases = aliases
        self.equipment = equipment
        self.category = category
        self.movementPattern = movementPattern
        self.primaryMuscles = primaryMuscles
        self.secondaryMuscles = secondaryMuscles
        self.stabilizers = stabilizers
        self.resistanceProfile = resistanceProfile
        self.hardestPosition = hardestPosition
        self.muscleLengthBias = muscleLengthBias
        self.strengthCurve = strengthCurve
        self.primaryJointActions = primaryJointActions
        self.limitingFactor = limitingFactor
        self.fatigueCost = max(1, min(10, fatigueCost))
        self.stimulusPotential = max(1, min(10, stimulusPotential))
        self.stretchMediatedHypertrophyPotential = max(1, min(10, stretchMediatedHypertrophyPotential))
        self.jointStress = jointStress
        self.substitutionGroupId = substitutionGroupId
        self.instructions = instructions
        self.cues = cues
        self.contraindications = contraindications
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

public struct ExerciseMuscleMap: Codable, Equatable, Sendable {
    public var exerciseId: EntityID
    public var muscleId: EntityID
    public var role: MuscleRole
    public var contributionScore: Double
    public var lengthenedStimulusScore: Double
    public var shortenedStimulusScore: Double

    public init(
        exerciseId: EntityID,
        muscleId: EntityID,
        role: MuscleRole,
        contributionScore: Double,
        lengthenedStimulusScore: Double,
        shortenedStimulusScore: Double
    ) {
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.role = role
        self.contributionScore = contributionScore.clamped(to: 0...1)
        self.lengthenedStimulusScore = lengthenedStimulusScore.clamped(to: 0...1)
        self.shortenedStimulusScore = shortenedStimulusScore.clamped(to: 0...1)
    }
}

public struct WorkoutPlan: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var name: String
    public var splitType: SplitType
    public var microcycleLengthDays: Int
    public var mesocycleWeeks: Int
    public var macrocycleWeeks: Int
    public var active: Bool
    public var templateDays: [WorkoutTemplateDay]
    public var createdAt: Date

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        name: String,
        splitType: SplitType = .pplAB,
        microcycleLengthDays: Int = 7,
        mesocycleWeeks: Int = 5,
        macrocycleWeeks: Int = 16,
        active: Bool = true,
        templateDays: [WorkoutTemplateDay] = [],
        createdAt: Date = Date()
    ) {
        self.id = id
        self.userId = userId
        self.name = name
        self.splitType = splitType
        self.microcycleLengthDays = microcycleLengthDays
        self.mesocycleWeeks = mesocycleWeeks
        self.macrocycleWeeks = macrocycleWeeks
        self.active = active
        self.templateDays = templateDays
        self.createdAt = createdAt
    }
}

public struct WorkoutTemplateDay: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var planId: EntityID
    public var dayType: WorkoutDayType
    public var order: Int
    public var targetMuscles: [EntityID]
    public var exercises: [WorkoutTemplateExercise]

    public init(
        id: EntityID = UUID().uuidString,
        planId: EntityID,
        dayType: WorkoutDayType,
        order: Int,
        targetMuscles: [EntityID],
        exercises: [WorkoutTemplateExercise]
    ) {
        self.id = id
        self.planId = planId
        self.dayType = dayType
        self.order = order
        self.targetMuscles = targetMuscles
        self.exercises = exercises
    }
}

public struct WorkoutTemplateExercise: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var exerciseId: EntityID
    public var order: Int
    public var targetSets: Int
    public var targetRepRangeMin: Int
    public var targetRepRangeMax: Int
    public var targetRIR: Double
    public var defaultRestSeconds: Int
    public var notes: String

    public init(
        id: EntityID = UUID().uuidString,
        exerciseId: EntityID,
        order: Int,
        targetSets: Int,
        targetRepRangeMin: Int,
        targetRepRangeMax: Int,
        targetRIR: Double,
        defaultRestSeconds: Int,
        notes: String = ""
    ) {
        self.id = id
        self.exerciseId = exerciseId
        self.order = order
        self.targetSets = targetSets
        self.targetRepRangeMin = targetRepRangeMin
        self.targetRepRangeMax = targetRepRangeMax
        self.targetRIR = targetRIR
        self.defaultRestSeconds = defaultRestSeconds
        self.notes = notes
    }
}

public struct HeartRateSample: Codable, Equatable, Sendable {
    public var timestamp: Date
    public var beatsPerMinute: Double

    public init(timestamp: Date, beatsPerMinute: Double) {
        self.timestamp = timestamp
        self.beatsPerMinute = beatsPerMinute
    }
}

public struct WorkoutSession: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var planId: EntityID?
    public var dayType: WorkoutDayType
    public var startedAt: Date
    public var endedAt: Date?
    public var readinessScore: Double?
    public var recoveryScore: Double?
    public var sorenessBefore: Double?
    public var sorenessAfter: Double?
    public var pumpScore: Double?
    public var notes: String
    public var source: WorkoutSource
    public var exercises: [WorkoutExercise]
    public var heartRateSamples: [HeartRateSample]
    public var syncMetadata: SyncMetadata

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        planId: EntityID? = nil,
        dayType: WorkoutDayType,
        startedAt: Date = Date(),
        endedAt: Date? = nil,
        readinessScore: Double? = nil,
        recoveryScore: Double? = nil,
        sorenessBefore: Double? = nil,
        sorenessAfter: Double? = nil,
        pumpScore: Double? = nil,
        notes: String = "",
        source: WorkoutSource = .iPhone,
        exercises: [WorkoutExercise] = [],
        heartRateSamples: [HeartRateSample] = [],
        syncMetadata: SyncMetadata = SyncMetadata()
    ) {
        self.id = id
        self.userId = userId
        self.planId = planId
        self.dayType = dayType
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.readinessScore = readinessScore
        self.recoveryScore = recoveryScore
        self.sorenessBefore = sorenessBefore
        self.sorenessAfter = sorenessAfter
        self.pumpScore = pumpScore
        self.notes = notes
        self.source = source
        self.exercises = exercises
        self.heartRateSamples = heartRateSamples
        self.syncMetadata = syncMetadata
    }
}

public struct WorkoutExercise: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var sessionId: EntityID
    public var exerciseId: EntityID
    public var order: Int
    public var targetSets: Int
    public var targetRepRangeMin: Int
    public var targetRepRangeMax: Int
    public var targetRIR: Double
    public var actualSets: [WorkoutSet]
    public var notes: String

    public init(
        id: EntityID = UUID().uuidString,
        sessionId: EntityID,
        exerciseId: EntityID,
        order: Int,
        targetSets: Int,
        targetRepRangeMin: Int,
        targetRepRangeMax: Int,
        targetRIR: Double,
        actualSets: [WorkoutSet] = [],
        notes: String = ""
    ) {
        self.id = id
        self.sessionId = sessionId
        self.exerciseId = exerciseId
        self.order = order
        self.targetSets = targetSets
        self.targetRepRangeMin = targetRepRangeMin
        self.targetRepRangeMax = targetRepRangeMax
        self.targetRIR = targetRIR
        self.actualSets = actualSets
        self.notes = notes
    }
}

public struct WorkoutSet: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var workoutExerciseId: EntityID
    public var setNumber: Int
    public var setType: SetType
    public var loadKg: Double
    public var reps: Int
    public var targetReps: Int?
    public var rir: Double?
    public var rpe: Double?
    public var tempo: SetTempo
    public var restSeconds: Int
    public var completedAt: Date?
    public var perceivedJointStress: Double?
    public var formBreakdown: Bool
    public var isPR: Bool
    public var estimatedOneRepMax: Double
    public var volumeLoad: Double
    public var effectiveRepsEstimate: Double
    public var painScore: Double?
    public var techniqueScore: Double?
    public var romQualityScore: Double?
    public var syncMetadata: SyncMetadata

    public init(
        id: EntityID = UUID().uuidString,
        workoutExerciseId: EntityID,
        setNumber: Int,
        setType: SetType,
        loadKg: Double,
        reps: Int,
        targetReps: Int? = nil,
        rir: Double? = nil,
        rpe: Double? = nil,
        tempo: SetTempo = SetTempo(),
        restSeconds: Int = 120,
        completedAt: Date? = Date(),
        perceivedJointStress: Double? = nil,
        formBreakdown: Bool = false,
        isPR: Bool = false,
        estimatedOneRepMax: Double? = nil,
        volumeLoad: Double? = nil,
        effectiveRepsEstimate: Double? = nil,
        painScore: Double? = nil,
        techniqueScore: Double? = nil,
        romQualityScore: Double? = nil,
        syncMetadata: SyncMetadata = SyncMetadata()
    ) {
        self.id = id
        self.workoutExerciseId = workoutExerciseId
        self.setNumber = setNumber
        self.setType = setType
        self.loadKg = loadKg
        self.reps = reps
        self.targetReps = targetReps
        self.rir = rir
        self.rpe = rpe
        self.tempo = tempo
        self.restSeconds = restSeconds
        self.completedAt = completedAt
        self.perceivedJointStress = perceivedJointStress
        self.formBreakdown = formBreakdown
        self.isPR = isPR
        self.estimatedOneRepMax = estimatedOneRepMax ?? WorkoutSet.estimateOneRepMax(loadKg: loadKg, reps: reps)
        self.volumeLoad = volumeLoad ?? (loadKg * Double(reps))
        self.effectiveRepsEstimate = effectiveRepsEstimate ?? max(0, Double(reps) - (rir ?? max(0, 10 - (rpe ?? 7))))
        self.painScore = painScore
        self.techniqueScore = techniqueScore
        self.romQualityScore = romQualityScore
        self.syncMetadata = syncMetadata
    }

    public static func estimateOneRepMax(loadKg: Double, reps: Int) -> Double {
        guard loadKg > 0, reps > 0 else { return 0 }
        return loadKg * (1 + Double(reps) / 30)
    }
}

public struct RecoveryMetric: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var date: Date
    public var hrvSDNN: Double?
    public var restingHeartRate: Double?
    public var sleepDurationHours: Double?
    public var sleepQuality: Double?
    public var sorenessScore: Double?
    public var stressScore: Double?
    public var subjectiveReadiness: Double?
    public var calculatedReadiness: Double?
    public var acuteChronicWorkloadRatio: Double?
    public var previousSessionPerformance: Double?
    public var notes: String

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        date: Date = Date(),
        hrvSDNN: Double? = nil,
        restingHeartRate: Double? = nil,
        sleepDurationHours: Double? = nil,
        sleepQuality: Double? = nil,
        sorenessScore: Double? = nil,
        stressScore: Double? = nil,
        subjectiveReadiness: Double? = nil,
        calculatedReadiness: Double? = nil,
        acuteChronicWorkloadRatio: Double? = nil,
        previousSessionPerformance: Double? = nil,
        notes: String = ""
    ) {
        self.id = id
        self.userId = userId
        self.date = date
        self.hrvSDNN = hrvSDNN
        self.restingHeartRate = restingHeartRate
        self.sleepDurationHours = sleepDurationHours
        self.sleepQuality = sleepQuality
        self.sorenessScore = sorenessScore
        self.stressScore = stressScore
        self.subjectiveReadiness = subjectiveReadiness
        self.calculatedReadiness = calculatedReadiness
        self.acuteChronicWorkloadRatio = acuteChronicWorkloadRatio
        self.previousSessionPerformance = previousSessionPerformance
        self.notes = notes
    }
}

public struct MuscleAnalyticsSnapshot: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var dateRangeStart: Date
    public var dateRangeEnd: Date
    public var muscleId: EntityID
    public var directSets: Double
    public var indirectSets: Double
    public var effectiveSets: Double
    public var lengthenedSets: Double
    public var shortenedSets: Double
    public var volumeLoad: Double
    public var averageRIR: Double?
    public var fatigueScore: Double
    public var recoveryDebt: Double
    public var targetSetRangeMin: Double
    public var targetSetRangeMax: Double
    public var status: AnalyticsStatus

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        dateRangeStart: Date,
        dateRangeEnd: Date,
        muscleId: EntityID,
        directSets: Double,
        indirectSets: Double,
        effectiveSets: Double,
        lengthenedSets: Double,
        shortenedSets: Double,
        volumeLoad: Double,
        averageRIR: Double?,
        fatigueScore: Double,
        recoveryDebt: Double,
        targetSetRangeMin: Double,
        targetSetRangeMax: Double,
        status: AnalyticsStatus
    ) {
        self.id = id
        self.userId = userId
        self.dateRangeStart = dateRangeStart
        self.dateRangeEnd = dateRangeEnd
        self.muscleId = muscleId
        self.directSets = directSets
        self.indirectSets = indirectSets
        self.effectiveSets = effectiveSets
        self.lengthenedSets = lengthenedSets
        self.shortenedSets = shortenedSets
        self.volumeLoad = volumeLoad
        self.averageRIR = averageRIR
        self.fatigueScore = fatigueScore
        self.recoveryDebt = recoveryDebt
        self.targetSetRangeMin = targetSetRangeMin
        self.targetSetRangeMax = targetSetRangeMax
        self.status = status
    }
}

public struct PlateauEvent: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var exerciseId: EntityID
    public var muscleId: EntityID?
    public var detectedAt: Date
    public var reason: String
    public var confidence: Double
    public var recommendationType: CoachRecommendationType
    public var resolvedAt: Date?

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        exerciseId: EntityID,
        muscleId: EntityID? = nil,
        detectedAt: Date = Date(),
        reason: String,
        confidence: Double,
        recommendationType: CoachRecommendationType,
        resolvedAt: Date? = nil
    ) {
        self.id = id
        self.userId = userId
        self.exerciseId = exerciseId
        self.muscleId = muscleId
        self.detectedAt = detectedAt
        self.reason = reason
        self.confidence = confidence.clamped(to: 0...1)
        self.recommendationType = recommendationType
        self.resolvedAt = resolvedAt
    }
}

public struct CoachAction: Codable, Equatable, Sendable {
    public var kind: CoachActionKind
    public var payload: [String: String]

    public init(kind: CoachActionKind, payload: [String: String] = [:]) {
        self.kind = kind
        self.payload = payload
    }
}

public struct CoachRecommendation: Identifiable, Codable, Equatable, Sendable {
    public var id: EntityID
    public var userId: EntityID
    public var createdAt: Date
    public var type: CoachRecommendationType
    public var priority: Int
    public var title: String
    public var explanation: String
    public var action: CoachAction
    public var accepted: Bool
    public var dismissed: Bool

    public init(
        id: EntityID = UUID().uuidString,
        userId: EntityID,
        createdAt: Date = Date(),
        type: CoachRecommendationType,
        priority: Int,
        title: String,
        explanation: String,
        action: CoachAction,
        accepted: Bool = false,
        dismissed: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.createdAt = createdAt
        self.type = type
        self.priority = priority
        self.title = title
        self.explanation = explanation
        self.action = action
        self.accepted = accepted
        self.dismissed = dismissed
    }
}

extension Comparable {
    fileprivate func clamped(to limits: ClosedRange<Self>) -> Self {
        min(max(self, limits.lowerBound), limits.upperBound)
    }
}
