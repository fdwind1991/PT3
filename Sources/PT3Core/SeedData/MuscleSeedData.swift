import Foundation

public enum MuscleID {
    public static let upperChest = "upper-chest-clavicular-pec"
    public static let midPec = "mid-pec"
    public static let lowerPec = "lower-pec-sternal"

    public static let latsUpper = "lats-upper"
    public static let latsLower = "lats-lower"
    public static let teresMajor = "teres-major"
    public static let rhomboids = "rhomboids"
    public static let midTraps = "mid-traps"
    public static let lowerTraps = "lower-traps"
    public static let upperTraps = "upper-traps"
    public static let spinalErectors = "spinal-erectors"

    public static let anteriorDelt = "anterior-delt"
    public static let lateralDelt = "lateral-delt"
    public static let posteriorDelt = "posterior-delt"

    public static let bicepsShortHead = "biceps-short-head"
    public static let bicepsLongHead = "biceps-long-head"
    public static let brachialis = "brachialis"
    public static let brachioradialis = "brachioradialis"

    public static let tricepsLongHead = "triceps-long-head"
    public static let tricepsLateralHead = "triceps-lateral-head"
    public static let tricepsMedialHead = "triceps-medial-head"

    public static let wristFlexors = "wrist-flexors"
    public static let wristExtensors = "wrist-extensors"
    public static let grip = "grip"

    public static let rectusFemoris = "rectus-femoris"
    public static let vastusLateralis = "vastus-lateralis"
    public static let vastusMedialis = "vastus-medialis"
    public static let vastusIntermedius = "vastus-intermedius"

    public static let bicepsFemoris = "biceps-femoris"
    public static let semitendinosus = "semitendinosus"
    public static let semimembranosus = "semimembranosus"

    public static let gluteMax = "glute-max"
    public static let gluteMed = "glute-med"
    public static let gluteMin = "glute-min"

    public static let gastrocMedial = "gastrocnemius-medial"
    public static let gastrocLateral = "gastrocnemius-lateral"
    public static let soleus = "soleus"
    public static let tibialisAnterior = "tibialis-anterior"

    public static let adductors = "adductors"
    public static let abductors = "abductors"

    public static let rectusAbdominis = "rectus-abdominis"
    public static let transverseAbdominis = "transverse-abdominis"
    public static let obliques = "obliques"
    public static let neck = "neck"
}

