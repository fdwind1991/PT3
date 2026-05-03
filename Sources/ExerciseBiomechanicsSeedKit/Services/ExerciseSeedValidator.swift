import Foundation
import PT3Core

public enum ExerciseSeedValidationSeverity: String, Codable, Equatable, Sendable {
    case error
    case warning
}

public enum ExerciseSeedValidationCode: String, Codable, Equatable, Sendable {
    case missingExerciseId
    case missingCanonicalName
    case duplicateSlug
    case missingPrimaryMuscle
    case missingMovementPattern
    case missingEquipment
    case missingSubstitutionGroup
    case coefficientOutOfRange
    case confidenceOutOfRange
    case missingEvidenceGrade
    case fatigueCostOutOfRange
    case jointStressOutOfRange
    case lowConfidence
    case unknownResistanceProfile
    case unknownHardestPosition
    case substitutionGroupTooSmall
    case missingLowerJointStressAlternative
    case missingLowerFatigueAlternative
    case missingLengthenedAlternative
    case missingMachineCableAlternative
    case muscleGroupBelowMinimumCoverage
    case unknownMuscleId
}

public struct ExerciseSeedValidationIssue: Identifiable, Codable, Equatable, Sendable {
    public var id: String
    public var severity: ExerciseSeedValidationSeverity
    public var code: ExerciseSeedValidationCode
    public var recordId: String?
    public var message: String

    public init(
        severity: ExerciseSeedValidationSeverity,
        code: ExerciseSeedValidationCode,
        recordId: String?,
        message: String
    ) {
        self.id = "\(severity.rawValue)-\(code.rawValue)-\(recordId ?? "global")-\(message.seedSlug)"
        self.severity = severity
        self.code = code
        self.recordId = recordId
        self.message = message
    }
}

public struct ExerciseSeedValidationReport: Equatable, Sendable {
    public var issues: [ExerciseSeedValidationIssue]

    public init(issues: [ExerciseSeedValidationIssue]) {
        self.issues = issues
    }

    public var errors: [ExerciseSeedValidationIssue] {
        issues.filter { $0.severity == .error }
    }

    public var warnings: [ExerciseSeedValidationIssue] {
        issues.filter { $0.severity == .warning }
    }

    public var isValid: Bool {
        errors.isEmpty
    }
}

public struct ExerciseSeedValidator: Sendable {
    public let config: ExerciseSeedNormalizationConfig

    public init(config: ExerciseSeedNormalizationConfig = .defaultAdvancedNaturalBodybuilding) {
        self.config = config
    }

    public func validate(_ bundle: ExerciseBiomechanicsSeedBundle) -> ExerciseSeedValidationReport {
        var issues: [ExerciseSeedValidationIssue] = []
        let muscleIds = Set(bundle.muscles.map(\.id))
        let biomechanicsById = bundle.biomechanicsByExerciseID
        let groupsById = bundle.substitutionGroupsByID
        let profilesByExercise = bundle.stimulusProfilesByExerciseID

        issues.append(contentsOf: validateExerciseRecords(bundle.exercises, muscleIds: muscleIds))
        issues.append(contentsOf: validateBiomechanics(bundle.biomechanics))
        issues.append(contentsOf: validateStimulusProfiles(bundle.stimulusProfiles, exerciseIds: Set(bundle.exercises.map(\.id)), muscleIds: muscleIds))
        issues.append(contentsOf: validateSubstitutionGroups(bundle.substitutionGroups))
        issues.append(contentsOf: validateAlternativeCoverage(bundle.exercises, groupsById: groupsById, biomechanicsById: biomechanicsById, profilesByExercise: profilesByExercise))
        issues.append(contentsOf: validateMuscleCoverage(bundle))

        return ExerciseSeedValidationReport(issues: issues)
    }
}

