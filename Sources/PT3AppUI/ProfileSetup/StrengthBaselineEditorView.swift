#if canImport(SwiftUI)
import SwiftUI
import PT3Core

public struct StrengthBaselineEditorView: View {
    @State private var liftName = "Bench Press"
    @State private var movementPattern: MovementPattern = .horizontalPush
    @State private var loadText = ""
    @State private var repsText = ""
    private let onAdd: (StrengthBaselineEntry) -> Void

    public init(onAdd: @escaping (StrengthBaselineEntry) -> Void) {
        self.onAdd = onAdd
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            TextField("Oefening", text: $liftName)
                .textFieldStyle(.roundedBorder)
            Picker("Bewegingspatroon", selection: $movementPattern) {
                ForEach(StrengthBaselineMovementOption.profileSetupDefaults) { option in
                    Text(option.displayName).tag(option.movementPattern)
                }
            }
            .onChange(of: movementPattern) { _, newValue in
                if let option = StrengthBaselineMovementOption.profileSetupDefaults.first(where: { $0.movementPattern == newValue }) {
                    liftName = option.defaultLiftName
                }
            }
            HStack {
                TextField("kg", text: $loadText)
                    .textFieldStyle(.roundedBorder)
                TextField("reps", text: $repsText)
                    .textFieldStyle(.roundedBorder)
            }
            PT3SecondaryButton("Baseline toevoegen", systemImage: "plus") {
                let load = Double(loadText.replacingOccurrences(of: ",", with: ".")) ?? 0
                let reps = Int(repsText) ?? 0
                onAdd(
                    StrengthBaselineEntry(
                        userId: "profile-setup-draft",
                        movementPattern: movementPattern,
                        canonicalLiftName: liftName,
                        loadKg: load,
                        reps: reps
                    )
                )
                loadText = ""
                repsText = ""
            }
        }
    }
}
#endif
