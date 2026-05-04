import Foundation
import PT3Core

public struct StrongExerciseMatch: Equatable, Sendable {
    public var exerciseId: EntityID
    public var canonicalName: String?
    public var requiresReview: Bool
    public var note: String

    public init(exerciseId: EntityID, canonicalName: String?, requiresReview: Bool, note: String) {
        self.exerciseId = exerciseId
        self.canonicalName = canonicalName
        self.requiresReview = requiresReview
        self.note = note
    }
}

public struct StrongExerciseNameMapper: Sendable {
    private let seedNamesBySlug: [String: String]
    private let sourceExerciseIDPrefix: String

    public init(
        seedExerciseNames: [String] = ExerciseSeedData.allExerciseNames,
        sourceExerciseIDPrefix: String = "strong"
    ) {
        var namesBySlug: [String: String] = [:]
        for seedExerciseName in seedExerciseNames {
            namesBySlug[seedExerciseName.strongSlug] = namesBySlug[seedExerciseName.strongSlug] ?? seedExerciseName
        }
        self.seedNamesBySlug = namesBySlug
        self.sourceExerciseIDPrefix = sourceExerciseIDPrefix
    }

    public func match(strongName: String) -> StrongExerciseMatch {
        let trimmed = strongName.strongTrimmed
        let candidates = candidateCanonicalNames(for: trimmed)

        for candidate in candidates {
            if let canonicalName = seedNamesBySlug[candidate.strongSlug] {
                return StrongExerciseMatch(
                    exerciseId: ExerciseSeedData.exerciseID(for: canonicalName),
                    canonicalName: canonicalName,
                    requiresReview: false,
                    note: "Strong exercise matched to PT3 seed exercise: \(canonicalName)."
                )
            }
        }

        return StrongExerciseMatch(
            exerciseId: "\(sourceExerciseIDPrefix)-exercise-\(trimmed.strongSlug)",
            canonicalName: nil,
            requiresReview: true,
            note: "Strong exercise has no confident PT3 seed match and should be reviewed before analytics use."
        )
    }

    private func candidateCanonicalNames(for strongName: String) -> [String] {
        var candidates: [String] = []

        func append(_ candidate: String?) {
            guard let candidate else { return }
            let trimmed = candidate.strongTrimmed
            guard !trimmed.isEmpty, !candidates.contains(trimmed) else { return }
            candidates.append(trimmed)
        }

        append(strongName)
        append(Self.explicitCanonicalNamesByStrongName[strongName])

        let parsed = StrongExerciseNameParts(strongName)
        append(parsed.baseName)
        append(Self.explicitCanonicalNamesByStrongName[parsed.baseName])

        if let equipment = parsed.equipment {
            append("\(equipment) \(parsed.baseName)")
            append(equipmentInsertedCandidate(baseName: parsed.baseName, equipment: equipment))
        }

        append(strongName.replacingOccurrences(of: "Bicep", with: "Biceps"))
        append(strongName.replacingOccurrences(of: "Skullcrusher", with: "Skull Crusher"))
        append(strongName.replacingOccurrences(of: "Pull Up", with: "Pull-Up"))
        append(strongName.replacingOccurrences(of: "Push Up", with: "Push-Up"))

        return candidates
    }

    private func equipmentInsertedCandidate(baseName: String, equipment: String) -> String? {
        let lower = baseName.lowercased()
        if lower.contains("bench press") {
            return baseName.replacingOccurrences(of: "Bench Press", with: "\(equipment) Bench Press")
        }
        if lower.contains("chest fly") || lower == "chest fly" {
            return "\(equipment) Fly"
        }
        if lower.contains("overhead press") {
            return baseName.replacingOccurrences(of: "Overhead Press", with: "\(equipment) Shoulder Press")
        }
        if lower.contains("curl") {
            return baseName.replacingOccurrences(of: "Bicep Curl", with: "\(equipment) Curl")
        }
        return nil
    }