private extension ExerciseSeedValidator {
    func validateExerciseRecords(_ exercises: [ExerciseSeedRecord], muscleIds: Set<String>) -> [ExerciseSeedValidationIssue] {
        var issues: [ExerciseSeedValidationIssue] = []
        var slugOwners: [String: String] = [:]

        for exercise in exercises {
            if exercise.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(error(.missingExerciseId, exercise.id, "Exercise id ontbreekt."))
            }
            if exercise.canonicalName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                issues.append(error(.missingCanonicalName, exercise.id, "canonicalName ontbreekt."))
            }
            if let owner = slugOwners[exercise.slug], owner != exercise.id {
                issues.append(error(.duplicateSlug, exercise.id, "Duplicate slug '\(exercise.slug)' voor \(owner) en \(exercise.id)."))
            } else {
                slugOwners[exercise.slug] = exercise.id
            }
            if exercise.primaryMuscles.isEmpty {
                issues.append(error(.missingPrimaryMuscle, exercise.id, "\(exercise.canonicalName) heeft geen primary muscle."))
            }
            for muscleId in exercise.primaryMuscles + exercise.secondaryMuscles + exercise.stabilizers where !muscleIds.contains(muscleId) {
                issues.append(error(.unknownMuscleId, exercise.id, "\(exercise.canonicalName) verwijst naar onbekende muscle id \(muscleId)."))
            }
            if exercise.movementPattern == .mixed && exercise.exerciseClass != .accessory && exercise.exerciseClass != .loadedCarry {
                issues.append(error(.missingMovementPattern, exercise.id, "\(exercise.canonicalName) heeft geen bruikbaar movementPattern."))
            }
            if exercise.equipment.isEmpty {
                issues.append(error(.missingEquipment, exercise.id, "\(exercise.canonicalName) heeft geen equipment."))
            }
            if exercise.substitutionGroupId.isEmpty {
                issues.append(error(.missingSubstitutionGroup, exercise.id, "\(exercise.canonicalName) heeft geen substitutionGroupId."))
            }
            if !isUnitRange(exercise.confidence) {
                issues.append(error(.confidenceOutOfRange, exercise.id, "\(exercise.canonicalName) confidence valt buiten 0...1."))
            } else if exercise.confidence < config.lowConfidenceWarningThreshold {
                issues.append(warning(.lowConfidence, exercise.id, "\(exercise.canonicalName) heeft lage confidence \(exercise.confidence)."))
            }
        }
        return issues
    }

    func validateBiomechanics(_ records: [ExerciseBiomechanicsSeedRecord]) -> [ExerciseSeedValidationIssue] {
        var issues: [ExerciseSeedValidationIssue] = []
        for record in records {
            if record.resistanceProfile == .unknown {
                issues.append(warning(.unknownResistanceProfile, record.exerciseId, "\(record.exerciseId) heeft unknown resistanceProfile."))
            }
            if record.hardestPosition == .unknown {
                issues.append(warning(.unknownHardestPosition, record.exerciseId, "\(record.exerciseId) heeft unknown hardestPosition."))
            }
            if !isUnitRange(record.confidence) {
                issues.append(error(.confidenceOutOfRange, record.exerciseId, "\(record.exerciseId) biomechanics confidence valt buiten 0...1."))
            }
            let fatigueValues = [record.fatigueCostLocal, record.fatigueCostSystemic]
            if fatigueValues.contains(where: { !isTenRange($0) }) {
                issues.append(error(.fatigueCostOutOfRange, record.exerciseId, "\(record.exerciseId) fatigueCost valt buiten 0...10."))
            }
            let neuralValues = [
                record.neuralDemand,
                record.centralFatigueProxyCost,
                record.axialFatigueCost,
                record.bracingDemand,
                record.highLoadFailureRisk,
                record.psychologicalDemand
            ]
            if neuralValues.contains(where: { !isTenRange($0) }) {
                issues.append(error(.fatigueCostOutOfRange, record.exerciseId, "\(record.exerciseId) neuromusculaire fatigue velden vallen buiten 0...10."))
            }
            let jointStressValues = [
                record.jointStressShoulder,
                record.jointStressElbow,
                record.jointStressWrist,
                record.jointStressHip,
                record.jointStressKnee,
                record.jointStressAnkle,
                record.jointStressLumbar
            ]
            if jointStressValues.contains(where: { !isTenRange($0) }) {
                issues.append(error(.jointStressOutOfRange, record.exerciseId, "\(record.exerciseId) joint stress valt buiten 0...10."))
            }
        }
        return issues
    }

    func validateStimulusProfiles(_ profiles: [ExerciseStimulusProfileSeedRecord], exerciseIds: Set<String>, muscleIds: Set<String>) -> [ExerciseSeedValidationIssue] {
        var issues: [ExerciseSeedValidationIssue] = []
        for profile in profiles {
            if !exerciseIds.contains(profile.exerciseId) {
                issues.append(error(.missingExerciseId, profile.exerciseId, "Stimulus profile verwijst naar onbekende exercise \(profile.exerciseId)."))
            }
            if !muscleIds.contains(profile.muscleId) {
                issues.append(error(.unknownMuscleId, profile.exerciseId, "Stimulus profile verwijst naar onbekende muscle \(profile.muscleId)."))
            }
            let coefficients = [
                profile.contributionCoefficient,
                profile.directnessCoefficient,
                profile.lengthenedStimulusCoefficient,
                profile.shortenedStimulusCoefficient
            ]
            if coefficients.contains(where: { !isUnitRange($0) }) {
                issues.append(error(.coefficientOutOfRange, profile.exerciseId, "\(profile.id) heeft coefficient buiten 0...1."))
            }
            if !isTenRange(profile.fatigueCostLocal) || !isTenRange(profile.fatigueCostSystemic) {
                issues.append(error(.fatigueCostOutOfRange, profile.exerciseId, "\(profile.id) fatigueCost valt buiten 0...10."))
            }
            if !isUnitRange(profile.confidence) {
                issues.append(error(.confidenceOutOfRange, profile.exerciseId, "\(profile.id) confidence valt buiten 0...1."))
            } else if profile.confidence < config.lowConfidenceWarningThreshold {
                issues.append(warning(.lowConfidence, profile.exerciseId, "\(profile.id) heeft lage confidence \(profile.confidence)."))
            }
        }
        return issues
    }

    func validateSubstitutionGroups(_ groups: [ExerciseSubstitutionGroupSeedRecord]) -> [ExerciseSeedValidationIssue] {
        groups.flatMap { group -> [ExerciseSeedValidationIssue] in
            var issues: [ExerciseSeedValidationIssue] = []
            if group.exercises.count < config.minimumSubstitutionGroupSize {
                issues.append(warning(.substitutionGroupTooSmall, group.id, "\(group.id) bevat maar \(group.exercises.count) oefening(en)."))
            }
            if !isUnitRange(group.confidence) {
                issues.append(error(.confidenceOutOfRange, group.id, "\(group.id) confidence valt buiten 0...1."))
            }
            return issues
        }
    }

    func validateAlternativeCoverage(
        _ exercises: [ExerciseSeedRecord],
        groupsById: [String: ExerciseSubstitutionGroupSeedRecord],
        biomechanicsById: [String: ExerciseBiomechanicsSeedRecord],
        profilesByExercise: [String: [ExerciseStimulusProfileSeedRecord]]
    ) -> [ExerciseSeedValidationIssue] {
        var issues: [ExerciseSeedValidationIssue] = []
        for exercise in exercises {
            guard let group = groupsById[exercise.substitutionGroupId] else {
                issues.append(error(.missingSubstitutionGroup, exercise.id, "\(exercise.canonicalName) verwijst naar ontbrekende substitution group \(exercise.substitutionGroupId)."))
                continue
            }

            if config.majorMuscleGroups.contains(primarySeedGroup(for: exercise, profilesByExercise: profilesByExercise)) {
                if group.preferredForLowJointStress.filter({ $0 != exercise.id }).isEmpty && exercise.lowerJointStressAlternatives.isEmpty {
                    issues.append(warning(.missingLowerJointStressAlternative, exercise.id, "\(exercise.canonicalName) heeft geen lower-joint-stress alternatief in \(group.id)."))
                }
                if group.preferredForLowReadiness.filter({ $0 != exercise.id }).isEmpty && exercise.lowerFatigueAlternatives.isEmpty {
                    issues.append(warning(.missingLowerFatigueAlternative, exercise.id, "\(exercise.canonicalName) heeft geen lower-fatigue alternatief in \(group.id)."))
                }
            }

            let groupHasLengthened = group.preferredForLengthenedStimulus.contains { $0 != exercise.id }
            if config.majorMuscleGroups.contains(primarySeedGroup(for: exercise, profilesByExercise: profilesByExercise)) && !groupHasLengthened {
                issues.append(warning(.missingLengthenedAlternative, exercise.id, "\(exercise.canonicalName) heeft geen lengthened-biased alternatief in \(group.id)."))
            }

            let isHeavyFreeWeightCompound = exercise.exerciseClass == .compound
                && exercise.equipment.contains(where: config.heavyFreeWeightEquipment.contains)
                && (biomechanicsById[exercise.id]?.fatigueCostSystemic ?? 0) >= 5
            let machineCableAlt = group.exercises.contains { peerId in
                peerId != exercise.id && exercises.first(where: { $0.id == peerId })?.equipment.contains(where: config.stableEquipment.contains) == true
            }
            if isHeavyFreeWeightCompound && !machineCableAlt {
                issues.append(warning(.missingMachineCableAlternative, exercise.id, "\(exercise.canonicalName) heeft geen realistisch machine/cable alternatief in \(group.id)."))
            }
        }
        return issues
    }

    func validateMuscleCoverage(_ bundle: ExerciseBiomechanicsSeedBundle) -> [ExerciseSeedValidationIssue] {
        var issues: [ExerciseSeedValidationIssue] = []
        let musclesById = Dictionary(uniqueKeysWithValues: bundle.muscles.map { ($0.id, $0) })
        let primaryProfiles = bundle.stimulusProfiles.filter { $0.role == .primary && $0.directnessCoefficient >= 0.60 }
        let directCountsByGroup = Dictionary(grouping: primaryProfiles.compactMap { musclesById[$0.muscleId]?.group }) { $0 }
            .mapValues(\.count)

        for (group, minimum) in config.minimumDirectExerciseCoverage {
            let actual = directCountsByGroup[group] ?? 0
            if actual < minimum {
                issues.append(warning(.muscleGroupBelowMinimumCoverage, group.rawValue, "\(group.rawValue) heeft \(actual) directe oefeningen; minimum is \(minimum)."))
            }
        }
        return issues
    }

    func primarySeedGroup(for exercise: ExerciseSeedRecord, profilesByExercise: [String: [ExerciseStimulusProfileSeedRecord]]) -> SeedMuscleGroup {
        let muscleId = profilesByExercise[exercise.id]?.first(where: { $0.role == .primary })?.muscleId ?? exercise.primaryMuscles.first ?? ""
        if let coreMuscle = MuscleSeedData.byID[muscleId] {
            return SeedMuscleGroup(core: coreMuscle.group, muscleId: muscleId)
        }
        if muscleId.contains("conditioning") { return .conditioning }
        return .fullBody
    }

    func isUnitRange(_ value: Double) -> Bool {
        (0...1).contains(value)
    }

    func isTenRange(_ value: Double) -> Bool {
        (0...10).contains(value)
    }

    func error(_ code: ExerciseSeedValidationCode, _ recordId: String?, _ message: String) -> ExerciseSeedValidationIssue {
        ExerciseSeedValidationIssue(severity: .error, code: code, recordId: recordId, message: message)
    }

    func warning(_ code: ExerciseSeedValidationCode, _ recordId: String?, _ message: String) -> ExerciseSeedValidationIssue {
        ExerciseSeedValidationIssue(severity: .warning, code: code, recordId: recordId, message: message)
    }
}
