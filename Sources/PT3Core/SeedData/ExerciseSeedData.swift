import Foundation

public struct ExerciseLibrarySeed: Sendable {
    public var muscles: [Muscle]
    public var exercises: [Exercise]
    public var muscleMaps: [ExerciseMuscleMap]

    public init(muscles: [Muscle], exercises: [Exercise], muscleMaps: [ExerciseMuscleMap]) {
        self.muscles = muscles
        self.exercises = exercises
        self.muscleMaps = muscleMaps
    }

    public var exercisesByID: [EntityID: Exercise] {
        Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
    }

    public var muscleMapsByExerciseID: [EntityID: [ExerciseMuscleMap]] {
        Dictionary(grouping: muscleMaps, by: \.exerciseId)
    }
}

public enum ExerciseSeedData {
    public static func makeSeed() -> ExerciseLibrarySeed {
        let exercises = allExerciseNames.uniquedPreservingOrder().map(makeExercise)
        let maps = exercises.flatMap(makeMuscleMaps)
        return ExerciseLibrarySeed(muscles: MuscleSeedData.muscles, exercises: exercises, muscleMaps: maps)
    }

    public static func exerciseID(for canonicalName: String) -> EntityID {
        "exercise-\(canonicalName.pt3Slug)"
    }

    public static let allExerciseNames: [String] = [
        "Barbell Bench Press",
        "Dumbbell Bench Press",
        "Incline Barbell Bench Press",
        "Incline Dumbbell Bench Press",
        "Decline Barbell Bench Press",
        "Decline Dumbbell Bench Press",
        "Close-Grip Bench Press",
        "Wide-Grip Bench Press",
        "Smith Machine Bench Press",
        "Smith Machine Incline Press",
        "Machine Chest Press",
        "Plate Loaded Chest Press",
        "Seated Chest Press",
        "Incline Machine Press",
        "Hammer Strength Chest Press",
        "Dumbbell Floor Press",
        "Barbell Floor Press",
        "Spoto Press",
        "Larsen Press",
        "Guillotine Press",
        "Push-Up",
        "Deficit Push-Up",
        "Weighted Push-Up",
        "Ring Push-Up",
        "Incline Push-Up",
        "Decline Push-Up",
        "Chest Dip",
        "Assisted Dip",
        "Weighted Dip",
        "Cable Fly",
        "Low-to-High Cable Fly",
        "High-to-Low Cable Fly",
        "Mid Cable Fly",
        "Dumbbell Fly",
        "Incline Dumbbell Fly",
        "Machine Fly",
        "Pec Deck",
        "Single-Arm Cable Fly",
        "Cable Press-Around",
        "Dumbbell Pullover",
        "Machine Pullover",
        "Standing Barbell Overhead Press",
        "Seated Barbell Shoulder Press",
        "Dumbbell Shoulder Press",
        "Seated Dumbbell Shoulder Press",
        "Arnold Press",
        "Machine Shoulder Press",
        "Smith Machine Shoulder Press",
        "Landmine Press",
        "Single-Arm Landmine Press",
        "Push Press",
        "Dumbbell Lateral Raise",
        "Cable Lateral Raise",
        "Lean-Away Cable Lateral Raise",
        "Machine Lateral Raise",
        "Behind-the-Back Cable Lateral Raise",
        "Y-Raise",
        "Incline Y-Raise",
        "Dumbbell Front Raise",
        "Cable Front Raise",
        "Plate Front Raise",
        "Rear Delt Fly",
        "Reverse Pec Deck",
        "Cable Rear Delt Fly",
        "Face Pull",
        "Wide-Grip Upright Row",
        "Dumbbell Upright Row",
        "Cuban Press",
        "Scaption Raise",
        "Cable Triceps Pushdown",
        "Rope Pushdown",
        "Straight-Bar Pushdown",
        "V-Bar Pushdown",
        "Reverse-Grip Pushdown",
        "Overhead Cable Triceps Extension",
        "Single-Arm Overhead Cable Extension",
        "Dumbbell Overhead Triceps Extension",
        "EZ-Bar Skull Crusher",
        "Dumbbell Skull Crusher",
        "Incline Skull Crusher",
        "Lying Triceps Extension",
        "JM Press",
        "Close-Grip Bench Press",
        "Dip",
        "Bench Dip",
        "Cable Kickback",
        "Dumbbell Kickback",
        "Cross-Body Triceps Extension",
        "Tate Press",
        "Machine Triceps Extension",
        "Pull-Up",
        "Chin-Up",
        "Neutral-Grip Pull-Up",
        "Wide-Grip Pull-Up",
        "Assisted Pull-Up",
        "Weighted Pull-Up",
        "Lat Pulldown",
        "Wide-Grip Lat Pulldown",
        "Close-Grip Lat Pulldown",
        "Neutral-Grip Lat Pulldown",
        "Reverse-Grip Lat Pulldown",
        "Single-Arm Lat Pulldown",
        "Kneeling Single-Arm Pulldown",
        "Straight-Arm Pulldown",
        "Cable Pullover",
        "Machine Pullover",
        "Barbell Row",
        "Pendlay Row",
        "Yates Row",
        "Dumbbell Row",
        "One-Arm Dumbbell Row",
        "Chest-Supported Dumbbell Row",
        "Chest-Supported T-Bar Row",
        "T-Bar Row",
        "Seal Row",
        "Meadows Row",
        "Cable Row",
        "Seated Cable Row",
        "Wide-Grip Cable Row",
        "Close-Grip Cable Row",
        "Single-Arm Cable Row",
        "Machine Row",
        "High Row Machine",
        "Low Row Machine",
        "Hammer Strength Row",
        "Inverted Row",
        "Ring Row",
        "Rack Pull",
        "Deadlift",
        "Conventional Deadlift",
        "Sumo Deadlift",
        "Romanian Deadlift",
        "Snatch-Grip Deadlift",
        "Trap Bar Deadlift",
        "Good Morning",
        "Back Extension",
        "45-Degree Back Extension",
        "Reverse Hyperextension",
        "Shrug",
        "Barbell Shrug",
        "Dumbbell Shrug",
        "Machine Shrug",
        "Cable Shrug",
        "Farmer Carry",
        "Suitcase Carry",
        "Barbell Curl",
        "EZ-Bar Curl",
        "Dumbbell Curl",
        "Alternating Dumbbell Curl",
        "Incline Dumbbell Curl",
        "Bayesian Cable Curl",
        "Cable Curl",
        "Single-Arm Cable Curl",
        "Preacher Curl",
        "Machine Preacher Curl",
        "Spider Curl",
        "Concentration Curl",
        "Hammer Curl",
        "Rope Hammer Curl",
        "Cross-Body Hammer Curl",
        "Reverse Curl",
        "EZ-Bar Reverse Curl",
        "Zottman Curl",
        "Drag Curl",
        "High Cable Curl",
        "Chin-Up",
        "Wrist Curl",
        "Reverse Wrist Curl",
        "Cable Wrist Curl",
        "Wrist Roller",
        "Plate Pinch",
        "Dead Hang",
        "Back Squat",
        "High-Bar Squat",
        "Low-Bar Squat",
        "Front Squat",
        "Safety Bar Squat",
        "Box Squat",
        "Pause Squat",
        "Goblet Squat",
        "Hack Squat",
        "Machine Hack Squat",
        "Smith Machine Squat",
        "Pendulum Squat",
        "Belt Squat",
        "Leg Press",
        "Single-Leg Leg Press",
        "Bulgarian Split Squat",
        "Dumbbell Bulgarian Split Squat",
        "Smith Machine Bulgarian Split Squat",
        "Split Squat",
        "Walking Lunge",
        "Reverse Lunge",
        "Forward Lunge",
        "Step-Up",
        "Pistol Squat",
        "Sissy Squat",
        "Leg Extension",
        "Single-Leg Extension",
        "Cable Leg Extension",
        "Hip Thrust",
        "Barbell Hip Thrust",
        "Machine Hip Thrust",
        "Glute Bridge",
        "Cable Glute Kickback",
        "Machine Glute Kickback",
        "Frog Pump",
        "Hip Abduction Machine",
        "Cable Hip Abduction",
        "Side-Lying Hip Abduction",
        "Hip Adduction Machine",
        "Cable Hip Adduction",
        "Copenhagen Plank",
        "Romanian Deadlift",
        "Dumbbell Romanian Deadlift",
        "Single-Leg Romanian Deadlift",
        "Stiff-Leg Deadlift",
        "Good Morning",
        "Seated Leg Curl",
        "Lying Leg Curl",
        "Standing Leg Curl",
        "Single-Leg Curl",
        "Nordic Hamstring Curl",
        "Glute-Ham Raise",
        "Cable Hamstring Curl",
        "Sliding Leg Curl",
        "Swiss Ball Leg Curl",
        "Standing Calf Raise",
        "Seated Calf Raise",
        "Donkey Calf Raise",
        "Leg Press Calf Raise",
        "Single-Leg Calf Raise",
        "Smith Machine Calf Raise",
        "Machine Calf Raise",
        "Dumbbell Calf Raise",
        "Tibialis Raise",
        "Cable Tibialis Raise",
        "Toe Raise",
        "Cable Crunch",
        "Machine Crunch",
        "Weighted Crunch",
        "Decline Crunch",
        "Reverse Crunch",
        "Hanging Leg Raise",
        "Hanging Knee Raise",
        "Captain's Chair Leg Raise",
        "Ab Wheel Rollout",
        "Plank",
        "Weighted Plank",
        "Side Plank",
        "Dead Bug",
        "Hollow Body Hold",
        "Pallof Press",
        "Cable Woodchop",
        "Russian Twist",
        "Bicycle Crunch",
        "Dragon Flag",
        "Sit-Up",
        "GHD Sit-Up",
        "Farmer Carry",
        "Suitcase Carry",
        "Treadmill Walk",
        "Treadmill Run",
        "Incline Treadmill Walk",
        "Stationary Bike",
        "Assault Bike",
        "Rower",
        "Stairmaster",
        "Elliptical",
        "Sled Push",
        "Sled Pull",
        "Battle Ropes",
        "Kettlebell Swing"
    ]
}

