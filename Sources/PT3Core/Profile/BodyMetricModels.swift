import Foundation

public enum BodyMetricFieldKey: String, Codable, CaseIterable, Sendable {
    case bodyMassKg
    case heightCm
    case bodyFatPercentage
    case leanBodyMassKg
    case birthYear
    case biologicalSexForTraining
}

public struct BodyMetricReviewField: Identifiable, Codable, Equatable, Sendable {
    public var id: BodyMetricFieldKey { key }
    public var key: BodyMetricFieldKey
    public var displayName: String
    public var source: ProfileDataSource
    public var confidence: Double
    public var userConfirmed: Bool

    public init(
        key: BodyMetricFieldKey,
        displayName: String,
        source: ProfileDataSource,
        confidence: Double,
        userConfirmed: Bool = false
    ) {
        self.key = key
        self.displayName = displayName
        self.source = source
        self.confidence = confidence.pt3Clamped01()
        self.userConfirmed = userConfirmed
    }
}

public enum HealthKitProfilePermissionStatus: String, Codable, Equatable, Sendable {
    case unavailable
    case notDetermined
    case authorized
    case denied
}

public struct HealthKitProfilePermissionRequest: Codable, Equatable, Sendable {
    public var requestBiologicalSex: Bool
    public var requestDateOfBirth: Bool
    public var requestHeight: Bool
    public var requestBodyMass: Bool
    public var requestLeanBodyMass: Bool
    public var requestBodyFatPercentage: Bool

    public init(
        requestBiologicalSex: Bool = true,
        requestDateOfBirth: Bool = true,
        requestHeight: Bool = true,
        requestBodyMass: Bool = true,
        requestLeanBodyMass: Bool = true,
        requestBodyFatPercentage: Bool = true
    ) {
        self.requestBiologicalSex = requestBiologicalSex
        self.requestDateOfBirth = requestDateOfBirth
        self.requestHeight = requestHeight
        self.requestBodyMass = requestBodyMass
        self.requestLeanBodyMass = requestLeanBodyMass
        self.requestBodyFatPercentage = requestBodyFatPercentage
    }
}

public enum HealthKitProfileImportError: Error, Equatable, Sendable {
    case healthDataUnavailable
}

public protocol HealthKitProfileImporting: Sendable {
    func requestProfileReadAuthorization(_ request: HealthKitProfilePermissionRequest) async throws -> HealthKitProfilePermissionStatus
    func fetchBiologicalSex() async throws -> BiologicalSexForTraining
    func fetchDateOfBirth() async throws -> DateComponents?
    func fetchLatestBodyMass() async throws -> Double?
    func fetchLatestHeight() async throws -> Double?
    func fetchLatestLeanBodyMass() async throws -> Double?
    func fetchLatestBodyFatPercentage() async throws -> Double?
    func importAvailableProfileData() async throws -> HealthKitImportedProfile
}

public struct UnavailableHealthKitProfileImportService: HealthKitProfileImporting {
    public init() {}

    public func requestProfileReadAuthorization(_ request: HealthKitProfilePermissionRequest = HealthKitProfilePermissionRequest()) async throws -> HealthKitProfilePermissionStatus {
        .unavailable
    }

    public func fetchBiologicalSex() async throws -> BiologicalSexForTraining {
        .notSet
    }

    public func fetchDateOfBirth() async throws -> DateComponents? {
        nil
    }

    public func fetchLatestBodyMass() async throws -> Double? {
        nil
    }

    public func fetchLatestHeight() async throws -> Double? {
        nil
    }

    public func fetchLatestLeanBodyMass() async throws -> Double? {
        nil
    }

    public func fetchLatestBodyFatPercentage() async throws -> Double? {
        nil
    }

    public func importAvailableProfileData() async throws -> HealthKitImportedProfile {
        HealthKitImportedProfile(
            biologicalSex: .notSet,
            missingFields: ["biologicalSex", "birthYear", "heightCm", "bodyMassKg", "leanBodyMassKg", "bodyFatPercentage"],
            permissionStatus: "unavailable",
            confidence: 0
        )
    }
}
