#if canImport(SwiftUI)
import Foundation

public struct CardioPrescriptionViewModel {
    public init() {}

    public func recoveryWalk(readinessScore: Double, heartRateZoneConfidence: Double) -> CardioPrescriptionUIState {
        let usesFallback = heartRateZoneConfidence < 0.45
        return CardioPrescriptionUIState(
            title: "35 minuten wandelen",
            goal: "Herstel + cardio basis",
            duration: readinessScore < 45 ? "20-30 min" : "30-40 min",
            intensity: usesFallback ? "RPE 2-4 · je moet makkelijk kunnen praten" : "Lage aerobe zone",
            timing: "Flexibel, liever niet als prestatiejacht",
            interferenceRisk: "Laag",
            watchInstructions: "Toon hartslag, duur en zachte haptic bij afronden.",
            usesTalkTestFallback: usesFallback
        )
    }
}
#endif
