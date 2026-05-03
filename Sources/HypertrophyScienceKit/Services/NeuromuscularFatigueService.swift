import Foundation
import PT3Core

public struct NeuromuscularFatigueService: Sendable {
    private let configuration: HypertrophyScienceConfiguration

    public init(configuration: HypertrophyScienceConfiguration = .advancedNatural) {
        self.configuration = configuration
    }

    public func profile(for input: NeuromuscularFatigueInput) -> NeuromuscularFatigueProfile {
        let thresholds = configuration.neuromuscularFatigue
        let meaningfulDrops = input.performanceDropsAcrossMuscles.filter { $0.value >= thresholds.meaningfulPerformanceDrop }
        let droppedMuscleGroups = Set(meaningfulDrops.keys.map(muscleFamily(for:)))
        let multiMuscleDrop = droppedMuscleGroups.count >= thresholds.multiMuscleDropMinimumCount
        let localOnlyDrop = meaningfulDrops.count == 1 || droppedMuscleGroups.count == 1

        var signals: [String] = []
        if multiMuscleDrop { signals.append("prestatiedaling in meerdere spiergroepen") }
        if localOnlyDrop && !meaningfulDrops.isEmpty { signals.append("lokale prestatiedaling") }
        if (input.sessionRPEAverage ?? 0) >= thresholds.highSessionRPE { signals.append("sessie-RPE verhoogd") }
        if (input.subjectiveReadiness ?? 10) <= thresholds.lowReadiness { signals.append("subjectieve readiness laag") }
        if input.sleepTrend.isMeaningfullyNegative { signals.append("slaaptrend onder baseline") }
        if input.hrvTrend.isMeaningfullyNegative { signals.append("HRV-trend onder baseline") }
        if input.restingHeartRateTrend.isMeaningfullyNegative { signals.append("rusthartslag verhoogd") }
        if input.setsToFailureLast7Days >= 6 { signals.append("herhaalde sets tot falen") }
        if input.highLoadSetsLast7Days >= 12 || input.compoundSetsLast7Days >= 24 { signals.append("veel zware compoundbelasting") }
        if input.completedWorkoutsLast7Days >= 6 { signals.append("weinig rustdagen") }
        if (input.motivationScore ?? 10) <= 4 { signals.append("psychologische trainingsbelasting verhoogd") }

        let highLoadExposureScore = highLoadExposureScore(input)
        let failureExposureScore = failureExposureScore(input)
        let sessionDensityScore = sessionDensityScore(input)
        let axialFatigueScore = axialFatigueScore(input)
        let lumbarFatigueScore = lumbarFatigueScore(input)
        let psychologicalStrainScore = psychologicalStrainScore(input)
        let peripheralFatigueScore = peripheralFatigueScore(input, localOnlyDrop: localOnlyDrop, multiMuscleDrop: multiMuscleDrop)
        var centralProxyScore = centralFatigueProxyScore(
            input,
            multiMuscleDrop: multiMuscleDrop,
            highLoadExposureScore: highLoadExposureScore,
            failureExposureScore: failureExposureScore,
            sessionDensityScore: sessionDensityScore,
            psychologicalStrainScore: psychologicalStrainScore
        )
        centralProxyScore = cappedCentralProxyScore(
            centralProxyScore,
            input: input,
            multiMuscleDrop: multiMuscleDrop,
            localOnlyDrop: localOnlyDrop
        )
        let systemicFatigueScore = (
            centralProxyScore * 0.30
            + highLoadExposureScore * 0.18
            + failureExposureScore * 0.16
            + sessionDensityScore * 0.14
            + axialFatigueScore * 0.12
            + psychologicalStrainScore * 0.10
        ).hsClampedScore()
        let globalScore = (
            systemicFatigueScore * 0.42
            + peripheralFatigueScore * 0.22
            + centralProxyScore * 0.20
            + max(axialFatigueScore, lumbarFatigueScore) * 0.16
        ).hsClampedScore()

        let explanation = explanation(
            centralProxyScore: centralProxyScore,
            systemicFatigueScore: systemicFatigueScore,
            peripheralFatigueScore: peripheralFatigueScore,
            axialFatigueScore: axialFatigueScore,
            lumbarFatigueScore: lumbarFatigueScore,
            multiMuscleDrop: multiMuscleDrop,
            localOnlyDrop: localOnlyDrop
        )

        return NeuromuscularFatigueProfile(
            date: input.date,
            globalNeuromuscularFatigueScore: globalScore,
            centralFatigueProxyScore: centralProxyScore,
            peripheralFatigueScore: peripheralFatigueScore,
            systemicFatigueScore: systemicFatigueScore,
            axialFatigueScore: axialFatigueScore,
            lumbarFatigueScore: lumbarFatigueScore,
            psychologicalStrainScore: psychologicalStrainScore,
            highLoadExposureScore: highLoadExposureScore,
            failureExposureScore: failureExposureScore,
            sessionDensityScore: sessionDensityScore,
            confidence: confidence(for: input),
            explanation: explanation,
            detectedSignals: signals
        )
    }

