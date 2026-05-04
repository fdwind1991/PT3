#if canImport(SwiftUI)
import Foundation
import Observation
import PT3Core

@MainActor
@Observable
public final class ProfileSetupViewModel {
    public enum Step: Int, CaseIterable, Sendable {
        case intro
        case basics
        case sexAndTrainingNorm
        case bodyMetrics
        case healthKitImport
        case experience
        case strengthBaseline
        case review
    }

    public var step: Step = .intro
    public var displayName: String = ""
    public var preferredName: String = ""
    public var genderIdentity: GenderIdentity = .notSet
    public var biologicalSexForTraining: BiologicalSexForTraining = .notSet
    public var trainingNormSex: TrainingNormSex = .unspecified
    public var sexDataSource: ProfileDataSource = .notSet
    public var bodyMassKgText: String = ""
    public var heightCmText: String = ""
    public var bodyFatPercentageText: String = ""
    public var leanBodyMassKgText: String = ""
    public var trainingExperience: TrainingExperience = .unknown
    public var primaryGoal: TrainingGoal = .hypertrophy
    public var acceptedHealthKitFields = HealthKitProfileAcceptedFields()
    public var importedProfile: HealthKitImportedProfile?
    public var strengthBaselines: [StrengthBaselineEntry] = []
    public var healthKitReviewPresented = false
    public var isImportingHealthKitProfile = false
    public var healthKitImportError: String?
    public var cardioBaselineInterest = false

    private let validationService: ProfileValidationService

    public init(profile: UserProfile? = nil, validationService: ProfileValidationService = ProfileValidationService()) {
        self.validationService = validationService
        if let profile {
            displayName = profile.displayName
            preferredName = profile.preferredName ?? ""
            genderIdentity = profile.genderIdentity ?? .notSet
            biologicalSexForTraining = profile.biologicalSexForTraining
            trainingNormSex = profile.trainingNormSex
            sexDataSource = profile.sexDataSource
            if let bodyMass = profile.currentBodyMassKg, bodyMass > 0 {
                bodyMassKgText = String(format: "%.1f", bodyMass)
            }
            if let height = profile.heightCm {
                heightCmText = String(format: "%.0f", height)
            }
            if let bodyFat = profile.bodyFatPercentage {
                bodyFatPercentageText = String(format: "%.1f", bodyFat)
            }
            if let leanMass = profile.leanBodyMassKg {
                leanBodyMassKgText = String(format: "%.1f", leanMass)
            }
            trainingExperience = profile.trainingExperience
            primaryGoal = profile.primaryGoal
        }
    }

    public var progress: Double {
        Double(step.rawValue + 1) / Double(Step.allCases.count)
    }

    public var primaryCTATitle: String {
        step == .review ? "Profiel opslaan" : "Volgende"
    }

    public var canSaveMinimalProfile: Bool {
        true
    }

    public var bodyMassKg: Double? {
        Double(bodyMassKgText.replacingOccurrences(of: ",", with: "."))
    }

    public var heightCm: Double? {
        Double(heightCmText.replacingOccurrences(of: ",", with: "."))
    }

    public var bodyFatPercentage: Double? {
        Double(bodyFatPercentageText.replacingOccurrences(of: ",", with: "."))
    }

    public var leanBodyMassKg: Double? {
        Double(leanBodyMassKgText.replacingOccurrences(of: ",", with: "."))
    }

    public var reviewSummary: [String] {
        var items: [String] = []
        items.append(trainingNormSex == .unspecified ? "Trainingsnormen overgeslagen" : "Trainingsnorm: \(trainingNormSex.rawValue)")
        items.append(bodyMassKg == nil ? "Lichaamsgewicht ontbreekt" : "Lichaamsgewicht bevestigd")
        items.append(strengthBaselines.isEmpty ? "Strength baseline overgeslagen" : "\(strengthBaselines.count) baseline lifts ingevuld")
        items.append(importedProfile == nil ? "Geen HealthKit-profielimport" : "HealthKit-data staat in review")
        return items
    }

    public func advance() {
        guard let index = Step.allCases.firstIndex(of: step),
              index < Step.allCases.index(before: Step.allCases.endIndex)
        else { return }
        step = Step.allCases[Step.allCases.index(after: index)]
    }

    public func goBack() {
        guard let index = Step.allCases.firstIndex(of: step),
              index > Step.allCases.startIndex
        else { return }
        step = Step.allCases[Step.allCases.index(before: index)]
    }

    public func skipSexAndNorms() {
        genderIdentity = .notSet
        biologicalSexForTraining = .preferNotToSay
        trainingNormSex = .unspecified
        sexDataSource = .notSet
    }