private struct ExerciseMetadata {
    var category: ExerciseCategory
    var movementPattern: MovementPattern
    var primary: [EntityID]
    var secondary: [EntityID]
    var stabilizers: [EntityID]
    var resistanceProfile: ResistanceProfile
    var hardestPosition: HardestPosition
    var muscleLengthBias: MuscleLengthBias
    var strengthCurve: StrengthCurve
    var jointActions: [String]
    var limitingFactor: LimitingFactor
    var fatigueCost: Int
    var stimulusPotential: Int
    var stretchPotential: Int
    var jointStress: JointStressScore
    var substitutionGroupId: EntityID
    var cues: [String]
}

private extension ExerciseSeedData {
    static func makeExercise(name: String) -> Exercise {
        let metadata = metadata(for: name)
        return Exercise(
            id: exerciseID(for: name),
            canonicalName: name,
            displayNameNL: displayNameNL(for: name),
            aliases: aliases(for: name),
            equipment: equipment(for: name),
            category: metadata.category,
            movementPattern: metadata.movementPattern,
            primaryMuscles: metadata.primary,
            secondaryMuscles: metadata.secondary,
            stabilizers: metadata.stabilizers,
            resistanceProfile: metadata.resistanceProfile,
            hardestPosition: metadata.hardestPosition,
            muscleLengthBias: metadata.muscleLengthBias,
            strengthCurve: metadata.strengthCurve,
            primaryJointActions: metadata.jointActions,
            limitingFactor: metadata.limitingFactor,
            fatigueCost: metadata.fatigueCost,
            stimulusPotential: metadata.stimulusPotential,
            stretchMediatedHypertrophyPotential: metadata.stretchPotential,
            jointStress: metadata.jointStress,
            substitutionGroupId: metadata.substitutionGroupId,
            instructions: ["Log load, reps, RIR, tempo, ROM quality and pain honestly."],
            cues: metadata.cues,
            contraindications: contraindications(for: name)
        )
    }