    public func decision(for input: NeuromuscularFatigueInput) -> NeuromuscularFatigueDecision {
        let profile = profile(for: input)
        let classification = classification(for: profile, input: input)
        let action = action(for: classification, profile: profile, input: input)
        return NeuromuscularFatigueDecision(
            classification: classification,
            action: action,
            explanation: decisionExplanation(classification: classification, action: action, profile: profile),
            confidence: profile.confidence
        )
    }

    public func defaultNeuralDemandProfile(for exercise: PT3Core.Exercise) -> ExerciseNeuralDemandProfile {
        let name = exercise.canonicalName.lowercased()
        if containsAny(name, ["conventional deadlift", "sumo deadlift", "trap bar deadlift", "snatch-grip deadlift"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 10, skillDemand: 8, coordinationDemand: 8, axialDemand: 10, bracingDemand: 10, highLoadSuitability: 9, failureRiskMultiplier: 2.2, systemicCostMultiplier: 2.6)
        }
        if containsAny(name, ["romanian deadlift", "good morning", "stiff-leg deadlift"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 8.5, skillDemand: 7, coordinationDemand: 6, axialDemand: 8, bracingDemand: 8, highLoadSuitability: 7, failureRiskMultiplier: 2.2, systemicCostMultiplier: 2.2)
        }
        if containsAny(name, ["back squat", "low-bar squat", "front squat", "safety bar squat"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 8.5, skillDemand: 7, coordinationDemand: 7, axialDemand: 8, bracingDemand: 9, highLoadSuitability: 8, failureRiskMultiplier: 1.8, systemicCostMultiplier: 2.1)
        }
        if containsAny(name, ["barbell overhead press", "push press"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 8, skillDemand: 7, coordinationDemand: 7, axialDemand: 5, bracingDemand: 7, highLoadSuitability: 7, failureRiskMultiplier: 1.7, systemicCostMultiplier: 1.8)
        }
        if containsAny(name, ["weighted pull-up", "pendlay row", "barbell row"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 7.5, skillDemand: 6, coordinationDemand: 6, axialDemand: name.contains("row") ? 6 : 2, bracingDemand: name.contains("row") ? 7 : 4, highLoadSuitability: 7, failureRiskMultiplier: 1.7, systemicCostMultiplier: 1.8)
        }
        if containsAny(name, ["walking lunge", "bulgarian split squat"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 7, skillDemand: 7, coordinationDemand: 8, axialDemand: 5, bracingDemand: 6, highLoadSuitability: 6, failureRiskMultiplier: 1.8, systemicCostMultiplier: 1.8)
        }
        if containsAny(name, ["machine chest press", "smith machine incline press", "chest-supported row", "machine row", "lat pulldown", "hack squat", "pendulum squat", "leg press"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 3.5, skillDemand: 2.5, coordinationDemand: 2.5, axialDemand: 2.5, bracingDemand: 3, highLoadSuitability: 7, failureRiskMultiplier: 1.3, systemicCostMultiplier: 1.1)
        }
        if containsAny(name, ["leg extension", "seated leg curl", "lying leg curl", "machine lateral raise", "cable lateral raise", "cable curl", "pushdown", "pec deck"]) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 2, skillDemand: 2, coordinationDemand: 2, axialDemand: 0.5, bracingDemand: 1, highLoadSuitability: 3, failureRiskMultiplier: 1.0, systemicCostMultiplier: 0.8)
        }
        if exercise.movementPattern == .hinge {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 7, skillDemand: 6, coordinationDemand: 6, axialDemand: 7, bracingDemand: 7, highLoadSuitability: 7, failureRiskMultiplier: 2.0, systemicCostMultiplier: 2.0)
        }
        if exercise.movementPattern == .squat || exercise.movementPattern == .lunge {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 6.5, skillDemand: 5, coordinationDemand: 5, axialDemand: 5, bracingDemand: 6, highLoadSuitability: 6, failureRiskMultiplier: 1.7, systemicCostMultiplier: 1.6)
        }
        if exercise.equipment.contains(.machine) || exercise.equipment.contains(.cable) {
            return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 2.5, skillDemand: 2, coordinationDemand: 2, axialDemand: 1, bracingDemand: 1.5, highLoadSuitability: 4, failureRiskMultiplier: exercise.movementPattern == .horizontalPush ? 1.3 : 1.0, systemicCostMultiplier: 1.0)
        }
        return ExerciseNeuralDemandProfile(exerciseId: exercise.id, neuralDemand: 5, skillDemand: 4, coordinationDemand: 4, axialDemand: 3, bracingDemand: 4, highLoadSuitability: 5, failureRiskMultiplier: 1.4, systemicCostMultiplier: 1.3)
    }

    public func failureCostMultiplier(
        exercise: PT3Core.Exercise,
        neuralDemandProfile: ExerciseNeuralDemandProfile? = nil,
        rir: Double,
        painScore: Double = 0
    ) -> Double {
        let profile = neuralDemandProfile ?? defaultNeuralDemandProfile(for: exercise)
        let name = exercise.canonicalName.lowercased()
        var multiplier: Double
        if exercise.movementPattern == .hinge || containsAny(name, ["deadlift", "romanian deadlift", "good morning"]) {
            multiplier = 2.2
        } else if exercise.movementPattern == .squat || exercise.movementPattern == .lunge {
            multiplier = 1.8
        } else if exercise.equipment.contains(.barbell) && (exercise.movementPattern == .horizontalPush || exercise.movementPattern == .verticalPush) {
            multiplier = 1.5
        } else if exercise.equipment.contains(.machine) && [MovementPattern.horizontalPush, .verticalPush, .horizontalPull, .verticalPull, .squat].contains(exercise.movementPattern) {
            multiplier = 1.3
        } else {
            multiplier = 1.0
        }
        if profile.skillDemand >= 7 || profile.coordinationDemand >= 7 {
            multiplier += profile.skillDemand >= 8 ? 0.5 : 0.2
        }
        if painScore > 4 {
            multiplier += 0.5
        }
        let proximity = rir <= 0 ? 1.0 : max(0.15, 1.0 - min(rir, 6) * 0.14)
        return (multiplier * proximity).hsClamped(to: 0...4)
    }

    public func recommendedSubstitutions(
        for currentExerciseIds: [EntityID],
        targetMusclesByExerciseId: [EntityID: MuscleId],
        input: NeuromuscularFatigueInput,
        muscleStatuses: [MuscleId: MuscleTargetStatus] = [:],
        exercisesById: [EntityID: PT3Core.Exercise],
        neuralDemandProfilesByExerciseId: [EntityID: ExerciseNeuralDemandProfile]? = nil
    ) -> [NeuromuscularExerciseSubstitution] {
        let profile = profile(for: input)
        let decision = decision(for: input)
        let profileLookup = neuralDemandProfilesByExerciseId ?? defaultNeuralDemandProfiles(for: exercisesById)
        let highSystemic = profile.systemicFatigueScore >= configuration.neuromuscularFatigue.highScore
        let hamstringsLocalHigh = localFatigueHigh(for: MuscleID.bicepsFemoris, input: input)
            || localFatigueHigh(for: MuscleID.semitendinosus, input: input)
            || localFatigueHigh(for: MuscleID.semimembranosus, input: input)

        return currentExerciseIds.compactMap { exerciseId in
            guard let exercise = exercisesById[exerciseId] else { return nil }
            let target = targetMusclesByExerciseId[exerciseId]
            let demand = profileLookup[exerciseId] ?? defaultNeuralDemandProfile(for: exercise)
            let underdosedButSystemicHigh = target.flatMap { muscleStatuses[$0] } == .underdosed && highSystemic
            let shouldReplace = decision.action == .replaceHighNeuralDemandExercise
                || decision.action == .reduceAxialLoading
                || underdosedButSystemicHigh
                || (hamstringsLocalHigh && isHamstringHinge(exercise))
                || (profile.axialFatigueScore >= configuration.neuromuscularFatigue.highAxialScore && demand.axialDemand >= 6)
            guard shouldReplace, demand.neuralDemand >= configuration.neuromuscularFatigue.highNeuralDemandThreshold || underdosedButSystemicHigh || isHamstringHinge(exercise) else {
                return nil
            }
            guard let replacement = lowerSystemicAlternative(for: exercise, targetMuscleId: target) else { return nil }
            let reason: String
            if underdosedButSystemicHigh {
                reason = "Doelspier staat onder target, maar de systemische herstelbelasting is hoog; voeg geen volume toe en kies een betere stimulus-to-fatigue oefening."
            } else if hamstringsLocalHigh && isHamstringHinge(exercise) {
                reason = "Hamstrings tonen lokale vermoeidheid; vervang de hinge tijdelijk door directe leg-curl stimulus zonder full-body deload."
            } else {
                reason = "Hoge neuromusculaire herstelbelasting; behoud doelspierstimulus via een lagere systemische belasting."
            }
            return NeuromuscularExerciseSubstitution(
                currentExerciseId: exercise.id,
                replacementExerciseId: replacement,
                targetMuscleId: target,
                reason: reason,
                avoidsFullBodyDeload: decision.action != .deload || hamstringsLocalHigh
            )
        }
    }
}

