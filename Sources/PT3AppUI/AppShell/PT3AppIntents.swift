#if canImport(AppIntents)
import AppIntents

public struct StartTodayWorkoutIntent: AppIntent {
    public static var title: LocalizedStringResource = "Start PT 3.0 workout"
    public static var description = IntentDescription("Start de geplande training van vandaag in PT 3.0.")
    public static var openAppWhenRun: Bool = true

    public init() {}

    public func perform() async throws -> some IntentResult {
        .result(dialog: "PT 3.0 wordt geopend voor je workout.")
    }
}

public struct PT3ShortcutsProvider: AppShortcutsProvider {
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartTodayWorkoutIntent(),
            phrases: [
                "Start mijn \(.applicationName) workout",
                "Open \(.applicationName) training"
            ],
            shortTitle: "Start workout",
            systemImageName: "figure.strengthtraining.traditional"
        )
    }
}
#endif
