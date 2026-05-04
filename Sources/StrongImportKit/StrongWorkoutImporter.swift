import Foundation
import PT3Core

public struct StrongWorkoutImporter: Sendable {
    public var configuration: StrongImportConfiguration
    public var exerciseNameMapper: StrongExerciseNameMapper

    public init(configuration: StrongImportConfiguration = StrongImportConfiguration()) {
        self.configuration = configuration
        self.exerciseNameMapper = StrongExerciseNameMapper(sourceExerciseIDPrefix: configuration.sourceExerciseIDPrefix)
    }

    public func makeMigrationPreview(csvData: Data, userId: EntityID) throws -> StrongImportPreview {
        guard let text = String(data: csvData, encoding: .utf8) else {
            throw StrongImportError.unreadableUTF8
        }
        return try makeMigrationPreview(csvText: text, userId: userId)
    }

    public func makeMigrationPreview(csvText: String, userId: EntityID) throws -> StrongImportPreview {
        let table = StrongCSVParser().parse(csvText)
        guard let header = table.first else {
            throw StrongImportError.emptyCSV
        }

        let columns = StrongCSVColumns(header: header)
        let missingColumns = columns.missingRequiredColumns
        guard missingColumns.isEmpty else {
            throw StrongImportError.missingRequiredColumns(missingColumns)
        }

        var warnings: [StrongImportWarning] = []
        var rows: [StrongWorkoutCSVRow] = []
        var skippedRowCount = 0

        for (offset, values) in table.dropFirst().enumerated() {
            let rowNumber = offset + 2
            do {
                if values.allSatisfy({ $0.strongTrimmed.isEmpty }) {
                    skippedRowCount += 1
                    warnings.append(StrongImportWarning(rowNumber: rowNumber, kind: .emptyRow, message: "Empty Strong CSV row skipped."))
                    continue
                }

                let parsed = try parseRow(values, rowNumber: rowNumber, columns: columns, warnings: &warnings)
                rows.append(parsed)
            } catch let skip as StrongRowSkip {
                skippedRowCount += 1
                warnings.append(skip.warning)
            }
        }

        var exerciseMappings: [StrongExerciseMappingPreview] = []
        let sessions = makeSessions(
            from: rows,
            userId: userId,
            exerciseMappings: &exerciseMappings,
            warnings: &warnings
        )
        let unmatchedExerciseNames = warnings
            .compactMap { warning -> String? in
                if case .unmatchedExerciseName(let name) = warning.kind { return name }
                return nil
            }
            .strongUniquedPreservingOrder()

        let summary = StrongImportSummary(
            sourceRowCount: max(0, table.count - 1),
            importedSessionCount: sessions.count,
            importedExerciseCount: sessions.reduce(0) { $0 + $1.exercises.count },
            importedSetCount: sessions.reduce(0) { total, session in
                total + session.exercises.reduce(0) { $0 + $1.actualSets.count }
            },
            skippedRowCount: skippedRowCount,
            unmatchedExerciseNames: unmatchedExerciseNames
        )

        return StrongImportPreview(
            sessions: sessions,
            exerciseMappings: Self.consolidatedMappings(exerciseMappings),
            warnings: warnings,
            summary: summary
        )
    }