private extension NeuromuscularFatigueService {
    func highLoadExposureScore(_ input: NeuromuscularFatigueInput) -> Double {
        min(100, Double(input.highLoadSetsLast7Days) * 4 + Double(input.compoundSetsLast7Days) * 2.2)
    }

    func failureExposureScore(_ input: NeuromuscularFatigueInput) -> Double {
        min(100, Double(input.setsToFailureLast7Days) * 12)
    }

    func sessionDensityScore(_ input: NeuromuscularFatigueInput) -> Double {
        let weekly = min(100, Double(input.completedWorkoutsLast7Days) / 7.0 * 100)
        let rolling = min(100, Double(input.completedWorkoutsLast14Days) / 12.0 * 100)
        return weekly * 0.70 + rolling * 0.30
    }

    func axialFatigueScore(_ input: NeuromuscularFatigueInput) -> Double {
        min(100, Double(input.axialLoadedSetsLast7Days) * 5 + Double(input.heavySquatSetsLast7Days) * 8 + Double(input.heavyHingeSetsLast7Days) * 9)
    }

    func lumbarFatigueScore(_ input: NeuromuscularFatigueInput) -> Double {
        min(100, Double(input.heavyHingeSetsLast7Days) * 13 + Double(input.heavySquatSetsLast7Days) * 6 + Double(input.axialLoadedSetsLast7Days) * 2.5)
    }

