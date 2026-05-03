import Foundation
import PT3Core

public struct ExerciseSeedNormalizer: Sendable {
    public let config: ExerciseSeedNormalizationConfig

    public init(config: ExerciseSeedNormalizationConfig = .defaultAdvancedNaturalBodybuilding) {
        self.config = config
    }

    public func normalize(
        muscleFile: RawMuscleSeedFile,
        exerciseFile: RawExerciseSeedFile,
        biomechanicsFile: RawBiomechanicsSeedFile,
        stimulusFile: RawStimulusProfileSeedFile,
        substitutionGroupFile: RawSubstitutionGroupSeedFile
    ) -> ExerciseBiomechanicsSeedBundle {
        let coreSeed = exerciseFile.includeCoreExerciseSeed ? ExerciseSeedData.makeSeed() : ExerciseLibrarySeed(muscles: [], exercises: [], muscleMaps: [])
        var muscles = muscleFile.includeCoreMuscleSeed ? coreSeed.muscles.map(MuscleSeedRecord.init(core:)) : []
        muscles.append(contentsOf: muscleFile.additionalMuscles)
        if !muscles.contains(where: { $0.id == SeedSpecialMuscleID.conditioningSystemic }) {
            muscles.append(defaultConditioningMuscle())
        }
        muscles = muscles.deduplicatedByID()

        var exercises = coreSeed.exercises.map { exercise in
            makeExerciseRecord(
                exercise,
                displayOverride: exerciseFile.displayNameOverrides[exercise.id] ?? exerciseFile.displayNameOverrides[exercise.canonicalName],
                aliases: exerciseFile.aliases[exercise.id] ?? exerciseFile.aliases[exercise.canonicalName] ?? []
            )
        }

        let deprecatedById = exerciseFile.deprecatedExerciseIds
        exercises = exercises.map { record in
            guard let replacement = deprecatedById[record.id] else { return record }
            var copy = record
            copy.isDeprecated = true
            copy.replacementExerciseId = replacement
            copy.needsHumanReview = true
            return copy
        }

        var biomechanics = coreSeed.exercises.map(makeBiomechanicsRecord)
        biomechanics = mergeBiomechanics(base: biomechanics, overrides: biomechanicsFile.overrides)

        var stimulusProfiles = coreSeed.exercises.flatMap { exercise -> [ExerciseStimulusProfileSeedRecord] in
            makeStimulusProfiles(for: exercise, maps: coreSeed.muscleMapsByExerciseID[exercise.id] ?? [], biomechanics: biomechanics.first { $0.exerciseId == exercise.id })
        }
        stimulusProfiles = addConditioningStimulusIfNeeded(stimulusProfiles, for: coreSeed.exercises)
        stimulusProfiles = mergeStimulusProfiles(base: stimulusProfiles, overrides: stimulusFile.overrides)

        var substitutionGroups = makeSubstitutionGroups(exercises: exercises, biomechanics: biomechanics, stimulusProfiles: stimulusProfiles)
        substitutionGroups = mergeSubstitutionGroups(base: substitutionGroups, overrides: substitutionGroupFile.overrides)
        exercises = attachAlternatives(to: exercises, groups: substitutionGroups, biomechanics: biomechanics, stimulusProfiles: stimulusProfiles)

        let seedVersion = exerciseFile.seedVersion.exerciseCount == 0
            ? defaultSeedVersion(exerciseCount: exercises.count, muscleCount: muscles.count)
            : exerciseFile.seedVersion

        return ExerciseBiomechanicsSeedBundle(
            seedVersion: seedVersion,
            muscles: muscles,
            exercises: exercises.sorted { $0.canonicalName < $1.canonicalName },
            biomechanics: biomechanics.sorted { $0.exerciseId < $1.exerciseId },
            stimulusProfiles: stimulusProfiles.sorted { $0.id < $1.id },
            substitutionGroups: substitutionGroups.sorted { $0.id < $1.id }
        )
    }

    public func normalizeCoreSeed() -> ExerciseBiomechanicsSeedBundle {
        normalize(
            muscleFile: RawMuscleSeedFile(includeCoreMuscleSeed: true, additionalMuscles: []),
            exerciseFile: RawExerciseSeedFile(
                seedVersion: defaultSeedVersion(exerciseCount: 0, muscleCount: 0),
                includeCoreExerciseSeed: true,
                minimumExpectedExerciseCount: config.minimumExerciseCount,
                displayNameOverrides: [:],
                aliases: defaultAliasOverrides(),
                deprecatedExerciseIds: [:]
            ),
            biomechanicsFile: RawBiomechanicsSeedFile(defaultsAreEstimates: true, uncertaintyPolicy: defaultUncertaintyPolicy, overrides: []),
            stimulusFile: RawStimulusProfileSeedFile(defaultsAreEstimates: true, coefficientPolicy: defaultCoefficientPolicy, overrides: []),
            substitutionGroupFile: RawSubstitutionGroupSeedFile(defaultPolicy: defaultSubstitutionPolicy, overrides: [])
        )
    }
}

private extension ExerciseSeedNormalizer {
    enum SeedSpecialMuscleID {
        static let conditioningSystemic = "conditioning-systemic"
    }

    var defaultUncertaintyPolicy: String {
        "Biomechanical values are conservative seed estimates. Treat them as priors for future personalization, not exact measurements."
    }

    var defaultCoefficientPolicy: String {
        "Contribution and directness coefficients estimate hypertrophy stimulus distribution; indirect compound work remains fractional."
    }

    var defaultSubstitutionPolicy: String {
        "Substitutions prioritize shared target tissue, tolerable joints, fatigue management, resistance profile fit, and adherence."
    }

    func defaultSeedVersion(exerciseCount: Int, muscleCount: Int) -> SeedVersion {
        SeedVersion(
            version: config.seedVersion,
            createdAt: Date(timeIntervalSince1970: 1_777_766_400),
            schemaVersion: config.schemaVersion,
            exerciseCount: exerciseCount,
            muscleCount: muscleCount,
            checksum: "generated-from-pt3-core-seed-v1",
            notes: "Expanded from PT3Core ExerciseSeedData with evidence-informed biomechanics priors."
        )
    }

    func defaultConditioningMuscle() -> MuscleSeedRecord {
        MuscleSeedRecord(
            id: SeedSpecialMuscleID.conditioningSystemic,
            name: "Conditioning systemic load",
            group: .conditioning,
            region: .fullBody,
            confidence: 0.62,
            evidenceGrade: .expertHeuristic,
            evidenceTags: [.coachingConsensus, .userPersonalizationNeeded],
            uncertaintyNotes: "Conditioning load is tracked for recovery context; it is not treated as direct hypertrophy stimulus.",
            lastReviewedYear: config.reviewedYear,
            needsHumanReview: true
        )
    }

    func defaultAliasOverrides() -> [String: [String]] {
        [
            ExerciseSeedData.exerciseID(for: "Incline Dumbbell Bench Press"): ["Incline Dumbbell Press", "Incline DB Press"],
            ExerciseSeedData.exerciseID(for: "Incline Machine Press"): ["Low-Incline Machine Press"],
            ExerciseSeedData.exerciseID(for: "Chest-Supported Dumbbell Row"): ["Chest-Supported Row"],
            ExerciseSeedData.exerciseID(for: "Bayesian Cable Curl"): ["Cable Curl Behind Body"],
            ExerciseSeedData.exerciseID(for: "Back Squat"): ["Deep Squat"]
        ]
    }

