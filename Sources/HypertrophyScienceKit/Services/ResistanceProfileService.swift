import Foundation
import PT3Core

public struct ResistanceProfileService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func biomechanics(for exercise: PT3Core.Exercise) -> ExerciseBiomechanics {
        let pattern = exercise.movementPattern
        let compound = isCompound(pattern)
        let machineStable = exercise.equipment.contains(.machine) || exercise.equipment.contains(.smithMachine) || exercise.equipment.contains(.cable)
        let resistance = mapResistanceProfile(exercise.resistanceProfile, strengthCurve: exercise.strengthCurve)
        let hardest = mapHardestPosition(exercise.hardestPosition)
        let lengthPosition = mapMuscleLengthBias(exercise.muscleLengthBias)
        let targetIsolation = compound ? (machineStable ? 6.5 : 5.0) : 8.5

        return ExerciseBiomechanics(
            exerciseId: exercise.id,
            primaryJointActions: jointActions(for: pattern),
            secondaryJointActions: secondaryJointActions(for: pattern),
            loadedJointAngleRange: JointAngleRange(startDegrees: 0, endDegrees: compound ? 110 : 80, notes: pattern.rawValue),
            targetMuscleLengthPosition: lengthPosition,
            hardestPosition: hardest,
            resistanceProfile: resistance,
            strengthCurveMatch: strengthCurveMatch(exercise: exercise),
            externalMomentArmProfile: momentArmProfile(for: resistance),
            cableLineOfPull: cableLineOfPull(for: exercise),
            stabilityDemand: stabilityDemand(exercise: exercise, compound: compound),
            axialLoading: axialLoading(exercise: exercise),
            gripLimitation: gripLimitation(exercise: exercise),
            lowerBackFatigue: lowerBackFatigue(exercise: exercise),
            setupComplexity: setupComplexity(exercise: exercise),
            skillRequirement: skillRequirement(exercise: exercise, compound: compound),
            targetMuscleIsolation: targetIsolation,
            jointStressShoulder: exercise.jointStress.shoulder,
            jointStressElbow: exercise.jointStress.elbow,
            jointStressWrist: exercise.jointStress.wrist,
            jointStressHip: exercise.jointStress.hip,
            jointStressKnee: exercise.jointStress.knee,
            jointStressAnkle: exercise.jointStress.ankle,
            jointStressLumbar: exercise.jointStress.lumbar
        )
    }

    public func stimulusProfiles(for exercise: PT3Core.Exercise, muscleMaps: [ExerciseMuscleMap]) -> [ExerciseStimulusProfile] {
        let compound = isCompound(exercise.movementPattern)
        return muscleMaps.map { map in
            let directness: Double
            switch map.role {
            case .primary:
                directness = compound ? (exercise.equipment.contains(.machine) ? 0.86 : 0.78) : 0.96
            case .secondary:
                directness = compound ? 0.55 : 0.35
            case .stabilizer:
                directness = 0.22
            }

            let localFatigue = Double(exercise.fatigueCost) * localFatigueScale(role: map.role)
            let systemicFatigue = Double(exercise.fatigueCost) * systemicFatigueScale(exercise: exercise, role: map.role)

            return ExerciseStimulusProfile(
                exerciseId: exercise.id,
                muscleId: map.muscleId,
                role: map.role,
                contributionCoefficient: map.contributionScore,
                directnessCoefficient: directness,
                lengthenedStimulusCoefficient: map.lengthenedStimulusScore,
                shortenedStimulusCoefficient: map.shortenedStimulusScore,
                regionalBias: regionalBias(for: map.muscleId),
                fatigueCostLocal: localFatigue,
                fatigueCostSystemic: systemicFatigue,
                limitingFactorRisk: limitingFactorRisk(for: exercise.limitingFactor)
            )
        }
    }

    public func lengthenedStimulusNeed(for summary: MuscleVolumeSummary) -> Bool {
        summary.lengthenedStimulusRatio < max(0.1, summary.target.lengthenedStimulusTargetRatio)
    }

    public func isLengthenedBiased(_ biomechanics: ExerciseBiomechanics) -> Bool {
        biomechanics.targetMuscleLengthPosition == .lengthened || biomechanics.resistanceProfile == .lengthenedLoaded || biomechanics.hardestPosition == .lengthened || biomechanics.hardestPosition == .bottom
    }

    public func profileComplements(current: ExerciseBiomechanics, candidate: ExerciseBiomechanics, needsLengthened: Bool) -> Double {
        var score = 0.0
        if needsLengthened, isLengthenedBiased(candidate) { score += 0.35 }
        if candidate.resistanceProfile != current.resistanceProfile { score += 0.18 }
        if candidate.strengthCurveMatch == .wellMatched { score += 0.12 }
        if candidate.targetMuscleIsolation > current.targetMuscleIsolation { score += 0.12 }
        return score.hsClamped01()
    }

    private func mapResistanceProfile(_ profile: PT3Core.ResistanceProfile, strengthCurve: PT3Core.StrengthCurve) -> ResistanceProfile {
        switch profile {
        case .lengthenedLoaded:
            return .lengthenedLoaded
        case .midRangeLoaded:
            return .midRangeLoaded
        case .shortenedLoaded:
            return .shortenedLoaded
        case .constant:
            return .constant
        case .variable:
            return strengthCurve == .bellShaped ? .bellShaped : .variable
        case .accommodating:
            return .accommodating
        }
    }

    private func mapHardestPosition(_ position: PT3Core.HardestPosition) -> HardestPosition {
        switch position {
        case .lengthened: return .lengthened
        case .mid: return .midRange
        case .shortened: return .shortened
        case .lockout: return .lockout
        case .bottom: return .bottom
        case .top: return .top
        }
    }

    private func mapMuscleLengthBias(_ bias: MuscleLengthBias) -> MuscleLengthPosition {
        switch bias {
        case .lengthened: return .lengthened
        case .neutral: return .midRange
        case .shortened: return .shortened
        case .mixed: return .mixed
        }
    }

    private func strengthCurveMatch(exercise: PT3Core.Exercise) -> StrengthCurveMatch {
        if exercise.equipment.contains(.cable) || exercise.equipment.contains(.machine) { return .wellMatched }
        if exercise.resistanceProfile == .lengthenedLoaded { return .overloadsWeakRange }
        if exercise.resistanceProfile == .shortenedLoaded { return .overloadsStrongRange }
        return .unknown
    }

    private func momentArmProfile(for profile: ResistanceProfile) -> MomentArmProfile {
        switch profile {
        case .lengthenedLoaded: return .largestLengthened
        case .midRangeLoaded, .bellShaped: return .largestMidRange
        case .shortenedLoaded, .ascending: return .largestShortened
        case .constant: return .flat
        case .variable, .accommodating, .descending, .unknown: return .variable
        }
    }

    private func cableLineOfPull(for exercise: PT3Core.Exercise) -> CableLineOfPull? {
        let name = exercise.canonicalName.lowercased()
        guard exercise.equipment.contains(.cable) else { return nil }
        if name.contains("low-to-high") { return .lowToHigh }
        if name.contains("high-to-low") { return .highToLow }
        if name.contains("behind") { return .behindBody }
        if name.contains("cross-body") || name.contains("across") { return .acrossBody }
        if name.contains("pulldown") || name.contains("pushdown") { return .vertical }
        return .horizontal
    }

    private func jointActions(for pattern: MovementPattern) -> [JointAction] {
        switch pattern {
        case .horizontalPush: return [.horizontalShoulderFlexion, .elbowExtension]
        case .verticalPush: return [.shoulderFlexion, .shoulderAbduction, .elbowExtension]
        case .fly: return [.horizontalShoulderAdduction]
        case .verticalPull: return [.shoulderAdduction, .elbowFlexion, .scapularDepression]
        case .horizontalPull: return [.shoulderExtension, .scapularRetraction, .elbowFlexion]
        case .pullover: return [.shoulderExtension]
        case .hinge: return [.hipExtension, .spinalExtension]
        case .squat, .lunge: return [.kneeExtension, .hipExtension]
        case .kneeExtension: return [.kneeExtension]
        case .kneeFlexion: return [.kneeFlexion]
        case .hipThrust: return [.hipExtension]
        case .hipAbduction: return [.hipAbduction]
        case .hipAdduction: return [.hipAdduction]
        case .calfRaise: return [.anklePlantarFlexion]
        case .tibialisRaise: return [.ankleDorsiflexion]
        case .elbowFlexion: return [.elbowFlexion]
        case .elbowExtension: return [.elbowExtension]
        case .trunkFlexion: return [.spinalFlexion]
        case .antiExtension: return [.antiExtension]
        case .antiRotation, .rotation: return [.antiRotation]
        case .carry: return [.loadedCarry]
        case .wristFlexion, .wristExtension, .grip, .conditioning: return []
        }
    }

    private func secondaryJointActions(for pattern: MovementPattern) -> [JointAction] {
        switch pattern {
        case .squat, .lunge: return [.hipExtension]
        case .horizontalPush, .verticalPush: return [.scapularRetraction]
        case .horizontalPull, .verticalPull: return [.scapularDepression]
        default: return []
        }
    }

    private func isCompound(_ pattern: MovementPattern) -> Bool {
        switch pattern {
        case .horizontalPush, .verticalPush, .verticalPull, .horizontalPull, .hinge, .squat, .lunge, .hipThrust, .carry:
            return true
        default:
            return false
        }
    }

    private func stabilityDemand(exercise: PT3Core.Exercise, compound: Bool) -> Double {
        if exercise.equipment.contains(.rings) { return 9 }
        if exercise.equipment.contains(.dumbbell), compound { return 7 }
        if exercise.equipment.contains(.machine) || exercise.equipment.contains(.smithMachine) { return 2.5 }
        return compound ? 5.5 : 2.5
    }

    private func axialLoading(exercise: PT3Core.Exercise) -> Double {
        let name = exercise.canonicalName.lowercased()
        if name.contains("squat") || name.contains("deadlift") || name.contains("good morning") { return 8.5 }
        if name.contains("leg press") || name.contains("hack") || name.contains("pendulum") { return 4 }
        if name.contains("overhead press") || name.contains("barbell row") { return 5 }
        return 1
    }

    private func gripLimitation(exercise: PT3Core.Exercise) -> Double {
        switch exercise.limitingFactor {
        case .grip: return 8
        case .lowerBack, .stability, .cardio, .skill, .jointStress, .targetMuscle: return exercise.movementPattern == .verticalPull || exercise.movementPattern == .horizontalPull ? 4 : 1
        }
    }

    private func lowerBackFatigue(exercise: PT3Core.Exercise) -> Double {
        exercise.limitingFactor == .lowerBack ? 8 : (exercise.movementPattern == .hinge ? 7 : 1)
    }

    private func setupComplexity(exercise: PT3Core.Exercise) -> Double {
        if exercise.equipment.contains(.machine) { return 2 }
        if exercise.equipment.contains(.cable) { return 4 }
        if exercise.equipment.contains(.barbell) { return 5 }
        return 3
    }

    private func skillRequirement(exercise: PT3Core.Exercise, compound: Bool) -> Double {
        if exercise.limitingFactor == .skill { return 8 }
        if exercise.equipment.contains(.rings) { return 8 }
        if exercise.equipment.contains(.machine) || exercise.equipment.contains(.smithMachine) { return 2 }
        return compound ? 5 : 2
    }

    private func regionalBias(for muscleId: MuscleId) -> RegionalBias {
        switch muscleId {
        case MuscleID.upperChest: return .upper
        case MuscleID.lowerPec: return .lower
        case MuscleID.bicepsLongHead, MuscleID.tricepsLongHead: return .longHead
        case MuscleID.bicepsShortHead: return .shortHead
        case MuscleID.vastusMedialis, MuscleID.gastrocMedial: return .medial
        case MuscleID.vastusLateralis, MuscleID.gastrocLateral: return .lateral
        case MuscleID.soleus: return .soleus
        case MuscleID.latsLower, MuscleID.latsUpper: return .lats
        case MuscleID.rhomboids, MuscleID.midTraps, MuscleID.lowerTraps, MuscleID.upperTraps: return .upperBack
        default: return .none
        }
    }

    private func localFatigueScale(role: PT3Core.MuscleRole) -> Double {
        switch role {
        case .primary: return 0.80
        case .secondary: return 0.45
        case .stabilizer: return 0.25
        }
    }

    private func systemicFatigueScale(exercise: PT3Core.Exercise, role: PT3Core.MuscleRole) -> Double {
        let roleScale: Double
        switch role {
        case .primary: roleScale = 0.55
        case .secondary: roleScale = 0.35
        case .stabilizer: roleScale = 0.25
        }
        return roleScale * (exercise.limitingFactor == .lowerBack ? 1.35 : 1)
    }

    private func limitingFactorRisk(for factor: PT3Core.LimitingFactor) -> LimitingFactorRisk {
        switch factor {
        case .targetMuscle: return .targetMuscle
        case .grip: return .grip
        case .lowerBack: return .lowerBack
        case .stability: return .stability
        case .cardio: return .cardio
        case .skill: return .skill
        case .jointStress: return .jointStress
        }
    }
}