    private func parseRow(
        _ values: [String],
        rowNumber: Int,
        columns: StrongCSVColumns,
        warnings: inout [StrongImportWarning]
    ) throws -> StrongWorkoutCSVRow {
        let dateText = columns.value("Date", in: values)
        let workoutName = columns.value("Workout Name", in: values)
        let durationText = columns.value("Duration", in: values)
        let exerciseName = columns.value("Exercise Name", in: values)
        let setOrderText = columns.value("Set Order", in: values)
        let weightText = columns.value("Weight", in: values)
        let repsText = columns.value("Reps", in: values)

        guard !dateText.isEmpty else { throw missingValue("Date", rowNumber: rowNumber) }
        guard !workoutName.isEmpty else { throw missingValue("Workout Name", rowNumber: rowNumber) }
        guard !exerciseName.isEmpty else { throw missingValue("Exercise Name", rowNumber: rowNumber) }
        guard !setOrderText.isEmpty else { throw missingValue("Set Order", rowNumber: rowNumber) }
        guard !weightText.isEmpty else { throw missingValue("Weight", rowNumber: rowNumber) }
        guard !repsText.isEmpty else { throw missingValue("Reps", rowNumber: rowNumber) }

        guard let startedAt = StrongWorkoutImporter.dateFormatter(timeZone: configuration.timeZone).date(from: dateText) else {
            throw StrongRowSkip(warning: StrongImportWarning(
                rowNumber: rowNumber,
                kind: .invalidDate(dateText),
                message: "Strong CSV date '\(dateText)' could not be parsed."
            ))
        }

        let durationSeconds: Int
        if durationText.isEmpty {
            durationSeconds = 0
        } else if let parsedDuration = Self.parseDurationSeconds(durationText) {
            durationSeconds = parsedDuration
        } else {
            durationSeconds = 0
            warnings.append(StrongImportWarning(
                rowNumber: rowNumber,
                kind: .invalidDuration(durationText),
                message: "Strong duration '\(durationText)' could not be parsed; session end time will equal start time."
            ))
        }

        guard let setOrderValue = Double(setOrderText) else {
            throw invalidNumber("Set Order", value: setOrderText, rowNumber: rowNumber)
        }
        let setOrder = Int(setOrderValue.rounded())
        guard setOrder > 0 else {
            throw invalidNumber("Set Order", value: setOrderText, rowNumber: rowNumber)
        }

        guard let sourceLoad = Double(weightText), sourceLoad >= 0 else {
            throw invalidNumber("Weight", value: weightText, rowNumber: rowNumber)
        }

        guard let repsValue = Double(repsText), repsValue >= 0 else {
            throw invalidNumber("Reps", value: repsText, rowNumber: rowNumber)
        }

        let distance = columns.optionalDouble("Distance", in: values)
        let seconds = columns.optionalDouble("Seconds", in: values)
        let rpe = columns.optionalDouble("RPE", in: values)

        let roundedReps = Int(repsValue.rounded())
        if roundedReps <= 0 {
            let hasTimeOrDistance = (distance ?? 0) > 0 || (seconds ?? 0) > 0
            let kind: StrongImportWarningKind = hasTimeOrDistance ? .timeOrDistanceOnlySet : .invalidNumber(column: "Reps", value: repsText)
            throw StrongRowSkip(warning: StrongImportWarning(
                rowNumber: rowNumber,
                kind: kind,
                message: "Strong row has no rep count and was skipped because PT3 workout sets currently require reps."
            ))
        }

        if abs(repsValue - Double(roundedReps)) > 0.001 {
            warnings.append(StrongImportWarning(
                rowNumber: rowNumber,
                kind: .fractionalRepsRounded(value: repsValue, rounded: roundedReps),
                message: "Strong reps value \(repsValue) was rounded to \(roundedReps) for PT3 workout set compatibility."
            ))
        }

        return StrongWorkoutCSVRow(
            sourceRowNumber: rowNumber,
            startedAt: startedAt,
            workoutName: workoutName,
            durationSeconds: durationSeconds,
            exerciseName: exerciseName,
            setOrder: setOrder,
            loadKg: configuration.weightUnit.loadKg(from: sourceLoad),
            reps: roundedReps,
            distance: distance,
            seconds: seconds,
            rpe: rpe
        )
    }

    private func makeSessions(
        from rows: [StrongWorkoutCSVRow],
        userId: EntityID,
        exerciseMappings: inout [StrongExerciseMappingPreview],
        warnings: inout [StrongImportWarning]
    ) -> [WorkoutSession] {
        let groupedRows = Dictionary(grouping: rows) {
            StrongSessionKey(startedAt: $0.startedAt, workoutName: $0.workoutName, durationSeconds: $0.durationSeconds)
        }

        var unmatchedNamesAlreadyWarned = Set<String>()

        return groupedRows
            .sorted { left, right in
                if left.key.startedAt == right.key.startedAt {
                    return left.key.workoutName < right.key.workoutName
                }
                return left.key.startedAt < right.key.startedAt
            }
            .map { key, sessionRows in
                makeSession(
                    key: key,
                    rows: sessionRows.sorted { $0.sourceRowNumber < $1.sourceRowNumber },
                    userId: userId,
                    unmatchedNamesAlreadyWarned: &unmatchedNamesAlreadyWarned,
                    exerciseMappings: &exerciseMappings,
                    warnings: &warnings
                )
            }
    }