    func psychologicalStrainScore(_ input: NeuromuscularFatigueInput) -> Double {
        var score = 0.0
        if let motivation = input.motivationScore {
            score += max(0, 10 - motivation) * 7
        }
        if let readiness = input.subjectiveReadiness {
            score += max(0, 6 - readiness) * 7
        }
        if let sessionRPE = input.sessionRPEAverage {
            score += max(0, sessionRPE - 7) * 10
        }
        return score.hsClampedScore()
    }

    func peripheralFatigueScore(_ input: NeuromuscularFatigueInput, localOnlyDrop: Bool, multiMuscleDrop: Bool) -> Double {
        let soreness = input.sorenessByMuscle.values.map { $0 * 10 }.max() ?? 0
        let pain = input.painScores.values.map { $0 * 9 }.max() ?? 0
        let localPerformance = input.performanceDropsAcrossMuscles.values.map { $0 * 600 }.max() ?? 0
        let base = max(soreness, pain, localPerformance)
        if localOnlyDrop && !multiMuscleDrop { return min(100, base + 15) }
        return base.hsClampedScore()
    }

    func centralFatigueProxyScore(
        _ input: NeuromuscularFatigueInput,
        multiMuscleDrop: Bool,
        highLoadExposureScore: Double,
        failureExposureScore: Double,
        sessionDensityScore: Double,
        psychologicalStrainScore: Double
    ) -> Double {
        let performance = multiMuscleDrop ? 70.0 : 0.0
        let rpe = max(0, ((input.sessionRPEAverage ?? 0) - 6.5) / 3.5 * 70)
        let readiness = max(0, (6 - (input.subjectiveReadiness ?? 6)) / 6 * 70)
        let sleep = input.sleepTrend.penaltyScore
        let hrv = input.hrvTrend.penaltyScore
        let rhr = input.restingHeartRateTrend.penaltyScore
        let exposure = max(highLoadExposureScore, failureExposureScore) * 0.55
        let density = sessionDensityScore * 0.35
        let psychological = psychologicalStrainScore * 0.55
        var score = (
            performance * 0.24
            + rpe * 0.13
            + readiness * 0.13
            + sleep * 0.12
            + hrv * 0.10
            + rhr * 0.10
            + exposure * 0.09
            + density * 0.04
            + psychological * 0.05
        )
        if multiMuscleDrop && input.sleepTrend.isMeaningfullyNegative && (input.sessionRPEAverage ?? 0) >= configuration.neuromuscularFatigue.highSessionRPE {
            score += 14
        }
        if multiMuscleDrop && input.hrvTrend.isMeaningfullyNegative && input.restingHeartRateTrend.isMeaningfullyNegative {
            score += 6
        }
        return score.hsClampedScore()
    }

