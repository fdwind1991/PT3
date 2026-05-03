import Foundation

public enum APIEndpoint: Equatable, Sendable {
    case exercises
    case currentProgram
    case workoutSessions
    case workoutSession(id: EntityID)
    case sets
    case muscleAnalytics
    case recommendations
    case acceptRecommendation(id: EntityID)
    case dismissRecommendation(id: EntityID)
    case recovery
    case syncBatch

    public var method: String {
        switch self {
        case .exercises, .currentProgram, .muscleAnalytics, .recommendations, .recovery:
            "GET"
        case .workoutSession:
            "PATCH"
        case .workoutSessions, .sets, .acceptRecommendation, .dismissRecommendation, .syncBatch:
            "POST"
        }
    }

    public var path: String {
        switch self {
        case .exercises:
            "/exercises"
        case .currentProgram:
            "/programs/current"
        case .workoutSessions:
            "/workout-sessions"
        case .workoutSession(let id):
            "/workout-sessions/\(id)"
        case .sets:
            "/sets"
        case .muscleAnalytics:
            "/analytics/muscles"
        case .recommendations:
            "/recommendations"
        case .acceptRecommendation(let id):
            "/recommendations/\(id)/accept"
        case .dismissRecommendation(let id):
            "/recommendations/\(id)/dismiss"
        case .recovery:
            "/recovery"
        case .syncBatch:
            "/sync/batch"
        }
    }
}

public struct WorkoutSessionDTO: Codable, Equatable, Sendable {
    public var session: WorkoutSession

    public init(session: WorkoutSession) {
        self.session = session
    }
}

public struct RecommendationDecisionDTO: Codable, Equatable, Sendable {
    public var recommendationId: EntityID
    public var acceptedAt: Date?
    public var dismissedAt: Date?

    public init(recommendationId: EntityID, acceptedAt: Date? = nil, dismissedAt: Date? = nil) {
        self.recommendationId = recommendationId
        self.acceptedAt = acceptedAt
        self.dismissedAt = dismissedAt
    }
}
