import Foundation

public enum SeedMuscleGroup: String, Codable, CaseIterable, Sendable {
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
    case traps
    case spinalErectors
    case neck
    case fullBody
    case conditioning
}

public enum MuscleRegion: String, Codable, CaseIterable, Sendable {
    case upper
    case mid
    case lower
    case medial
    case lateral
    case longHead
    case shortHead
    case clavicular
    case sternal
    case costal
    case rectusFemoris
    case vastusLateralis
    case vastusMedialis
    case vastusIntermedius
    case bicepsFemoris
    case semitendinosus
    case semimembranosus
    case gastrocnemiusMedial
    case gastrocnemiusLateral
    case soleus
    case anterior
    case posterior
    case transverse
    case obliques
    case grip
    case fullBody
    case unknown
}

public enum SeedEquipment: String, Codable, CaseIterable, Sendable, Hashable {
    case barbell
    case dumbbell
    case kettlebell
    case cable
    case machine
    case smithMachine
    case plateLoadedMachine
    case bodyweight
    case assistedMachine
    case bands
    case landmine
    case rings
    case trapBar
    case ezBar
    case safetyBar
    case swissBall
    case bench
    case sled
    case cardioMachine
    case other
}

public enum SeedMovementPattern: String, Codable, CaseIterable, Sendable {
    case horizontalPress
    case verticalPress
    case chestFly
    case horizontalPull
    case verticalPull
    case pullover
    case shoulderAbduction
    case shoulderFlexion
    case shoulderExtension
    case elbowFlexion
    case elbowExtension
    case squat
    case lunge
    case hinge
    case hipThrust
    case kneeFlexion
    case kneeExtension
    case hipAbduction
    case hipAdduction
    case calfRaise
    case tibialisRaise
    case spinalExtension
    case trunkFlexion
    case trunkRotation
    case antiRotation
    case antiExtension
    case loadedCarry
    case conditioning
    case mixed
}

public enum SeedJointAction: String, Codable, CaseIterable, Sendable {
    case shoulderHorizontalAdduction
    case shoulderFlexion
    case shoulderExtension
    case shoulderAbduction
    case shoulderExternalRotation
    case shoulderInternalRotation
    case scapularRetraction
    case scapularProtraction
    case scapularDepression
    case scapularElevation
    case elbowFlexion
    case elbowExtension
    case wristFlexion
    case wristExtension
    case hipExtension
    case hipFlexion
    case hipAbduction
    case hipAdduction
    case kneeExtension
    case kneeFlexion
    case anklePlantarflexion
    case ankleDorsiflexion
    case spinalExtension
    case spinalFlexion
    case trunkRotation
    case antiRotation
    case antiExtension
}

public enum SeedResistanceProfile: String, Codable, CaseIterable, Sendable {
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

public enum SeedHardestPosition: String, Codable, CaseIterable, Sendable {
    case bottom
    case lengthened
    case midRange
    case shortened
    case top
    case lockout
    case variable
    case unknown
}

public enum SeedMuscleLengthBias: String, Codable, CaseIterable, Sendable {
    case lengthened
    case midRange
    case shortened
    case mixed
    case unknown
}

public enum SeedLimitingFactor: String, Codable, CaseIterable, Sendable {
    case targetMuscle
    case grip
    case lowerBack
    case axialFatigue
    case stability
    case cardio
    case skill
    case jointStress
    case balance
    case mobility
    case setup
    case unknown
}

public enum ExerciseClass: String, Codable, CaseIterable, Sendable {
    case compound
    case isolation
    case accessory
    case corrective
    case loadedCarry
    case conditioning
}

public enum ChainType: String, Codable, CaseIterable, Sendable {
    case openChain
    case closedChain
    case mixed
}

public enum PlaneOfMotion: String, Codable, CaseIterable, Sendable {
    case sagittal
    case frontal
    case transverse
    case mixed
}

public enum ExerciseFamily: String, Codable, CaseIterable, Sendable {
    case push
    case pull
    case squat
    case hinge
    case carry
    case core
    case conditioning
    case mixed
}

public enum ProgressionSuitability: String, Codable, CaseIterable, Sendable {
    case excellent
    case good
    case moderate
    case poor
}

public enum SessionPlacementPreference: String, Codable, CaseIterable, Sendable {
    case earlyOnly
    case earlyPreferred
    case anywhere
    case lateAcceptable
    case finisherOnly
}

public enum ExerciseSeedEvidenceGrade: String, Codable, CaseIterable, Sendable {
    case strongMetaAnalysis
    case moderateMetaAnalysis
    case emergingHumanEvidence
    case biomechanicsModel
    case expertHeuristic
    case insufficientEvidence
}

public enum EvidenceTag: String, Codable, CaseIterable, Sendable {
    case hypertrophyLiterature
    case resistanceTrainingMetaAnalysis
    case longMuscleLengthEvidence
    case biomechanicsModel
    case anatomyModel
    case coachingConsensus
    case machineSpecificUnknown
    case userPersonalizationNeeded
}
