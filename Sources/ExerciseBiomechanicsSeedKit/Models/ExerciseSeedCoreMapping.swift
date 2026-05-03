import Foundation
import PT3Core

public extension ExerciseSeedRecord {
    func makeCoreExercise(biomechanics: ExerciseBiomechanicsSeedRecord) -> Exercise {
        Exercise(
            id: id,
            canonicalName: canonicalName,
            displayNameNL: displayNameNL,
            aliases: aliases,
            equipment: equipment.compactMap(\.coreEquipment).seedUniquedPreservingOrder(),
            category: category,
            movementPattern: movementPattern.coreMovementPattern,
            primaryMuscles: primaryMuscles,
            secondaryMuscles: secondaryMuscles,
            stabilizers: stabilizers,
            resistanceProfile: biomechanics.resistanceProfile.coreResistanceProfile,
            hardestPosition: biomechanics.hardestPosition.coreHardestPosition,
            muscleLengthBias: biomechanics.muscleLengthBias.coreMuscleLengthBias,
            strengthCurve: biomechanics.strengthCurveMatch.coreStrengthCurve,
            primaryJointActions: primaryJointActions.map(\.rawValue),
            limitingFactor: biomechanics.likelyLimitingFactor.coreLimitingFactor,
            fatigueCost: Int(round(max(biomechanics.fatigueCostLocal, biomechanics.fatigueCostSystemic))),
            stimulusPotential: Int(round(biomechanics.stimulusPotential)),
            stretchMediatedHypertrophyPotential: Int(round(biomechanics.stretchMediatedHypertrophyPotential)),
            jointStress: JointStressScore(
                shoulder: biomechanics.jointStressShoulder,
                elbow: biomechanics.jointStressElbow,
                wrist: biomechanics.jointStressWrist,
                hip: biomechanics.jointStressHip,
                knee: biomechanics.jointStressKnee,
                ankle: biomechanics.jointStressAnkle,
                lumbar: biomechanics.jointStressLumbar
            ),
            substitutionGroupId: substitutionGroupId,
            instructions: [],
            cues: commonFormFailures,
            contraindications: contraindicationNotes
        )
    }
}

public extension ExerciseStimulusProfileSeedRecord {
    func makeCoreExerciseMuscleMap() -> ExerciseMuscleMap {
        ExerciseMuscleMap(
            exerciseId: exerciseId,
            muscleId: muscleId,
            role: role,
            contributionScore: contributionCoefficient,
            lengthenedStimulusScore: lengthenedStimulusCoefficient,
            shortenedStimulusScore: shortenedStimulusCoefficient
        )
    }
}

private extension SeedEquipment {
    var coreEquipment: Equipment? {
        switch self {
        case .barbell: return .barbell
        case .dumbbell: return .dumbbell
        case .kettlebell: return .kettlebell
        case .cable: return .cable
        case .machine: return .machine
        case .smithMachine: return .smithMachine
        case .plateLoadedMachine: return .plateLoaded
        case .bodyweight: return .bodyweight
        case .assistedMachine: return .machine
        case .bands: return .bands
        case .landmine: return .landmine
        case .rings: return .rings
        case .trapBar: return .barbell
        case .ezBar: return .ezBar
        case .safetyBar: return .barbell
        case .swissBall, .bench: return .other
        case .sled: return .sled
        case .cardioMachine: return .cardioMachine
        case .other: return .other
        }
    }
}

private extension SeedMovementPattern {
    var coreMovementPattern: MovementPattern {
        switch self {
        case .horizontalPress: return .horizontalPush
        case .verticalPress: return .verticalPush
        case .chestFly: return .fly
        case .horizontalPull: return .horizontalPull
        case .verticalPull: return .verticalPull
        case .pullover: return .pullover
        case .shoulderAbduction, .shoulderFlexion: return .verticalPush
        case .shoulderExtension: return .horizontalPull
        case .elbowFlexion: return .elbowFlexion
        case .elbowExtension: return .elbowExtension
        case .squat: return .squat
        case .lunge: return .lunge
        case .hinge: return .hinge
        case .hipThrust: return .hipThrust
        case .kneeFlexion: return .kneeFlexion
        case .kneeExtension: return .kneeExtension
        case .hipAbduction: return .hipAbduction
        case .hipAdduction: return .hipAdduction
        case .calfRaise: return .calfRaise
        case .tibialisRaise: return .tibialisRaise
        case .spinalExtension: return .hinge
        case .trunkFlexion: return .trunkFlexion
        case .trunkRotation: return .rotation
        case .antiRotation: return .antiRotation
        case .antiExtension: return .antiExtension
        case .loadedCarry: return .carry
        case .conditioning: return .conditioning
        case .mixed: return .grip
        }
    }
}

private extension SeedResistanceProfile {
    var coreResistanceProfile: ResistanceProfile {
        switch self {
        case .lengthenedLoaded: return .lengthenedLoaded
        case .midRangeLoaded, .bellShaped, .ascending, .descending: return .midRangeLoaded
        case .shortenedLoaded: return .shortenedLoaded
        case .constant: return .constant
        case .variable, .unknown: return .variable
        case .accommodating: return .accommodating
        }
    }
}

private extension SeedHardestPosition {
    var coreHardestPosition: HardestPosition {
        switch self {
        case .bottom: return .bottom
        case .lengthened: return .lengthened
        case .midRange, .variable, .unknown: return .mid
        case .shortened: return .shortened
        case .top: return .top
        case .lockout: return .lockout
        }
    }
}

private extension SeedMuscleLengthBias {
    var coreMuscleLengthBias: MuscleLengthBias {
        switch self {
        case .lengthened: return .lengthened
        case .midRange, .unknown: return .neutral
        case .shortened: return .shortened
        case .mixed: return .mixed
        }
    }
}

private extension StrengthCurveMatchSeed {
    var coreStrengthCurve: StrengthCurve {
        switch self {
        case .wellMatched: return .flat
        case .overloadsWeakRange: return .descending
        case .overloadsStrongRange: return .ascending
        case .mismatched: return .unknown
        case .unknown: return .unknown
        }
    }
}

private extension SeedLimitingFactor {
    var coreLimitingFactor: LimitingFactor {
        switch self {
        case .targetMuscle: return .targetMuscle
        case .grip: return .grip
        case .lowerBack, .axialFatigue: return .lowerBack
        case .stability, .balance, .mobility, .setup: return .stability
        case .cardio: return .cardio
        case .skill: return .skill
        case .jointStress: return .jointStress
        case .unknown: return .targetMuscle
        }
    }
}