    func makeExerciseRecord(_ exercise: Exercise, displayOverride: String?, aliases extraAliases: [String]) -> ExerciseSeedRecord {
        let name = exercise.canonicalName
        let lower = name.lowercased()
        let equipment = seedEquipment(for: exercise)
        let movementPattern = seedMovementPattern(for: exercise)
        let exerciseClass = seedExerciseClass(for: exercise, movementPattern: movementPattern)
        let primary = primaryMuscles(for: exercise)
        let secondary = secondaryMuscles(for: exercise, primaryMuscles: primary)
        let stabilizers = exercise.stabilizers.filter { !primary.contains($0) && !secondary.contains($0) }
        let confidence = confidence(for: exercise)
        let evidenceTags = evidenceTags(for: exercise)
        let uncertainty = uncertaintyNotes(for: exercise)

        return ExerciseSeedRecord(
            id: exercise.id,
            canonicalName: name,
            displayNameNL: displayOverride ?? exercise.displayNameNL,
            aliases: (exercise.aliases + extraAliases).seedUniquedPreservingOrder(),
            aliasSearchIndex: ([name, exercise.displayNameNL] + exercise.aliases + extraAliases).map { $0.lowercased() }.seedUniquedPreservingOrder(),
            slug: name.seedSlug,
            category: exercise.category,
            equipment: equipment,
            unilateral: isUnilateral(name),
            bilateral: !isUnilateral(name),
            loadingClassification: loadingClassification(for: equipment, name: name),
            movementPattern: movementPattern,
            primaryJointActions: jointActions(for: movementPattern, name: name),
            secondaryJointActions: secondaryJointActions(for: movementPattern, name: name),
            planeOfMotion: planeOfMotion(for: movementPattern, name: name),
            chainType: chainType(for: movementPattern, name: name),
            exerciseClass: exerciseClass,
            exerciseFamily: exerciseFamily(for: movementPattern, name: name),
            primaryMuscles: primary,
            secondaryMuscles: secondary,
            stabilizers: stabilizers,
            substitutionGroupId: refinedSubstitutionGroupId(for: exercise),
            commonFormFailures: commonFormFailures(for: lower),
            contraindicationNotes: exercise.contraindications,
            painSubstitutionHints: painSubstitutionHints(for: lower),
            closeAlternatives: [],
            profileComplementAlternatives: [],
            lowerFatigueAlternatives: [],
            lowerJointStressAlternatives: [],
            lengthenedBiasAlternatives: [],
            shortenedBiasAlternatives: [],
            machineStableAlternatives: [],
            confidence: confidence,
            evidenceGrade: evidenceGrade(for: exercise),
            evidenceTags: evidenceTags,
            uncertaintyNotes: uncertainty,
            lastReviewedYear: config.reviewedYear,
            needsHumanReview: confidence < 0.60 || uncertainty.contains("varies")
        )
    }

    func makeBiomechanicsRecord(_ exercise: Exercise) -> ExerciseBiomechanicsSeedRecord {
        let lower = exercise.canonicalName.lowercased()
        let movement = seedMovementPattern(for: exercise)
        let exerciseClass = seedExerciseClass(for: exercise, movementPattern: movement)
        let equipment = seedEquipment(for: exercise)
        let freeWeight = equipment.contains(.barbell) || equipment.contains(.dumbbell) || equipment.contains(.trapBar) || equipment.contains(.safetyBar)
        let stableMachine = equipment.contains(.machine) || equipment.contains(.smithMachine) || equipment.contains(.plateLoadedMachine)
        let cable = equipment.contains(.cable)
        let heavyAxial = containsAny(lower, ["deadlift", "rack pull", "good morning", "back squat", "front squat", "low-bar", "high-bar"])
        let hinge = movement == .hinge
        let isolation = exerciseClass == .isolation

        var resistanceProfile = SeedResistanceProfile(core: exercise.resistanceProfile)
        var hardestPosition = SeedHardestPosition(core: exercise.hardestPosition)
        var lengthBias = SeedMuscleLengthBias(core: exercise.muscleLengthBias)
        var lineOfPull: CableLineOfPullSeed? = cable ? .unknown : nil
        var stability = stableMachine ? 2.0 : (freeWeight ? 5.0 : 3.0)
        var axial = heavyAxial ? 7.0 : (movement == .squat ? 4.0 : 1.0)
        var lowerBack = heavyAxial || hinge ? 6.0 : 1.0
        var grip = exercise.limitingFactor == .grip ? 6.0 : (movement == .verticalPull || movement == .horizontalPull || movement == .hinge ? 3.0 : 1.0)
        var skill = freeWeight ? 5.0 : 2.0
        var setup = stableMachine ? 2.0 : (cable ? 3.0 : 4.0)
        var targetIsolation = isolation ? 8.5 : (stableMachine ? 6.5 : 5.0)
        var localFatigue = Double(exercise.fatigueCost)
        var systemicFatigue = systemicFatigue(for: exercise, movement: movement, equipment: equipment)
        var progressionSuitability = progressionSuitability(for: exercise, equipment: equipment)
        var overloadPrecision = stableMachine || cable ? ProgressionSuitability.good : ProgressionSuitability.moderate

        if lower.contains("incline dumbbell") {
            resistanceProfile = .midRangeLoaded
            hardestPosition = .midRange
            lengthBias = .mixed
            stability = 6
            axial = 1
            lowerBack = 1
            targetIsolation = 6.5
            localFatigue = 6
            systemicFatigue = 4
            progressionSuitability = .good
        } else if lower.contains("incline machine") || lower.contains("smith machine incline") {
            resistanceProfile = stableMachine ? .variable : resistanceProfile
            hardestPosition = .variable
            stability = 2
            targetIsolation = 7.5
            localFatigue = 5
            systemicFatigue = 3
            overloadPrecision = .good
        } else if lower == "machine chest press" || lower == "seated chest press" || lower.contains("hammer strength chest press") {
            resistanceProfile = .variable
            hardestPosition = .variable
            lengthBias = .mixed
            stability = 2
            targetIsolation = 7.5
            localFatigue = 5
            systemicFatigue = 3
            overloadPrecision = .good
        } else if lower.contains("cable lateral raise") || lower.contains("behind-the-back cable lateral raise") || lower.contains("lean-away cable lateral raise") {
            resistanceProfile = .lengthenedLoaded
            hardestPosition = .midRange
            lengthBias = .lengthened
            lineOfPull = lower.contains("behind-the-back") ? .behindBody : .acrossBody
            stability = 3
            axial = 0
            lowerBack = 0
            grip = 1
            skill = 3
            setup = 3
            targetIsolation = 9
            localFatigue = 3
            systemicFatigue = 1
            overloadPrecision = .good
        } else if lower == "seated leg curl" {
            resistanceProfile = .variable
            hardestPosition = .lengthened
            lengthBias = .lengthened
            stability = 1
            axial = 0
            lowerBack = 0
            targetIsolation = 9
            localFatigue = 4
            systemicFatigue = 2
            overloadPrecision = .good
        } else if lower == "romanian deadlift" || lower == "dumbbell romanian deadlift" || lower == "stiff-leg deadlift" || lower == "single-leg romanian deadlift" {
            resistanceProfile = .lengthenedLoaded
            hardestPosition = .lengthened
            lengthBias = .lengthened
            stability = lower.contains("single-leg") ? 7 : 5
            axial = lower.contains("dumbbell") ? 5 : 6
            lowerBack = 7
            grip = 4
            skill = 6
            targetIsolation = 5.5
            localFatigue = 7
            systemicFatigue = 8
            overloadPrecision = lower.contains("dumbbell") ? .moderate : .good
        } else if lower.contains("hip thrust") || lower.contains("glute bridge") {
            resistanceProfile = .shortenedLoaded
            hardestPosition = .lockout
            lengthBias = .shortened
            stability = lower.contains("machine") ? 2 : 4
            axial = 2
            lowerBack = 2
            targetIsolation = 8
            localFatigue = lower.contains("barbell") ? 5 : 4
            systemicFatigue = lower.contains("barbell") ? 4 : 3
            overloadPrecision = lower.contains("machine") ? .excellent : .good
        } else if lower == "lat pulldown" || lower.contains("lat pulldown") {
            resistanceProfile = .constant
            hardestPosition = .midRange
            lengthBias = .mixed
            stability = 2
            axial = 0
            lowerBack = 1
            grip = 3
            targetIsolation = 7
            systemicFatigue = 3
            overloadPrecision = .good
        } else if lower.contains("straight-arm pulldown") || lower == "cable pullover" || lower == "machine pullover" {
            resistanceProfile = cable ? .constant : .variable
            hardestPosition = lower.contains("dumbbell") ? .lengthened : .midRange
            lengthBias = .lengthened
            lineOfPull = cable ? .highToLow : nil
            stability = 2
            axial = 0
            lowerBack = 1
            grip = 1
            targetIsolation = 8.5
            localFatigue = 3
            systemicFatigue = 2
        } else if lower.contains("leg extension") {
            resistanceProfile = .shortenedLoaded
            hardestPosition = .shortened
            lengthBias = .shortened
            stability = 1
            axial = 0
            lowerBack = 0
            targetIsolation = 9
            localFatigue = 3
            systemicFatigue = 1.5
            overloadPrecision = .good
        } else if lower.contains("hack squat") || lower.contains("pendulum squat") {
            resistanceProfile = .lengthenedLoaded
            hardestPosition = .bottom
            lengthBias = .lengthened
            stability = 2
            axial = 3
            lowerBack = 2
            targetIsolation = 7
            localFatigue = 7
            systemicFatigue = 5
            overloadPrecision = .good
        }

        if movement == .conditioning {
            targetIsolation = 0.5
            axial = lower.contains("sled") ? 3 : 0
            lowerBack = lower.contains("kettlebell swing") ? 4 : 0
            systemicFatigue = lower.contains("assault") || lower.contains("sled") ? 7 : 4
        }
        let neuralSeed = neuralDemandSeed(
            for: exercise,
            movement: movement,
            exerciseClass: exerciseClass,
            axialLoading: axial,
            lowerBackFatigue: lowerBack,
            systemicFatigue: systemicFatigue,
            skill: skill,
            stableMachine: stableMachine,
            cable: cable
        )

        return ExerciseBiomechanicsSeedRecord(
            exerciseId: exercise.id,
            resistanceProfile: resistanceProfile,
            hardestPosition: hardestPosition,
            muscleLengthBias: lengthBias,
            loadedLengthPosition: lengthBias,
            strengthCurveMatch: strengthCurveMatch(for: exercise, profile: resistanceProfile),
            momentArmProfile: momentArmProfile(for: resistanceProfile),
            lineOfPull: lineOfPull,
            stabilityDemand: stability,
            axialLoading: axial,
            lowerBackFatigue: lowerBack,
            gripLimitation: grip,
            skillRequirement: skill,
            setupComplexity: setup,
            targetMuscleIsolation: targetIsolation,
            stimulusPotential: Double(exercise.stimulusPotential),
            stretchMediatedHypertrophyPotential: Double(exercise.stretchMediatedHypertrophyPotential),
            fatigueCostLocal: localFatigue,
            fatigueCostSystemic: systemicFatigue,
            stimulusToFatigueEstimate: stimulusToFatigue(local: localFatigue, systemic: systemicFatigue, stimulus: Double(exercise.stimulusPotential)),
            progressionSuitability: progressionSuitability,
            overloadPrecision: overloadPrecision,
            jointStressShoulder: exercise.jointStress.shoulder,
            jointStressElbow: adjustedElbowStress(for: exercise),
            jointStressWrist: exercise.jointStress.wrist,
            jointStressHip: exercise.jointStress.hip,
            jointStressKnee: exercise.jointStress.knee,
            jointStressAnkle: exercise.jointStress.ankle,
            jointStressLumbar: adjustedLumbarStress(for: exercise, lowerBackFatigue: lowerBack),
            likelyLimitingFactor: likelyLimitingFactor(for: exercise, movement: movement),
            neuralDemand: neuralSeed.neuralDemand,
            centralFatigueProxyCost: neuralSeed.centralFatigueProxyCost,
            axialFatigueCost: neuralSeed.axialFatigueCost,
            bracingDemand: neuralSeed.bracingDemand,
            highLoadFailureRisk: neuralSeed.highLoadFailureRisk,
            psychologicalDemand: neuralSeed.psychologicalDemand,
            sessionPlacementPreference: neuralSeed.sessionPlacementPreference,
            avoidWhenNeuromuscularFatigueHigh: neuralSeed.avoidWhenNeuromuscularFatigueHigh,
            preferredWhenNeuromuscularFatigueHigh: neuralSeed.preferredWhenNeuromuscularFatigueHigh,
            confidence: confidence(for: exercise),
            evidenceGrade: evidenceGrade(for: exercise),
            evidenceTags: evidenceTags(for: exercise),
            uncertaintyNotes: uncertaintyNotes(for: exercise),
            lastReviewedYear: config.reviewedYear,
            needsHumanReview: confidence(for: exercise) < 0.60 || stableMachine && resistanceProfile == .variable
        )
    }

