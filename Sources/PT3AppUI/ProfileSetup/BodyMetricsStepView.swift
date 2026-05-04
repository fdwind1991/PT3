#if canImport(SwiftUI)
import SwiftUI

public struct BodyMetricsStepView: View {
    @Bindable private var viewModel: ProfileSetupViewModel

    public init(viewModel: ProfileSetupViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Text("Lichaamsdata")
                    .font(PT3Typography.sectionTitle)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text("Lichaamsgewicht helpt om kracht relatief te beoordelen. Je kunt alles overslaan.")
                    .font(PT3Typography.body)
                    .foregroundStyle(PT3Colors.textSecondary)
                BodyMetricEditorView(title: "Gewicht", unit: "kg", text: $viewModel.bodyMassKgText)
                BodyMetricEditorView(title: "Lengte", unit: "cm", text: $viewModel.heightCmText)
                BodyMetricEditorView(title: "Vetpercentage optioneel", unit: "%", text: $viewModel.bodyFatPercentageText)
                BodyMetricEditorView(title: "Vetvrije massa optioneel", unit: "kg", text: $viewModel.leanBodyMassKgText)
            }
        }
    }
}
#endif