    static func makeMuscleMaps(for exercise: Exercise) -> [ExerciseMuscleMap] {
        let primaryContribution = exercise.primaryMuscles.count > 1 ? 0.75 / Double(exercise.primaryMuscles.count) : 0.85
        let secondaryContribution = exercise.secondaryMuscles.count > 1 ? 0.45 / Double(exercise.secondaryMuscles.count) : 0.35
        let stabilizerContribution = exercise.stabilizers.count > 1 ? 0.18 / Double(exercise.stabilizers.count) : 0.12

        let lengthenedScore: Double = {
            if exercise.muscleLengthBias == .lengthened || exercise.resistanceProfile == .lengthenedLoaded { return 0.9 }
            if exercise.muscleLengthBias == .mixed { return 0.55 }
            return 0.25
        }()

        let shortenedScore: Double = {
            if exercise.muscleLengthBias == .shortened || exercise.resistanceProfile == .shortenedLoaded { return 0.85 }
            if exercise.muscleLengthBias == .mixed { return 0.55 }
            return 0.25
        }()

        let primaryMaps = exercise.primaryMuscles.map {
            ExerciseMuscleMap(
                exerciseId: exercise.id,
                muscleId: $0,
                role: .primary,
                contributionScore: primaryContribution,
                lengthenedStimulusScore: lengthenedScore,
                shortenedStimulusScore: shortenedScore
            )
        }
        let secondaryMaps = exercise.secondaryMuscles.filter { !exercise.primaryMuscles.contains($0) }.map {
            ExerciseMuscleMap(
                exerciseId: exercise.id,
                muscleId: $0,
                role: .secondary,
                contributionScore: secondaryContribution,
                lengthenedStimulusScore: lengthenedScore * 0.7,
                shortenedStimulusScore: shortenedScore * 0.7
            )
        }
        let stabilizerMaps = exercise.stabilizers.filter {
            !exercise.primaryMuscles.contains($0) && !exercise.secondaryMuscles.contains($0)
        }.map {
            ExerciseMuscleMap(
                exerciseId: exercise.id,
                muscleId: $0,
                role: .stabilizer,
                contributionScore: stabilizerContribution,
                lengthenedStimulusScore: lengthenedScore * 0.4,
                shortenedStimulusScore: shortenedScore * 0.4
            )
        }
        return primaryMaps + secondaryMaps + stabilizerMaps
    }

