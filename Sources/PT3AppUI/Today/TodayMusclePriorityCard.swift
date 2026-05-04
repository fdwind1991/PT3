#if canImport(SwiftUI)
import SwiftUI

public struct TodayMusclePriorityCard: View {
    var muscles: [String]

    public init(muscles: [String]) {
        self.muscles = muscles
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Label("Spierprioriteit", systemImage: PT3Symbols.muscle)
                    .font(PT3Typography.sectionTitle)
                if muscles.isEmpty {
                    Text("Log een paar sessies om spierprioriteiten scherper te maken.")
                        .foregroundStyle(PT3Colors.textSecondary)
                } else {
                    FlowLayout(items: muscles) { muscle in
                        PT3MuscleBadge(muscle)
                    }
                }
            }
        }
    }
}

struct FlowLayout<Data: RandomAccessCollection, Content: View>: View where Data.Element: Hashable {
    let items: Data
    let content: (Data.Element) -> Content

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: 8)], alignment: .leading, spacing: 8) {
            ForEach(Array(items), id: \.self) { item in
                content(item)
            }
        }
    }
}
#endif
