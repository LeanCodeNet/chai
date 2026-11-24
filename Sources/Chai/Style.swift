import SwiftUI

// Shared look for Chai: system (SF) fonts, semantic colours, and Liquid Glass
// controls on macOS 26+, with matching fallbacks for macOS 13–15.

extension Color {
    /// Accent used for switches, selected chips and the "on" button.
    /// The system accent colour: blue by default, and it follows the
    /// user's choice in System Settings → Appearance, like Apple's apps.
    static let chai = Color.accentColor
}

/// Corner radii, kept concentric: inner radius = outer radius - padding.
enum ChaiMetrics {
    static let panelRadius: CGFloat = 26
    static let panelPadding: CGFloat = 12
    static let cardRadius: CGFloat = panelRadius - panelPadding   // 14
    static let cardPadding: CGFloat = 12
}

/// Capsule chip for the duration buttons: orange only when selected.
struct ChipButtonStyle: ButtonStyle {
    var isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.callout.weight(.semibold))
            .monospacedDigit()
            .lineLimit(1)
            .frame(maxWidth: .infinity, minHeight: 28)
            .foregroundStyle(isSelected ? Color.white : Color.primary)
            .background(
                Capsule().fill(
                    isSelected
                        ? Color.chai
                        : Color.primary.opacity(configuration.isPressed ? 0.16 : 0.08)
                )
            )
            .contentShape(Capsule())
            .animation(.easeOut(duration: 0.15), value: isSelected)
    }
}

extension View {

    /// Glass capsule button on macOS 26+, bordered button on older systems.
    @ViewBuilder
    func chaiButtonStyle(prominent: Bool = false) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            if prominent {
                self.buttonStyle(.glassProminent)
            } else {
                self.buttonStyle(.glass)
            }
        } else {
            legacyButtonStyle(prominent: prominent)
        }
        #else
        legacyButtonStyle(prominent: prominent)
        #endif
    }

    @ViewBuilder
    private func legacyButtonStyle(prominent: Bool) -> some View {
        if prominent {
            self.buttonStyle(.borderedProminent)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    /// A grouped section, like a System Settings / Control Center module.
    /// (Plain fill, not glass: Apple advises against glass on top of glass,
    /// and the menu bar panel itself is already glass on macOS 26.)
    func chaiCard() -> some View {
        self
            .padding(.horizontal, ChaiMetrics.cardPadding)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: ChaiMetrics.cardRadius, style: .continuous)
                    .fill(Color.primary.opacity(0.055))
            )
    }
}

/// Section heading with an SF Symbol.
struct SectionHeader: View {
    let title: String
    let symbol: String

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .symbolRenderingMode(.hierarchical)
            .padding(.leading, 4)
    }
}

/// A row with a title, an optional one-line subtitle and a switch on the right.
struct SwitchRow<Subtitle: View>: View {
    let title: String
    @Binding var isOn: Bool
    @ViewBuilder var subtitle: () -> Subtitle

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.body)
                subtitle()
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Toggle(title, isOn: $isOn)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(.chai)
        }
    }
}

extension SwitchRow where Subtitle == EmptyView {
    init(title: String, isOn: Binding<Bool>) {
        self.title = title
        self._isOn = isOn
        self.subtitle = { EmptyView() }
    }
}
