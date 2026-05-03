#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    private var environment: PT3AppEnvironment

    @State private var name = ""
    @State private var bodyweight = 82.0
    @State private var trainingExperience: TrainingExperience = .advanced
    @State private var goal: TrainingGoal = .hypertrophy
    @State private var useHealthKit = true
    @State private var hasAppleWatch = true
    @State private var injuryNotes = ""

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        NavigationStack {
            Form {
                Section("Profiel") {
                    TextField("Naam", text: $name)
                        .textContentType(.name)
                    Stepper(value: $bodyweight, in: 40...160, step: 0.5) {
                        LabeledContent("Lichaamsgewicht", value: String(format: "%.1f kg", bodyweight))
                    }
                    Picker("Niveau", selection: $trainingExperience) {
                        Text("Gevorderd").tag(TrainingExperience.advanced)
                        Text("Intermediate").tag(TrainingExperience.intermediate)
                        Text("Elite").tag(TrainingExperience.elite)
                        Text("Beginner").tag(TrainingExperience.beginner)
                    }
                    Picker("Doel", selection: $goal) {
                        Text("Hypertrofie").tag(TrainingGoal.hypertrophy)
                        Text("Kracht").tag(TrainingGoal.strength)
                        Text("Recomp").tag(TrainingGoal.recomp)
                        Text("Onderhoud").tag(TrainingGoal.maintenance)
                    }
                }

                Section("Training") {
                    LabeledContent("Split", value: "PPL A/B")
                    LabeledContent("Frequentie", value: "6x per week")
                    TextField("Blessures of beperkingen", text: $injuryNotes, axis: .vertical)
                }

                Section("Privacy en apparaten") {
                    Toggle("HealthKit gebruiken", isOn: $useHealthKit)
                    Toggle("Apple Watch beschikbaar", isOn: $hasAppleWatch)
                    Text("Health-data wordt standaard alleen lokaal gebruikt. Synchronisatie kan later expliciet worden aangezet.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("PT 3.0")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start") {
                        let constraints = injuryNotes
                            .split(separator: ",")
                            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                            .filter { !$0.isEmpty }
                        environment.completeOnboarding(profile: UserProfile(
                            name: name.isEmpty ? "Atleet" : name,
                            bodyweightKg: bodyweight,
                            trainingExperience: trainingExperience,
                            goal: goal,
                            preferredSplit: .pplAB,
                            injuryConstraints: constraints
                        ))
                        environment.privacySettings.useHealthDataLocallyOnly = true
                        environment.privacySettings.allowHealthDataSync = false
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
        }
    }
}
#endif
