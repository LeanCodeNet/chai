//
//  SleepController.swift
//  Chai
//
//  Based on SleepPreventionManager.swift from Caffeine
//  (https://github.com/domzilla/Caffeine), MIT License.
//  Copyright (c) 2006-2018 Tomas Franzén, Lighthead Software
//  Copyright (c) 2018 Michael Jones, IntelliScape Computer Solutions
//  Copyright (c) 2022 Dominic Rodemer
//  See THIRD_PARTY_NOTICES.md.
//
//  Changes for Chai: optional "let the display sleep" mode, and the new
//  assertion is created before the old one is released so there is never a
//  gap between refreshes.
//

import AppKit
import Foundation
import IOKit.pwr_mgt

/// Keeps the Mac awake with a power assertion — the same mechanism as
/// Apple's `caffeinate`. Like Caffeine, the assertion has a short timeout
/// and is renewed every 10 seconds, so it can never get stuck on (even if
/// Chai hangs), and it is dropped while another user is logged in via
/// fast user switching.
final class SleepController {
    private var assertionID: IOPMAssertionID?
    private var refreshTimer: Timer?
    private var allowDisplaySleep = false
    private var isUserSessionActive = true

    private let refreshInterval: TimeInterval = 10
    /// Longer than the refresh interval so consecutive assertions overlap.
    private let assertionTimeout: CFTimeInterval = 15

    init() {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(
            self,
            selector: #selector(sessionDidResignActive),
            name: NSWorkspace.sessionDidResignActiveNotification,
            object: nil
        )
        center.addObserver(
            self,
            selector: #selector(sessionDidBecomeActive),
            name: NSWorkspace.sessionDidBecomeActiveNotification,
            object: nil
        )
    }

    deinit {
        release()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }

    var isHolding: Bool { refreshTimer != nil }

    /// Starts keeping the Mac awake (or switches mode if already holding).
    /// - Parameter allowDisplaySleep: when `true`, the screen may turn off
    ///   but the Mac keeps running (downloads, builds, backups).
    func hold(allowDisplaySleep: Bool) {
        if refreshTimer != nil && self.allowDisplaySleep == allowDisplaySleep { return }
        self.allowDisplaySleep = allowDisplaySleep

        refreshTimer?.invalidate()
        refreshTimer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            self?.refreshAssertion()
        }
        refreshAssertion()
    }

    /// Lets the Mac sleep normally again.
    func release() {
        refreshTimer?.invalidate()
        refreshTimer = nil
        releaseAssertion()
    }

    // MARK: - Private

    private func refreshAssertion() {
        guard isUserSessionActive else {
            releaseAssertion()
            return
        }

        let type: String = allowDisplaySleep
            ? (kIOPMAssertionTypePreventUserIdleSystemSleep as String)
            : (kIOPMAssertionTypePreventUserIdleDisplaySleep as String)

        var newID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithDescription(
            type as CFString,
            "Chai is keeping your Mac awake" as CFString,
            nil as CFString?,
            nil as CFString?,
            nil as CFString?,
            assertionTimeout,
            nil as CFString?,
            &newID
        )

        guard result == kIOReturnSuccess else {
            NSLog("Chai: failed to create power assertion (\(result))")
            return
        }

        // Release the previous assertion only after the new one exists.
        releaseAssertion()
        assertionID = newID
    }

    private func releaseAssertion() {
        if let assertionID {
            IOPMAssertionRelease(assertionID)
            self.assertionID = nil
        }
    }

    @objc private func sessionDidResignActive() {
        isUserSessionActive = false
        releaseAssertion()
    }

    @objc private func sessionDidBecomeActive() {
        isUserSessionActive = true
        if refreshTimer != nil {
            refreshAssertion()
        }
    }
}
