import AppKit
import ApplicationServices
import CoreGraphics

/// Sends a tiny bit of fake input so remote sessions (Windows App / Cloud PC,
/// Remote Desktop) and apps like Teams don't mark you as idle.
///
/// Same idea as Caffeine for Windows: a harmless key press plus a 1-pixel
/// mouse wiggle. macOS requires Accessibility permission to post input.
enum ActivityNudger {

    /// Bundle IDs of Microsoft's Windows App / Remote Desktop for Mac.
    static let remoteDesktopBundleIDs: Set<String> = [
        "com.microsoft.rdc.macos",
        "com.microsoft.rdc.mac",
        "com.microsoft.rdc.osx.beta",
        "com.microsoft.windowsapp"
    ]

    /// Shift on its own types nothing on Mac or Windows.
    private static let shiftKey: CGKeyCode = 0x38

    static var hasPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the macOS prompt that opens Privacy & Security → Accessibility.
    static func requestPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    static var isRemoteDesktopFrontmost: Bool {
        guard let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier else { return false }
        return remoteDesktopBundleIDs.contains(id)
    }

    /// Seconds since the last keyboard/mouse input (real or posted).
    static var secondsSinceLastInput: TimeInterval {
        guard let anyInput = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: anyInput)
    }

    static func nudge() {
        guard hasPermission else { return }
        let source = CGEventSource(stateID: .hidSystemState)

        // 1. Tap Shift.
        CGEvent(keyboardEventSource: source, virtualKey: shiftKey, keyDown: true)?
            .post(tap: .cghidEventTap)
        CGEvent(keyboardEventSource: source, virtualKey: shiftKey, keyDown: false)?
            .post(tap: .cghidEventTap)

        // 2. Move the pointer 1 pixel and back.
        guard let position = CGEvent(source: nil)?.location else { return }
        for point in [CGPoint(x: position.x + 1, y: position.y), position] {
            CGEvent(
                mouseEventSource: source,
                mouseType: .mouseMoved,
                mouseCursorPosition: point,
                mouseButton: .left
            )?.post(tap: .cghidEventTap)
        }
    }
}