    func makeStimulusProfiles(for exercise: Exercise, maps: [ExerciseMuscleMap], biomechanics: ExerciseBiomechanicsSeedRecord?) -> [ExerciseStimulusProfileSeedRecord] {
        let bio = biomechanics ?? makeBiomechanicsRecord(exercise)
        var mapsToUse = maps.isEmpty && seedMovementPattern(for: exercise) == .conditioning
            ? [ExerciseMuscleMap(exerciseId: exercise.id, muscleId: SeedSpecialMuscleID.conditioningSystemic, role: .primary, contributionScore: 0.10, lengthenedStimulusScore: 0.0, shortenedStimulusScore: 0.0)]
            : maps
        if seedMovementPattern(for: exercise) == .verticalPull {
            let existingMuscles = Set(mapsToUse.map(\.muscleId))
            if !existingMuscles.contains(MuscleID.bicepsLongHead) {
                mapsToUse.append(
                    ExerciseMuscleMap(
                        exerciseId: exercise.id,
                        muscleId: MuscleID.bicepsLongHead,
                        role: .secondary,
                        contributionScore: 0.25,
                        lengthenedStimulusScore: 0.30,
                        shortenedStimulusScore: 0.35
                    )
                )
            }
            if !existingMuscles.contains(MuscleID.brachialis) {
                mapsToUse.append(
                    ExerciseMuscleMap(
                        exerciseId: exercise.id,
                        muscleId: MuscleID.brachialis,
                        role: .secondary,
                        contributionScore: 0.20,
                        lengthenedStimulusScore: 0.25,
                        shortenedStimulusScore: 0.30
                    )
                )
            }
        }

        return mapsToUse.map { map in
            let contribution = contributionCoefficient(for: map, exercise: exercise)
            let directness = directnessCoefficient(for: map, exercise: exercise, biomechanics: bio)
            let lengthened = lengthenedCoefficient(for: map, exercise: exercise, biomechanics: bio)
            let shortened = shortenedCoefficient(for: map, exercise: exercise, biomechanics: bio)
            return ExerciseStimulusProfileSeedRecord(
                exerciseId: exercise.id,
                muscleId: map.muscleId,
                role: map.role,
                contributionCoefficient: contribution,
                directnessCoefficient: directness,
                lengthenedStimulusCoefficient: lengthened,
                shortenedStimulusCoefficient: shortened,
                regionalBias: MuscleRegion.infer(from: map.muscleId),
                fatigueCostLocal: bio.fatigueCostLocal,
                fatigueCostSystemic: bio.fatigueCostSystemic,
                limitingFactorRisk: bio.likelyLimitingFactor,
                confidence: profileConfidence(for: map, exercise: exercise),
                evidenceGrade: evidenceGrade(for: exercise),
                evidenceTags: evidenceTags(for: exercise),
                uncertaintyNotes: "Seed estimate for \(exercise.canonicalName) -> \(map.muscleId). Coefficients are priors and should be personalized from performance, pain, and technique data.",
                lastReviewedYear: config.reviewedYear,
                needsHumanReview: profileConfidence(for: map, exercise: exercise) < 0.60
            )
        }
    }

    func addConditioningStimulusIfNeeded(_ profiles: [ExerciseStimulusProfileSeedRecord], for exercises: [Exercise]) -> [ExerciseStimulusProfileSeedRecord] {
        var result = profiles
        let existing = Set(profiles.map(\.exerciseId))
        for exercise in exercises where seedMovementPattern(for: exercise) == .conditioning && !existing.contains(exercise.id) {
            let bio = makeBiomechanicsRecord(exercise)
            result.append(
                ExerciseStimulusProfileSeedRecord(
                    exerciseId: exercise.id,
                    muscleId: SeedSpecialMuscleID.conditioningSystemic,
                    role: .primary,
                    contributionCoefficient: 0.10,
                    directnessCoefficient: 0.10,
                    lengthenedStimulusCoefficient: 0.0,
                    shortenedStimulusCoefficient: 0.0,
                    regionalBias: .fullBody,
                    fatigueCostLocal: bio.fatigueCostLocal,
                    fatigueCostSystemic: bio.fatigueCostSystemic,
                    limitingFactorRisk: .cardio,
                    confidence: 0.58,
                    evidenceGrade: .expertHeuristic,
                    evidenceTags: [.coachingConsensus, .userPersonalizationNeeded],
                    uncertaintyNotes: "Conditioning is recovery context, not direct bodybuilding volume.",
                    lastReviewedYear: config.reviewedYear,
                    needsHumanReview: true
                )
            )
        }
        return result
    }