    func cappedCentralProxyScore(
        _ score: Double,
        input: NeuromuscularFatigueInput,
        multiMuscleDrop: Bool,
        localOnlyDrop: Bool
    ) -> Double {
        let centralSignalCount = [
            multiMuscleDrop,
            (input.sessionRPEAverage ?? 0) >= configuration.neuromuscularFatigue.highSessionRPE,
            (input.subjectiveReadiness ?? 10) <= configuration.neuromuscularFatigue.lowReadiness,
            input.sleepTrend.isMeaningfullyNegative,
            input.hrvTrend.isMeaningfullyNegative,
            input.restingHeartRateTrend.isMeaningfullyNegative,
            input.highLoadSetsLast7Days >= 12 || input.compoundSetsLast7Days >= 24,
            input.setsToFailureLast7Days >= 6,
            input.completedWorkoutsLast7Days >= 6,
            (input.motivationScore ?? 10) <= 4
        ].filter { $0 }.count

        let hrvOnly = input.hrvTrend.isMeaningfullyNegative && centralSignalCount == 1
        if hrvOnly {
            return min(score, configuration.neuromuscularFatigue.hrvOnlyCentralProxyCap)
        }
        if localOnlyDrop && !multiMuscleDrop {
            return min(score, configuration.neuromuscularFatigue.singleMuscleCentralProxyCap)
        }
        if centralSignalCount < configuration.neuromuscularFatigue.centralProxyMinimumSignalsForHigh {
            return min(score, configuration.neuromuscularFatigue.highScore - 1)
        }
        return score
    }

    func classification(for profile: NeuromuscularFatigueProfile, input: NeuromuscularFatigueInput) -> NeuromuscularFatigueClassification {
        let score = profile.globalNeuromuscularFatigueScore
        if score >= configuration.neuromuscularFatigue.excessiveScore
            && profile.centralFatigueProxyScore >= configuration.neuromuscularFatigue.highScore
            && profile.systemicFatigueScore >= configuration.neuromuscularFatigue.highScore {
            return .excessive
        }
        if score >= configuration.neuromuscularFatigue.highScore
            || (profile.systemicFatigueScore >= configuration.neuromuscularFatigue.highScore && profile.centralFatigueProxyScore >= configuration.neuromuscularFatigue.highScore) {
            return .high
        }
        if score >= configuration.neuromuscularFatigue.elevatedScore
            || profile.axialFatigueScore >= configuration.neuromuscularFatigue.highAxialScore
            || profile.lumbarFatigueScore >= configuration.neuromuscularFatigue.highLumbarScore {
            return .elevated
        }
        if score < 25 { return .low }
        return .normal
    }

