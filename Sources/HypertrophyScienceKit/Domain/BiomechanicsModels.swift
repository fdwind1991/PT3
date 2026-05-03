import Foundation
import PT3Core

public enum JointAction: String, Codable, CaseIterable, Sendable {
    case horizontalShoulderFlexion
    case horizontalShoulderAdduction
    case shoulderFlexion
    case shoulderExtension
    case shoulderAbduction
    case shoulderAdduction
    case scapularRetraction
    case scapularDepression
    case scapularElevation
    case elbowFlexion
    case elbowExtension
    case hipFlexion
    case hipExtension
    case hipAbduction
    case hipAdduction
    case kneeExtension
    case kneeFlexion
    case anklePlantarFlexion
    case ankleDorsiflexion
    case spinalExtension
    case spinalFlexion
    case antiExtension
    case antiRotation
    case loadedCarry
}

public struct JointAngleRange: Codable, Equatable, Sendable {
    public var startDegrees: Double
    public var endDegrees: Double
    public var notes: String

    public init(startDegrees: Double, endDegrees: Double, notes: String = "") {
        self.startDegrees = startDegrees
        self.endDegrees = endDegrees
        self.notes = notes
    }
}

public enum MuscleLengthPosition: String, Codable, CaseIterable, Sendable {
    case lengthened
    case midRange
    case shortened
    case mixed
    case unknown
}

public enum HardestPosition: String, Codable, CaseIterable, Sendable {
    case bottom
    case lengthened
    case midRange
    case shortened
    case top
    case lockout
    case variable
    case unknown
}

public enum ResistanceProfile: String, Codable, CaseIterable, Sendable {
    case lengthenedLoaded
    case midRangeLoaded
    case shortenedLoaded
    case constant
    case ascending
    case descending
    case bellShaped
    case accommodating
    case variable
    case unknown
}

public enum StrengthCurveMatch: String, Codable, CaseIterable, Sendable {
    case wellMatched
    case overloadsWeakRange
    case overloadsStrongRange
    case mismatched
    case unknown
}

public enum MomentArmProfile: String, Codable, CaseIterable, Sendable {
    case largestLengthened
    case largestMidRange
    case largestShortened
    case flat
    case variable
    case unknown
}

public enum CableLineOfPull: String, Codable, CaseIterable, Sendable {
    case lowToHigh
    case highToLow
    case horizontal
    case vertical
    case behindBody
    case acrossBody
    case unknown
}

public struct ExerciseBiomechanics: Identifiable, Codable, Equatable, Sendable {
    public var id: String { exerciseId }
    public var exerciseId: EntityID
    public var primaryJointActions: [JointAction]
    public var secondaryJointActions: [JointAction]
    public var loadedJointAngleRange: JointAngleRange
    public var targetMuscleLengthPosition: MuscleLengthPosition
    public var hardestPosition: HardestPosition
    public var resistanceProfile: ResistanceProfile
    public var strengthCurveMatch: StrengthCurveMatch
    public var externalMomentArmProfile: MomentArmProfile
    public var cableLineOfPull: CableLineOfPull?
    public var stabilityDemand: Double
    public var axialLoading: Double
    public var gripLimitation: Double
    public var lowerBackFatigue: Double
    public var setupComplexity: Double
    public var skillRequirement: Double
    public var targetMuscleIsolation: Double
    public var jointStressShoulder: Double
    public var jointStressElbow: Double
    public var jointStressWrist: Double
    public var jointStressHip: Double
    public var jointStressKnee: Double
    public var jointStressAnkle: Double
    public var jointStressLumbar: Double

    public init(
        exerciseId: EntityID,
        primaryJointActions: [JointAction],
        secondaryJointActions: [JointAction] = [],
        loadedJointAngleRange: JointAngleRange = JointAngleRange(startDegrees: 0, endDegrees: 0),
        targetMuscleLengthPosition: MuscleLengthPosition,
        hardestPosition: HardestPosition,
        resistanceProfile: ResistanceProfile,
        strengthCurveMatch: StrengthCurveMatch,
        externalMomentArmProfile: MomentArmProfile,
        cableLineOfPull: CableLineOfPull? = nil,
        stabilityDemand: Double,
        axialLoading: Double,
        gripLimitation: Double,
        lowerBackFatigue: Double,
        setupComplexity: Double,
        skillRequirement: Double,
        targetMuscleIsolation: Double,
        jointStressShoulder: Double,
        jointStressElbow: Double,
        jointStressWrist: Double,
        jointStressHip: Double,
        jointStressKnee: Double,
        jointStressAnkle: Double,
        jointStressLumbar: Double
    ) {
        self.exerciseId = exerciseId
        self.primaryJointActions = primaryJointActions
        self.secondaryJointActions = secondaryJointActions
        self.loadedJointAngleRange = loadedJointAngleRange
        self.targetMuscleLengthPosition = targetMuscleLengthPosition
        self.hardestPosition = hardestPosition
        self.resistanceProfile = resistanceProfile
        self.strengthCurveMatch = strengthCurveMatch
        self.externalMomentArmProfile = externalMomentArmProfile
        self.cableLineOfPull = cableLineOfPull
        self.stabilityDemand = stabilityDemand.hsClamped(to: 0...10)
        self.axialLoading = axialLoading.hsClamped(to: 0...10)
        self.gripLimitation = gripLimitation.hsClamped(to: 0...10)
        self.lowerBackFatigue = lowerBackFatigue.hsClamped(to: 0...10)
        self.setupComplexity = setupComplexity.hsClamped(to: 0...10)
        self.skillRequirement = skillRequirement.hsClamped(to: 0...10)
        self.targetMuscleIsolation = targetMuscleIsolation.hsClamped(to: 0...10)
        self.jointStressShoulder = jointStressShoulder.hsClamped(to: 0...10)
        self.jointStressElbow = jointStressElbow.hsClamped(to: 0...10)
        self.jointStressWrist = jointStressWrist.hsClamped(to: 0...10)
        self.jointStressHip = jointStressHip.hsClamped(to: 0...10)
        self.jointStressKnee = jointStressKnee.hsClamped(to: 0...10)
        self.jointStressAnkle = jointStressAnkle.hsClamped(to: 0...10)
        self.jointStressLumbar = jointStressLumbar.hsClamped(to: 0...10)
    }

    public var maxJointStress: Double {
        [
            jointStressShoulder,
            jointStressElbow,
            jointStressWrist,
            jointStressHip,
            jointStressKnee,
            jointStressAnkle,
            jointStressLumbar
        ].max() ?? 0
    }
}
