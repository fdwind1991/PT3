#if canImport(SwiftUI)
import SwiftUI

public struct ProfileBasicsStepView: View {
    @Bindable private var viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Hoe mogen we je noemen?")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                TextField("Naam", text: $viewModel.displayName)
                    .textFieldStyle(.roundedBorder)
                TextField("Roepnaam optioneel", text: $viewModel.preferredName)
                    .textFieldStyle(.roundedBorder)
                Text("Je kunt dit later aanpassen.")
                    .font(PT3Typography.caption)
                    .foregroundStyle(PT3Colors.textSecondary)
            }
        }
    }
}
#endif
