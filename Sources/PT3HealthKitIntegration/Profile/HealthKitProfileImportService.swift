import Foundation
import PT3Core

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

#if canImport(HealthKit) && (os(iOS) || os(watchOS))
import HealthKit

public final class HealthKitProfileImportService: HealthKitProfileImporting, @unchecked Sendable {
    private let store: HKHealthStore

    public init(store: HKHealthStore = HKHealthStore()) {
        self.store = store
    }

    public func requestProfileReadAuthorization(_ request: HealthKitProfilePermissionRequest = HealthKitProfilePermissionRequest()) async throws -> HealthKitProfilePermissionStatus {
        guard HKHealthStore.isHealthDataAvailable() else { return .unavailable }
        var readTypes = Set<HKObjectType>()
        if request.requestBiologicalSex, let type = HKObjectType.characteristicType(forIdentifier: .biologicalSex) {
            readTypes.insert(type)
        }
        if request.requestDateOfBirth, let type = HKObjectType.characteristicType(forIdentifier: .dateOfBirth) {
            readTypes.insert(type)
        }
        if request.requestHeight, let type = HKObjectType.quantityType(forIdentifier: .height) {
            readTypes.insert(type)
        }
        if request.requestBodyMass, let type = HKObjectType.quantityType(forIdentifier: .bodyMass) {
            readTypes.insert(type)
        }
        if request.requestLeanBodyMass, let type = HKObjectType.quantityType(forIdentifier: .leanBodyMass) {
            readTypes.insert(type)
        }
        if request.requestBodyFatPercentage, let type = HKObjectType.quantityType(forIdentifier: .bodyFatPercentage) {
            readTypes.insert(type)
        }
        try await store.requestAuthorization(toShare: [], read: readTypes)
        return .authorized
    }

    public func fetchBiologicalSex() async throws -> BiologicalSexForTraining {
        guard HKHealthStore.isHealthDataAvailable() else { return .notSet }
        let value = try store.biologicalSex().biologicalSex
        switch value {
        case .female: return .female
        case .male: return .male
        case .other: return .other
        case .notSet: return .notSet
        @unknown default: return .notSet
        }
    }

    public func fetchDateOfBirth() async throws -> DateComponents? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        return try store.dateOfBirthComponents()
    }

    public func fetchLatestBodyMass() async throws -> Double? {
        try await fetchLatestQuantity(identifier: .bodyMass, unit: .gramUnit(with: .kilo))
    }

    public func fetchLatestHeight() async throws -> Double? {
        guard let meters = try await fetchLatestQuantity(identifier: .height, unit: .meter()) else { return nil }
        return meters * 100
    }

    public func fetchLatestLeanBodyMass() async throws -> Double? {
        try await fetchLatestQuantity(identifier: .leanBodyMass, unit: .gramUnit(with: .kilo))
    }

    public func fetchLatestBodyFatPercentage() async throws -> Double? {
        guard let value = try await fetchLatestQuantity(identifier: .bodyFatPercentage, unit: .percent()) else { return nil }
        return value <= 1 ? value * 100 : value
    }

    public func importAvailableProfileData() async throws -> HealthKitImportedProfile {
        let importedAt = Date()
        let sex = (try? await fetchBiologicalSex()) ?? .notSet
        let birthDate = try? await fetchDateOfBirth()
        let height = try? await fetchLatestHeight()
        let bodyMass = try? await fetchLatestBodyMass()
        let leanMass = try? await fetchLatestLeanBodyMass()
        let bodyFat = try? await fetchLatestBodyFatPercentage()
        var missing: [String] = []
        if sex == .notSet { missing.append("biologicalSex") }
        if birthDate?.year == nil { missing.append("birthYear") }
        if height == nil { missing.append("heightCm") }
        if bodyMass == nil { missing.append("bodyMassKg") }
        if leanMass == nil { missing.append("leanBodyMassKg") }
        if bodyFat == nil { missing.append("bodyFatPercentage") }
        return HealthKitImportedProfile(
            biologicalSex: sex,
            dateOfBirthComponents: birthDate,
            birthYear: birthDate?.year,
            heightCm: height,
            latestBodyMassKg: bodyMass,
            latestLeanBodyMassKg: leanMass,
            latestBodyFatPercentage: bodyFat,
            importedAt: importedAt,
            missingFields: missing,
            permissionStatus: "authorized",
            confidence: missing.count <= 2 ? 0.72 : 0.5
        )
    }

    private func fetchLatestQuantity(identifier: HKQuantityTypeIdentifier, unit: HKUnit) async throws -> Double? {
        guard HKHealthStore.isHealthDataAvailable(),
              let type = HKObjectType.quantityType(forIdentifier: identifier)
        else { return nil }
        return try await withCheckedThrowingContinuation { continuation in
            let sort = NSSortDescriptor(key: HKSampleSortIdentifierEndDate, ascending: false)
            let query = HKSampleQuery(sampleType: type, predicate: nil, limit: 1, sortDescriptors: [sort]) { _, samples, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }
                let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
                continuation.resume(returning: value)
            }
            store.execute(query)
        }
    }
}

#else

public struct HealthKitProfileImportService: HealthKitProfileImporting {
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

#endif
