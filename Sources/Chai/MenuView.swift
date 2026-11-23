import SwiftUI

struct MenuView: View {
    @EnvironmentObject private var session: SessionManager

    private struct Preset: Identifiable {
        let label: String
        let seconds: TimeInterval?
        var id: String { label }
    }

    private let durations: [Preset] = [
        Preset(label: "15 min", seconds: 15 * 60),
        Preset(label: "30 min", seconds: 30 * 60),
        Preset(label: "1 hr", seconds: 60 * 60),
        Preset(label: "2 hr", seconds: 2 * 60 * 60),
        Preset(label: "4 hr", seconds: 4 * 60 * 60),
        Preset(label: "8 hr", seconds: 8 * 60 * 60),
        Preset(label: "Always", seconds: nil)
    ]

    var body: some View {
        // Fixed layout on purpose: MenuBarExtra windows don't resize when
        // their content grows, so expanding sections get cut off.
        VStack(alignment: .leading, spacing: 12) {
            header

            Divider()

            Text("Keep awake for")
                .font(.caption)
                .foregroundStyle(.secondary)

            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 8) {
                ForEach(durations) { item in
                    Button(item.label) {
                        session.start(for: item.seconds)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }

            Toggle("Let the display sleep", isOn: $session.allowDisplaySleep)
                .help("The screen can turn off, but the Mac keeps running.")

            Divider()

            SettingsView()

            Divider()

            HStack {
                Link("GitHub", destination: URL(string: "https://github.com/YOUR-USERNAME/chai")!)
                    .font(.caption)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
                .keyboardShortcut("q")
            }
        }
        .padding(14)
        .frame(width: 320)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var header: some View {
        HStack(spacing: 10) {
            Image(systemName: session.menuBarSymbol)
                .font(.title2)
                .foregroundStyle(session.isActive && !session.isPaused ? Color.accentColor : .secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text("Chai").font(.headline)
                Text(session.statusText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            Toggle("", isOn: Binding(
                get: { session.isActive },
                set: { $0 ? session.start(for: nil) : session.stop() }
            ))
            .toggleStyle(.switch)
            .labelsHidden()
        }
    }
}
