import AppKit
import SwiftUI

/// The settings window (Chai menu → Settings…, or ⌘,).
struct PanelView: View {
    @EnvironmentObject private var session: SessionManager

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            durations
            SettingsView()
            footer
        }
        .padding(20)
        .frame(width: 380)
        .fixedSize(horizontal: false, vertical: true)
        .background(WindowActivator())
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

    // MARK: - Durations: chips, the running one highlighted

    private var durations: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Keep awake for", symbol: "timer")
            HStack(spacing: 5) {
                ForEach(DurationPreset.all) { preset in
                    Button {
                        session.start(for: preset.seconds, preset: preset.id)
                    } label: {
                        Text(preset.id)
                    }
                    .buttonStyle(ChipButtonStyle(
                        isSelected: session.isActive && session.selectedPreset == preset.id
                    ))
                    .help(preset.title)
                }
            }
            .chaiCard()
        }
    }

    // MARK: - Footer

    private var footer: some View {
        HStack {
            Link(destination: URL(string: "https://github.com/YOUR-USERNAME/chai")!) {
                Label("Chai on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
                    .font(.caption)
            }
            .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}

/// Menu bar apps have no Dock icon, so a newly opened window can end up
/// behind other apps. This brings the settings window to the front.
private struct WindowActivator: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            view.window?.makeKeyAndOrderFront(nil)
        }
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {}
}
