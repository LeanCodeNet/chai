import SwiftUI

@main
struct ChaiApp: App {
    @StateObject private var session = SessionManager()

    var body: some Scene {
        // Native menu, styled by macOS like any other menu bar app.
        MenuBarExtra {
            MenuContent()
                .environmentObject(session)
        } label: {
            Image(systemName: session.menuBarSymbol)
                .accessibilityLabel(session.isActive ? "Chai: on" : "Chai: off")
        }
        .menuBarExtraStyle(.menu)

        // Standard settings window (⌘,), with system-drawn corners.
        Settings {
            PanelView()
                .environmentObject(session)
        }
    }
}
