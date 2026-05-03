import XCTest
@testable import ExerciseBiomechanicsSeedKit

final class ExerciseSeedValidatorTests: XCTestCase {
    func testValidatorRejectsMissingPrimaryMuscle() {
        var bundle = ExerciseSeedNormalizer().normalizeCoreSeed()
        bundle.exercises[0].primaryMuscles = []

        let report = ExerciseSeedValidator().validate(bundle)

        XCTAssertTrue(report.errors.contains { $0.code == .missingPrimaryMuscle })
    }

    func testValidatorRejectsDuplicateSlug() {
        var bundle = ExerciseSeedNormalizer().normalizeCoreSeed()
        bundle.exercises[1].slug = bundle.exercises[0].slug

        let report = ExerciseSeedValidator().validate(bundle)

        XCTAssertTrue(report.errors.contains { $0.code == .duplicateSlug })
    }

    func testValidatorRejectsCoefficientAboveOne() {
        var bundle = ExerciseSeedNormalizer().normalizeCoreSeed()
        bundle.stimulusProfiles[0].contributionCoefficient = 1.20

        let report = ExerciseSeedValidator().validate(bundle)

        XCTAssertTrue(report.errors.contains { $0.code == .coefficientOutOfRange })
    }

    func testValidatorWarnsLowConfidence() {
        var bundle = ExerciseSeedNormalizer().normalizeCoreSeed()
        bundle.exercises[0].confidence = 0.40

        let report = ExerciseSeedValidator().validate(bundle)

        XCTAssertTrue(report.warnings.contains { $0.code == .lowConfidence })
    }

    func testValidatorWarnsUnknownResistanceProfileAndHardestPosition() {
        var bundle = ExerciseSeedNormalizer().normalizeCoreSeed()
        bundle.biomechanics[0].resistanceProfile = .unknown
        bundle.biomechanics[0].hardestPosition = .unknown

        let report = ExerciseSeedValidator().validate(bundle)

        XCTAssertTrue(report.warnings.contains { $0.code == .unknownResistanceProfile })
        XCTAssertTrue(report.warnings.contains { $0.code == .unknownHardestPosition })
    }
}
