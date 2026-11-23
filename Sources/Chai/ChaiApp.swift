import SwiftUI

@main
struct ChaiApp: App {
    @StateObject private var session = SessionManager()

    var body: some Scene {
        MenuBarExtra {
            MenuView()
                .environmentObject(session)
        } label: {
            Image(systemName: session.menuBarSymbol)
                .accessibilityLabel(session.isActive ? "Chai: on" : "Chai: off")
        }
        .menuBarExtraStyle(.window)
    }
}