    private func makeSession(
        key: StrongSessionKey,
        rows: [StrongWorkoutCSVRow],
        userId: EntityID,
        unmatchedNamesAlreadyWarned: inout Set<String>,
        exerciseMappings: inout [StrongExerciseMappingPreview],
        warnings: inout [StrongImportWarning]
    ) -> WorkoutSession {
        let sessionID = stableImportID(prefix: "strong-session", components: [
            String(Int(key.startedAt.timeIntervalSince1970)),
            key.workoutName,
            String(key.durationSeconds)
        ])
        let endedAt = key.durationSeconds > 0 ? key.startedAt.addingTimeInterval(TimeInterval(key.durationSeconds)) : key.startedAt
        let exercises = makeExercises(
            from: rows,
            sessionID: sessionID,
            unmatchedNamesAlreadyWarned: &unmatchedNamesAlreadyWarned,
            exerciseMappings: &exerciseMappings,
            warnings: &warnings
        )

        return WorkoutSession(
            id: sessionID,
            userId: userId,
            dayType: inferDayType(from: key.workoutName),
            startedAt: key.startedAt,
            endedAt: endedAt,
            notes: "Imported from Strong. Source workout name: \(key.workoutName). Strong CSV does not include per-set rest, tempo or RIR.",
            source: .imported,
            exercises: exercises,
            syncMetadata: SyncMetadata(clientGeneratedId: sessionID, updatedAt: key.startedAt)
        )
    }

    private func makeExercises(
        from rows: [StrongWorkoutCSVRow],
        sessionID: EntityID,
        unmatchedNamesAlreadyWarned: inout Set<String>,
        exerciseMappings: inout [StrongExerciseMappingPreview],
        warnings: inout [StrongImportWarning]
    ) -> [WorkoutExercise] {
        var groups: [[StrongWorkoutCSVRow]] = []

        for row in rows {
            if groups.last?.last?.exerciseName == row.exerciseName {
                groups[groups.count - 1].append(row)
            } else {
                groups.append([row])
            }
        }

        return groups.enumerated().map { index, exerciseRows in
            let firstRow = exerciseRows[0]
            let match = exerciseNameMapper.match(strongName: firstRow.exerciseName)

            if match.requiresReview, !unmatchedNamesAlreadyWarned.contains(firstRow.exerciseName) {
                unmatchedNamesAlreadyWarned.insert(firstRow.exerciseName)
                warnings.append(StrongImportWarning(
                    rowNumber: firstRow.sourceRowNumber,
                    kind: .unmatchedExerciseName(firstRow.exerciseName),
                    message: "Strong exercise '\(firstRow.exerciseName)' was imported as a review-required custom exercise."
                ))
            }

            let exerciseID = stableImportID(prefix: "strong-workout-exercise", components: [
                sessionID,
                String(index + 1),
                firstRow.exerciseName
            ])
            let sets = makeSets(from: exerciseRows, workoutExerciseID: exerciseID)
            exerciseMappings.append(StrongExerciseMappingPreview(
                id: stableImportID(prefix: "strong-mapping", components: [firstRow.exerciseName]),
                sourceExerciseName: firstRow.exerciseName,
                mappedExerciseId: match.exerciseId,
                mappedCanonicalName: match.canonicalName,
                requiresReview: match.requiresReview,
                sessionCount: 1,
                setCount: sets.count
            ))
            let reps = sets.map(\.reps)
            let repRangeMin = reps.min() ?? 1
            let repRangeMax = reps.max() ?? repRangeMin

            return WorkoutExercise(
                id: exerciseID,
                sessionId: sessionID,
                exerciseId: match.exerciseId,
                order: index + 1,
                targetSets: sets.count,
                targetRepRangeMin: repRangeMin,
                targetRepRangeMax: repRangeMax,
                targetRIR: configuration.modelCompatibilityTargetRIR,
                actualSets: sets,
                notes: "Imported from Strong. Source exercise name: \(firstRow.exerciseName). \(match.note)"
            )
        }
    }

    private func makeSets(from rows: [StrongWorkoutCSVRow], workoutExerciseID: EntityID) -> [WorkoutSet] {
        rows.sorted { left, right in
            if left.setOrder == right.setOrder {
                return left.sourceRowNumber < right.sourceRowNumber
            }
            return left.setOrder < right.setOrder
        }
        .map { row in
            let setID = stableImportID(prefix: "strong-set", components: [
                workoutExerciseID,
                String(row.setOrder),
                String(row.sourceRowNumber)
            ])
            return WorkoutSet(
                id: setID,
                workoutExerciseId: workoutExerciseID,
                setNumber: row.setOrder,
                setType: configuration.defaultSetType,
                loadKg: row.loadKg,
                reps: row.reps,
                rpe: row.rpe,
                restSeconds: configuration.defaultRestSeconds,
                completedAt: row.startedAt,
                syncMetadata: SyncMetadata(clientGeneratedId: setID, updatedAt: row.startedAt)
            )
        }
    }