    func action(
        for classification: NeuromuscularFatigueClassification,
        profile: NeuromuscularFatigueProfile,
        input: NeuromuscularFatigueInput
    ) -> NeuromuscularFatigueAction {
        if classification == .excessive { return .deload }
        if profile.axialFatigueScore >= configuration.neuromuscularFatigue.highAxialScore || profile.lumbarFatigueScore >= configuration.neuromuscularFatigue.highLumbarScore {
            return profile.centralFatigueProxyScore >= configuration.neuromuscularFatigue.highScore ? .reduceAxialLoading : .replaceHighNeuralDemandExercise
        }
        if classification == .high { return .reduceFailureExposure }
        if profile.failureExposureScore >= configuration.neuromuscularFatigue.highScore { return .reduceFailureExposure }
        if classification == .elevated { return .extendRest }
        return .noChange
    }

    func confidence(for input: NeuromuscularFatigueInput) -> Double {
        var signals = 0
        signals += input.sessionRPEAverage == nil ? 0 : 1
        signals += input.subjectiveReadiness == nil ? 0 : 1
        signals += input.motivationScore == nil ? 0 : 1
        signals += input.sleepTrend == .neutral ? 0 : 1
        signals += input.hrvTrend == .neutral ? 0 : 1
        signals += input.restingHeartRateTrend == .neutral ? 0 : 1
        signals += input.performanceDropsAcrossMuscles.isEmpty ? 0 : 1
        signals += input.sorenessByMuscle.isEmpty ? 0 : 1
        signals += input.painScores.isEmpty ? 0 : 1
        return (0.45 + Double(signals) * 0.055).hsClamped01()
    }

    func explanation(
        centralProxyScore: Double,
        systemicFatigueScore: Double,
        peripheralFatigueScore: Double,
        axialFatigueScore: Double,
        lumbarFatigueScore: Double,
        multiMuscleDrop: Bool,
        localOnlyDrop: Bool
    ) -> String {
        if multiMuscleDrop && systemicFatigueScore >= configuration.neuromuscularFatigue.highScore {
            return "Je globale herstelbelasting is hoog: prestaties dalen in meerdere spiergroepen en herstel-/belastingproxy's wijzen dezelfde kant op. Behandel dit als neuromusculaire vermoeidheid, niet als een harde centrale diagnose."
        }
        if localOnlyDrop && peripheralFatigueScore > centralProxyScore {
            return "De vermoeidheid lijkt vooral lokaal/perifeer: een spiergroep presteert minder, terwijl centrale vermoeidheidsindicatoren niet overtuigend verhoogd zijn."
        }
        if axialFatigueScore >= configuration.neuromuscularFatigue.highAxialScore || lumbarFatigueScore >= configuration.neuromuscularFatigue.highLumbarScore {
            return "Axiale/lumbale herstelbelasting is hoog door zware squat-, hinge- of bracing-belasting. Verlaag vooral die oefeningskosten voordat je totale trainingsvolume verhoogt."
        }
        return "Neuromusculaire vermoeidheid is ingeschat via gecombineerde prestatie-, herstel-, belasting- en subjectieve signalen. Geen enkel signaal bepaalt de uitkomst alleen."
    }

    func decisionExplanation(
        classification: NeuromuscularFatigueClassification,
        action: NeuromuscularFatigueAction,
        profile: NeuromuscularFatigueProfile
    ) -> String {
        switch action {
        case .deload:
            return "Je globale herstelbelasting is zeer hoog. Advies: deload met minder volume, geen sets tot falen en geen PR-pogingen."
        case .reduceAxialLoading:
            return "Axiale/lumbale herstelbelasting is hoog. Advies: minder zware barbell-compounds en dezelfde doelspieren trainen via stabielere machines/kabels."
        case .replaceHighNeuralDemandExercise:
            return "Kies tijdelijk lagere neuromusculaire kosten: vervang high-demand lifts door stabielere varianten met vergelijkbare doelspierprikkel."
        case .reduceFailureExposure:
            return "Neuromusculaire vermoeidheid is verhoogd. Advies: minder RIR 0-sets, geen zware compounds tot falen en rusttijden verlengen."
        case .extendRest:
            return "Herstelbelasting is verhoogd maar niet deload-waardig. Verleng rusttijden en beperk optionele failure exposure."
        case .reduceVolume:
            return "Verlaag optionele sets terwijl techniek en ROM prioriteit houden."
        case .noChange:
            return "Geen duidelijke globale neuromusculaire vermoeidheid. Behoud het plan en blijf lokale signalen monitoren."
        }
    }