    func makeSubstitutionGroups(
        exercises: [ExerciseSeedRecord],
        biomechanics: [ExerciseBiomechanicsSeedRecord],
        stimulusProfiles: [ExerciseStimulusProfileSeedRecord]
    ) -> [ExerciseSubstitutionGroupSeedRecord] {
        let byExercise = Dictionary(uniqueKeysWithValues: exercises.map { ($0.id, $0) })
        let bioByExercise = Dictionary(uniqueKeysWithValues: biomechanics.map { ($0.exerciseId, $0) })
        let profilesByExercise = Dictionary(grouping: stimulusProfiles, by: \.exerciseId)
        let grouped = Dictionary(grouping: exercises, by: \.substitutionGroupId)

        return grouped.map { groupId, records in
            let ids = records.map(\.id).sorted()
            let targetMuscles = records.flatMap(\.primaryMuscles).seedUniquedPreservingOrder()
            let regionalBias = targetMuscles.map(MuscleRegion.infer(from:)).seedUniquedPreservingOrder()
            var preferredForLowReadiness = ids
                .filter { id in
                    guard let exercise = byExercise[id], let bio = bioByExercise[id] else { return false }
                    return bio.fatigueCostSystemic <= config.lowSystemicFatigueThreshold || exercise.equipment.contains(where: config.stableEquipment.contains)
                }
                .sortedByStimulusToFatigue(bioByExercise)
            if preferredForLowReadiness.isEmpty {
                preferredForLowReadiness = ids
                    .sorted { (bioByExercise[$0]?.fatigueCostSystemic ?? 10) < (bioByExercise[$1]?.fatigueCostSystemic ?? 10) }
                    .prefixArray(4)
            }
            let preferredForHighStimulus = ids
                .filter { bioByExercise[$0]?.stimulusPotential ?? 0 >= 8 }
                .sorted { (bioByExercise[$0]?.stimulusPotential ?? 0) > (bioByExercise[$1]?.stimulusPotential ?? 0) }
            var preferredForLowJointStress = ids
                .filter { (bioByExercise[$0]?.maximumJointStress ?? 10) <= 4.0 }
                .sorted { (bioByExercise[$0]?.maximumJointStress ?? 10) < (bioByExercise[$1]?.maximumJointStress ?? 10) }
            if preferredForLowJointStress.isEmpty {
                preferredForLowJointStress = ids
                    .sorted { (bioByExercise[$0]?.maximumJointStress ?? 10) < (bioByExercise[$1]?.maximumJointStress ?? 10) }
                    .prefixArray(4)
            }
            let preferredForLengthened = ids
                .filter { id in (profilesByExercise[id] ?? []).contains { $0.lengthenedStimulusCoefficient >= config.highLengthenedThreshold && $0.role == .primary } }
                .sorted()
            let preferredForShortened = ids
                .filter { id in (profilesByExercise[id] ?? []).contains { $0.shortenedStimulusCoefficient >= config.highShortenedThreshold && $0.role == .primary } }
                .sorted()
            let avoidWhenPain = ids
                .filter { (bioByExercise[$0]?.maximumJointStress ?? 0) >= 6.0 }
                .sorted()

            return ExerciseSubstitutionGroupSeedRecord(
                id: groupId,
                displayName: groupDisplayName(for: groupId),
                targetMuscles: targetMuscles,
                regionalBias: regionalBias,
                defaultGoal: defaultGoal(for: groupId),
                exercises: ids,
                preferredForLowReadiness: preferredForLowReadiness,
                preferredForHighStimulus: preferredForHighStimulus,
                preferredForLowJointStress: preferredForLowJointStress,
                preferredForLengthenedStimulus: preferredForLengthened,
                preferredForShortenedStimulus: preferredForShortened,
                avoidWhenPainJoint: avoidWhenPain,
                notes: "Use this group for biomechanically similar substitutions; preserve target tissue before changing fatigue or resistance profile.",
                confidence: groupConfidence(for: records),
                evidenceGrade: .biomechanicsModel,
                evidenceTags: [.biomechanicsModel, .anatomyModel, .coachingConsensus, .userPersonalizationNeeded],
                uncertaintyNotes: "Group membership is a conservative default. Individual anthropometry and machine design may change the best substitute.",
                lastReviewedYear: config.reviewedYear,
                needsHumanReview: records.count < config.minimumSubstitutionGroupSize
            )
        }
    }

    func attachAlternatives(
        to exercises: [ExerciseSeedRecord],
        groups: [ExerciseSubstitutionGroupSeedRecord],
        biomechanics: [ExerciseBiomechanicsSeedRecord],
        stimulusProfiles: [ExerciseStimulusProfileSeedRecord]
    ) -> [ExerciseSeedRecord] {
        let groupsByID = Dictionary(uniqueKeysWithValues: groups.map { ($0.id, $0) })
        let bioByExercise = Dictionary(uniqueKeysWithValues: biomechanics.map { ($0.exerciseId, $0) })
        let profilesByExercise = Dictionary(grouping: stimulusProfiles, by: \.exerciseId)

        return exercises.map { exercise in
            guard let group = groupsByID[exercise.substitutionGroupId] else { return exercise }
            var copy = exercise
            let peers = group.exercises.filter { $0 != exercise.id }
            let currentBio = bioByExercise[exercise.id]
            copy.closeAlternatives = peers
            copy.lowerFatigueAlternatives = peers
                .filter { (bioByExercise[$0]?.fatigueCostSystemic ?? 10) <= (currentBio?.fatigueCostSystemic ?? 10) - config.lowerFatigueDelta }
                .ifEmpty(use: group.preferredForLowReadiness.filter { $0 != exercise.id })
                .prefixArray(6)
            copy.lowerJointStressAlternatives = peers
                .filter { (bioByExercise[$0]?.maximumJointStress ?? 10) <= (currentBio?.maximumJointStress ?? 10) - config.lowerJointStressDelta }
                .ifEmpty(use: group.preferredForLowJointStress.filter { $0 != exercise.id })
                .prefixArray(6)
            copy.lengthenedBiasAlternatives = group.preferredForLengthenedStimulus.filter { $0 != exercise.id }.prefixArray(6)
            copy.shortenedBiasAlternatives = group.preferredForShortenedStimulus.filter { $0 != exercise.id }.prefixArray(6)
            copy.profileComplementAlternatives = profileComplements(for: exercise.id, group: group, profilesByExercise: profilesByExercise)
            copy.machineStableAlternatives = peers.filter { id in
                guard let peer = exercises.first(where: { $0.id == id }) else { return false }
                return peer.equipment.contains(where: config.stableEquipment.contains)
            }.prefixArray(6)
            return copy
        }
    }
}

private extension ExerciseSeedNormalizer {
    struct NeuralDemandSeed: Sendable {
        var neuralDemand: Double
        var centralFatigueProxyCost: Double
        var axialFatigueCost: Double
        var bracingDemand: Double
        var highLoadFailureRisk: Double
        var psychologicalDemand: Double
        var sessionPlacementPreference: SessionPlacementPreference
        var avoidWhenNeuromuscularFatigueHigh: Bool
        var preferredWhenNeuromuscularFatigueHigh: Bool
    }

    func seedEquipment(for exercise: Exercise) -> [SeedEquipment] {
        let lower = exercise.canonicalName.lowercased()
        var equipment = exercise.equipment.map(SeedEquipment.init(core:))
        if lower.contains("trap bar") { equipment.append(.trapBar) }
        if lower.contains("safety bar") { equipment.append(.safetyBar) }
        if lower.contains("swiss ball") { equipment.append(.swissBall) }
        if lower.contains("bench") || lower.contains("floor press") || lower.contains("hip thrust") { equipment.append(.bench) }
        if lower.contains("assisted") { equipment.append(.assistedMachine) }
        if lower.contains("plate loaded") || lower.contains("hammer strength") { equipment.append(.plateLoadedMachine) }
        if containsAny(lower, ["leg curl", "leg extension", "machine crunch", "hip abduction machine", "hip adduction machine"]) { equipment.append(.machine) }
        if lower.contains("band") { equipment.append(.bands) }
        return equipment.seedUniquedPreservingOrder()
    }

    func loadingClassification(for equipment: [SeedEquipment], name: String) -> [SeedEquipment] {
        let lower = name.lowercased()
        if lower.contains("bodyweight") || equipment.contains(.bodyweight) { return [.bodyweight] }
        if equipment.contains(.cable) { return [.cable] }
        if equipment.contains(.smithMachine) { return [.smithMachine] }
        if equipment.contains(.machine) || equipment.contains(.plateLoadedMachine) || equipment.contains(.assistedMachine) { return [.machine] }
        if equipment.contains(.barbell) || equipment.contains(.dumbbell) || equipment.contains(.ezBar) || equipment.contains(.trapBar) || equipment.contains(.safetyBar) || equipment.contains(.kettlebell) {
            let freeWeight = equipment.filter { [.barbell, .dumbbell, .ezBar, .trapBar, .safetyBar, .kettlebell].contains($0) }
            return freeWeight.isEmpty ? equipment : freeWeight
        }
        return equipment
    }

