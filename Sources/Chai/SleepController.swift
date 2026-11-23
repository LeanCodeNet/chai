import Foundation
import IOKit.pwr_mgt

/// Wraps a single macOS power-management assertion.
///
/// This is the same mechanism the built-in `caffeinate` command uses:
/// no mouse jiggling, no admin rights, no system settings changed.
/// macOS drops the assertion automatically if the app quits or crashes.
final class SleepController {
    private var assertionID: IOPMAssertionID = 0
    private var currentType: String?

    var isHolding: Bool { currentType != nil }

    /// Keeps the Mac awake.
    /// - Parameter allowDisplaySleep: when `true`, the screen may turn off
    ///   but the Mac keeps running (downloads, builds, backups).
    func hold(allowDisplaySleep: Bool) {
        // `as String` keeps this compiling whether the SDK imports these
        // constants as String or CFString.
        let type: String = allowDisplaySleep
            ? (kIOPMAssertionTypePreventUserIdleSystemSleep as String)
            : (kIOPMAssertionTypePreventUserIdleDisplaySleep as String)

        // Already holding the right kind of assertion.
        if currentType == type { return }

        release()

        var newID: IOPMAssertionID = 0
        let result = IOPMAssertionCreateWithName(
            type as CFString,
            IOPMAssertionLevel(kIOPMAssertionLevelOn),
            "Chai is keeping your Mac awake" as CFString,
            &newID
        )

        if result == kIOReturnSuccess {
            assertionID = newID
            currentType = type
        } else {
            NSLog("Chai: failed to create power assertion (\(result))")
        }
    }

    func release() {
        guard currentType != nil else { return }
        IOPMAssertionRelease(assertionID)
        assertionID = 0
        currentType = nil
    }

    deinit {
        release()
    }
}
