//
//  ActivityNudger.swift
//  Chai
//
//  Idle detection and the mouse "nudge" are based on ActivitySimulator.swift
//  from Caffeine (https://github.com/domzilla/Caffeine), MIT License.
//  Copyright (c) 2006-2018 Tomas Franzén, Lighthead Software
//  Copyright (c) 2018 Michael Jones, IntelliScape Computer Solutions
//  Copyright (c) 2022 Dominic Rodemer
//  See THIRD_PARTY_NOTICES.md.
//
//  Changes for Chai: also taps Shift (so remote sessions get input even when
//  the pointer isn't over their window), and an option to act only while
//  Windows App / Remote Desktop is in front.
//

import AppKit
import ApplicationServices
import CoreGraphics
import Foundation
import IOKit

/// Simulates user activity when the Mac has been idle for a while, so apps
/// (Teams, Slack) and remote sessions (Windows App / Cloud PC) don't mark
/// you as away. Posting input needs Accessibility permission.
enum ActivityNudger {

    /// Bundle IDs of Microsoft's Windows App / Remote Desktop for Mac.
    static let remoteDesktopBundleIDs: Set<String> = [
        "com.microsoft.rdc.macos",
        "com.microsoft.rdc.mac",
        "com.microsoft.rdc.osx.beta",
        "com.microsoft.windowsapp"
    ]

    // MARK: - Permission

    static var hasPermission: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the macOS prompt that leads to Privacy & Security → Accessibility.
    static func requestPermission() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        _ = AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    // MARK: - Front app

    static var isRemoteDesktopFrontmost: Bool {
        guard let id = NSWorkspace.shared.frontmostApplication?.bundleIdentifier else { return false }
        return remoteDesktopBundleIDs.contains(id)
    }

    /// Name and bundle ID of the front app, to help spot an unrecognised
    /// Windows App build.
    static var frontmostAppName: String? {
        guard let app = NSWorkspace.shared.frontmostApplication else { return nil }
        let name = app.localizedName ?? "Unknown app"
        if let id = app.bundleIdentifier {
            return "\(name) (\(id))"
        }
        return name
    }

    // MARK: - Idle time (from Caffeine)

    /// Seconds since the last keyboard/mouse input, read from IOHIDSystem's
    /// HIDIdleTime. Posted CGEvents reset this, which is the point.
    static var systemIdleTime: TimeInterval {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("IOHIDSystem"),
            &iterator
        ) == KERN_SUCCESS else { return 0 }
        defer { IOObjectRelease(iterator) }

        let entry = IOIteratorNext(iterator)
        guard entry != 0 else { return 0 }
        defer { IOObjectRelease(entry) }

        var unmanagedDict: Unmanaged<CFMutableDictionary>?
        guard
            IORegistryEntryCreateCFProperties(entry, &unmanagedDict, kCFAllocatorDefault, 0) == KERN_SUCCESS,
            let dict = unmanagedDict?.takeRetainedValue() as? [String: Any],
            let idleTime = dict["HIDIdleTime"] as? Int64
        else { return 0 }

        // HIDIdleTime is in nanoseconds.
        return TimeInterval(idleTime) / 1_000_000_000
    }

    // MARK: - Simulating activity

    /// Caffeine's in-place mouse event plus a Shift tap. Shift on its own
    /// types nothing on the Mac or in Windows, and keyboard input reaches the
    /// front app (e.g. Windows App) wherever the pointer is.
    static func nudge() {
        guard hasPermission else { return }
        postMouseMove()
        postShiftTap()
    }

    /// Caffeine's method: a real HID mouse-moved event at the current pointer
    /// position. It resets the idle timer without moving the pointer.
    /// (CGWarpMouseCursorPosition would not, because it bypasses HID.)
    private static func postMouseMove() {
        let position = NSEvent.mouseLocation
        // NSEvent uses a bottom-left origin; CGEvent uses top-left.
        guard let screenHeight = NSScreen.screens.first?.frame.height else { return }
        let point = CGPoint(x: position.x, y: screenHeight - position.y)

        CGEvent(
            mouseEventSource: nil,
            mouseType: .mouseMoved,
            mouseCursorPosition: point,
            mouseButton: .left
        )?.post(tap: .cghidEventTap)
    }

    private static let shiftKeyCode: CGKeyCode = 0x38

    private static func postShiftTap() {
        let source = CGEventSource(stateID: .hidSystemState)
        CGEvent(keyboardEventSource: source, virtualKey: shiftKeyCode, keyDown: true)?
            .post(tap: .cghidEventTap)
        CGEvent(keyboardEventSource: source, virtualKey: shiftKeyCode, keyDown: false)?
            .post(tap: .cghidEventTap)
    }
}