    func seedMovementPattern(for exercise: Exercise) -> SeedMovementPattern {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["lateral raise", "y-raise", "scaption", "upright row"]) { return .shoulderAbduction }
        if lower.contains("front raise") { return .shoulderFlexion }
        if containsAny(lower, ["rear delt", "reverse pec deck", "face pull", "cuban press"]) { return .shoulderExtension }
        if containsAny(lower, ["bench press", "chest press", "floor press", "push-up", "dip", "spoto", "larsen", "guillotine"]) && !lower.contains("close-grip") { return .horizontalPress }
        if lower.contains("close-grip bench") { return .horizontalPress }
        if containsAny(lower, ["shoulder press", "overhead press", "arnold press", "landmine press", "push press"]) { return .verticalPress }
        return SeedMovementPattern(core: exercise.movementPattern)
    }

    func seedExerciseClass(for exercise: Exercise, movementPattern: SeedMovementPattern) -> ExerciseClass {
        let lower = exercise.canonicalName.lowercased()
        if movementPattern == .conditioning { return .conditioning }
        if movementPattern == .loadedCarry { return .loadedCarry }
        if containsAny(lower, ["plank", "dead bug", "hollow", "pallof"]) { return .accessory }
        switch movementPattern {
        case .chestFly, .shoulderAbduction, .shoulderFlexion, .shoulderExtension, .elbowFlexion, .elbowExtension, .kneeFlexion, .kneeExtension, .hipAbduction, .hipAdduction, .calfRaise, .tibialisRaise, .trunkFlexion, .trunkRotation, .antiRotation, .antiExtension:
            if containsAny(lower, ["close-grip", "dip", "jm press"]) { return .compound }
            return .isolation
        case .horizontalPress, .verticalPress, .horizontalPull, .verticalPull, .pullover, .squat, .lunge, .hinge, .hipThrust:
            return .compound
        case .spinalExtension, .mixed:
            return .accessory
        case .loadedCarry:
            return .loadedCarry
        case .conditioning:
            return .conditioning
        }
    }

    func neuralDemandSeed(
        for exercise: Exercise,
        movement: SeedMovementPattern,
        exerciseClass: ExerciseClass,
        axialLoading: Double,
        lowerBackFatigue: Double,
        systemicFatigue: Double,
        skill: Double,
        stableMachine: Bool,
        cable: Bool
    ) -> NeuralDemandSeed {
        let lower = exercise.canonicalName.lowercased()
        var neural = stableMachine || cable ? 2.5 : 5.0
        var centralCost = stableMachine || cable ? 1.5 : 3.0
        var axialCost = axialLoading
        var bracing = max(1, axialLoading)
        var failureRisk = exerciseClass == .isolation ? 2.0 : 5.0
        var psychological = skill
        var placement: SessionPlacementPreference = exerciseClass == .isolation ? .lateAcceptable : .anywhere
        var avoidWhenHigh = false
        var preferredWhenHigh = stableMachine || cable

        if containsAny(lower, ["conventional deadlift", "sumo deadlift", "trap bar deadlift", "snatch-grip deadlift", "deadlift"]) && !lower.contains("romanian") {
            neural = 9.5
            centralCost = 8.5
            axialCost = 9.5
            bracing = 10
            failureRisk = 10
            psychological = 8
            placement = .earlyOnly
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["romanian deadlift", "stiff-leg deadlift", "good morning"]) {
            neural = 8.0
            centralCost = 7.0
            axialCost = 8.0
            bracing = 8.0
            failureRisk = 9.0
            psychological = 6.5
            placement = .earlyPreferred
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["back squat", "low-bar squat", "front squat", "safety bar squat"]) {
            neural = 8.0
            centralCost = 7.0
            axialCost = 7.5
            bracing = 8.5
            failureRisk = 8.5
            psychological = 7
            placement = .earlyPreferred
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["barbell overhead press", "push press", "standing barbell overhead press"]) {
            neural = 7.5
            centralCost = 6.5
            axialCost = 5.5
            bracing = 7
            failureRisk = 7
            psychological = 7
            placement = .earlyPreferred
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["barbell row", "pendlay row"]) {
            neural = 7
            centralCost = 6
            axialCost = 6
            bracing = 7
            failureRisk = 7
            psychological = 6
            placement = .earlyPreferred
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["weighted pull-up", "walking lunge", "bulgarian split squat"]) {
            neural = 7
            centralCost = 5.5
            axialCost = max(axialLoading, 4)
            bracing = max(bracing, 5)
            failureRisk = 7
            psychological = 6.5
            placement = .earlyPreferred
            avoidWhenHigh = true
            preferredWhenHigh = false
        } else if containsAny(lower, ["chest-supported", "lat pulldown", "hack squat", "pendulum squat", "leg press", "machine row", "machine chest press", "smith machine incline"]) {
            neural = movement == .squat ? 4 : 3
            centralCost = movement == .squat ? 3.5 : 2
            axialCost = min(axialCost, movement == .squat ? 3.5 : 2)
            bracing = min(max(bracing, 2), 4)
            failureRisk = 4
            psychological = 2.5
            placement = .anywhere
            avoidWhenHigh = false
            preferredWhenHigh = true
        } else if exerciseClass == .isolation || containsAny(lower, ["leg extension", "leg curl", "lateral raise", "cable curl", "pushdown", "pec deck"]) {
            neural = 2
            centralCost = 1
            axialCost = 0.5
            bracing = 1
            failureRisk = 2
            psychological = 1.5
            placement = .lateAcceptable
            avoidWhenHigh = false
            preferredWhenHigh = true
        }

        if systemicFatigue >= 8 {
            neural = max(neural, 7)
            centralCost = max(centralCost, 6.5)
            avoidWhenHigh = true
        }
        if lowerBackFatigue >= 6 {
            axialCost = max(axialCost, lowerBackFatigue)
            bracing = max(bracing, lowerBackFatigue)
        }

        return NeuralDemandSeed(
            neuralDemand: neural,
            centralFatigueProxyCost: centralCost,
            axialFatigueCost: axialCost,
            bracingDemand: bracing,
            highLoadFailureRisk: failureRisk,
            psychologicalDemand: psychological,
            sessionPlacementPreference: placement,
            avoidWhenNeuromuscularFatigueHigh: avoidWhenHigh,
            preferredWhenNeuromuscularFatigueHigh: preferredWhenHigh
        )
    }

    func primaryMuscles(for exercise: Exercise) -> [String] {
        if seedMovementPattern(for: exercise) == .conditioning && exercise.primaryMuscles.isEmpty {
            return [SeedSpecialMuscleID.conditioningSystemic]
        }
        return exercise.primaryMuscles
    }

    func secondaryMuscles(for exercise: Exercise, primaryMuscles: [String]) -> [String] {
        var secondary = exercise.secondaryMuscles.filter { !primaryMuscles.contains($0) }
        if seedMovementPattern(for: exercise) == .verticalPull {
            secondary.append(contentsOf: [MuscleID.bicepsLongHead, MuscleID.brachialis])
        }
        return secondary
            .filter { !primaryMuscles.contains($0) }
            .seedUniquedPreservingOrder()
    }

    func refinedSubstitutionGroupId(for exercise: Exercise) -> String {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["fly", "pec deck", "press-around"]) { return "chest_fly" }
        if containsAny(lower, ["incline bench", "incline dumbbell", "incline machine", "smith machine incline", "low-to-high", "guillotine"]) { return "upper_chest_press" }
        if containsAny(lower, ["decline", "chest dip", "weighted dip", "assisted dip"]) { return "lower_chest_press" }
        if containsAny(lower, ["bench press", "chest press", "floor press", "push-up", "spoto", "larsen"]) { return "mid_chest_press" }
        if containsAny(lower, ["lateral raise", "y-raise", "scaption"]) { return "lateral_delt_isolation" }
        if containsAny(lower, ["rear delt", "reverse pec deck", "face pull", "cuban press"]) { return "rear_delt_isolation" }
        if containsAny(lower, ["shoulder press", "overhead press", "arnold", "landmine press", "push press"]) { return "vertical_press_delts" }
        if containsAny(lower, ["overhead", "skull", "lying triceps", "incline skull"]) { return "triceps_long_head" }
        if containsAny(lower, ["pushdown", "kickback"]) { return "triceps_pushdown" }
        if containsAny(lower, ["close-grip", "jm press", "bench dip", "tate press"]) || lower == "dip" { return "triceps_press" }
        if containsAny(lower, ["pull-up", "chin-up", "pulldown"]) && !containsAny(lower, ["straight-arm"]) { return "lat_vertical_pull" }
        if containsAny(lower, ["straight-arm", "pullover"]) { return "lat_isolation_pullover" }
        if containsAny(lower, ["row"]) { return "mid_back_row" }
        if containsAny(lower, ["incline dumbbell curl", "bayesian", "high cable curl", "drag curl"]) { return "biceps_lengthened" }
        if containsAny(lower, ["hammer", "reverse curl", "zottman"]) { return "brachialis_brachioradialis" }
        if containsAny(lower, ["curl"]) && !lower.contains("leg curl") { return "biceps_stable" }
        if containsAny(lower, ["leg extension", "sissy"]) { return "quad_isolation" }
        if containsAny(lower, ["squat", "leg press", "lunge", "step-up", "pistol", "split squat"]) { return "quad_compound" }
        if containsAny(lower, ["romanian deadlift", "stiff-leg", "good morning"]) { return "hamstring_hinge" }
        if containsAny(lower, ["leg curl", "nordic", "glute-ham"]) { return "hamstring_curl" }
        if containsAny(lower, ["deadlift", "rack pull", "back extension", "reverse hyper"]) { return "systemic_hinge" }
        if containsAny(lower, ["shrug"]) { return "trap_shrug" }
        if containsAny(lower, ["farmer", "suitcase"]) { return "loaded_carry" }
        if containsAny(lower, ["hip thrust", "glute bridge"]) { return "glute_thrust_bridge" }
        if containsAny(lower, ["glute kickback", "frog pump"]) { return "glute_isolation_shortened" }
        if lower.contains("abduction") { return "hip_abduction" }
        if lower.contains("adduction") || lower.contains("copenhagen") { return "hip_adduction" }
        if lower.contains("tibialis") || lower.contains("toe raise") { return "tibialis_raise" }
        if lower.contains("seated calf") { return "calf_soleus" }
        if lower.contains("calf raise") { return "calf_gastrocnemius" }
        if containsAny(lower, ["pallof"]) { return "core_anti_rotation" }
        if containsAny(lower, ["woodchop", "russian", "bicycle"]) { return "core_rotation" }
        if containsAny(lower, ["plank", "dead bug", "hollow", "ab wheel"]) { return "core_anti_extension" }
        if containsAny(lower, ["crunch", "leg raise", "knee raise", "sit-up", "dragon flag"]) { return "core_flexion" }
        if seedMovementPattern(for: exercise) == .conditioning { return "conditioning" }
        return exercise.substitutionGroupId.replacingOccurrences(of: "-", with: "_")
    }

    func jointActions(for movement: SeedMovementPattern, name: String) -> [SeedJointAction] {
        switch movement {
        case .horizontalPress, .chestFly: return [.shoulderHorizontalAdduction, .scapularProtraction]
        case .verticalPress: return [.shoulderFlexion, .shoulderAbduction, .elbowExtension]
        case .horizontalPull: return [.shoulderExtension, .scapularRetraction, .elbowFlexion]
        case .verticalPull: return [.shoulderExtension, .scapularDepression, .elbowFlexion]
        case .pullover: return [.shoulderExtension, .scapularDepression]
        case .shoulderAbduction: return [.shoulderAbduction]
        case .shoulderFlexion: return [.shoulderFlexion]
        case .shoulderExtension: return [.shoulderExtension, .scapularRetraction]
        case .elbowFlexion: return [.elbowFlexion]
        case .elbowExtension: return [.elbowExtension]
        case .squat, .lunge: return [.kneeExtension, .hipExtension]
        case .hinge, .hipThrust: return [.hipExtension]
        case .kneeFlexion: return [.kneeFlexion]
        case .kneeExtension: return [.kneeExtension]
        case .hipAbduction: return [.hipAbduction]
        case .hipAdduction: return [.hipAdduction]
        case .calfRaise: return [.anklePlantarflexion]
        case .tibialisRaise: return [.ankleDorsiflexion]
        case .spinalExtension: return [.spinalExtension]
        case .trunkFlexion: return [.spinalFlexion]
        case .trunkRotation: return [.trunkRotation]
        case .antiRotation: return [.antiRotation]
        case .antiExtension: return [.antiExtension]
        case .loadedCarry: return [.scapularElevation, .antiRotation]
        case .conditioning, .mixed: return []
        }
    }

    func secondaryJointActions(for movement: SeedMovementPattern, name: String) -> [SeedJointAction] {
        let lower = name.lowercased()
        if containsAny(lower, ["bench", "press", "push-up", "dip"]) { return [.elbowExtension] }
        if containsAny(lower, ["row", "pull-up", "pulldown", "chin-up"]) { return [.elbowFlexion] }
        if containsAny(lower, ["squat", "lunge", "leg press"]) { return [.hipExtension] }
        return []
    }

    func planeOfMotion(for movement: SeedMovementPattern, name: String) -> PlaneOfMotion {
        switch movement {
        case .shoulderAbduction, .hipAbduction, .hipAdduction: return .frontal
        case .trunkRotation, .antiRotation: return .transverse
        case .horizontalPress, .horizontalPull, .chestFly: return .transverse
        case .loadedCarry, .conditioning, .mixed: return .mixed
        default: return .sagittal
        }
    }

    func chainType(for movement: SeedMovementPattern, name: String) -> ChainType {
        let lower = name.lowercased()
        if containsAny(lower, ["push-up", "pull-up", "chin-up", "dip", "squat", "lunge", "step-up", "plank", "carry"]) { return .closedChain }
        if movement == .conditioning || movement == .loadedCarry { return .mixed }
        return .openChain
    }

    func exerciseFamily(for movement: SeedMovementPattern, name: String) -> ExerciseFamily {
        switch movement {
        case .horizontalPress, .verticalPress, .chestFly, .shoulderAbduction, .shoulderFlexion, .elbowExtension: return .push
        case .horizontalPull, .verticalPull, .pullover, .shoulderExtension, .elbowFlexion: return .pull
        case .squat, .lunge, .kneeExtension, .hipAbduction, .hipAdduction, .calfRaise, .tibialisRaise: return .squat
        case .hinge, .hipThrust, .kneeFlexion, .spinalExtension: return .hinge
        case .trunkFlexion, .trunkRotation, .antiRotation, .antiExtension: return .core
        case .loadedCarry: return .carry
        case .conditioning: return .conditioning
        case .mixed: return .mixed
        }
    }
}

