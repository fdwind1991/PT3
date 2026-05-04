import Foundation

public struct ProfileLearningContext: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var trainingNormSex: TrainingNormSex
    public var ageBand: AgeBand
    public var bodyMassKg: Double?
    public var heightCm: Double?
    public var trainingExperience: TrainingExperience
    public var strengthLevelByMovement: [MovementPattern: StrengthLevel]
    public var bodyMassRelativeStrengthByMovement: [MovementPattern: Double]
    public var upperLowerStrengthBalance: UpperLowerStrengthBalance
    public var profileCompletenessScore: Double
    public var profileConfidence: Double
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        trainingNormSex: TrainingNormSex = .unspecified,
        ageBand: AgeBand = .unknown,
        bodyMassKg: Double? = nil,
        heightCm: Double? = nil,
        trainingExperience: TrainingExperience = .unknown,
        strengthLevelByMovement: [MovementPattern: StrengthLevel] = [:],
        bodyMassRelativeStrengthByMovement: [MovementPattern: Double] = [:],
        upperLowerStrengthBalance: UpperLowerStrengthBalance = UpperLowerStrengthBalance(),
        profileCompletenessScore: Double = 0,
        profileConfidence: Double = 0,
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.trainingNormSex = trainingNormSex
        self.ageBand = ageBand
        self.bodyMassKg = bodyMassKg.map { max(0, $0) }
        self.heightCm = heightCm.map { max(0, $0) }
        self.trainingExperience = trainingExperience
        self.strengthLevelByMovement = strengthLevelByMovement
        self.bodyMassRelativeStrengthByMovement = bodyMassRelativeStrengthByMovement
        self.upperLowerStrengthBalance = upperLowerStrengthBalance
        self.profileCompletenessScore = profileCompletenessScore.pt3Clamped(to: 0...100)
        self.profileConfidence = profileConfidence.pt3Clamped01()
        self.lastUpdated = lastUpdated
    }
}

public struct AdaptiveProfileContext: Codable, Equatable, Sendable {
    public var userId: EntityID
    public var strengthLevelByMovement: [MovementPattern: StrengthLevel]
    public var upperLowerStrengthBalance: UpperLowerStrengthBalance
    public var bodyMassRelativeStrengthByMovement: [MovementPattern: Double]
    public var profileCompletenessScore: Double
    public var trainingNormSex: TrainingNormSex
    public var bodyMassKg: Double?
    public var bodyMassTrend: Double?
    public var confidence: Double
    public var lastUpdated: Date

    public init(
        userId: EntityID,
        strengthLevelByMovement: [MovementPattern: StrengthLevel] = [:],
        upperLowerStrengthBalance: UpperLowerStrengthBalance = UpperLowerStrengthBalance(),
        bodyMassRelativeStrengthByMovement: [MovementPattern: Double] = [:],
        profileCompletenessScore: Double = 0,
        trainingNormSex: TrainingNormSex = .unspecified,
        bodyMassKg: Double? = nil,
        bodyMassTrend: Double? = nil,
        confidence: Double = 0,
        lastUpdated: Date = Date()
    ) {
        self.userId = userId
        self.strengthLevelByMovement = strengthLevelByMovement
        self.upperLowerStrengthBalance = upperLowerStrengthBalance
        self.bodyMassRelativeStrengthByMovement = bodyMassRelativeStrengthByMovement
        self.profileCompletenessScore = profileCompletenessScore.pt3Clamped(to: 0...100)
        self.trainingNormSex = trainingNormSex
        self.bodyMassKg = bodyMassKg.map { max(0, $0) }
        self.bodyMassTrend = bodyMassTrend
        self.confidence = confidence.pt3Clamped01()
        self.lastUpdated = lastUpdated
    }
}

public struct ProfileContextBuilder: Sendable {
    public init() {}

    public func makeLearningContext(
        profile: UserProfile,
        movementProfiles: [MovementPattern: MovementStrengthProfile],
        balance: UpperLowerStrengthBalance,
        completeness: ProfileCompleteness
    ) -> ProfileLearningContext {
        ProfileLearningContext(
            userId: profile.id,
            trainingNormSex: profile.trainingNormSex,
            ageBand: profile.ageBand ?? .unknown,
            bodyMassKg: profile.currentBodyMassKg ?? profile.bodyweightKg,
            heightCm: profile.heightCm,
            trainingExperience: profile.trainingExperience,
            strengthLevelByMovement: movementProfiles.mapValues(\.strengthLevel),
            bodyMassRelativeStrengthByMovement: movementProfiles.compactMapValues(\.bodyMassRelativeStrength),
            upperLowerStrengthBalance: balance,
            profileCompletenessScore: completeness.score,
            profileConfidence: min(completeness.score / 100, balance.confidence + 0.2).pt3Clamped01(),
            lastUpdated: profile.updatedAt
        )
    }

    public func makeAdaptiveContext(from learningContext: ProfileLearningContext, bodyMassTrend: Double? = nil) -> AdaptiveProfileContext {
        AdaptiveProfileContext(
            userId: learningContext.userId,
            strengthLevelByMovement: learningContext.strengthLevelByMovement,
            upperLowerStrengthBalance: learningContext.upperLowerStrengthBalance,
            bodyMassRelativeStrengthByMovement: learningContext.bodyMassRelativeStrengthByMovement,
            profileCompletenessScore: learningContext.profileCompletenessScore,
            trainingNormSex: learningContext.trainingNormSex,
            bodyMassKg: learningContext.bodyMassKg,
            bodyMassTrend: bodyMassTrend,
            confidence: learningContext.profileConfidence,
            lastUpdated: learningContext.lastUpdated
        )
    }
}
