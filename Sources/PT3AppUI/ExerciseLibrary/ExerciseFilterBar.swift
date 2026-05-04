#if canImport(SwiftUI)
import SwiftUI

public struct ExerciseFilterBar: View {
    @Binding var selectedFilter: ExerciseLibraryFilter

    public init(selectedFilter: Binding<ExerciseLibraryFilter>) {
        _selectedFilter = selectedFilter
    }

    public var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: PT3Spacing.chipSpacing) {
                ForEach(ExerciseLibraryFilter.allCases) { filter in
                    Button {
                        selectedFilter = filter
                    } label: {
                        PT3Chip(
                            filter.labelNL,
                            systemImage: selectedFilter == filter ? "checkmark" : nil,
                            tint: selectedFilter == filter ? PT3Colors.accentEnergy : PT3Colors.surfaceElevated
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}
#endif
