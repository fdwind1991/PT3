#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public enum PT3Tab: String, CaseIterable, Identifiable {
    case today
    case workout
    case muscles
    case progress
    case recovery
    case settings

    public var id: String { rawValue }

    @ViewBuilder
    var label: some View {
        switch self {
        case .today:
            Label("Vandaag", systemImage: "sun.max")
        case .workout:
            Label("Workout", systemImage: "figure.strengthtraining.traditional")
        case .muscles:
            Label("Spieren", systemImage: "chart.bar.xaxis")
        case .progress:
            Label("Progressie", systemImage: "chart.line.uptrend.xyaxis")
        case .recovery:
            Label("Herstel", systemImage: "heart")
        case .settings:
            Label("Instellingen", systemImage: "gearshape")
        }
    }
}

public struct PT3RootView: View {
    @State private var environment = PT3AppEnvironment()
    @State private var selectedTab: PT3Tab = .today
    @State private var showOnboarding = true

    public init() {}

    public var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                TodayDashboardView(environment: environment, selectedTab: $selectedTab)
            }
            .tabItem { PT3Tab.today.label }
            .tag(PT3Tab.today)

            NavigationStack {
                WorkoutDashboardView(environment: environment)
            }
            .tabItem { PT3Tab.workout.label }
            .tag(PT3Tab.workout)

            NavigationStack {
                MuscleAnalyticsDashboardView(environment: environment)
            }
            .tabItem { PT3Tab.muscles.label }
            .tag(PT3Tab.muscles)

            NavigationStack {
                ProgressDashboardView(environment: environment)
            }
            .tabItem { PT3Tab.progress.label }
            .tag(PT3Tab.progress)

            NavigationStack {
                RecoveryDashboardView(environment: environment)
            }
            .tabItem { PT3Tab.recovery.label }
            .tag(PT3Tab.recovery)

            NavigationStack {
                PT3SettingsView(environment: environment)
            }
            .tabItem { PT3Tab.settings.label }
            .tag(PT3Tab.settings)
        }
        .tint(.accentColor)
        .sheet(isPresented: $showOnboarding) {
            OnboardingView(environment: environment)
                .presentationDetents([.large])
        }
    }
}

public struct PT3AppContainerView: View {
    public init() {}

    public var body: some View {
        PT3RootView()
    }
}
#endif
