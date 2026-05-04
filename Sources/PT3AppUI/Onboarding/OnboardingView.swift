#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct OnboardingView: View {
    private var environment: PT3AppEnvironment

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        OnboardingFlowView(environment: environment)
    }
}
#endif
