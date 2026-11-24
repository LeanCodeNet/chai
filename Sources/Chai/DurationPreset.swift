import Foundation

/// The "keep awake for" choices, shared by the menu and the settings window.
struct DurationPreset: Identifiable {
    /// Short label, used for the chips and to remember the selection.
    let id: String
    /// Full title for the menu.
    let title: String
    /// `nil` means until turned off.
    let seconds: TimeInterval?

    static let all: [DurationPreset] = [
        DurationPreset(id: "15m", title: "15 Minutes", seconds: 15 * 60),
        DurationPreset(id: "30m", title: "30 Minutes", seconds: 30 * 60),
        DurationPreset(id: "1h", title: "1 Hour", seconds: 60 * 60),
        DurationPreset(id: "2h", title: "2 Hours", seconds: 2 * 60 * 60),
        DurationPreset(id: "4h", title: "4 Hours", seconds: 4 * 60 * 60),
        DurationPreset(id: "8h", title: "8 Hours", seconds: 8 * 60 * 60),
        DurationPreset(id: "∞", title: "Until Turned Off", seconds: nil)
    ]
}