    static func metadata(for name: String) -> ExerciseMetadata {
        let lower = name.lowercased()
        let isCable = lower.contains("cable") || lower.contains("bayesian") || lower.contains("pallof")
        let isMachine = lower.contains("machine") || lower.contains("pec deck") || lower.contains("lat pulldown") || lower.contains("leg press")

        if containsAny(lower, ["treadmill", "stationary bike", "assault bike", "rower", "stairmaster", "elliptical", "sled", "battle ropes", "kettlebell swing"]) {
            return ExerciseMetadata(
                category: .conditioning,
                movementPattern: .conditioning,
                primary: [],
                secondary: [],
                stabilizers: [MuscleID.transverseAbdominis],
                resistanceProfile: .constant,
                hardestPosition: .mid,
                muscleLengthBias: .neutral,
                strengthCurve: .flat,
                jointActions: ["cyclical locomotion"],
                limitingFactor: .cardio,
                fatigueCost: lower.contains("sled") || lower.contains("assault") ? 7 : 4,
                stimulusPotential: 3,
                stretchPotential: 1,
                jointStress: JointStressScore(knee: lower.contains("run") ? 4 : 2, ankle: 3),
                substitutionGroupId: "conditioning",
                cues: ["Keep output sustainable for the goal of the session."]
            )
        }

        if containsAny(lower, ["crunch", "leg raise", "knee raise", "ab wheel", "plank", "dead bug", "hollow", "pallof", "woodchop", "russian", "bicycle", "dragon flag", "sit-up"]) {
            let obliqueBias = containsAny(lower, ["side", "woodchop", "russian", "bicycle", "pallof"])
            let antiMovement = containsAny(lower, ["plank", "dead bug", "hollow", "pallof", "ab wheel"])
            return ExerciseMetadata(
                category: .core,
                movementPattern: obliqueBias ? .rotation : (antiMovement ? .antiExtension : .trunkFlexion),
                primary: obliqueBias ? [MuscleID.obliques, MuscleID.transverseAbdominis] : [MuscleID.rectusAbdominis],
                secondary: antiMovement ? [MuscleID.transverseAbdominis, MuscleID.obliques] : [MuscleID.obliques],
                stabilizers: [MuscleID.hipFlexorsFallback],
                resistanceProfile: isCable || isMachine ? .constant : .midRangeLoaded,
                hardestPosition: lower.contains("ab wheel") ? .lengthened : .shortened,
                muscleLengthBias: lower.contains("ab wheel") ? .lengthened : .neutral,
                strengthCurve: .flat,
                jointActions: ["spinal flexion", "anti-extension", "anti-rotation"],
                limitingFactor: .targetMuscle,
                fatigueCost: lower.contains("dragon") || lower.contains("ab wheel") ? 6 : 3,
                stimulusPotential: 7,
                stretchPotential: lower.contains("ab wheel") ? 7 : 3,
                jointStress: JointStressScore(lumbar: lower.contains("sit-up") ? 4 : 2),
                substitutionGroupId: obliqueBias ? "core-rotation" : "core-flexion",
                cues: ["Control rib position.", "Stop if lumbar discomfort changes the movement."]
            )
        }

        if containsAny(lower, ["calf raise", "tibialis", "toe raise"]) {
            let tibialis = lower.contains("tibialis") || lower.contains("toe raise")
            let seated = lower.contains("seated")
            return ExerciseMetadata(
                category: .calves,
                movementPattern: tibialis ? .tibialisRaise : .calfRaise,
                primary: tibialis ? [MuscleID.tibialisAnterior] : (seated ? [MuscleID.soleus] : [MuscleID.gastrocMedial, MuscleID.gastrocLateral]),
                secondary: tibialis || seated ? [] : [MuscleID.soleus],
                stabilizers: [],
                resistanceProfile: .lengthenedLoaded,
                hardestPosition: .bottom,
                muscleLengthBias: .lengthened,
                strengthCurve: .ascending,
                jointActions: tibialis ? ["ankle dorsiflexion"] : ["ankle plantar flexion"],
                limitingFactor: .targetMuscle,
                fatigueCost: 3,
                stimulusPotential: 8,
                stretchPotential: 8,
                jointStress: JointStressScore(ankle: 3),
                substitutionGroupId: tibialis ? "tibialis-raise" : (seated ? "soleus-calf-raise" : "gastroc-calf-raise"),
                cues: ["Use a full stretch and a hard controlled top position."]
            )
        }

        if containsAny(lower, ["romanian deadlift", "stiff-leg", "good morning", "leg curl", "nordic", "glute-ham", "sliding leg curl", "swiss ball leg curl"]) {
            let hinge = containsAny(lower, ["romanian", "stiff-leg", "good morning"])
            return ExerciseMetadata(
                category: .hamstrings,
                movementPattern: hinge ? .hinge : .kneeFlexion,
                primary: hinge ? [MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus] : [MuscleID.semitendinosus, MuscleID.semimembranosus, MuscleID.bicepsFemoris],
                secondary: hinge ? [MuscleID.gluteMax, MuscleID.spinalErectors] : [],
                stabilizers: hinge ? [MuscleID.grip] : [],
                resistanceProfile: lower.contains("seated") || hinge ? .lengthenedLoaded : .midRangeLoaded,
                hardestPosition: hinge || lower.contains("seated") ? .lengthened : .mid,
                muscleLengthBias: hinge || lower.contains("seated") ? .lengthened : .neutral,
                strengthCurve: hinge ? .descending : .bellShaped,
                jointActions: hinge ? ["hip extension"] : ["knee flexion"],
                limitingFactor: hinge ? .lowerBack : .targetMuscle,
                fatigueCost: hinge ? 7 : 3,
                stimulusPotential: 8,
                stretchPotential: hinge || lower.contains("seated") ? 9 : 5,
                jointStress: JointStressScore(hip: hinge ? 4 : 1, knee: 2, lumbar: hinge ? 5 : 1),
                substitutionGroupId: hinge ? "hamstrings-hip-hinge" : "hamstrings-leg-curl",
                cues: hinge ? ["Keep the hinge strict and stop before pelvis tucks."] : ["Keep hips pinned and control the eccentric."]
            )
        }

        if containsAny(lower, ["squat", "leg press", "lunge", "step-up", "pistol", "sissy", "leg extension", "hip thrust", "glute bridge", "glute kickback", "frog pump", "abduction", "adduction", "copenhagen"]) {
            return lowerBodyMetadata(for: lower)
        }

        if containsAny(lower, ["pull-up", "chin-up", "pulldown", "pullover", "row", "rack pull", "deadlift", "back extension", "reverse hyper", "shrug", "farmer carry", "suitcase carry", "dead hang"]) {
            return backMetadata(for: lower)
        }

        if containsAny(lower, ["wrist", "plate pinch", "curl", "dead hang"]) && !lower.contains("leg curl") {
            return armCurlMetadata(for: lower)
        }

        if containsAny(lower, ["triceps", "pushdown", "skull", "jm press", "bench dip", "kickback", "tate press"]) || lower == "dip" {
            return tricepsMetadata(for: lower)
        }

        if containsAny(lower, ["shoulder press", "overhead press", "arnold", "landmine", "push press", "lateral raise", "front raise", "rear delt", "reverse pec deck", "face pull", "upright row", "cuban press", "scaption", "y-raise"]) {
            return shoulderMetadata(for: lower)
        }

        return chestMetadata(for: lower)
    }

