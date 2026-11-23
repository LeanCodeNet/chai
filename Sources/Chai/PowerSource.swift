import Foundation
import IOKit.ps

/// Reads whether the Mac is on battery and the current charge level.
enum PowerSource {
    struct Status {
        var onBattery: Bool
        /// Battery charge in percent, or `nil` on desktops without a battery.
        var batteryPercent: Int?
    }

    static func current() -> Status {
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue() else {
            return Status(onBattery: false, batteryPercent: nil)
        }

        let providing: String? = IOPSGetProvidingPowerSourceType(info)
            .map { $0.takeUnretainedValue() as String }
        let onBattery = providing == (kIOPSBatteryPowerValue as String)

        var percent: Int?
        if let list = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] {
            for source in list {
                guard
                    let description = IOPSGetPowerSourceDescription(info, source)?
                        .takeUnretainedValue() as? [String: Any],
                    let current = description[kIOPSCurrentCapacityKey as String] as? Int,
                    let max = description[kIOPSMaxCapacityKey as String] as? Int,
                    max > 0
                else { continue }
                percent = Int((Double(current) / Double(max) * 100).rounded())
                break
            }
        }

        return Status(onBattery: onBattery, batteryPercent: percent)
    }
}
