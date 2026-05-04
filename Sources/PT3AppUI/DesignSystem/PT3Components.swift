#if canImport(SwiftUI)
import SwiftUI

public struct PT3Screen<Content: View>: View {
    private let bottomInset: CGFloat
    private let content: Content

    public init(bottomInset: CGFloat = PT3Spacing.bottomBarHeight + 28, @ViewBuilder content: () -> Content) {
        self.bottomInset = bottomInset
        self.content = content()
    }

    public var body: some View {
        ScrollView {
            content
                .padding(.horizontal, PT3Spacing.screenPadding)
                .padding(.top, 18)
                .padding(.bottom, bottomInset)
        }
        .scrollIndicators(.hidden)
        .pt3ScreenBackground()
    }
}

public struct PT3Card<Content: View>: View {
    private let content: Content
    private let fill: Color
    private let padding: CGFloat

    public init(fill: Color = PT3Colors.surfacePrimary, padding: CGFloat = PT3Spacing.cardPadding, @ViewBuilder content: () -> Content) {
        self.fill = fill
        self.padding = padding
        self.content = content()
    }

    public var body: some View {
        content
            .padding(padding)
            .background(
                RoundedRectangle(cornerRadius: PT3CornerRadius.card, style: .continuous)
                    .fill(fill.opacity(0.88))
                    .overlay(
                        RoundedRectangle(cornerRadius: PT3CornerRadius.card, style: .continuous)
                            .stroke(PT3Colors.borderSubtle, lineWidth: 1)
                    )
            )
            .pt3Shadow(PT3Shadows.card)
    }
}

public struct PT3GlassCapsule<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        content
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(.thinMaterial, in: Capsule())
            .overlay(Capsule().stroke(PT3Colors.borderSubtle, lineWidth: 1))
    }
}

public struct PT3PrimaryButton: View {
    private let title: String
    private let systemImage: String
    private let action: () -> Void

    public init(_ title: String, systemImage: String = PT3Symbols.start, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button {
            PT3Haptics.selection()
            action()
        } label: {
            Label(title, systemImage: systemImage)
                .font(PT3Typography.cardTitle)
                .frame(maxWidth: .infinity, minHeight: PT3Spacing.controlHeight)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.white)
        .background(PT3Colors.warmGradient, in: RoundedRectangle(cornerRadius: PT3CornerRadius.button, style: .continuous))
        .accessibilityLabel(title)
    }
}

public struct PT3SecondaryButton: View {
    private let title: String
    private let systemImage: String
    private let action: () -> Void

    public init(_ title: String, systemImage: String, action: @escaping () -> Void) {
        self.title = title
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button {
            PT3Haptics.selection()
            action()
        } label: {
            Label(title, systemImage: systemImage)
                .font(PT3Typography.cardTitle)
                .frame(maxWidth: .infinity, minHeight: 48)
        }
        .buttonStyle(.plain)
        .foregroundStyle(PT3Colors.textPrimary)
        .background(PT3Colors.surfaceSecondary, in: RoundedRectangle(cornerRadius: PT3CornerRadius.button, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: PT3CornerRadius.button, style: .continuous).stroke(PT3Colors.borderSubtle))
        .accessibilityLabel(title)
    }
}

public struct PT3Chip: View, Identifiable {
    public let id = UUID()
    private let title: String
    private let systemImage: String?
    private let tint: Color

    public init(_ title: String, systemImage: String? = nil, tint: Color = PT3Colors.surfaceElevated) {
        self.title = title
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        HStack(spacing: 7) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(title)
                .lineLimit(1)
        }
        .font(PT3Typography.caption)
        .foregroundStyle(PT3Colors.textPrimary)
        .padding(.horizontal, 13)
        .padding(.vertical, 9)
        .background(tint.opacity(0.35), in: Capsule())
        .overlay(Capsule().stroke(PT3Colors.borderSubtle, lineWidth: 1))
        .accessibilityLabel(title)
    }
}

public struct PT3StatusBadge: View {
    private let title: String
    private let color: Color
    private let systemImage: String?

    public init(_ title: String, color: Color, systemImage: String? = nil) {
        self.title = title
        self.color = color
        self.systemImage = systemImage
    }

    public var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
            }
            Text(title)
        }
        .font(PT3Typography.caption)
        .foregroundStyle(color)
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(color.opacity(0.14), in: Capsule())
        .accessibilityLabel(title)
    }
}

public struct PT3MetricCard: View {
    private let title: String
    private let value: String
    private let caption: String
    private let systemImage: String
    private let tint: Color

    public init(title: String, value: String, caption: String, systemImage: String, tint: Color) {
        self.title = title
        self.value = value
        self.caption = caption
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        PT3Card(fill: PT3Colors.surfaceSecondary, padding: 14) {
            VStack(alignment: .leading, spacing: 9) {
                Image(systemName: systemImage)
                    .font(.headline)
                    .foregroundStyle(tint)
                Text(value)
                    .font(PT3Typography.metricSmall)
                    .foregroundStyle(PT3Colors.textPrimary)
                Text(title)
                    .font(PT3Typography.caption)
                    .foregroundStyle(PT3Colors.textSecondary)
                Text(caption)
                    .font(.caption2)
                    .foregroundStyle(PT3Colors.textTertiary)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PT3ProgressPath: View {
    private let value: Double
    private let accent: Color

    public init(value: Double, accent: Color) {
        self.value = min(max(value, 0), 1)
        self.accent = accent
    }

    public var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(PT3Colors.surfaceSecondary)
                Capsule()
                    .fill(accent.opacity(0.88))
                    .frame(width: max(34, width * value))
                Circle()
                    .fill(PT3Colors.backgroundPrimary)
                    .frame(width: 44, height: 44)
                    .overlay(Circle().fill(accent).padding(9))
                    .offset(x: max(0, min(width - 44, width * value - 22)))
                    .pt3Shadow(PT3Shadows.subtle)
            }
        }
        .frame(height: 28)
        .accessibilityLabel("Readiness \(Int(value * 100)) procent")
    }
}

public struct PT3ReadinessIndicator: View {
    private let value: Double
    private let title: String
    private let tint: Color

