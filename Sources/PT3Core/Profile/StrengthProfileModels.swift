import Foundation

public struct StrengthBaselineMovementOption: Identifiable, Codable, Equatable, Sendable {
    public var id: MovementPattern { movementPattern }
    public var movementPattern: MovementPattern
    public var defaultLiftName: String
    public var displayName: String
    public var category: UpperLowerCategory
    public var requiredForBalanceConfidence: Bool

    public init(
        movementPattern: MovementPattern,
        defaultLiftName: String,
        displayName: String,
        category: UpperLowerCategory,
        requiredForBalanceConfidence: Bool = false
    ) {
        self.movementPattern = movementPattern
        self.defaultLiftName = defaultLiftName
        self.displayName = displayName
        self.category = category
        self.requiredForBalanceConfidence = requiredForBalanceConfidence
    }

    public static let profileSetupDefaults: [StrengthBaselineMovementOption] = [
        StrengthBaselineMovementOption(movementPattern: .horizontalPush, defaultLiftName: "Bench Press", displayName: "Horizontal press", category: .upper, requiredForBalanceConfidence: true),
        StrengthBaselineMovementOption(movementPattern: .verticalPush, defaultLiftName: "Overhead Press", displayName: "Vertical press", category: .upper),
        StrengthBaselineMovementOption(movementPattern: .verticalPull, defaultLiftName: "Lat Pulldown", displayName: "Vertical pull", category: .upper, requiredForBalanceConfidence: true),
        StrengthBaselineMovementOption(movementPattern: .horizontalPull, defaultLiftName: "Row variation", displayName: "Horizontal pull", category: .upper, requiredForBalanceConfidence: true),
        StrengthBaselineMovementOption(movementPattern: .squat, defaultLiftName: "Hack Squat", displayName: "Squat pattern", category: .lower, requiredForBalanceConfidence: true),
        StrengthBaselineMovementOption(movementPattern: .hinge, defaultLiftName: "Romanian Deadlift", displayName: "Hip hinge", category: .lower, requiredForBalanceConfidence: true),
        StrengthBaselineMovementOption(movementPattern: .hipThrust, defaultLiftName: "Hip Thrust", displayName: "Hip thrust", category: .lower),
        StrengthBaselineMovementOption(movementPattern: .kneeFlexion, defaultLiftName: "Leg Curl", displayName: "Knee flexion", category: .lower),
        StrengthBaselineMovementOption(movementPattern: .kneeExtension, defaultLiftName: "Leg Extension", displayName: "Knee extension", category: .lower),
        StrengthBaselineMovementOption(movementPattern: .calfRaise, defaultLiftName: "Calf Raise", displayName: "Calf raise", category: .lower)
    ]
}