    static func lowerBodyMetadata(for lower: String) -> ExerciseMetadata {
        if lower.contains("adduction") || lower.contains("copenhagen") {
            return ExerciseMetadata(
                category: .glutes,
                movementPattern: .hipAdduction,
                primary: [MuscleID.adductors],
                secondary: [MuscleID.obliques],
                stabilizers: [MuscleID.gluteMed],
                resistanceProfile: .constant,
                hardestPosition: .mid,
                muscleLengthBias: lower.contains("copenhagen") ? .lengthened : .neutral,
                strengthCurve: .flat,
                jointActions: ["hip adduction"],
                limitingFactor: lower.contains("copenhagen") ? .stability : .targetMuscle,
                fatigueCost: 3,
                stimulusPotential: 7,
                stretchPotential: lower.contains("copenhagen") ? 7 : 4,
                jointStress: JointStressScore(hip: 3),
                substitutionGroupId: "hip-adduction",
                cues: ["Keep pelvis square and avoid rushing the end range."]
            )
        }
        if lower.contains("abduction") {
            return ExerciseMetadata(
                category: .glutes,
                movementPattern: .hipAbduction,
                primary: [MuscleID.gluteMed, MuscleID.gluteMin],
                secondary: [MuscleID.abductors],
                stabilizers: [],
                resistanceProfile: .shortenedLoaded,
                hardestPosition: .shortened,
                muscleLengthBias: .shortened,
                strengthCurve: .ascending,
                jointActions: ["hip abduction"],
                limitingFactor: .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 7,
                stretchPotential: 3,
                jointStress: JointStressScore(hip: 2),
                substitutionGroupId: "hip-abduction",
                cues: ["Control the return and keep tension on the lateral hip."]
            )
        }
        if containsAny(lower, ["hip thrust", "glute bridge", "glute kickback", "frog pump"]) {
            return ExerciseMetadata(
                category: .glutes,
                movementPattern: .hipThrust,
                primary: [MuscleID.gluteMax],
                secondary: [MuscleID.gluteMed, MuscleID.hamstringsFallback],
                stabilizers: [MuscleID.transverseAbdominis],
                resistanceProfile: .shortenedLoaded,
                hardestPosition: .lockout,
                muscleLengthBias: .shortened,
                strengthCurve: .ascending,
                jointActions: ["hip extension"],
                limitingFactor: .targetMuscle,
                fatigueCost: lower.contains("barbell") ? 5 : 3,
                stimulusPotential: 8,
                stretchPotential: 3,
                jointStress: JointStressScore(hip: 3, lumbar: 2),
                substitutionGroupId: "glute-shortened-hip-extension",
                cues: ["Own the lockout without lumbar extension."]
            )
        }
        if lower.contains("leg extension") {
            return ExerciseMetadata(
                category: .quads,
                movementPattern: .kneeExtension,
                primary: [MuscleID.rectusFemoris, MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius],
                secondary: [],
                stabilizers: [],
                resistanceProfile: .shortenedLoaded,
                hardestPosition: .shortened,
                muscleLengthBias: .shortened,
                strengthCurve: .ascending,
                jointActions: ["knee extension"],
                limitingFactor: .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 8,
                stretchPotential: 4,
                jointStress: JointStressScore(knee: 4),
                substitutionGroupId: "quad-knee-extension",
                cues: ["Pause briefly near lockout without turning it into joint discomfort."]
            )
        }

        let lunge = containsAny(lower, ["lunge", "split squat", "step-up", "pistol"])
        let quadBias = containsAny(lower, ["front squat", "high-bar", "hack", "pendulum", "sissy", "leg press", "belt squat"])
        return ExerciseMetadata(
            category: .quads,
            movementPattern: lunge ? .lunge : .squat,
            primary: [MuscleID.vastusLateralis, MuscleID.vastusMedialis, MuscleID.vastusIntermedius, MuscleID.rectusFemoris],
            secondary: quadBias ? [MuscleID.gluteMax, MuscleID.adductors] : [MuscleID.gluteMax, MuscleID.adductors, MuscleID.spinalErectors],
            stabilizers: lunge ? [MuscleID.gluteMed, MuscleID.transverseAbdominis] : [MuscleID.transverseAbdominis],
            resistanceProfile: containsAny(lower, ["hack", "pendulum", "bulgarian", "sissy"]) ? .lengthenedLoaded : .midRangeLoaded,
            hardestPosition: .bottom,
            muscleLengthBias: containsAny(lower, ["hack", "pendulum", "bulgarian", "sissy", "pause"]) ? .lengthened : .mixed,
            strengthCurve: .ascending,
            jointActions: ["knee extension", "hip extension"],
            limitingFactor: containsAny(lower, ["front squat", "back squat", "low-bar"]) ? .lowerBack : .targetMuscle,
            fatigueCost: containsAny(lower, ["back squat", "front squat", "low-bar"]) ? 8 : (lunge ? 6 : 5),
            stimulusPotential: 9,
            stretchPotential: containsAny(lower, ["hack", "pendulum", "bulgarian", "sissy"]) ? 9 : 7,
            jointStress: JointStressScore(hip: 3, knee: 5, lumbar: containsAny(lower, ["back squat", "front squat"]) ? 5 : 2),
            substitutionGroupId: lunge ? "single-leg-squat-pattern" : "quad-squat-pattern",
            cues: ["Keep the target bias clear: knees travel for quads, hip depth for glutes."]
        )
    }

