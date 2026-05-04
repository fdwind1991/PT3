#if canImport(SwiftUI) && DEBUG
import SwiftUI

struct WatchWorkoutPreview: PreviewProvider {
    static var previews: some View {
        Group {
            WatchRestTimerView(seconds: 90, nextSetLabel: "Volgende set · Cable Lateral Raise")
                .previewDisplayName("Watch timer")
            WatchCardioPrescriptionView(currentHeartRate: 118, targetRange: nil, elapsedMinutes: 12, durationMinutes: 35)
                .previewDisplayName("Watch cardio")
        }
    }
}
#endif