private extension ExerciseSeedNormalizer {
    func contributionCoefficient(for map: ExerciseMuscleMap, exercise: Exercise) -> Double {
        let lower = exercise.canonicalName.lowercased()
        let muscle = map.muscleId
        if seedMovementPattern(for: exercise) == .conditioning { return 0.10 }
        if lower.contains("cable lateral raise") && muscle == MuscleID.lateralDelt { return 0.90 }
        if containsAny(lower, ["lateral raise", "y-raise", "scaption"]) && muscle == MuscleID.upperTraps { return 0.08 }
        if lower.contains("incline") && muscle == MuscleID.upperChest { return 0.75 }
        if lower.contains("incline") && muscle == MuscleID.midPec { return 0.35 }
        if lower == "barbell bench press" && muscle == MuscleID.midPec { return 0.75 }
        if lower == "barbell bench press" && (muscle == MuscleID.tricepsLateralHead || muscle == MuscleID.tricepsMedialHead) { return 0.25 }
        if lower == "barbell bench press" && muscle == MuscleID.anteriorDelt { return 0.35 }
        if containsAny(lower, ["lat pulldown", "pull-up", "chin-up"]) && (muscle == MuscleID.latsLower || muscle == MuscleID.latsUpper) { return 0.75 }
        if containsAny(lower, ["lat pulldown", "pull-up", "chin-up"]) && muscle.hasPrefix("biceps") { return 0.30 }
        if containsAny(lower, ["straight-arm", "pullover"]) && (muscle == MuscleID.latsLower || muscle == MuscleID.latsUpper || muscle == MuscleID.teresMajor) { return 0.80 }
        if lower == "romanian deadlift" && muscle.hasHamstringID { return 0.75 }
        if lower == "romanian deadlift" && muscle == MuscleID.gluteMax { return 0.45 }
        if lower == "seated leg curl" && muscle.hasHamstringID { return 0.88 }
        if containsAny(lower, ["hip thrust", "glute bridge"]) && muscle == MuscleID.gluteMax { return 0.85 }
        if containsAny(lower, ["hip thrust", "glute bridge"]) && muscle.hasHamstringID { return 0.12 }
        if containsAny(lower, ["leg extension"]) && muscle.hasQuadID { return muscle == MuscleID.rectusFemoris ? 0.82 : 0.78 }
        if containsAny(lower, ["hack squat", "pendulum squat"]) && muscle.hasQuadID { return 0.70 }
        if containsAny(lower, ["hack squat", "pendulum squat"]) && muscle == MuscleID.gluteMax { return 0.35 }

        switch map.role {
        case .primary:
            return seedExerciseClass(for: exercise, movementPattern: seedMovementPattern(for: exercise)) == .isolation ? max(map.contributionScore, 0.82) : max(map.contributionScore, 0.55)
        case .secondary:
            return min(max(map.contributionScore, 0.20), 0.60)
        case .stabilizer:
            return min(max(map.contributionScore, 0.05), 0.20)
        }
    }