    static func backMetadata(for lower: String) -> ExerciseMetadata {
        if containsAny(lower, ["shrug", "farmer carry", "suitcase carry", "dead hang"]) {
            return ExerciseMetadata(
                category: .back,
                movementPattern: containsAny(lower, ["carry"]) ? .carry : .grip,
                primary: lower.contains("dead hang") ? [MuscleID.grip] : [MuscleID.upperTraps, MuscleID.grip],
                secondary: lower.contains("suitcase") ? [MuscleID.obliques, MuscleID.transverseAbdominis] : [MuscleID.wristFlexors],
                stabilizers: [MuscleID.spinalErectors],
                resistanceProfile: .constant,
                hardestPosition: .mid,
                muscleLengthBias: .neutral,
                strengthCurve: .flat,
                jointActions: ["loaded carry", "scapular elevation", "grip"],
                limitingFactor: .grip,
                fatigueCost: lower.contains("carry") ? 6 : 3,
                stimulusPotential: 6,
                stretchPotential: 3,
                jointStress: JointStressScore(wrist: 3, lumbar: lower.contains("carry") ? 4 : 1),
                substitutionGroupId: lower.contains("carry") ? "loaded-carry" : "trap-grip",
                cues: ["Stay tall and let the grip be the limiter, not posture."]
            )
        }
        if containsAny(lower, ["deadlift", "rack pull", "back extension", "reverse hyper"]) {
            return ExerciseMetadata(
                category: .back,
                movementPattern: .hinge,
                primary: [MuscleID.spinalErectors, MuscleID.gluteMax],
                secondary: [MuscleID.bicepsFemoris, MuscleID.semitendinosus, MuscleID.semimembranosus, MuscleID.upperTraps, MuscleID.grip],
                stabilizers: [MuscleID.latsLower],
                resistanceProfile: .lengthenedLoaded,
                hardestPosition: .bottom,
                muscleLengthBias: .lengthened,
                strengthCurve: .ascending,
                jointActions: ["hip extension", "spinal extension"],
                limitingFactor: .lowerBack,
                fatigueCost: lower.contains("reverse hyper") ? 5 : 9,
                stimulusPotential: 7,
                stretchPotential: 7,
                jointStress: JointStressScore(hip: 4, knee: 2, lumbar: 7),
                substitutionGroupId: "systemic-hinge",
                cues: ["Use these sparingly when hypertrophy recovery is the priority."]
            )
        }
        if containsAny(lower, ["pullover", "straight-arm"]) {
            return ExerciseMetadata(
                category: .back,
                movementPattern: .pullover,
                primary: [MuscleID.latsLower, MuscleID.teresMajor],
                secondary: [MuscleID.latsUpper, MuscleID.tricepsLongHead],
                stabilizers: [MuscleID.rectusAbdominis],
                resistanceProfile: lower.contains("cable") ? .constant : .lengthenedLoaded,
                hardestPosition: lower.contains("cable") ? .mid : .lengthened,
                muscleLengthBias: .lengthened,
                strengthCurve: .descending,
                jointActions: ["shoulder extension"],
                limitingFactor: .targetMuscle,
                fatigueCost: 3,
                stimulusPotential: 8,
                stretchPotential: 8,
                jointStress: JointStressScore(shoulder: 3, lumbar: 1),
                substitutionGroupId: "lat-pullover",
                cues: ["Drive elbows toward the hips without turning it into a triceps movement."]
            )
        }
        if containsAny(lower, ["pull-up", "chin-up", "pulldown"]) {
            let chin = lower.contains("chin") || lower.contains("reverse-grip")
            return ExerciseMetadata(
                category: .back,
                movementPattern: .verticalPull,
                primary: [MuscleID.latsLower, MuscleID.latsUpper],
                secondary: chin ? [MuscleID.bicepsLongHead, MuscleID.brachialis, MuscleID.teresMajor] : [MuscleID.teresMajor, MuscleID.posteriorDelt],
                stabilizers: [MuscleID.grip, MuscleID.lowerTraps],
                resistanceProfile: lower.contains("pulldown") ? .constant : .midRangeLoaded,
                hardestPosition: .mid,
                muscleLengthBias: .mixed,
                strengthCurve: .bellShaped,
                jointActions: ["shoulder adduction", "elbow flexion", "scapular depression"],
                limitingFactor: lower.contains("pull-up") ? .grip : .targetMuscle,
                fatigueCost: lower.contains("weighted") ? 7 : 5,
                stimulusPotential: 9,
                stretchPotential: 7,
                jointStress: JointStressScore(shoulder: 3, elbow: chin ? 3 : 2, wrist: 2),
                substitutionGroupId: "vertical-pull-lats",
                cues: ["Let the shoulder blade move, then finish by driving elbows down."]
            )
        }
        return ExerciseMetadata(
            category: .back,
            movementPattern: .horizontalPull,
            primary: [MuscleID.rhomboids, MuscleID.midTraps, MuscleID.latsUpper],
            secondary: [MuscleID.posteriorDelt, MuscleID.latsLower, MuscleID.bicepsLongHead],
            stabilizers: lower.contains("chest-supported") || lower.contains("seal") ? [] : [MuscleID.spinalErectors, MuscleID.grip],
            resistanceProfile: lower.contains("cable") || lower.contains("machine") ? .constant : .midRangeLoaded,
            hardestPosition: lower.contains("cable") ? .shortened : .mid,
            muscleLengthBias: lower.contains("meadows") || lower.contains("one-arm") ? .lengthened : .mixed,
            strengthCurve: lower.contains("cable") ? .flat : .bellShaped,
            jointActions: ["shoulder extension", "scapular retraction", "elbow flexion"],
            limitingFactor: lower.contains("chest-supported") || lower.contains("machine") ? .targetMuscle : .lowerBack,
            fatigueCost: lower.contains("barbell") || lower.contains("pendlay") ? 7 : 4,
            stimulusPotential: 9,
            stretchPotential: lower.contains("meadows") || lower.contains("one-arm") ? 8 : 5,
            jointStress: JointStressScore(shoulder: 3, elbow: 2, lumbar: lower.contains("barbell") ? 5 : 1),
            substitutionGroupId: "horizontal-row-mid-back",
            cues: ["Match torso angle and elbow path to the target tissue."]
        )
    }

    static func armCurlMetadata(for lower: String) -> ExerciseMetadata {
        if containsAny(lower, ["wrist", "plate pinch", "wrist roller", "dead hang"]) {
            let extensor = lower.contains("reverse")
            return ExerciseMetadata(
                category: .forearms,
                movementPattern: lower.contains("pinch") || lower.contains("dead hang") ? .grip : (extensor ? .wristExtension : .wristFlexion),
                primary: lower.contains("pinch") || lower.contains("dead hang") ? [MuscleID.grip] : (extensor ? [MuscleID.wristExtensors] : [MuscleID.wristFlexors]),
                secondary: [MuscleID.brachioradialis],
                stabilizers: [],
                resistanceProfile: .constant,
                hardestPosition: .mid,
                muscleLengthBias: .neutral,
                strengthCurve: .flat,
                jointActions: ["wrist flexion", "wrist extension", "grip"],
                limitingFactor: .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 6,
                stretchPotential: 3,
                jointStress: JointStressScore(elbow: 2, wrist: 4),
                substitutionGroupId: "forearm-direct",
                cues: ["Keep the range honest and stop before tendon irritation climbs."]
            )
        }
        let brachialisBias = containsAny(lower, ["hammer", "reverse", "zottman"])
        let longHeadBias = containsAny(lower, ["incline", "bayesian", "drag"])
        return ExerciseMetadata(
            category: .biceps,
            movementPattern: .elbowFlexion,
            primary: brachialisBias ? [MuscleID.brachialis, MuscleID.brachioradialis] : (longHeadBias ? [MuscleID.bicepsLongHead, MuscleID.bicepsShortHead] : [MuscleID.bicepsShortHead, MuscleID.bicepsLongHead]),
            secondary: brachialisBias ? [MuscleID.bicepsLongHead, MuscleID.wristExtensors] : [MuscleID.brachialis, MuscleID.brachioradialis],
            stabilizers: [],
            resistanceProfile: lower.contains("cable") ? .constant : .midRangeLoaded,
            hardestPosition: longHeadBias ? .lengthened : (lower.contains("preacher") || lower.contains("spider") ? .shortened : .mid),
            muscleLengthBias: longHeadBias ? .lengthened : (lower.contains("preacher") || lower.contains("spider") ? .shortened : .neutral),
            strengthCurve: lower.contains("cable") ? .flat : .bellShaped,
            jointActions: ["elbow flexion", "forearm supination"],
            limitingFactor: .targetMuscle,
            fatigueCost: 2,
            stimulusPotential: 8,
            stretchPotential: longHeadBias ? 9 : 4,
            jointStress: JointStressScore(elbow: 3, wrist: brachialisBias ? 3 : 2),
            substitutionGroupId: brachialisBias ? "brachialis-curl" : "biceps-curl",
            cues: ["Keep shoulder motion quiet and let elbow flexion do the work."]
        )
    }

