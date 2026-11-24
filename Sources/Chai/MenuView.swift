import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var session: SessionManager

    private struct Preset: Identifiable {
        let label: String
        let seconds: TimeInterval?
        var id: String { label }
    }

    private let presets: [Preset] = [
        Preset(label: "15m", seconds: 15 * 60),
        Preset(label: "30m", seconds: 30 * 60),
        Preset(label: "1h", seconds: 60 * 60),
        Preset(label: "2h", seconds: 2 * 60 * 60),
        Preset(label: "4h", seconds: 4 * 60 * 60),
        Preset(label: "8h", seconds: 8 * 60 * 60),
        Preset(label: "∞", seconds: nil)
    ]

    var body: some View {
        // Fixed layout on purpose: MenuBarExtra windows don't resize when
        // their content grows, so nothing here appears or disappears.
        VStack(alignment: .leading, spacing: 12) {
            header
            durations
            SettingsView()
            footer
        }
        .padding(ChaiMetrics.panelPadding)
        .frame(width: 340)
        .fixedSize(horizontal: false, vertical: true)
        // Round the panel itself so its corners match the cards inside.
        .background(PanelWindowStyler(cornerRadius: ChaiMetrics.panelRadius))
    }

    // MARK: - Header: big round button, like Control Center

    private var header: some View {
        HStack(spacing: 12) {
            Button {
                session.toggle()
            } label: {
                Image(systemName: session.menuBarSymbol)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(isAwake ? Color.white : Color.primary)
                    .frame(width: 46, height: 46)
                    .background(
                        Circle().fill(isAwake ? Color.chai : Color.primary.opacity(0.1))
                    )
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help(session.isActive ? "Turn off" : "Keep awake until turned off")
            .accessibilityLabel(session.isActive ? "Turn Chai off" : "Turn Chai on")

            VStack(alignment: .leading, spacing: 2) {
                Text("Chai")
                    .font(.title3.weight(.semibold))
                Text(session.statusText)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
            }

            Spacer()

            Toggle("Chai", isOn: Binding(
                get: { session.isActive },
                set: { $0 ? session.start(for: nil) : session.stop() }
            ))
            .labelsHidden()
            .toggleStyle(.switch)
            .tint(.chai)
        }
    }

    private var isAwake: Bool {
        session.isActive && !session.isPaused
    }

    // MARK: - Durations: glass capsules, the running one highlighted

    private var durations: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Keep awake for", symbol: "timer")
            HStack(spacing: 5) {
                ForEach(presets) { preset in
                    Button {
                        session.start(for: preset.seconds, preset: preset.label)
                    } label: {
                        Text(preset.label)
                    }
                    .buttonStyle(ChipButtonStyle(isSelected: isSelected(preset)))
                }
            }
            .chaiCard()
        }
    }

    private func isSelected(_ preset: Preset) -> Bool {
        session.isActive && session.selectedPreset == preset.label
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Link(destination: URL(string: "https://github.com/YOUR-USERNAME/chai")!) {
                Label("GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)

            Spacer()

            Button("Quit Chai") {
                NSApplication.shared.terminate(nil)
            }
            .chaiButtonStyle()
            .controlSize(.small)
            .keyboardShortcut("q")
        }
        .padding(.horizontal, 4)
    }
}
