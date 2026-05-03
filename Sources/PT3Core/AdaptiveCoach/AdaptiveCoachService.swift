import Foundation

public struct AdaptiveCoachInput: Sendable {
    public var userId: EntityID
    public var readiness: ReadinessResult
    public var analytics: [MuscleAnalyticsSnapshot]
    public var plateauEvents: [PlateauEvent]
    public var exercisesByID: [EntityID: Exercise]
    public var allExercises: [Exercise]
    public var availableEquipment: [Equipment]

    public init(
        userId: EntityID,
        readiness: ReadinessResult,
        analytics: [MuscleAnalyticsSnapshot],
        plateauEvents: [PlateauEvent],
        exercisesByID: [EntityID: Exercise],
        allExercises: [Exercise],
        availableEquipment: [Equipment] = Equipment.allCases
    ) {
        self.userId = userId
        self.readiness = readiness
        self.analytics = analytics
        self.plateauEvents = plateauEvents
        self.exercisesByID = exercisesByID
        self.allExercises = allExercises
        self.availableEquipment = availableEquipment
    }
}

public struct AdaptiveCoachService: Sendable {
    private let substitutionService: ExerciseSubstitutionService

    public init(substitutionService: ExerciseSubstitutionService = ExerciseSubstitutionService()) {
        self.substitutionService = substitutionService
    }

    public func recommendations(for input: AdaptiveCoachInput) -> [CoachRecommendation] {
        var recommendations: [CoachRecommendation] = []

        if input.readiness.score < 52 {
            recommendations.append(lowReadinessRecommendation(input: input, severe: true))
        } else if input.readiness.score < 68 {
            recommendations.append(lowReadinessRecommendation(input: input, severe: false))
        }

        recommendations.append(contentsOf: volumeRecommendations(input: input))
        recommendations.append(contentsOf: plateauRecommendations(input: input))

        return recommendations
            .sorted { $0.priority > $1.priority }
            .prefix(8)
            .map { $0 }
    }

    private func lowReadinessRecommendation(input: AdaptiveCoachInput, severe: Bool) -> CoachRecommendation {
        CoachRecommendation(
            userId: input.userId,
            type: severe ? .deload : .lightDay,
            priority: severe ? 95 : 80,
            title: severe ? "Plan een deload/light day" : "Train vandaag lichter",
            explanation: severe
                ? "Readiness is \(Int(input.readiness.score)). HRV, rusthartslag, slaap, subjectieve readiness en load worden samen gewogen. Advies: volume -30 tot -40%, technische sets, minder failure exposure en langere rust."
                : "Readiness is \(Int(input.readiness.score)). Houd het plan intact, maar verlaag volume 20-25%, mik op 2-4 RIR en verleng rust bij compounds.",
            action: CoachAction(
                kind: severe ? .scheduleDeload : .runLightDay,
                payload: [
                    "volumeMultiplier": severe ? "0.65" : "0.8",
                    "minimumRIR": severe ? "3" : "2",
                    "restMultiplier": severe ? "1.25" : "1.15"
                ]
            )
        )
    }

    private func volumeRecommendations(input: AdaptiveCoachInput) -> [CoachRecommendation] {
        input.analytics.compactMap { snapshot in
            switch snapshot.status {
            case .undertrained:
                CoachRecommendation(
                    userId: input.userId,
                    type: .volumeAdjustment,
                    priority: 62,
                    title: "Volume licht verhogen",
                    explanation: "\(snapshot.muscleId) zit onder target met \(String(format: "%.1f", snapshot.effectiveSets)) effectieve sets. Voeg 1-2 sets toe als readiness normaal blijft en techniek stabiel is.",
                    action: CoachAction(
                        kind: .adjustVolume,
                        payload: ["muscleId": snapshot.muscleId, "setDelta": "2"]
                    )
                )
            case .high:
                CoachRecommendation(
                    userId: input.userId,
                    type: .volumeAdjustment,
                    priority: 58,
                    title: "Volume niet verder verhogen",
                    explanation: "\(snapshot.muscleId) zit hoog. Behoud progressie, maar voeg geen extra sets toe tot recovery debt zakt.",
                    action: CoachAction(
                        kind: .adjustVolume,
                        payload: ["muscleId": snapshot.muscleId, "setDelta": "0"]
                    )
                )
            case .excessive:
                CoachRecommendation(
                    userId: input.userId,
                    type: .volumeAdjustment,
                    priority: 78,
                    title: "Volume verlagen",
                    explanation: "\(snapshot.muscleId) zit excessief met \(String(format: "%.1f", snapshot.effectiveSets)) effectieve sets en verhoogde herstelschuld. Verlaag 2-4 sets of kies minder overlappende oefeningen.",
                    action: CoachAction(
                        kind: .adjustVolume,
                        payload: ["muscleId": snapshot.muscleId, "setDelta": "-3"]
                    )
                )
            case .optimal:
                nil
            }
        }
    }

    private func plateauRecommendations(input: AdaptiveCoachInput) -> [CoachRecommendation] {
        input.plateauEvents.compactMap { event in
            guard let exercise = input.exercisesByID[event.exerciseId] else { return nil }
            let primarySnapshot = input.analytics.first { event.muscleId == $0.muscleId }

            if event.recommendationType == .deload || primarySnapshot?.status == .high || primarySnapshot?.status == .excessive || input.readiness.score < 62 {
                return CoachRecommendation(
                    userId: input.userId,
                    type: .deload,
                    priority: 88,
                    title: "Plateau eerst via herstel oplossen",
                    explanation: "\(exercise.canonicalName) stagneert. \(event.reason) Advies: 1 week volume -30%, 2-3 RIR, daarna pas progressie opnieuw testen.",
                    action: CoachAction(
                        kind: .scheduleDeload,
                        payload: ["exerciseId": exercise.id, "volumeMultiplier": "0.7"]
                    )
                )
            }

            let candidate = substitutionService.bestCandidate(for: SubstitutionRequest(
                currentExercise: exercise,
                availableExercises: input.allExercises,
                targetMuscleId: event.muscleId,
                avoidHighJointStress: exercise.jointStress.maxScore >= 4,
                preferLowerFatigue: exercise.fatigueCost >= 6,
                preferLengthenedBias: exercise.muscleLengthBias != .lengthened,
                availableEquipment: input.availableEquipment
            ))

            guard let candidate else {
                return CoachRecommendation(
                    userId: input.userId,
                    type: .techniqueFocus,
                    priority: 65,
                    title: "Plateau: techniek en ROM controleren",
                    explanation: "\(exercise.canonicalName) stagneert, maar er is geen betere substitutie gevonden binnen beschikbare apparatuur. Houd 2-3 RIR en controleer ROM, tempo en pijnscore.",
                    action: CoachAction(kind: .addTechniqueConstraint, payload: ["exerciseId": exercise.id])
                )
            }

            return CoachRecommendation(
                userId: input.userId,
                type: .exerciseSubstitution,
                priority: 82,
                title: "Vervang \(exercise.canonicalName)",
                explanation: "\(event.reason) Advies: vervang door \(candidate.exercise.canonicalName). Reden: \(candidate.reasons.joined(separator: ", ")).",
                action: CoachAction(
                    kind: .substituteExercise,
                    payload: [
                        "fromExerciseId": exercise.id,
                        "toExerciseId": candidate.exercise.id,
                        "score": String(format: "%.2f", candidate.score)
                    ]
                )
            )
        }
    }
}
