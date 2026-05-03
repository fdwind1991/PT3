import Foundation
import PT3Core
import HypertrophyScienceKit

public struct AdaptiveSplitEngine: Sendable {
    public var configuration: AdaptiveTrainingConfiguration

    public init(configuration: AdaptiveTrainingConfiguration = .standard) {
        self.configuration = configuration
    }

    public func initialState(userId: EntityID, startDate: Date = Date()) -> AdaptiveSplitState {
        let frequencyMap = MuscleSeedData.muscles.reduce(into: [MuscleId: WeeklyFrequencyTarget]()) { result, muscle in
            result[muscle.id] = WeeklyFrequencyTarget(muscleId: muscle.id, minimum: 1, preferred: 2, maximum: 3, current: 0, confidence: 0.35)
        }
        return AdaptiveSplitState(
            userId: userId,
            currentMode: .bootstrapPPL,
            bootstrapStartDate: startDate,
            weeksOfData: 0,
            minimumDataReached: false,
            muscleFrequencyMap: frequencyMap,
            lastUpdated: startDate
        )
    }

    public func updateState(
        _ state: AdaptiveSplitState,
        weeklyReport: WeeklyMuscleVolumeReport,
        responseProfiles: [MuscleId: IndividualResponseProfile] = [:],
        neuromuscularProfile: NeuromuscularFatigueProfile? = nil,
        date: Date = Date()
    ) -> AdaptiveSplitState {
        var updated = state
        updated.weeksOfData = max(state.weeksOfData, weeksBetween(state.bootstrapStartDate, date: date))
        updated.minimumDataReached = updated.weeksOfData >= configuration.split.minimumBootstrapWeeks
        updated.currentSpecializationMuscles = weeklyReport.summaries
            .filter { $0.status == .underdosed && $0.performanceTrend != .improving }
            .sorted { $0.recoveryDebt < $1.recoveryDebt }
            .prefix(2)
            .map(\.muscleId)
        updated.recoveryLimitedMuscles = weeklyReport.summaries
            .filter { $0.status == .recoveryLimited || $0.recoveryDebt >= configuration.decision.recoveryDebtBlock }
            .map(\.muscleId)
        updated.suppressedMuscles = weeklyReport.summaries
            .filter { $0.status == .excessive || $0.recoveryDebt >= configuration.decision.recoveryDebtBlock }
            .map(\.muscleId)

        if let neuromuscularProfile, neuromuscularProfile.globalNeuromuscularFatigueScore >= configuration.decision.excessiveNeuromuscularScore {
            updated.currentMode = .recoveryOnly
        } else if weeklyReport.systemicFatigue >= configuration.decision.highSystemicFatigue {
            updated.currentMode = .deload
        } else if updated.weeksOfData < configuration.split.minimumBootstrapWeeks {
            updated.currentMode = .bootstrapPPL
        } else if updated.weeksOfData < configuration.split.idealBootstrapWeeks {
            updated.currentMode = .adaptivePPL
        } else if !updated.currentSpecializationMuscles.isEmpty {
            updated.currentMode = .musclePriorityRotation
        } else if updated.weeksOfData >= configuration.split.fullAdaptiveMinimumWeeks {
            updated.currentMode = .fullAdaptive
        } else {
            updated.currentMode = .adaptivePPL
        }

        for summary in weeklyReport.summaries {
            var target = updated.muscleFrequencyMap[summary.muscleId] ?? WeeklyFrequencyTarget(muscleId: summary.muscleId)
            if updated.currentSpecializationMuscles.contains(summary.muscleId) {
                target.preferred = min(configuration.split.maxLaggingFrequency, target.preferred + configuration.split.laggingFrequencyIncrease)
                target.maximum = max(target.maximum, target.preferred)
            }
            if updated.recoveryLimitedMuscles.contains(summary.muscleId) {
                target.preferred = max(1, target.preferred - 1)
                target.maximum = max(target.preferred, target.maximum - 1)
            }
            if let profile = responseProfiles[summary.muscleId], profile.confidence >= 0.55 {
                target.preferred = min(target.maximum, max(target.minimum, profile.bestFrequency))
                target.confidence = profile.confidence
            }
            updated.muscleFrequencyMap[summary.muscleId] = target
        }

        updated.lastUpdated = date
        return updated
    }

    public func nextBootstrapPPLDay(after previous: WorkoutDayType?) -> WorkoutDayType {
        let order: [WorkoutDayType] = [.pushA, .pullA, .legsA, .pushB, .pullB, .legsB, .rest]
        guard let previous, let index = order.firstIndex(of: previous) else { return .pushA }
        return order[(index + 1) % order.count]
    }

    public func preferredOpportunityKind(
        state: AdaptiveSplitState,
        previousPPLDay: WorkoutDayType?,
        opportunities: [TrainingOpportunity]
    ) -> TrainingOpportunityKind? {
        switch state.currentMode {
        case .bootstrapPPL:
            return kind(for: nextBootstrapPPLDay(after: previousPPLDay))
        case .adaptivePPL:
            let expected = kind(for: nextBootstrapPPLDay(after: previousPPLDay))
            if let expectedOpportunity = opportunities.first(where: { $0.candidateType == expected && $0.contraindications.isEmpty }) {
                return expectedOpportunity.candidateType
            }
            return opportunities.first(where: { hypertrophyKinds.contains($0.candidateType) && $0.contraindications.isEmpty })?.candidateType
        case .musclePriorityRotation:
            return opportunities.first(where: { $0.candidateType == .weakPoint && $0.contraindications.isEmpty })?.candidateType
                ?? opportunities.first(where: { hypertrophyKinds.contains($0.candidateType) && $0.contraindications.isEmpty })?.candidateType
        case .fullAdaptive:
            return opportunities.first?.candidateType
        case .deload:
            return .deload
        case .recoveryOnly:
            return .recoveryWalk
        }
    }

    public func isMicrocycleComplete(_ microcycle: RollingMicrocycle, state: AdaptiveSplitState) -> Bool {
        let stimulusDone = microcycle.targetMusclePriorities.allSatisfy { muscleId in
            let completed = microcycle.completedStimuli[muscleId] ?? 0
            let missed = microcycle.missedStimuli[muscleId] ?? 0
            return completed >= max(1, missed)
        }
        let cardioAcceptable = microcycle.cardioLoad >= 25 || microcycle.recoveryDays >= 1
        let recoveryAcceptable = state.recoveryLimitedMuscles.count <= 2
        return stimulusDone && cardioAcceptable && recoveryAcceptable
    }

    private var hypertrophyKinds: [TrainingOpportunityKind] {
        [.push, .pull, .quadGlute, .hamstringGlute, .upperAccessory, .lowerAccessory, .weakPoint]
    }

    private func kind(for day: WorkoutDayType) -> TrainingOpportunityKind {
        switch day {
        case .pushA, .pushB: return .push
        case .pullA, .pullB: return .pull
        case .legsA: return .quadGlute
        case .legsB: return .hamstringGlute
        case .rest, .custom: return .recoveryWalk
        }
    }

    private func weeksBetween(_ start: Date, date: Date) -> Int {
        max(0, Calendar.current.dateComponents([.day], from: start, to: date).day ?? 0) / 7
    }
}

