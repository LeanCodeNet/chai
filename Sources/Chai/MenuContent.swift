import AppKit
import SwiftUI

/// The menu shown when you click the cup. It's a real NSMenu (menu-style
/// MenuBarExtra), so macOS draws it exactly like every other menu.
struct MenuContent: View {
    @EnvironmentObject private var session: SessionManager

    var body: some View {
        Text(session.statusText)

        Toggle("Keep Mac Awake", isOn: Binding(
            get: { session.isActive },
            set: { $0 ? session.start(for: nil) : session.stop() }
        ))

        Divider()

        Section("Keep Awake For") {
            ForEach(DurationPreset.all) { preset in
                Toggle(preset.title, isOn: Binding(
                    get: { session.isActive && session.selectedPreset == preset.id },
                    set: { on in
                        if on {
                            session.start(for: preset.seconds, preset: preset.id)
                        } else {
                            session.stop()
                        }
                    }
                ))
            }
        }

        Divider()

        Toggle("Let Display Sleep", isOn: $session.allowDisplaySleep)
        Toggle("Keep Apps Active", isOn: $session.keepAppsActive)
        if session.keepAppsActive {
            if ActivityNudger.hasPermission {
                Text("   " + session.appsActiveStatusText)
            } else {
                Button("   ⚠︎ Allow Accessibility Access…") {
                    ActivityNudger.openAccessibilitySettings()
                }
            }
        }
        Toggle("Follow Schedule", isOn: $session.schedule.isEnabled)

        Divider()

        settingsItem
        Link(destination: URL(string: "https://github.com/YOUR-USERNAME/chai")!) {
            Label("Chai on GitHub", systemImage: "chevron.left.forwardslash.chevron.right")
        }

        Divider()

        Button {
            NSApplication.shared.terminate(nil)
        } label: {
            Label("Quit Chai", systemImage: "power")
        }
        .keyboardShortcut("q")
    }

    @ViewBuilder
    private var settingsItem: some View {
        if #available(macOS 14.0, *) {
            SettingsLink {
                Label("Settings…", systemImage: "gearshape")
            }
            .keyboardShortcut(",")
        } else {
            Button {
                NSApp.sendAction(Selector(("showSettingsWindow:")), to: nil, from: nil)
                NSApp.activate(ignoringOtherApps: true)
            } label: {
                Label("Settings…", systemImage: "gearshape")
            }
            .keyboardShortcut(",")
        }
    }
}
