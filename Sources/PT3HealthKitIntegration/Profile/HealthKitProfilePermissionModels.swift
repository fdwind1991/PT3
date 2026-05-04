import Foundation
import PT3Core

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
