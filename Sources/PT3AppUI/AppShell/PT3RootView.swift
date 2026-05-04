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
    @Environment(\.scenePhase) private var scenePhase
    @State private var environment = PT3AppEnvironment()
    @State private var selectedTab: PT3MainTab = .today
    @State private var activeSheet: PT3RootSheet?

    @MainActor
    public init() {
        _environment = State(initialValue: PT3AppEnvironment())
    }

    @MainActor
    public init(environment: PT3AppEnvironment) {
        _environment = State(initialValue: environment)
    }

    public var body: some View {
        ZStack {
            NavigationStack {
                currentTabView
            }
        }
        .animation(PT3Motion.tabTransition, value: selectedTab)
        .safeAreaInset(edge: .bottom) {
            PT3FloatingTabBar(
                selectedTab: $selectedTab,
                tabs: PT3MainTab.allCases,
                title: \.title,
                symbol: \.symbol
            )
            .padding(.bottom, 8)
        }
        .sheet(item: $activeSheet) { sheet in
            NavigationStack {
                switch sheet {
                case .exerciseLibrary:
                    ExerciseLibraryView(seed: environment.seed)
                case .settings:
                    PT3SettingsView(environment: environment)
                case .onboarding:
                    OnboardingView(environment: environment)
                }
            }
            .presentationDetents([.large])
        }
        .task {
            await environment.recoverSyncOnAppLaunch()
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .active:
                Task {
                    await environment.recoverSyncOnAppResume()
                }
            case .background:
                Task {
                    await environment.prepareSyncForAppBackground()
                }
            case .inactive:
                break
            @unknown default:
                break
            }
        }
    }

    @ViewBuilder
    private var currentTabView: some View {
        switch selectedTab {
        case .today:
            TodayView(
                environment: environment,
                onStartTraining: { selectedTab = .train },
                onOpenSettings: { activeSheet = .settings },
                onOpenLibrary: { activeSheet = .exerciseLibrary }
            )
        case .train:
            TrainView(environment: environment)
        case .insights:
            InsightsView(environment: environment)
        }
    }
}

public enum PT3MainTab: String, CaseIterable, Identifiable {
    case today
    case train
    case insights

    public var id: String { rawValue }

    var title: String {
        switch self {
        case .today: "Vandaag"
        case .train: "Train"
        case .insights: "Inzichten"
        }
    }

    var symbol: String {
        switch self {
        case .today: PT3Symbols.today
        case .train: PT3Symbols.train
        case .insights: PT3Symbols.insights
        }
    }
}

private enum PT3RootSheet: String, Identifiable {
    case exerciseLibrary
    case settings
    case onboarding

    var id: String { rawValue }
}

public struct PT3AppContainerView: View {
    private let environment: PT3AppEnvironment

    @MainActor
    public init() {
        self.environment = PT3AppEnvironment()
    }

    @MainActor
    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        PT3RootView(environment: environment)
    }
}
#endif