    private func inferDayType(from workoutName: String) -> WorkoutDayType {
        let slug = workoutName.strongSlug
        if slug.contains("push-a") { return .pushA }
        if slug.contains("pull-a") { return .pullA }
        if slug.contains("legs-a") { return .legsA }
        if slug.contains("push-b") { return .pushB }
        if slug.contains("pull-b") { return .pullB }
        if slug.contains("legs-b") { return .legsB }
        return configuration.defaultDayType
    }

    private func missingValue(_ column: String, rowNumber: Int) -> StrongRowSkip {
        StrongRowSkip(warning: StrongImportWarning(
            rowNumber: rowNumber,
            kind: .missingValue(column: column),
            message: "Strong CSV row is missing required column '\(column)' and was skipped."
        ))
    }

    private func invalidNumber(_ column: String, value: String, rowNumber: Int) -> StrongRowSkip {
        StrongRowSkip(warning: StrongImportWarning(
            rowNumber: rowNumber,
            kind: .invalidNumber(column: column, value: value),
            message: "Strong CSV value '\(value)' in column '\(column)' is not valid for migration."
        ))
    }

    static func parseDurationSeconds(_ value: String) -> Int? {
        var total = 0
        var number = ""
        var sawUnit = false

        for character in value.lowercased() {
            if character.isNumber || character == "." {
                number.append(character)
                continue
            }

            guard let parsed = Double(number) else {
                if character.isWhitespace { continue }
                return nil
            }

            switch character {
            case "h":
                total += Int(parsed * 3600)
                sawUnit = true
                number = ""
            case "m":
                total += Int(parsed * 60)
                sawUnit = true
                number = ""
            case "s":
                total += Int(parsed)
                sawUnit = true
                number = ""
            case " ":
                continue
            default:
                return nil
            }
        }

        return sawUnit ? total : nil
    }

    private static func consolidatedMappings(_ mappings: [StrongExerciseMappingPreview]) -> [StrongExerciseMappingPreview] {
        var orderedKeys: [String] = []
        var mappingsByKey: [String: StrongExerciseMappingPreview] = [:]

        for mapping in mappings {
            let key = "\(mapping.sourceExerciseName.strongSlug)|\(mapping.mappedExerciseId)"
            if var existing = mappingsByKey[key] {
                existing.sessionCount += mapping.sessionCount
                existing.setCount += mapping.setCount
                existing.requiresReview = existing.requiresReview || mapping.requiresReview
                mappingsByKey[key] = existing
            } else {
                orderedKeys.append(key)
                mappingsByKey[key] = mapping
            }
        }

        return orderedKeys.compactMap { mappingsByKey[$0] }
    }

    private static func dateFormatter(timeZone: TimeZone) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }
}

private struct StrongCSVColumns {
    private let indexesByName: [String: Int]

    init(header: [String]) {
        var indexes: [String: Int] = [:]
        for (index, rawName) in header.enumerated() {
            let name = rawName
                .replacingOccurrences(of: "\u{feff}", with: "")
                .strongTrimmed
                .lowercased()
            indexes[name] = index
        }
        self.indexesByName = indexes
    }

    var missingRequiredColumns: [String] {
        Self.requiredColumns.filter { indexesByName[$0.lowercased()] == nil }
    }

    func value(_ column: String, in row: [String]) -> String {
        guard let index = indexesByName[column.lowercased()], index < row.count else { return "" }
        return row[index].strongTrimmed
    }

    func optionalDouble(_ column: String, in row: [String]) -> Double? {
        let rawValue = value(column, in: row)
        guard !rawValue.isEmpty else { return nil }
        return Double(rawValue)
    }

    private static let requiredColumns = [
        "Date",
        "Workout Name",
        "Duration",
        "Exercise Name",
        "Set Order",
        "Weight",
        "Reps"
    ]
}

private struct StrongSessionKey: Hashable {
    var startedAt: Date
    var workoutName: String
    var durationSeconds: Int
}

private struct StrongRowSkip: Error {
    var warning: StrongImportWarning
}

private func stableImportID(prefix: String, components: [String]) -> String {
    let joined = components.joined(separator: "|")
    var hash: UInt64 = 14_695_981_039_346_656_037
    for byte in joined.utf8 {
        hash ^= UInt64(byte)
        hash = hash &* 1_099_511_628_211
    }
    return "\(prefix)-\(String(hash, radix: 16))"
}

private extension Array where Element: Hashable {
    func strongUniquedPreservingOrder() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
