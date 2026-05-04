#if canImport(SwiftUI)
import SwiftUI
import UniformTypeIdentifiers

public struct StrongImportSettingsView: View {
    private var environment: PT3AppEnvironment
    @State private var viewModel = StrongImportSettingsViewModel()
    @State private var fileImporterPresented = false

    public init(environment: PT3AppEnvironment) {
        self.environment = environment
    }

    public var body: some View {
        Form {
            Section("Strong") {
                Button {
                    fileImporterPresented = true
                } label: {
                    Label("Strong CSV kiezen", systemImage: "doc.badge.plus")
                }

                if let selectedFileName = viewModel.selectedFileName {
                    LabeledContent("Bestand", value: selectedFileName)
                }

                if viewModel.phase == .loading {
                    ProgressView("CSV voorbereiden")
                }
            }

            if let summary = viewModel.summaryState {
                Section("Preview") {
                    LabeledContent("Sessies", value: summary.sessions)
                    LabeledContent("Oefeningen", value: summary.exercises)
                    LabeledContent("Sets", value: summary.sets)
                    LabeledContent("Overgeslagen rijen", value: summary.skipped)
                    LabeledContent("Automatisch gemapt", value: summary.automaticMappings)
                    LabeledContent("Te controleren", value: summary.reviewMappings)
                }
            }

            if !viewModel.mappingRows.isEmpty {
                Section("Oefening-mapping") {
                    ForEach(viewModel.mappingRows) { mapping in
                        StrongExerciseMappingRow(mapping: mapping)
                    }
                }
            }

            if !viewModel.warningRows.isEmpty {
                Section("Aandacht") {
                    ForEach(viewModel.warningRows) { warning in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(warning.title)
                                .font(.subheadline.weight(.semibold))
                            Text(warning.detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    }
                }
            }

            if let errorMessage = viewModel.errorMessage {
                Section("Fout") {
                    Label(errorMessage, systemImage: "exclamationmark.triangle")
                        .foregroundStyle(PT3Colors.accentWarning)
                }
            }

            if let applyMessage = viewModel.applyMessage {
                Section("Import") {
                    Label(applyMessage, systemImage: "checkmark.circle")
                        .foregroundStyle(PT3Colors.accentSuccess)
                }
            }

            if viewModel.preview != nil || viewModel.errorMessage != nil {
                Section {
                    if viewModel.preview != nil {
                        Button {
                            applyImport()
                        } label: {
                            Label("Importeer naar lokale data", systemImage: "tray.and.arrow.down")
                        }
                        .disabled(!viewModel.canApplyImport)
                    }

                    Button {
                        viewModel.reset()
                    } label: {
                        Label("Preview wissen", systemImage: "xmark.circle")
                    }
                }
            }
        }
        .navigationTitle("Strong import")
        .fileImporter(
            isPresented: $fileImporterPresented,
            allowedContentTypes: Self.allowedContentTypes,
            allowsMultipleSelection: false
        ) { result in
            handleFileImport(result)
        }
    }

    private static var allowedContentTypes: [UTType] {
        [UTType(filenameExtension: "csv") ?? .plainText, .plainText]
    }

    private func handleFileImport(_ result: Result<[URL], Error>) {
        guard case .success(let urls) = result, let url = urls.first else { return }
        Task {
            await viewModel.loadFile(at: url, userId: environment.profile.id)
        }
    }

    private func applyImport() {
        guard let preview = viewModel.preview else { return }
        let result = environment.applyImportedWorkoutSessions(preview.sessions)
        viewModel.markApplied(result)
    }
}

private struct StrongExerciseMappingRow: View {
    var mapping: StrongExerciseMappingUIState

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: mapping.symbol)
                .foregroundStyle(mapping.requiresReview ? PT3Colors.accentWarning : PT3Colors.accentSuccess)
                .frame(width: 24, height: 24)

            VStack(alignment: .leading, spacing: 4) {
                Text(mapping.sourceName)
                    .font(.subheadline.weight(.semibold))
                Text(mapping.targetName)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(mapping.detail)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, 4)
    }
}
#endif