    static func tricepsMetadata(for lower: String) -> ExerciseMetadata {
        let lengthened = containsAny(lower, ["overhead", "skull", "lying", "incline"])
        let press = containsAny(lower, ["close-grip", "jm press", "dip", "tate"])
        return ExerciseMetadata(
            category: .triceps,
            movementPattern: press ? .horizontalPush : .elbowExtension,
            primary: lengthened ? [MuscleID.tricepsLongHead, MuscleID.tricepsLateralHead] : [MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead, MuscleID.tricepsLongHead],
            secondary: press ? [MuscleID.midPec, MuscleID.anteriorDelt] : [],
            stabilizers: [],
            resistanceProfile: lower.contains("cable") || lower.contains("pushdown") ? .constant : .lengthenedLoaded,
            hardestPosition: lengthened ? .lengthened : .shortened,
            muscleLengthBias: lengthened ? .lengthened : .shortened,
            strengthCurve: lower.contains("cable") ? .flat : .descending,
            jointActions: press ? ["elbow extension", "horizontal shoulder flexion"] : ["elbow extension"],
            limitingFactor: .targetMuscle,
            fatigueCost: press ? 5 : 2,
            stimulusPotential: 8,
            stretchPotential: lengthened ? 9 : 3,
            jointStress: JointStressScore(shoulder: lengthened ? 3 : 1, elbow: lengthened ? 5 : 3, wrist: lower.contains("straight-bar") ? 3 : 1),
            substitutionGroupId: lengthened ? "triceps-lengthened-extension" : (press ? "triceps-press" : "triceps-pushdown"),
            cues: ["Keep elbows predictable and avoid chasing load through joint stress."]
        )
    }

    static func shoulderMetadata(for lower: String) -> ExerciseMetadata {
        if containsAny(lower, ["lateral raise", "y-raise", "scaption"]) {
            return ExerciseMetadata(
                category: .shoulders,
                movementPattern: .verticalPush,
                primary: [MuscleID.lateralDelt],
                secondary: [MuscleID.anteriorDelt],
                stabilizers: [MuscleID.upperTraps],
                resistanceProfile: lower.contains("cable") ? .constant : .midRangeLoaded,
                hardestPosition: lower.contains("cable") ? .lengthened : .shortened,
                muscleLengthBias: lower.contains("cable") || lower.contains("lean-away") || lower.contains("behind-the-back") ? .lengthened : .neutral,
                strengthCurve: lower.contains("cable") ? .flat : .ascending,
                jointActions: ["shoulder abduction"],
                limitingFactor: .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 9,
                stretchPotential: lower.contains("cable") ? 8 : 4,
                jointStress: JointStressScore(shoulder: 3),
                substitutionGroupId: "lateral-delt-raise",
                cues: ["Lead with the elbow and stop before traps dominate."]
            )
        }
        if containsAny(lower, ["rear delt", "reverse pec deck", "face pull", "upright row", "cuban"]) {
            return ExerciseMetadata(
                category: .shoulders,
                movementPattern: .horizontalPull,
                primary: lower.contains("upright") ? [MuscleID.lateralDelt, MuscleID.upperTraps] : [MuscleID.posteriorDelt],
                secondary: [MuscleID.midTraps, MuscleID.lowerTraps],
                stabilizers: [MuscleID.rotatorCuffFallback],
                resistanceProfile: lower.contains("cable") || lower.contains("pec deck") ? .constant : .midRangeLoaded,
                hardestPosition: .shortened,
                muscleLengthBias: .neutral,
                strengthCurve: .flat,
                jointActions: ["horizontal abduction", "external rotation", "scapular retraction"],
                limitingFactor: lower.contains("cuban") ? .skill : .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 8,
                stretchPotential: 4,
                jointStress: JointStressScore(shoulder: lower.contains("upright") ? 5 : 2),
                substitutionGroupId: "rear-delt-scapular",
                cues: ["Move the shoulder blade well without turning it into a heavy row."]
            )
        }
        if containsAny(lower, ["front raise"]) {
            return ExerciseMetadata(
                category: .shoulders,
                movementPattern: .verticalPush,
                primary: [MuscleID.anteriorDelt],
                secondary: [MuscleID.upperChest],
                stabilizers: [],
                resistanceProfile: lower.contains("cable") ? .constant : .midRangeLoaded,
                hardestPosition: .shortened,
                muscleLengthBias: .neutral,
                strengthCurve: .ascending,
                jointActions: ["shoulder flexion"],
                limitingFactor: .targetMuscle,
                fatigueCost: 2,
                stimulusPotential: 6,
                stretchPotential: 3,
                jointStress: JointStressScore(shoulder: 3),
                substitutionGroupId: "front-delt-raise",
                cues: ["Use only if anterior delt volume is intentionally needed."]
            )
        }
        return ExerciseMetadata(
            category: .shoulders,
            movementPattern: .verticalPush,
            primary: [MuscleID.anteriorDelt, MuscleID.lateralDelt],
            secondary: [MuscleID.tricepsLateralHead, MuscleID.upperChest],
            stabilizers: [MuscleID.upperTraps, MuscleID.transverseAbdominis],
            resistanceProfile: lower.contains("machine") || lower.contains("smith") ? .midRangeLoaded : .lengthenedLoaded,
            hardestPosition: .bottom,
            muscleLengthBias: .mixed,
            strengthCurve: .ascending,
            jointActions: ["shoulder flexion", "shoulder abduction", "elbow extension"],
            limitingFactor: lower.contains("push press") ? .skill : .targetMuscle,
            fatigueCost: lower.contains("barbell") || lower.contains("push press") ? 6 : 4,
            stimulusPotential: 8,
            stretchPotential: 5,
            jointStress: JointStressScore(shoulder: 5, elbow: 2, lumbar: lower.contains("standing") ? 3 : 1),
            substitutionGroupId: "vertical-press-delts",
            cues: ["Press in a pain-free scapular plane and do not force a bar path."]
        )
    }

