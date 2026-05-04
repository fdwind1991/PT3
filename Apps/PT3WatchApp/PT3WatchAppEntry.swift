import SwiftUI
import PT3Core
import PT3WatchApp

@main
struct PT3WatchAppEntry: App {
    var body: some Scene {
        WindowGroup {
            PT3WatchRootView()
        }
    }
}

private struct PT3WatchRootView: View {
    @State private var workoutViewModel: WatchWorkoutViewModel

    init() {
        _workoutViewModel = State(initialValue: PT3WatchDemoData.makeWorkoutViewModel())
    }

    var body: some View {
        TabView {
            WatchTodaySummaryView(
                dayType: "Vandaag",
                headline: "Push rustig",
                reason: "Demo-data. Log sets offline en synchroniseer later.",
                actionTitle: "Start"
            ) {}

            PT3WatchWorkoutView(viewModel: workoutViewModel)

            WatchCardioPrescriptionView(
                currentHeartRate: nil,
                targetRange: nil,
                elapsedMinutes: 0,
                durationMinutes: 35
            )
        }
        .tabViewStyle(.verticalPage)
    }
}

private enum PT3WatchDemoData {
    @MainActor
    static func makeWorkoutViewModel() -> WatchWorkoutViewModel {
        let profile = UserProfile(
            name: "Atleet",
            bodyweightKg: 82,
            trainingExperience: .advanced,
            goal: .hypertrophy,
            preferredSplit: .pplAB
        )
        let plan = PPLABTemplateGenerator().makeDefaultPlan(
            request: ProgramTemplateRequest(userId: profile.id)
        )
        let day = plan.templateDays.first { $0.dayType == .pushA } ?? plan.templateDays[0]
        let session = PPLABTemplateGenerator().makeSession(from: day, userId: profile.id)
        let seed = ExerciseSeedData.makeSeed()
        let exercise = session.exercises.first.flatMap { seed.exercisesByID[$0.exerciseId] }
        return WatchWorkoutViewModel(session: session, exercise: exercise)
    }
}