    public init(value: Double, title: String, tint: Color) {
        self.value = value
        self.title = title
        self.tint = tint
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(title)
                    .font(PT3Typography.cardTitle)
                Spacer()
                Text("\(Int(value))")
                    .font(PT3Typography.metricSmall)
                    .foregroundStyle(tint)
            }
            PT3ProgressPath(value: value / 100, accent: tint)
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PT3MuscleBadge: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        PT3Chip(title, systemImage: "circle.hexagongrid.fill", tint: PT3Colors.accentEnergy)
    }
}

public struct PT3ConfidenceBadge: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        PT3StatusBadge(title, color: PT3Colors.accentRecovery, systemImage: PT3Symbols.confidence)
    }
}

public struct PT3EvidenceBadge: View {
    private let title: String

    public init(_ title: String) {
        self.title = title
    }

    public var body: some View {
        PT3StatusBadge(title, color: PT3Colors.accentCardio, systemImage: "checkmark.seal")
    }
}

public struct PT3SignalRow: View {
    private let title: String
    private let value: String
    private let explanation: String
    private let systemImage: String
    private let tint: Color

    public init(title: String, value: String, explanation: String, systemImage: String, tint: Color) {
        self.title = title
        self.value = value
        self.explanation = explanation
        self.systemImage = systemImage
        self.tint = tint
    }

    public var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(tint)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 3) {
                HStack {
                    Text(title)
                        .font(PT3Typography.cardTitle)
                    Spacer()
                    Text(value)
                        .font(PT3Typography.metricSmall)
                        .foregroundStyle(PT3Colors.textSecondary)
                }
                Text(explanation)
                    .font(.subheadline)
                    .foregroundStyle(PT3Colors.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PT3EmptyState: View {
    private let title: String
    private let message: String
    private let systemImage: String

    public init(title: String, message: String, systemImage: String) {
        self.title = title
        self.message = message
        self.systemImage = systemImage
    }

    public var body: some View {
        PT3Card {
            VStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.largeTitle)
                    .foregroundStyle(PT3Colors.accentRecovery)
                Text(title)
                    .font(PT3Typography.cardTitle)
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(PT3Colors.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PT3PermissionCard: View {
    private let title: String
    private let message: String
    private let actionTitle: String
    private let action: () -> Void

    public init(title: String, message: String, actionTitle: String, action: @escaping () -> Void) {
        self.title = title
        self.message = message
        self.actionTitle = actionTitle
        self.action = action
    }

    public var body: some View {
        PT3Card {
            VStack(alignment: .leading, spacing: 14) {
                Label(title, systemImage: PT3Symbols.health)
                    .font(PT3Typography.cardTitle)
                Text(message)
                    .foregroundStyle(PT3Colors.textSecondary)
                PT3SecondaryButton(actionTitle, systemImage: "lock.shield", action: action)
            }
        }
    }
}

public struct PT3CoachMessageCard: View {
    private let title: String
    private let message: String
    private let tint: Color

    public init(title: String, message: String, tint: Color = PT3Colors.accentEnergy) {
        self.title = title
        self.message = message
        self.tint = tint
    }

    public var body: some View {
        PT3Card(fill: tint.opacity(0.16)) {
            VStack(alignment: .leading, spacing: 8) {
                Label(title, systemImage: "quote.bubble.fill")
                    .font(PT3Typography.cardTitle)
                    .foregroundStyle(tint)
                Text(message)
                    .foregroundStyle(PT3Colors.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

public struct PT3FloatingTabBar<Tab: Hashable & Identifiable>: View {
    @Binding private var selectedTab: Tab
    private let tabs: [Tab]
    private let title: (Tab) -> String
    private let symbol: (Tab) -> String

    public init(
        selectedTab: Binding<Tab>,
        tabs: [Tab],
        title: @escaping (Tab) -> String,
        symbol: @escaping (Tab) -> String
    ) {
        _selectedTab = selectedTab
        self.tabs = tabs
        self.title = title
        self.symbol = symbol
    }

    public var body: some View {
        HStack(spacing: 6) {
            ForEach(tabs) { tab in
                Button {
                    PT3Haptics.selection()
                    withAnimation(PT3Motion.tabTransition) {
                        selectedTab = tab
                    }
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: symbol(tab))
                            .font(.system(size: 19, weight: .semibold, design: .rounded))
                        Text(title(tab))
                            .font(.caption.weight(.semibold))
                    }
                    .frame(maxWidth: .infinity, minHeight: 58)
                    .foregroundStyle(selectedTab == tab ? PT3Colors.backgroundPrimary : PT3Colors.textSecondary)
                    .background(
                        Capsule()
                            .fill(selectedTab == tab ? PT3Colors.textPrimary : Color.clear)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityLabel(title(tab))
            }
        }
        .padding(8)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(PT3Colors.borderSubtle, lineWidth: 1))
        .pt3Shadow(PT3Shadows.floatingBar)
        .padding(.horizontal, 24)
    }
}
#endif
