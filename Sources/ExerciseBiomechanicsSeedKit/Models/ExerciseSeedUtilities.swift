import Foundation
import PT3Core

extension Double {
    func seedClamped01() -> Double {
        min(max(self, 0), 1)
    }

    func seedClamped10() -> Double {
        min(max(self, 0), 10)
    }
}

extension String {
    var seedSlug: String {
        lowercased()
            .replacingOccurrences(of: "&", with: " and ")
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }
}

extension Array where Element: Hashable {
    func seedUniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}

extension SeedMuscleGroup {
    init(core: MuscleGroup, muscleId: String) {
        switch muscleId {
        case MuscleID.upperTraps, MuscleID.midTraps, MuscleID.lowerTraps:
            self = .traps
        case MuscleID.spinalErectors:
            self = .spinalErectors
        default:
            switch core {
            case .chest: self = .chest
            case .back: self = .back
            case .shoulders: self = .shoulders
            case .biceps: self = .biceps
            case .triceps: self = .triceps
            case .forearms: self = .forearms
            case .quads: self = .quads
            case .hamstrings: self = .hamstrings
            case .glutes: self = .glutes
            case .calves: self = .calves
            case .adductors: self = .adductors
            case .abductors: self = .abductors
            case .abs: self = .abs
            case .neck: self = .neck
            case .conditioning: self = .conditioning
            }
        }
    }
}

extension MuscleRegion {
    static func infer(from muscleId: String) -> MuscleRegion {
        switch muscleId {
        case MuscleID.upperChest, MuscleID.latsUpper, MuscleID.upperTraps:
            return .upper
        case MuscleID.midPec, MuscleID.midTraps:
            return .mid
        case MuscleID.lowerPec, MuscleID.latsLower, MuscleID.lowerTraps:
            return .lower
        case MuscleID.tricepsLongHead, MuscleID.bicepsLongHead:
            return .longHead
        case MuscleID.bicepsShortHead:
            return .shortHead
        case MuscleID.tricepsLateralHead, MuscleID.vastusLateralis, MuscleID.gluteMed, MuscleID.gluteMin:
            return .lateral
        case MuscleID.tricepsMedialHead, MuscleID.vastusMedialis:
            return .medial
        case MuscleID.rectusFemoris:
            return .rectusFemoris
        case MuscleID.vastusIntermedius:
            return .vastusIntermedius
        case MuscleID.bicepsFemoris:
            return .bicepsFemoris
        case MuscleID.semitendinosus:
            return .semitendinosus
        case MuscleID.semimembranosus:
            return .semimembranosus
        case MuscleID.gastrocMedial:
            return .gastrocnemiusMedial
        case MuscleID.gastrocLateral:
            return .gastrocnemiusLateral
        case MuscleID.soleus:
            return .soleus
        case MuscleID.anteriorDelt:
            return .anterior
        case MuscleID.posteriorDelt:
            return .posterior
        case MuscleID.lateralDelt, MuscleID.brachioradialis:
            return .lateral
        case MuscleID.transverseAbdominis:
            return .transverse
        case MuscleID.obliques:
            return .obliques
        case MuscleID.grip:
            return .grip
        default:
            if muscleId.contains("conditioning") { return .fullBody }
            return .unknown
        }
    }
}

extension SeedEquipment {
    init(core: Equipment) {
        switch core {
        case .barbell: self = .barbell
        case .dumbbell: self = .dumbbell
        case .ezBar: self = .ezBar
        case .cable: self = .cable
        case .machine: self = .machine
        case .smithMachine: self = .smithMachine
        case .bodyweight: self = .bodyweight
        case .plateLoaded: self = .plateLoadedMachine
        case .landmine: self = .landmine
        case .rings: self = .rings
        case .kettlebell: self = .kettlebell
        case .cardioMachine: self = .cardioMachine
        case .sled: self = .sled
        case .bands: self = .bands
        case .other: self = .other
        }
    }
}

extension SeedMovementPattern {
    init(core: MovementPattern) {
        switch core {
        case .horizontalPush: self = .horizontalPress
        case .verticalPush: self = .verticalPress
        case .fly: self = .chestFly
        case .verticalPull: self = .verticalPull
        case .horizontalPull: self = .horizontalPull
        case .pullover: self = .pullover
        case .hinge: self = .hinge
        case .squat: self = .squat
        case .lunge: self = .lunge
        case .kneeExtension: self = .kneeExtension
        case .kneeFlexion: self = .kneeFlexion
        case .hipThrust: self = .hipThrust
        case .hipAbduction: self = .hipAbduction
        case .hipAdduction: self = .hipAdduction
        case .calfRaise: self = .calfRaise
        case .tibialisRaise: self = .tibialisRaise
        case .elbowFlexion: self = .elbowFlexion
        case .elbowExtension: self = .elbowExtension
        case .wristFlexion, .wristExtension, .grip: self = .mixed
        case .trunkFlexion: self = .trunkFlexion
        case .antiExtension: self = .antiExtension
        case .antiRotation: self = .antiRotation
        case .rotation: self = .trunkRotation
        case .carry: self = .loadedCarry
        case .conditioning: self = .conditioning
        }
    }
}

extension SeedResistanceProfile {
    init(core: ResistanceProfile) {
        switch core {
        case .lengthenedLoaded: self = .lengthenedLoaded
        case .midRangeLoaded: self = .midRangeLoaded
        case .shortenedLoaded: self = .shortenedLoaded
        case .constant: self = .constant
        case .variable: self = .variable
        case .accommodating: self = .accommodating
        }
    }
}

extension SeedHardestPosition {
    init(core: HardestPosition) {
        switch core {
        case .lengthened: self = .lengthened
        case .mid: self = .midRange
        case .shortened: self = .shortened
        case .lockout: self = .lockout
        case .bottom: self = .bottom
        case .top: self = .top
        }
    }
}

extension SeedMuscleLengthBias {
    init(core: MuscleLengthBias) {
        switch core {
        case .lengthened: self = .lengthened
        case .neutral: self = .midRange
        case .shortened: self = .shortened
        case .mixed: self = .mixed
        }
    }
}

extension SeedLimitingFactor {
    init(core: LimitingFactor) {
        switch core {
        case .targetMuscle: self = .targetMuscle
        case .grip: self = .grip
        case .lowerBack: self = .lowerBack
        case .stability: self = .stability
        case .cardio: self = .cardio
        case .skill: self = .skill
        case .jointStress: self = .jointStress
        }
    }
}