    private static let explicitCanonicalNamesByStrongName: [String: String] = [
        "Arnold Press (Dumbbell)": "Arnold Press",
        "Bench Press (Barbell)": "Barbell Bench Press",
        "Bench Press (Dumbbell)": "Dumbbell Bench Press",
        "Bench Press (Smith Machine)": "Smith Machine Bench Press",
        "Bench Press - Close Grip (Barbell)": "Close-Grip Bench Press",
        "Bent Over One Arm Row (Dumbbell)": "One-Arm Dumbbell Row",
        "Bent Over Row (Barbell)": "Barbell Row",
        "Bicep Curl (Barbell)": "Barbell Curl",
        "Bicep Curl (Cable)": "Cable Curl",
        "Bicep Curl (Dumbbell)": "Dumbbell Curl",
        "Bicep Curl (Machine)": "Machine Preacher Curl",
        "Cable Crossover": "Cable Fly",
        "Cable Kickback": "Cable Glute Kickback",
        "Cable Twist": "Cable Woodchop",
        "Calf Press on Leg Press": "Leg Press Calf Raise",
        "Calf Press on Seated Leg Press": "Seated Calf Raise",
        "Chest Dip (Assisted)": "Assisted Dip",
        "Chest Fly": "Machine Fly",
        "Chest Fly (Dumbbell)": "Dumbbell Fly",
        "Chest Press (Machine)": "Machine Chest Press",
        "Crunch": "Weighted Crunch",
        "Crunch (Machine)": "Machine Crunch",
        "Crunch (Stability Ball)": "Weighted Crunch",
        "Deadlift (Barbell)": "Conventional Deadlift",
        "Deadlift (Dumbbell)": "Dumbbell Romanian Deadlift",
        "Decline Bench Press (Barbell)": "Decline Barbell Bench Press",
        "Face Pull (Cable)": "Face Pull",
        "Front Raise (Dumbbell)": "Dumbbell Front Raise",
        "Front Squat (Barbell)": "Front Squat",
        "Glute Kickback (Machine)": "Machine Glute Kickback",
        "Goblet Squat (Kettlebell)": "Goblet Squat",
        "Good Morning (Barbell)": "Good Morning",
        "Hammer Curl (Dumbbell)": "Hammer Curl",
        "Hi Pulley Row": "High Row Machine",
        "Hip Abductor (Machine)": "Hip Abduction Machine",
        "Hip Adductor (Machine)": "Hip Adduction Machine",
        "Hip Adductor (cable)": "Cable Hip Adduction",
        "Hip Thrust (Barbell)": "Barbell Hip Thrust",
        "Hip Thrust (Bodyweight)": "Hip Thrust",
        "Hip abductor (Cable)": "Cable Hip Abduction",
        "Incline Bench Press (Barbell)": "Incline Barbell Bench Press",
        "Incline Bench Press (Dumbbell)": "Incline Dumbbell Bench Press",
        "Incline Bench Press (Smith Machine)": "Smith Machine Incline Press",
        "Incline Chest Fly (Dumbbell)": "Incline Dumbbell Fly",
        "Incline Chest Press (Machine)": "Incline Machine Press",
        "Incline Curl (Dumbbell)": "Incline Dumbbell Curl",
        "Inverted Row (Bodyweight)": "Inverted Row",
        "Iso-Lateral Chest Press (Machine)": "Hammer Strength Chest Press",
        "Iso-Lateral Row (Machine)": "Hammer Strength Row",
        "Lat Pulldown (Cable)": "Lat Pulldown",
        "Lat Pulldown (Machine)": "Lat Pulldown",
        "Lat Pulldown (Single Arm)": "Single-Arm Lat Pulldown",
        "Lat Pulldown - Underhand (Band)": "Reverse-Grip Lat Pulldown",
        "Lateral Raise (Cable)": "Cable Lateral Raise",
        "Lateral Raise (Dumbbell)": "Dumbbell Lateral Raise",
        "Leg Extension (Machine)": "Leg Extension",
        "Lunge (Dumbbell)": "Walking Lunge",
        "Lying Leg Curl (Machine)": "Lying Leg Curl",
        "Overhead Press (Barbell)": "Standing Barbell Overhead Press",
        "Overhead Press (Dumbbell)": "Dumbbell Shoulder Press",
        "Pec Deck (Machine)": "Pec Deck",
        "Pull Up": "Pull-Up",
        "Pull Up (Assisted)": "Assisted Pull-Up",
        "Pullover (Cable)": "Cable Pullover",
        "Pullover (Dumbbell)": "Dumbbell Pullover",
        "Push Up": "Push-Up",
        "Reverse Curl (Barbell)": "Reverse Curl",
        "Reverse Curl (Cable)": "EZ-Bar Reverse Curl",
        "Reverse Curl (Dumbbell)": "Reverse Curl",
        "Reverse Fly (Cable)": "Cable Rear Delt Fly",
        "Reverse Fly (Dumbbell)": "Rear Delt Fly",
        "Reverse Fly (Machine)": "Reverse Pec Deck",
        "Romanian Deadlift (Barbell)": "Romanian Deadlift",
        "Romanian Deadlift (Dumbbell)": "Dumbbell Romanian Deadlift",
        "Running (Treadmill)": "Treadmill Run",
        "Seated Calf Raise (Machine)": "Seated Calf Raise",
        "Seated Calf Raise (Plate Loaded)": "Seated Calf Raise",
        "Seated Leg Curl (Machine)": "Seated Leg Curl",
        "Seated Overhead Press (Barbell)": "Seated Barbell Shoulder Press",
        "Seated Overhead Press (Dumbbell)": "Seated Dumbbell Shoulder Press",
        "Seated Row (Cable)": "Seated Cable Row",
        "Seated Wide-Grip Row (Cable)": "Wide-Grip Cable Row",
        "Shoulder Press (Machine)": "Machine Shoulder Press",
        "Shoulder Press (Plate Loaded)": "Machine Shoulder Press",
        "Shrug (Barbell)": "Barbell Shrug",
        "Shrug (Dumbbell)": "Dumbbell Shrug",
        "Shrug (Machine)": "Machine Shrug",
        "Single Arm Row (Cable)": "Single-Arm Cable Row",
        "Skullcrusher (Barbell)": "EZ-Bar Skull Crusher",
        "Squat (BW) timed": "Bodyweight Squat",
        "Squat (Barbell)": "Back Squat",
        "Squat (Bodyweight)": "Bodyweight Squat",
        "Squat (Smith Machine)": "Smith Machine Squat",
        "Standing Calf Raise (Barbell)": "Standing Calf Raise",
        "Standing Calf Raise (Bodyweight)": "Single-Leg Calf Raise",
        "Standing Calf Raise (Dumbbell)": "Dumbbell Calf Raise",
        "Standing Calf Raise (Machine)": "Machine Calf Raise",
        "Standing Calf Raise (Smith Machine)": "Smith Machine Calf Raise",
        "Step-up": "Step-Up",
        "Sumo Deadlift (Barbell)": "Sumo Deadlift",
        "T Bar Row": "T-Bar Row",
        "Toes To Bar": "Hanging Leg Raise",
        "Triceps Dip": "Dip",
        "Triceps Extension": "Lying Triceps Extension",
        "Triceps Extension (Cable)": "Overhead Cable Triceps Extension",
        "Triceps Extension (Cable) (Diagonal)": "Cross-Body Triceps Extension",
        "Triceps Extension (Dumbbell)": "Dumbbell Overhead Triceps Extension",
        "Triceps Pushdown (Cable - Straight Bar)": "Straight-Bar Pushdown",
        "Upright Row (Barbell)": "Wide-Grip Upright Row",
        "Upright Row (Cable)": "Wide-Grip Upright Row"
    ]
}