    public func startHealthKitReview(imported: HealthKitImportedProfile) {
        importedProfile = imported
        acceptedHealthKitFields = HealthKitProfileAcceptedFields(
            biologicalSex: imported.biologicalSex != .notSet,
            birthYear: imported.birthYear != nil,
            height: imported.heightCm != nil,
            bodyMass: imported.latestBodyMassKg != nil,
            leanBodyMass: imported.latestLeanBodyMassKg != nil,
            bodyFatPercentage: imported.latestBodyFatPercentage != nil
        )
        healthKitReviewPresented = true
        healthKitImportError = nil
    }

    public func requestHealthKitImport(using importer: any HealthKitProfileImporting) async {
        isImportingHealthKitProfile = true
        healthKitImportError = nil
        defer { isImportingHealthKitProfile = false }

        do {
            let status = try await importer.requestProfileReadAuthorization(HealthKitProfilePermissionRequest())
            guard status == .authorized else {
                healthKitImportError = "Apple Gezondheid is niet beschikbaar of niet toegestaan. Je kunt alles handmatig invullen."
                return
            }
            let imported = try await importer.importAvailableProfileData()
            startHealthKitReview(imported: imported)
        } catch {
            healthKitImportError = "Profielimport lukte niet. Je kunt alles handmatig invullen."
        }
    }

    public func updateImportedBodyMass(_ bodyMassKg: Double) {
        bodyMassKgText = String(format: "%.1f", bodyMassKg)
        acceptedHealthKitFields.bodyMass = true
    }

    public func acceptImportedFields() {
        guard let importedProfile else { return }
        if acceptedHealthKitFields.biologicalSex {
            biologicalSexForTraining = importedProfile.biologicalSex
            sexDataSource = .healthKit
        }
        if acceptedHealthKitFields.height, let height = importedProfile.heightCm {
            heightCmText = String(format: "%.0f", height)
        }
        if acceptedHealthKitFields.bodyMass, let bodyMass = importedProfile.latestBodyMassKg {
            bodyMassKgText = String(format: "%.1f", bodyMass)
        }
        if acceptedHealthKitFields.leanBodyMass, let leanMass = importedProfile.latestLeanBodyMassKg {
            leanBodyMassKgText = String(format: "%.1f", leanMass)
        }
        if acceptedHealthKitFields.bodyFatPercentage, let bodyFat = importedProfile.latestBodyFatPercentage {
            bodyFatPercentageText = String(format: "%.1f", bodyFat)
        }
        healthKitReviewPresented = false
    }

    public func addStrengthBaseline(
        movementPattern: MovementPattern,
        canonicalLiftName: String,
        loadKg: Double,
        reps: Int,
        rir: Double? = nil,
        source: StrengthBaselineSource = .manual
    ) {
        let userId = "profile-setup-draft"
        strengthBaselines.append(
            StrengthBaselineEntry(
                userId: userId,
                movementPattern: movementPattern,
                canonicalLiftName: canonicalLiftName,
                loadKg: loadKg,
                reps: reps,
                rir: rir,
                bodyMassKgAtEntry: bodyMassKg,
                source: source
            )
        )
    }

    public func makeProfile(now: Date = Date()) -> UserProfile {
        var profile = UserProfile(
            name: displayName.isEmpty ? "Atleet" : displayName,
            displayName: displayName.isEmpty ? "Atleet" : displayName,
            preferredName: preferredName.isEmpty ? nil : preferredName,
            genderIdentity: genderIdentity,
            biologicalSexForTraining: biologicalSexForTraining,
            trainingNormSex: trainingNormSex,
            sexDataSource: sexDataSource,
            bodyweightKg: bodyMassKg ?? 0,
            currentBodyMassKg: bodyMassKg,
            heightCm: heightCm,
            bodyFatPercentage: bodyFatPercentage,
            leanBodyMassKg: leanBodyMassKg,
            trainingExperience: trainingExperience,
            goal: primaryGoal,
            primaryGoal: primaryGoal,
            healthKitProfileSyncEnabled: false,
            bodyMassAutoSyncEnabled: false,
            lastHealthKitProfileImportAt: importedProfile?.importedAt,
            createdAt: now,
            updatedAt: now
        )
        let completeness = validationService.completeness(
            for: profile,
            strengthBaselines: strengthBaselines,
            healthKitConsentStateKnown: importedProfile != nil
        )
        profile.profileCompletenessScore = completeness.score
        return profile
    }
}
#endif
