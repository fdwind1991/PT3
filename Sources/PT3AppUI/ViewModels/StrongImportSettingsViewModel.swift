#if canImport(SwiftUI)
import Foundation
import Observation
import PT3Core
import StrongImportKit

public enum StrongImportWorkflowPhase: Equatable, Sendable {
    case idle
    case loading
    case previewReady
    case applied
    case failed
}

public struct StrongImportSummaryUIState: Equatable, Sendable {
    public var sessions: String
    public var exercises: String
    public var sets: String
    public var skipped: String
    public var automaticMappings: String
    public var reviewMappings: String
}

public struct StrongExerciseMappingUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var sourceName: String
    public var targetName: String
    public var detail: String
    public var requiresReview: Bool
    public var symbol: String
}

public struct StrongImportWarningUIState: Identifiable, Equatable, Sendable {
    public var id: String
    public var title: String
    public var detail: String
}

@MainActor
@Observable
public final class StrongImportSettingsViewModel {
    public private(set) var phase: StrongImportWorkflowPhase = .idle
    public private(set) var selectedFileName: String?
    public private(set) var preview: StrongImportPreview?
    public private(set) var errorMessage: String?
    public private(set) var applyMessage: String?

    private let importer: StrongWorkoutImporter

    public init(importer: StrongWorkoutImporter = StrongWorkoutImporter()) {
        self.importer = importer
    }

    public var canApplyImport: Bool {
        guard phase == .previewReady else { return false }
        return preview?.sessions.isEmpty == false
    }

    public var summaryState: StrongImportSummaryUIState? {
        guard let preview else { return nil }
        let automaticCount = preview.exerciseMappings.filter { !$0.requiresReview }.count
        let reviewCount = preview.exerciseMappings.filter(\.requiresReview).count
        return StrongImportSummaryUIState(
            sessions: "\(preview.summary.importedSessionCount)",
            exercises: "\(preview.summary.importedExerciseCount)",
            sets: "\(preview.summary.importedSetCount)",
            skipped: "\(preview.summary.skippedRowCount)",
            automaticMappings: "\(automaticCount)",
            reviewMappings: "\(reviewCount)"
        )
    }

    public var mappingRows: [StrongExerciseMappingUIState] {
        preview?.exerciseMappings.map { mapping in
            StrongExerciseMappingUIState(
                id: mapping.id,
                sourceName: mapping.sourceExerciseName,
                targetName: mapping.mappedCanonicalName ?? mapping.mappedExerciseId,
                detail: "\(mapping.setCount) sets in \(mapping.sessionCount) sessies",
                requiresReview: mapping.requiresReview,
                symbol: mapping.requiresReview ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"
            )
        } ?? []
    }

    public var warningRows: [StrongImportWarningUIState] {
        preview?.warnings.enumerated().map { index, warning in
            let rowPrefix = warning.rowNumber.map { "Rij \($0)" } ?? "Import"
            return StrongImportWarningUIState(
                id: "\(index)-\(rowPrefix)",
                title: rowPrefix,
                detail: warning.message
            )
        } ?? []
    }

    public func load(csvData: Data, fileName: String, userId: EntityID) {
        selectedFileName = fileName
        errorMessage = nil
        applyMessage = nil
        phase = .loading

        do {
            preview = try importer.makeMigrationPreview(csvData: csvData, userId: userId)
            phase = .previewReady
        } catch {
            preview = nil
            errorMessage = Self.message(for: error)
            phase = .failed
        }
    }

    public func loadFile(at url: URL, userId: EntityID) async {
        selectedFileName = url.lastPathComponent
        errorMessage = nil
        applyMessage = nil
        phase = .loading

        let shouldStopAccessing = url.startAccessingSecurityScopedResource()
        defer {
            if shouldStopAccessing {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            load(csvData: data, fileName: url.lastPathComponent, userId: userId)
        } catch {
            preview = nil
            errorMessage = "CSV-bestand kon niet worden gelezen."
            phase = .failed
        }
    }

    public func markApplied(_ result: PT3ImportedWorkoutApplyResult) {
        applyMessage = "\(result.addedSessionCount) sessies en \(result.addedSetCount) sets toegevoegd. \(result.skippedDuplicateSessionCount) duplicaten overgeslagen."
        phase = .applied
    }

    public func reset() {
        phase = .idle
        selectedFileName = nil
        preview = nil
        errorMessage = nil
        applyMessage = nil
    }

    private static func message(for error: Error) -> String {
        guard let importError = error as? StrongImportError else {
            return "Strong CSV kon niet worden voorbereid."
        }

        switch importError {
        case .unreadableUTF8:
            return "Bestand is geen leesbare UTF-8 CSV."
        case .emptyCSV:
            return "CSV bevat geen rijen."
        case .missingRequiredColumns(let columns):
            return "CSV mist verplichte kolommen: \(columns.joined(separator: ", "))."
        }
    }
}
#endif