private struct StrongExerciseNameParts {
    var baseName: String
    var equipment: String?

    init(_ name: String) {
        let trimmed = name.strongTrimmed
        guard let open = trimmed.lastIndex(of: "("),
              trimmed.hasSuffix(")")
        else {
            self.baseName = trimmed
            self.equipment = nil
            return
        }

        self.baseName = String(trimmed[..<open]).strongTrimmed
        let equipmentStart = trimmed.index(after: open)
        let equipmentEnd = trimmed.index(before: trimmed.endIndex)
        let rawEquipment = String(trimmed[equipmentStart..<equipmentEnd]).strongTrimmed
        self.equipment = Self.normalizedEquipment(rawEquipment)
    }

    private static func normalizedEquipment(_ value: String) -> String? {
        switch value.lowercased() {
        case "barbell":
            return "Barbell"
        case "dumbbell":
            return "Dumbbell"
        case "cable":
            return "Cable"
        case "machine":
            return "Machine"
        case "smith machine":
            return "Smith Machine"
        case "bodyweight", "bw":
            return nil
        default:
            return value.isEmpty ? nil : value
        }
    }
}

extension String {
    var strongTrimmed: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var strongSlug: String {
        lowercased()
            .replacingOccurrences(of: "&", with: " and ")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }
}