    static func chestMetadata(for lower: String) -> ExerciseMetadata {
        let fly = containsAny(lower, ["fly", "pec deck", "press-around"])
        let incline = lower.contains("incline") || lower.contains("low-to-high") || lower.contains("guillotine")
        let decline = lower.contains("decline") || lower.contains("dip") || lower.contains("high-to-low")
        let lengthened = fly || lower.contains("dumbbell") || lower.contains("deficit")
        return ExerciseMetadata(
            category: .chest,
            movementPattern: fly ? .fly : .horizontalPush,
            primary: incline ? [MuscleID.upperChest, MuscleID.midPec] : (decline ? [MuscleID.lowerPec, MuscleID.midPec] : [MuscleID.midPec, MuscleID.upperChest, MuscleID.lowerPec]),
            secondary: fly ? [MuscleID.anteriorDelt] : [MuscleID.anteriorDelt, MuscleID.tricepsLateralHead, MuscleID.tricepsMedialHead],
            stabilizers: lower.contains("ring") ? [MuscleID.transverseAbdominis, MuscleID.serratusFallback] : [MuscleID.transverseAbdominis],
            resistanceProfile: lower.contains("cable") ? .constant : (lengthened ? .lengthenedLoaded : .midRangeLoaded),
            hardestPosition: lengthened ? .lengthened : .mid,
            muscleLengthBias: lengthened ? .lengthened : .mixed,
            strengthCurve: lower.contains("cable") ? .flat : .ascending,
            jointActions: fly ? ["horizontal shoulder adduction"] : ["horizontal shoulder flexion", "elbow extension"],
            limitingFactor: lower.contains("ring") ? .stability : .targetMuscle,
            fatigueCost: fly ? 2 : (containsAny(lower, ["barbell", "weighted", "smith"]) ? 6 : 4),
            stimulusPotential: 9,
            stretchPotential: lengthened ? 8 : 5,
            jointStress: JointStressScore(shoulder: lower.contains("guillotine") ? 7 : 4, elbow: fly ? 1 : 3, wrist: lower.contains("barbell") ? 2 : 1),
            substitutionGroupId: incline ? "upper-chest-press-fly" : (decline ? "lower-chest-press-fly" : "mid-chest-press-fly"),
            cues: fly ? ["Let the pec stretch without chasing an extreme shoulder position."] : ["Keep scapulae controlled and load the target pec region."]
        )
    }

    static func equipment(for name: String) -> [Equipment] {
        let lower = name.lowercased()
        var result: [Equipment] = []
        if lower.contains("smith") { result.append(.smithMachine) }
        if lower.contains("barbell") { result.append(.barbell) }
        if lower.contains("dumbbell") { result.append(.dumbbell) }
        if lower.contains("ez-bar") { result.append(.ezBar) }
        if lower.contains("cable") || lower.contains("bayesian") || lower.contains("pallof") || lower.contains("woodchop") { result.append(.cable) }
        if lower.contains("machine") || lower.contains("pec deck") || lower.contains("leg press") || lower.contains("lat pulldown") || lower.contains("hack squat") || lower.contains("pendulum") { result.append(.machine) }
        if lower.contains("plate") { result.append(.plateLoaded) }
        if lower.contains("landmine") { result.append(.landmine) }
        if lower.contains("ring") { result.append(.rings) }
        if lower.contains("kettlebell") { result.append(.kettlebell) }
        if lower.contains("sled") { result.append(.sled) }
        if containsAny(lower, ["treadmill", "bike", "rower", "stairmaster", "elliptical"]) { result.append(.cardioMachine) }
        if result.isEmpty, containsAny(lower, ["push-up", "pull-up", "chin-up", "dip", "plank", "sit-up", "dead bug", "hollow", "dragon", "nordic", "dead hang"]) {
            result.append(.bodyweight)
        }
        return result.isEmpty ? [.other] : result.uniquedPreservingOrder()
    }

    static func displayNameNL(for name: String) -> String {
        [
            "Barbell Bench Press": "Barbell bankdrukken",
            "Incline Dumbbell Press": "Incline dumbbell press",
            "Push-Up": "Opdrukken",
            "Pull-Up": "Pull-up",
            "Chin-Up": "Chin-up",
            "Back Squat": "Back squat",
            "Front Squat": "Front squat",
            "Romanian Deadlift": "Romanian deadlift",
            "Cable Crunch": "Cable crunch",
            "Treadmill Walk": "Loopband wandelen",
            "Incline Treadmill Walk": "Incline loopband wandelen"
        ][name] ?? name
    }

    static func aliases(for name: String) -> [String] {
        let lower = name.lowercased()
        var aliases: [String] = []
        if lower.contains("bench press") { aliases.append("Bankdrukken") }
        if lower.contains("lateral raise") { aliases.append("Side raise") }
        if lower.contains("lat pulldown") { aliases.append("Lat pulldown machine") }
        if lower.contains("romanian deadlift") { aliases.append("RDL") }
        if lower.contains("leg extension") { aliases.append("Leg extension machine") }
        if lower.contains("leg curl") { aliases.append("Hamstring curl") }
        if lower.contains("calf raise") { aliases.append("Kuitheffen") }
        return aliases
    }

    static func contraindications(for name: String) -> [String] {
        let lower = name.lowercased()
        if lower.contains("guillotine") {
            return ["Avoid if shoulder irritation or poor shoulder tolerance is present."]
        }
        if lower.contains("skull") || lower.contains("jm press") {
            return ["Use a lower joint-stress alternative if elbow pain rises above 3/10."]
        }
        if lower.contains("deadlift") || lower.contains("good morning") {
            return ["Reduce load or substitute if lumbar fatigue is limiting hypertrophy quality."]
        }
        return []
    }

    static func containsAny(_ text: String, _ tokens: [String]) -> Bool {
        tokens.contains { text.contains($0) }
    }
}

private extension MuscleID {
    static var hamstringsFallback: EntityID { bicepsFemoris }
    static var hipFlexorsFallback: EntityID { rectusFemoris }
    static var rotatorCuffFallback: EntityID { posteriorDelt }
    static var serratusFallback: EntityID { lowerTraps }
}