    func defaultNeuralDemandProfiles(for exercisesById: [EntityID: PT3Core.Exercise]) -> [EntityID: ExerciseNeuralDemandProfile] {
        Dictionary(uniqueKeysWithValues: exercisesById.values.map { ($0.id, defaultNeuralDemandProfile(for: $0)) })
    }

    func lowerSystemicAlternative(for exercise: PT3Core.Exercise, targetMuscleId: MuscleId?) -> EntityID? {
        let name = exercise.canonicalName.lowercased()
        if containsAny(name, ["barbell row", "pendlay row"]) {
            return ExerciseSeedData.exerciseID(for: "Chest-Supported Dumbbell Row")
        }
        if isHamstringHinge(exercise) {
            return ExerciseSeedData.exerciseID(for: "Seated Leg Curl")
        }
        if containsAny(name, ["back squat", "low-bar squat", "front squat", "safety bar squat"]) {
            return ExerciseSeedData.exerciseID(for: "Hack Squat")
        }
        if containsAny(name, ["deadlift", "rack pull"]) {
            if let targetMuscleId, targetMuscleId == MuscleID.latsLower || targetMuscleId == MuscleID.latsUpper {
                return ExerciseSeedData.exerciseID(for: "Cable Pullover")
            }
            if let targetMuscleId, targetMuscleId.hasHamstringID {
                return ExerciseSeedData.exerciseID(for: "Seated Leg Curl")
            }
            return ExerciseSeedData.exerciseID(for: "Machine Row")
        }
        if containsAny(name, ["barbell overhead press", "push press"]) {
            return ExerciseSeedData.exerciseID(for: "Machine Shoulder Press")
        }
        if name.contains("weighted pull-up") {
            return ExerciseSeedData.exerciseID(for: "Lat Pulldown")
        }
        if name.contains("bulgarian split squat") || name.contains("walking lunge") {
            return ExerciseSeedData.exerciseID(for: "Leg Press")
        }
        return nil
    }

    func isHamstringHinge(_ exercise: PT3Core.Exercise) -> Bool {
        let name = exercise.canonicalName.lowercased()
        return containsAny(name, ["romanian deadlift", "stiff-leg deadlift", "good morning"])
    }

    func localFatigueHigh(for muscleId: MuscleId, input: NeuromuscularFatigueInput) -> Bool {
        (input.performanceDropsAcrossMuscles[muscleId] ?? 0) >= configuration.neuromuscularFatigue.meaningfulPerformanceDrop
            || (input.sorenessByMuscle[muscleId] ?? 0) >= configuration.neuromuscularFatigue.highSoreness
            || (input.painScores[muscleId] ?? 0) > configuration.neuromuscularFatigue.highPain
    }

    func muscleFamily(for muscleId: MuscleId) -> String {
        if muscleId.contains("pec") || muscleId.contains("chest") { return "chest" }
        if muscleId.contains("lat") || muscleId.contains("trap") || muscleId.contains("rhomboid") || muscleId.contains("teres") { return "back" }
        if muscleId.contains("delt") { return "shoulders" }
        if muscleId.contains("biceps") || muscleId.contains("brachialis") { return "biceps" }
        if muscleId.contains("triceps") { return "triceps" }
        if muscleId.contains("vastus") || muscleId.contains("rectus-femoris") { return "quads" }
        if muscleId.hasHamstringID { return "hamstrings" }
        if muscleId.contains("glute") { return "glutes" }
        if muscleId.contains("gastrocnemius") || muscleId.contains("soleus") { return "calves" }
        return muscleId
    }

    func containsAny(_ text: String, _ tokens: [String]) -> Bool {
        tokens.contains { text.contains($0) }
    }
}

private extension String {
    var hasHamstringID: Bool {
        self == MuscleID.bicepsFemoris || self == MuscleID.semitendinosus || self == MuscleID.semimembranosus
    }
}
