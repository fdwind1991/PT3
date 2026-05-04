#if canImport(SwiftUI)
import SwiftUI

public struct ExerciseSearchView: View {
    @Binding var query: String

    public init(query: Binding<String>) {
        _query = query
    }

    public var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(PT3Colors.textTertiary)
            TextField("Zoek oefening", text: $query)
        }
        .padding(14)
        .background(PT3Colors.surfaceSecondary, in: RoundedRectangle(cornerRadius: PT3CornerRadius.button, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: PT3CornerRadius.button, style: .continuous).stroke(PT3Colors.borderSubtle))
    }
}
#endif
