#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct ExerciseBiomechanicsCard: View {
    var exercise: Exercise

    public init(exercise: Exercise) {
        self.exercise = exercise
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Biomechanica")
                    .font(PT3Typography.sectionTitle)
                PT3SignalRow(title: "Resistance profile", value: exercise.resistanceProfile.rawValue, explanation: "Geschatte belasting over ROM", systemImage: "waveform.path", tint: PT3Colors.accentRecovery)
                PT3SignalRow(title: "Hardste positie", value: exercise.hardestPosition.rawValue, explanation: "Default estimate, machine-specifiek kan verschillen", systemImage: "scope", tint: PT3Colors.accentEnergy)
                PT3SignalRow(title: "Lengtebias", value: exercise.muscleLengthBias.rawValue, explanation: "Los getrackt, niet blind extra score", systemImage: "arrow.left.and.right", tint: PT3Colors.accentCardio)
                PT3SignalRow(title: "Fatigue", value: "\(exercise.fatigueCost)/10", explanation: "Lokale en systemische kost voor programmering", systemImage: PT3Symbols.signal, tint: PT3Colors.accentWarning)
                PT3SignalRow(title: "Joint stress", value: "\(Int(exercise.jointStress.maxScore))/10", explanation: "Gebruik pijnscore als persoonlijke correctie", systemImage: PT3Symbols.warning, tint: exercise.jointStress.maxScore >= 6 ? PT3Colors.accentRisk : PT3Colors.accentSuccess)
            }
        }
    }
}
#endif