    func directnessCoefficient(for map: ExerciseMuscleMap, exercise: Exercise, biomechanics: ExerciseBiomechanicsSeedRecord) -> Double {
        let lower = exercise.canonicalName.lowercased()
        let exerciseClass = seedExerciseClass(for: exercise, movementPattern: seedMovementPattern(for: exercise))
        if seedMovementPattern(for: exercise) == .conditioning { return 0.10 }
        if lower.contains("cable lateral raise") && map.muscleId == MuscleID.lateralDelt { return 0.95 }
        if containsAny(lower, ["straight-arm", "pullover"]) && map.role == .primary { return 0.88 }
        if lower == "barbell bench press" && (map.muscleId == MuscleID.tricepsLateralHead || map.muscleId == MuscleID.tricepsMedialHead) { return 0.35 }
        if lower == "barbell bench press" && map.muscleId == MuscleID.anteriorDelt { return 0.45 }
        switch map.role {
        case .primary:
            if exerciseClass == .isolation { return 0.92 }
            if exercise.equipment.contains(.machine) || exercise.equipment.contains(.smithMachine) { return 0.78 }
            return 0.68
        case .secondary:
            return 0.30
        case .stabilizer:
            return 0.12
        }
    }

    func lengthenedCoefficient(for map: ExerciseMuscleMap, exercise: Exercise, biomechanics: ExerciseBiomechanicsSeedRecord) -> Double {
        let lower = exercise.canonicalName.lowercased()
        if seedMovementPattern(for: exercise) == .conditioning { return 0.0 }
        if lower.contains("cable lateral raise") && map.muscleId == MuscleID.lateralDelt { return 0.70 }
        if lower == "seated leg curl" && map.muscleId.hasHamstringID { return 0.85 }
        if lower == "romanian deadlift" && map.muscleId.hasHamstringID { return 0.90 }
        if containsAny(lower, ["hack squat", "pendulum squat", "bulgarian", "sissy"]) && map.muscleId.hasQuadID { return 0.80 }
        if lower.contains("incline dumbbell") && map.muscleId == MuscleID.upperChest { return 0.65 }
        if biomechanics.muscleLengthBias == .lengthened || biomechanics.resistanceProfile == .lengthenedLoaded { return max(map.lengthenedStimulusScore, 0.72) }
        if biomechanics.muscleLengthBias == .mixed { return max(map.lengthenedStimulusScore, 0.45) }
        return min(map.lengthenedStimulusScore, 0.40)
    }

    func shortenedCoefficient(for map: ExerciseMuscleMap, exercise: Exercise, biomechanics: ExerciseBiomechanicsSeedRecord) -> Double {
        let lower = exercise.canonicalName.lowercased()
        if seedMovementPattern(for: exercise) == .conditioning { return 0.0 }
        if lower.contains("hip thrust") && map.muscleId == MuscleID.gluteMax { return 0.85 }
        if lower.contains("leg extension") && map.muscleId.hasQuadID { return 0.72 }
        if lower.contains("pushdown") && map.muscleId.hasTricepsID { return 0.75 }
        if lower.contains("incline dumbbell") && map.muscleId == MuscleID.upperChest { return 0.25 }
        if biomechanics.muscleLengthBias == .shortened || biomechanics.resistanceProfile == .shortenedLoaded { return max(map.shortenedStimulusScore, 0.70) }
        if biomechanics.muscleLengthBias == .mixed { return max(map.shortenedStimulusScore, 0.35) }
        return min(map.shortenedStimulusScore, 0.40)
    }

    func profileConfidence(for map: ExerciseMuscleMap, exercise: Exercise) -> Double {
        var confidence = confidence(for: exercise)
        if map.role == .stabilizer { confidence -= 0.08 }
        if exercise.canonicalName.lowercased().contains("machine") { confidence -= 0.04 }
        return confidence.seedClamped01()
    }
}

private extension ExerciseSeedNormalizer {
    func isUnilateral(_ name: String) -> Bool {
        containsAny(name.lowercased(), ["single-arm", "single-leg", "one-arm", "alternating", "suitcase", "bulgarian", "split squat", "side-lying"])
    }

    func containsAny(_ text: String, _ tokens: [String]) -> Bool {
        tokens.contains { text.contains($0) }
    }

