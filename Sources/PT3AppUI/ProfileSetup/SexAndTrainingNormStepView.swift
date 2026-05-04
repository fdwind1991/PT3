#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct SexAndTrainingNormStepView: View {
    @Bindable private var viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 16) {
                Text("Geslacht voor trainingsnormen")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text("Dit gebruiken we alleen voor krachtvergelijkingen en startwaarden. Je echte programma wordt bepaald door prestaties, herstel en voorkeuren.")
                    .font(PT3Typography.body)
                    .foregroundStyle(PT3Colors.textSecondary)

                Picker("Genderidentiteit", selection: $viewModel.genderIdentity) {
                    ForEach(GenderIdentity.allCases, id: \.self) { value in
                        Text(label(for: value)).tag(value)
                    }
                }

                Picker("Trainingsnorm", selection: $viewModel.trainingNormSex) {
                    Text("Man").tag(TrainingNormSex.male)
                    Text("Vrouw").tag(TrainingNormSex.female)
                    Text("Niet invullen").tag(TrainingNormSex.unspecified)
                }
                .pickerStyle(.segmented)

                Picker("Biologische context optioneel", selection: $viewModel.biologicalSexForTraining) {
                    ForEach(BiologicalSexForTraining.allCases, id: \.self) { value in
                        Text(label(for: value)).tag(value)
                    }
                }

                PT3SecondaryButton("Overslaan", systemImage: "forward") {
                    viewModel.skipSexAndNorms()
                }
            }
        }
    }

    private func label(for value: GenderIdentity) -> String {
        switch value {
        case .male: "Man"
        case .female: "Vrouw"
        case .nonBinary: "Non-binair"
        case .selfDescribe: "Zelf omschrijven"
        case .preferNotToSay: "Zeg ik liever niet"
        case .notSet: "Niet ingevuld"
        }
    }

    private func label(for value: BiologicalSexForTraining) -> String {
        switch value {
        case .male: "Man"
        case .female: "Vrouw"
        case .other: "Anders"
        case .notSet: "Niet ingevuld"
        case .preferNotToSay: "Zeg ik liever niet"
        }
    }
}
#endif