public enum MuscleSeedData {
    public static let muscles: [Muscle] = [
        Muscle(id: MuscleID.upperChest, name: "Upper chest / clavicular pec", group: .chest, region: "upper chest"),
        Muscle(id: MuscleID.midPec, name: "Mid pec", group: .chest, region: "mid chest"),
        Muscle(id: MuscleID.lowerPec, name: "Lower pec / sternal pec", group: .chest, region: "lower chest"),

        Muscle(id: MuscleID.latsUpper, name: "Upper lats", group: .back, region: "upper lats"),
        Muscle(id: MuscleID.latsLower, name: "Lower lats", group: .back, region: "lower lats"),
        Muscle(id: MuscleID.teresMajor, name: "Teres major", group: .back, region: "upper back"),
        Muscle(id: MuscleID.rhomboids, name: "Rhomboids", group: .back, region: "mid back"),
        Muscle(id: MuscleID.midTraps, name: "Mid traps", group: .back, region: "mid back"),
        Muscle(id: MuscleID.lowerTraps, name: "Lower traps", group: .back, region: "lower traps"),
        Muscle(id: MuscleID.upperTraps, name: "Upper traps", group: .back, region: "upper traps"),
        Muscle(id: MuscleID.spinalErectors, name: "Spinal erectors", group: .back, region: "lower back"),

        Muscle(id: MuscleID.anteriorDelt, name: "Anterior delt", group: .shoulders, region: "front shoulder"),
        Muscle(id: MuscleID.lateralDelt, name: "Lateral delt", group: .shoulders, region: "side shoulder"),
        Muscle(id: MuscleID.posteriorDelt, name: "Posterior delt", group: .shoulders, region: "rear shoulder"),

        Muscle(id: MuscleID.bicepsShortHead, name: "Biceps short head", group: .biceps, region: "inner biceps"),
        Muscle(id: MuscleID.bicepsLongHead, name: "Biceps long head", group: .biceps, region: "outer biceps"),
        Muscle(id: MuscleID.brachialis, name: "Brachialis", group: .biceps, region: "upper arm"),
        Muscle(id: MuscleID.brachioradialis, name: "Brachioradialis", group: .biceps, region: "forearm"),

        Muscle(id: MuscleID.tricepsLongHead, name: "Triceps long head", group: .triceps, region: "posterior upper arm"),
        Muscle(id: MuscleID.tricepsLateralHead, name: "Triceps lateral head", group: .triceps, region: "outer triceps"),
        Muscle(id: MuscleID.tricepsMedialHead, name: "Triceps medial head", group: .triceps, region: "deep triceps"),

        Muscle(id: MuscleID.wristFlexors, name: "Wrist flexors", group: .forearms, region: "forearm flexors"),
        Muscle(id: MuscleID.wristExtensors, name: "Wrist extensors", group: .forearms, region: "forearm extensors"),
        Muscle(id: MuscleID.grip, name: "Grip", group: .forearms, region: "hand and grip"),

        Muscle(id: MuscleID.rectusFemoris, name: "Rectus femoris", group: .quads, region: "front thigh"),
        Muscle(id: MuscleID.vastusLateralis, name: "Vastus lateralis", group: .quads, region: "outer quad"),
        Muscle(id: MuscleID.vastusMedialis, name: "Vastus medialis", group: .quads, region: "inner quad"),
        Muscle(id: MuscleID.vastusIntermedius, name: "Vastus intermedius", group: .quads, region: "deep quad"),

        Muscle(id: MuscleID.bicepsFemoris, name: "Biceps femoris", group: .hamstrings, region: "lateral hamstring"),
        Muscle(id: MuscleID.semitendinosus, name: "Semitendinosus", group: .hamstrings, region: "medial hamstring"),
        Muscle(id: MuscleID.semimembranosus, name: "Semimembranosus", group: .hamstrings, region: "medial hamstring"),

        Muscle(id: MuscleID.gluteMax, name: "Glute max", group: .glutes, region: "posterior hip"),
        Muscle(id: MuscleID.gluteMed, name: "Glute med", group: .glutes, region: "lateral hip"),
        Muscle(id: MuscleID.gluteMin, name: "Glute min", group: .glutes, region: "deep lateral hip"),

        Muscle(id: MuscleID.gastrocMedial, name: "Gastrocnemius medial", group: .calves, region: "medial calf"),
        Muscle(id: MuscleID.gastrocLateral, name: "Gastrocnemius lateral", group: .calves, region: "lateral calf"),
        Muscle(id: MuscleID.soleus, name: "Soleus", group: .calves, region: "deep calf"),
        Muscle(id: MuscleID.tibialisAnterior, name: "Tibialis anterior", group: .calves, region: "shin"),

        Muscle(id: MuscleID.adductors, name: "Adductors", group: .adductors, region: "inner thigh"),
        Muscle(id: MuscleID.abductors, name: "Abductors", group: .abductors, region: "outer hip"),

        Muscle(id: MuscleID.rectusAbdominis, name: "Rectus abdominis", group: .abs, region: "front core"),
        Muscle(id: MuscleID.transverseAbdominis, name: "Transverse abdominis", group: .abs, region: "deep core"),
        Muscle(id: MuscleID.obliques, name: "Obliques", group: .abs, region: "side core"),
        Muscle(id: MuscleID.neck, name: "Neck", group: .neck, region: "neck")
    ]

    public static var byID: [EntityID: Muscle] {
        Dictionary(uniqueKeysWithValues: muscles.map { ($0.id, $0) })
    }
}
