import Foundation

public struct SubstitutionRequest: Sendable {
    public var currentExercise: Exercise
    public var availableExercises: [Exercise]
    public var targetMuscleId: EntityID?
    public var avoidHighJointStress: Bool
    public var preferLowerFatigue: Bool
    public var preferLengthenedBias: Bool
    public var availableEquipment: [Equipment]

    public init(
        currentExercise: Exercise,
        availableExercises: [Exercise],
        targetMuscleId: EntityID? = nil,
        avoidHighJointStress: Bool = false,
        preferLowerFatigue: Bool = false,
        preferLengthenedBias: Bool = false,
        availableEquipment: [Equipment] = Equipment.allCases
    ) {
        self.currentExercise = currentExercise
        self.availableExercises = availableExercises
        self.targetMuscleId = targetMuscleId
        self.avoidHighJointStress = avoidHighJointStress
        self.preferLowerFatigue = preferLowerFatigue
        self.preferLengthenedBias = preferLengthenedBias
        self.availableEquipment = availableEquipment
    }
}

public struct SubstitutionCandidate: Equatable, Sendable {
    public var exercise: Exercise
    public var score: Double
    public var reasons: [String]

    public init(exercise: Exercise, score: Double, reasons: [String]) {
        self.exercise = exercise
        self.score = score
        self.reasons = reasons
    }
}

public struct ExerciseSubstitutionService: Sendable {
    public init() {}

    public func candidates(for request: SubstitutionRequest, limit: Int = 5) -> [SubstitutionCandidate] {
        request.availableExercises
            .filter { $0.id != request.currentExercise.id }
            .filter { isEquipmentAvailable($0.equipment, available: request.availableEquipment) }
            .map { score(candidate: $0, request: request) }
            .filter { $0.score > 0.35 }
            .sorted { $0.score > $1.score }
            .prefix(limit)
            .map { $0 }
    }

    public func bestCandidate(for request: SubstitutionRequest) -> SubstitutionCandidate? {
        candidates(for: request, limit: 1).first
    }

    private func score(candidate: Exercise, request: SubstitutionRequest) -> SubstitutionCandidate {
        let current = request.currentExercise
        var score = 0.0
        var reasons: [String] = []

        if candidate.substitutionGroupId == current.substitutionGroupId {
            score += 0.34
            reasons.append("zelfde substitutiegroep")
        }
        if candidate.movementPattern == current.movementPattern {
            score += 0.18
            reasons.append("zelfde bewegingspatroon")
        }
        if let target = request.targetMuscleId ?? current.primaryMuscles.first {
            if candidate.primaryMuscles.contains(target) {
                score += 0.24
                reasons.append("targetspier blijft primair")
            } else if candidate.secondaryMuscles.contains(target) {
                score += 0.1
                reasons.append("targetspier blijft secundair")
            }
        }
        if candidate.resistanceProfile != current.resistanceProfile {
            score += 0.08
            reasons.append("ander resistance profile")
        }
        if request.preferLengthenedBias, (candidate.muscleLengthBias == .lengthened || candidate.resistanceProfile == .lengthenedLoaded) {
            score += 0.12
            reasons.append("meer lengthened stimulus")
        }
        if request.preferLowerFatigue, candidate.fatigueCost < current.fatigueCost {
            score += min(0.14, Double(current.fatigueCost - candidate.fatigueCost) * 0.035)
            reasons.append("lagere vermoeidheidskosten")
        }
        if request.avoidHighJointStress, candidate.jointStress.maxScore < current.jointStress.maxScore {
            score += 0.12
            reasons.append("lagere gewrichtsstress")
        }
        if candidate.skillDemandProxy < current.skillDemandProxy {
            score += 0.05
            reasons.append("minder skill-afhankelijk")
        }

        return SubstitutionCandidate(exercise: candidate, score: min(score, 1), reasons: reasons)
    }

    private func isEquipmentAvailable(_ required: [Equipment], available: [Equipment]) -> Bool {
        required.contains(.other) || required.contains { available.contains($0) }
    }
}

private extension Exercise {
    var skillDemandProxy: Int {
        var value = 3
        if limitingFactor == .skill { value += 3 }
        if equipment.contains(.rings) { value += 2 }
        if movementPattern == .lunge || movementPattern == .hinge { value += 1 }
        if equipment.contains(.machine) || equipment.contains(.smithMachine) { value -= 1 }
        return value
    }
}