    func systemicFatigue(for exercise: Exercise, movement: SeedMovementPattern, equipment: [SeedEquipment]) -> Double {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["deadlift", "rack pull", "good morning"]) { return 9 }
        if containsAny(lower, ["back squat", "front squat", "low-bar", "high-bar"]) { return 8 }
        if movement == .hinge { return 7 }
        if movement == .squat || movement == .lunge { return equipment.contains(.machine) ? 5 : 6 }
        if movement == .horizontalPress || movement == .verticalPress || movement == .verticalPull || movement == .horizontalPull { return equipment.contains(.machine) || equipment.contains(.cable) ? 3.5 : 5 }
        if movement == .conditioning { return lower.contains("sled") || lower.contains("assault") ? 7 : 4 }
        return seedExerciseClass(for: exercise, movementPattern: movement) == .isolation ? 1.5 : 3
    }

    func progressionSuitability(for exercise: Exercise, equipment: [SeedEquipment]) -> ProgressionSuitability {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["machine", "smith", "leg press", "lat pulldown", "barbell", "hack squat", "pendulum", "hip thrust"]) { return .good }
        if containsAny(lower, ["cable", "dumbbell"]) { return .good }
        if containsAny(lower, ["ring", "pistol", "nordic", "dragon flag"]) { return .moderate }
        if seedMovementPattern(for: exercise) == .conditioning { return .poor }
        return .moderate
    }

    func evidenceGrade(for exercise: Exercise) -> ExerciseSeedEvidenceGrade {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["leg curl", "romanian deadlift", "incline", "lengthened", "bulgarian", "hack squat"]) {
            return .emergingHumanEvidence
        }
        if containsAny(lower, ["machine", "hammer strength", "plate loaded"]) {
            return .expertHeuristic
        }
        return .biomechanicsModel
    }

    func confidence(for exercise: Exercise) -> Double {
        let lower = exercise.canonicalName.lowercased()
        var confidence = 0.74
        if containsAny(lower, ["machine", "hammer strength", "plate loaded", "pec deck", "pendulum"]) { confidence -= 0.06 }
        if containsAny(lower, ["romanian deadlift", "seated leg curl", "lat pulldown", "barbell bench press", "cable lateral raise", "leg extension", "hip thrust", "hack squat"]) { confidence += 0.06 }
        if seedMovementPattern(for: exercise) == .conditioning { confidence -= 0.14 }
        return confidence.seedClamped01()
    }

    func evidenceTags(for exercise: Exercise) -> [EvidenceTag] {
        var tags: [EvidenceTag] = [.biomechanicsModel, .anatomyModel, .coachingConsensus, .userPersonalizationNeeded]
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["lengthened", "incline", "romanian", "seated leg curl", "bulgarian", "hack", "sissy"]) {
            tags.append(.longMuscleLengthEvidence)
            tags.append(.hypertrophyLiterature)
        }
        if containsAny(lower, ["machine", "hammer strength", "plate loaded", "pec deck", "pendulum"]) {
            tags.append(.machineSpecificUnknown)
        }
        return tags.seedUniquedPreservingOrder()
    }

    func uncertaintyNotes(for exercise: Exercise) -> String {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["machine", "hammer strength", "plate loaded", "pec deck", "pendulum"]) {
            return "Machine resistance curves vary by manufacturer; use these values as conservative defaults until personalized data exists."
        }
        if seedMovementPattern(for: exercise) == .conditioning {
            return "Conditioning fatigue varies heavily by intensity and duration; this record is for recovery context, not direct hypertrophy volume."
        }
        return "Evidence-informed estimate from anatomy and biomechanics. Individual technique, anthropometry, pain and response data should personalize this over time."
    }

    func strengthCurveMatch(for exercise: Exercise, profile: SeedResistanceProfile) -> StrengthCurveMatchSeed {
        switch profile {
        case .variable, .constant, .accommodating:
            return .wellMatched
        case .lengthenedLoaded:
            return .overloadsWeakRange
        case .shortenedLoaded:
            return .overloadsStrongRange
        case .midRangeLoaded, .bellShaped:
            return .wellMatched
        case .ascending, .descending:
            return .unknown
        case .unknown:
            return .unknown
        }
    }

    func momentArmProfile(for profile: SeedResistanceProfile) -> MomentArmProfileSeed {
        switch profile {
        case .lengthenedLoaded: return .largestLengthened
        case .midRangeLoaded, .bellShaped: return .largestMidRange
        case .shortenedLoaded: return .largestShortened
        case .constant: return .flat
        case .variable, .accommodating, .ascending, .descending: return .variable
        case .unknown: return .unknown
        }
    }

    func likelyLimitingFactor(for exercise: Exercise, movement: SeedMovementPattern) -> SeedLimitingFactor {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["deadlift", "good morning", "barbell row", "pendlay"]) { return .lowerBack }
        if containsAny(lower, ["pull-up", "dead hang", "farmer", "suitcase"]) { return .grip }
        if containsAny(lower, ["ring", "single-leg", "pistol"]) { return .stability }
        if exercise.jointStress.maxScore >= 6 { return .jointStress }
        return SeedLimitingFactor(core: exercise.limitingFactor)
    }

    func adjustedElbowStress(for exercise: Exercise) -> Double {
        let lower = exercise.canonicalName.lowercased()
        if containsAny(lower, ["skull", "jm press", "lying triceps"]) { return max(Double(exercise.jointStress.elbow), 5) }
        return Double(exercise.jointStress.elbow)
    }

    func adjustedLumbarStress(for exercise: Exercise, lowerBackFatigue: Double) -> Double {
        max(Double(exercise.jointStress.lumbar), lowerBackFatigue > 6 ? 6 : Double(exercise.jointStress.lumbar))
    }

    func stimulusToFatigue(local: Double, systemic: Double, stimulus: Double) -> Double {
        (stimulus / max(1.0, ((local + systemic) / 2.0))).seedClamped10()
    }

    func commonFormFailures(for lower: String) -> [String] {
        if containsAny(lower, ["bench", "press", "push-up"]) { return ["Shoulders dominate target pec", "ROM shortens under fatigue", "Elbows drift into painful path"] }
        if containsAny(lower, ["row", "pulldown", "pull-up"]) { return ["Grip or biceps becomes limiter", "Torso momentum replaces target back tissue", "Scapular motion gets inconsistent"] }
        if containsAny(lower, ["squat", "leg press", "lunge"]) { return ["ROM shortens as effort rises", "Load shifts away from intended quad/glute bias", "Bracing fatigue changes technique"] }
        if containsAny(lower, ["curl", "pushdown", "extension", "lateral raise"]) { return ["Momentum replaces target muscle tension", "Joint discomfort rises before target fatigue"] }
        return ["Technique changes when effort rises", "Target tissue becomes unclear near failure"]
    }

    func painSubstitutionHints(for lower: String) -> [String] {
        if containsAny(lower, ["bench", "fly", "dip", "overhead"]) { return ["If shoulder pain rises above 4/10, prefer a stable machine/cable path with lower shoulder stress."] }
        if containsAny(lower, ["skull", "curl", "pushdown", "extension"]) { return ["If elbow pain rises above 4/10, reduce load and choose a cable or machine variant with a smoother resistance path."] }
        if containsAny(lower, ["squat", "leg extension", "lunge"]) { return ["If knee pain rises above 4/10, alter ROM/load and consider leg press, machine squat or hip-biased variants."] }
        if containsAny(lower, ["deadlift", "row", "good morning"]) { return ["If lumbar fatigue limits target quality, choose chest-supported, cable or machine alternatives."] }
        return ["If pain exceeds 4/10, reduce ROM/load or substitute before adding effort."]
    }

    func groupDisplayName(for id: String) -> String {
        id.split(separator: "_").map { $0.capitalized }.joined(separator: " ")
    }

    func defaultGoal(for id: String) -> String {
        if id.contains("lengthened") { return "Increase long-muscle-length exposure while preserving target tissue." }
        if id.contains("isolation") || id.contains("fly") || id.contains("curl") || id.contains("pushdown") { return "Direct target stimulus with manageable systemic fatigue." }
        if id.contains("compound") || id.contains("press") || id.contains("row") || id.contains("pull") { return "Stable progressive overload for the target region." }
        return "Biomechanically similar substitution with conservative fatigue management."
    }

    func groupConfidence(for records: [ExerciseSeedRecord]) -> Double {
        guard !records.isEmpty else { return 0 }
        return (records.map(\.confidence).reduce(0, +) / Double(records.count)).seedClamped01()
    }

    func profileComplements(
        for exerciseId: String,
        group: ExerciseSubstitutionGroupSeedRecord,
        profilesByExercise: [String: [ExerciseStimulusProfileSeedRecord]]
    ) -> [String] {
        let currentLengthened = profilesByExercise[exerciseId]?.filter { $0.role == .primary }.map(\.lengthenedStimulusCoefficient).max() ?? 0
        let currentShortened = profilesByExercise[exerciseId]?.filter { $0.role == .primary }.map(\.shortenedStimulusCoefficient).max() ?? 0
        if currentLengthened < config.highLengthenedThreshold {
            return group.preferredForLengthenedStimulus.filter { $0 != exerciseId }.prefixArray(6)
        }
        if currentShortened < config.highShortenedThreshold {
            return group.preferredForShortenedStimulus.filter { $0 != exerciseId }.prefixArray(6)
        }
        return []
    }

    func mergeBiomechanics(base: [ExerciseBiomechanicsSeedRecord], overrides: [ExerciseBiomechanicsSeedRecord]) -> [ExerciseBiomechanicsSeedRecord] {
        var byId = Dictionary(uniqueKeysWithValues: base.map { ($0.exerciseId, $0) })
        for override in overrides { byId[override.exerciseId] = override }
        return Array(byId.values)
    }

    func mergeStimulusProfiles(base: [ExerciseStimulusProfileSeedRecord], overrides: [ExerciseStimulusProfileSeedRecord]) -> [ExerciseStimulusProfileSeedRecord] {
        var byId = Dictionary(uniqueKeysWithValues: base.map { ($0.id, $0) })
        for override in overrides { byId[override.id] = override }
        return Array(byId.values)
    }

    func mergeSubstitutionGroups(base: [ExerciseSubstitutionGroupSeedRecord], overrides: [ExerciseSubstitutionGroupSeedRecord]) -> [ExerciseSubstitutionGroupSeedRecord] {
        var byId = Dictionary(uniqueKeysWithValues: base.map { ($0.id, $0) })
        for override in overrides { byId[override.id] = override }
        return Array(byId.values)
    }
}

private extension String {
    var hasHamstringID: Bool {
        self == MuscleID.bicepsFemoris || self == MuscleID.semitendinosus || self == MuscleID.semimembranosus
    }

    var hasQuadID: Bool {
        self == MuscleID.rectusFemoris || self == MuscleID.vastusLateralis || self == MuscleID.vastusMedialis || self == MuscleID.vastusIntermedius
    }

    var hasTricepsID: Bool {
        self == MuscleID.tricepsLongHead || self == MuscleID.tricepsLateralHead || self == MuscleID.tricepsMedialHead
    }
}

private extension Array where Element == String {
    func prefixArray(_ maxLength: Int) -> [String] {
        Array(prefix(maxLength))
    }

    func ifEmpty(use fallback: [String]) -> [String] {
        isEmpty ? fallback : self
    }

    func sortedByStimulusToFatigue(_ biomechanics: [String: ExerciseBiomechanicsSeedRecord]) -> [String] {
        sorted {
            let left = biomechanics[$0]?.stimulusToFatigueEstimate ?? 0
            let right = biomechanics[$1]?.stimulusToFatigueEstimate ?? 0
            if left == right { return $0 < $1 }
            return left > right
        }
    }
}

private extension Array where Element == MuscleSeedRecord {
    func deduplicatedByID() -> [MuscleSeedRecord] {
        var result: [MuscleSeedRecord] = []
        var seen = Set<String>()
        for record in self where seen.insert(record.id).inserted {
            result.append(record)
        }
        return result
    }
}
