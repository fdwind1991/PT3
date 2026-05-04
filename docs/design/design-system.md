# Design System

The SwiftUI design system lives in `Sources/PT3AppUI/DesignSystem`.

## Tokens

- `PT3Colors`: semantic background, surface, text, accent, border and separator colors.
- `PT3Typography`: hero, section, card, body, caption, metric and timer text styles.
- `PT3Spacing`: screen, card, section, chip and bottom-bar spacing.
- `PT3CornerRadius`: card, capsule, sheet, button and small-control radii.
- `PT3Shadows`: card, floating bar and subtle elevation.
- `PT3Motion`: tab, card, timer and readiness transitions with Reduce Motion awareness handled by views when needed.
- `PT3Haptics`: selection, set completion, timer, recommendation and warning feedback.
- `PT3Symbols`: SF Symbol names used by the app.

## Components

- `PT3Screen`
- `PT3Card`
- `PT3GlassCapsule`
- `PT3PrimaryButton`
- `PT3SecondaryButton`
- `PT3Chip`
- `PT3StatusBadge`
- `PT3MetricCard`
- `PT3ProgressPath`
- `PT3ReadinessIndicator`
- `PT3MuscleBadge`
- `PT3ConfidenceBadge`
- `PT3EvidenceBadge`
- `PT3SignalRow`
- `PT3EmptyState`
- `PT3PermissionCard`
- `PT3CoachMessageCard`
- `PT3FloatingTabBar`

Views should use these semantic tokens instead of local magic values where practical.
