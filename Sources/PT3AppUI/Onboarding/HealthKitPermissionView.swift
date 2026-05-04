#if canImport(SwiftUI)
import SwiftUI

public struct HealthKitPermissionView: View {
    @Binding var useHealthKit: Bool

    public init(useHealthKit: Binding<Bool>) {
        _useHealthKit = useHealthKit
    }

    public var body: some View {
        PT3PermissionCard(
            title: "HealthKit lokaal gebruiken",
            message: "HRV, rusthartslag en slaap blijven standaard lokaal. Sync vraagt later expliciete toestemming.",
            actionTitle: useHealthKit ? "Ingeschakeld" : "Inschakelen"
        ) {
            useHealthKit.toggle()
        }
    }
}
#endif
