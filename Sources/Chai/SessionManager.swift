import Foundation
import ServiceManagement
import SwiftUI

/// Owns the app's state: whether Chai is on, for how long, and the rules
/// (schedule, battery) that can turn it on or off by themselves.
/// All work happens on the main thread (UI + main run-loop timer).
final class SessionManager: ObservableObject {

    enum Trigger {
        case manual
        case schedule
    }

    // MARK: - Session state

    @Published private(set) var isActive = false
    @Published private(set) var endDate: Date?
    @Published private(set) var trigger: Trigger = .manual
    @Published private(set) var power = PowerSource.current()
    /// When "Keep apps active" last simulated input (shown in the menu).
    @Published private(set) var lastNudge: Date?
    /// Label of the duration button that started the current session.
    @Published private(set) var selectedPreset: String?

    // MARK: - Settings (persisted)

    @Published var allowDisplaySleep: Bool {
        didSet { save(allowDisplaySleep, Keys.allowDisplaySleep); applyAssertion() }
    }
    @Published var pauseOnBattery: Bool {
        didSet { save(pauseOnBattery, Keys.pauseOnBattery); applyAssertion() }
    }
    /// Turn off completely when battery drops to this level. 0 = never.
    @Published var lowBatteryCutoff: Int {
        didSet { save(lowBatteryCutoff, Keys.lowBatteryCutoff); tick() }
    }
    @Published var activateOnLaunch: Bool {
        didSet { save(activateOnLaunch, Keys.activateOnLaunch) }
    }
    @Published var schedule: Schedule {
        didSet {
            if let data = try? JSONEncoder().encode(schedule) {
                defaults.set(data, forKey: Keys.schedule)
            }
            tick()
        }
    }
    /// Caffeine's "Keep apps active": simulate input after a while idle, so
    /// Teams (on the Mac or in a Cloud PC) and similar apps stay "Available".
    @Published var keepAppsActive: Bool {
        didSet {
            save(keepAppsActive, Keys.keepAppsActive)
            if keepAppsActive && !ActivityNudger.hasPermission {
                ActivityNudger.requestPermission()
            }
        }
    }
    /// Only act while Windows App / Remote Desktop is the front window.
    @Published var nudgeOnlyInRemoteApp: Bool {
        didSet { save(nudgeOnlyInRemoteApp, Keys.nudgeOnlyInRemoteApp) }
    }
    @Published var launchAtLogin: Bool {
        didSet { updateLoginItem() }
    }

    // MARK: - Internals

    private let sleepController = SleepController()
    private let defaults = UserDefaults.standard
    private var timer: Timer?
    private var wasInScheduleWindow = false

    private enum Keys {
        static let allowDisplaySleep = "allowDisplaySleep"
        static let pauseOnBattery = "pauseOnBattery"
        static let lowBatteryCutoff = "lowBatteryCutoff"
        static let activateOnLaunch = "activateOnLaunch"
        static let schedule = "schedule"
        static let keepAppsActive = "keepAppsActive"
        static let nudgeOnlyInRemoteApp = "onlyInWindowsApp"
    }

    /// Act after this much idle time — same as Caffeine. Teams goes Away
    /// after about 5 minutes.
    static let idleThreshold: TimeInterval = 90

    init() {
        let d = UserDefaults.standard
        d.register(defaults: [
            Keys.allowDisplaySleep: false,
            Keys.pauseOnBattery: false,
            Keys.lowBatteryCutoff: 20,
            Keys.activateOnLaunch: false,
            Keys.keepAppsActive: false,
            Keys.nudgeOnlyInRemoteApp: false
        ])

        allowDisplaySleep = d.bool(forKey: Keys.allowDisplaySleep)
        pauseOnBattery = d.bool(forKey: Keys.pauseOnBattery)
        lowBatteryCutoff = d.integer(forKey: Keys.lowBatteryCutoff)
        activateOnLaunch = d.bool(forKey: Keys.activateOnLaunch)
        keepAppsActive = d.bool(forKey: Keys.keepAppsActive)
        nudgeOnlyInRemoteApp = d.bool(forKey: Keys.nudgeOnlyInRemoteApp)
        if let data = d.data(forKey: Keys.schedule),
           let saved = try? JSONDecoder().decode(Schedule.self, from: data) {
            schedule = saved
        } else {
            schedule = Schedule()
        }
        launchAtLogin = SMAppService.mainApp.status == .enabled

        if activateOnLaunch {
            start(for: nil)
        }

        tick()
        timer = Timer.scheduledTimer(withTimeInterval: 15, repeats: true) { [weak self] _ in
            self?.tick()
        }
    }

    // MARK: - Derived state

    /// On, but temporarily not holding the Mac awake (e.g. on battery).
    var isPaused: Bool {
        isActive && pauseOnBattery && power.onBattery
    }

    var menuBarSymbol: String {
        if !isActive { return "cup.and.saucer" }
        return isPaused ? "cup.and.saucer" : "cup.and.saucer.fill"
    }

    var statusText: String {
        guard isActive else { return "Off — your Mac sleeps normally" }
        if isPaused { return "Paused while on battery" }
        if let endDate {
            return "Awake until \(endDate.formatted(date: .omitted, time: .shortened))"
        }
        return trigger == .schedule ? "Awake (schedule)" : "Awake indefinitely"
    }

    // MARK: - Actions

    /// Start keeping the Mac awake. `nil` duration means until turned off.
    func start(for duration: TimeInterval?, preset: String? = nil) {
        isActive = true
        trigger = .manual
        endDate = duration.map { Date().addingTimeInterval($0) }
        selectedPreset = preset ?? (duration == nil ? "∞" : nil)
        applyAssertion()
    }

    func stop() {
        isActive = false
        endDate = nil
        selectedPreset = nil
        trigger = .manual
        applyAssertion()
    }

    func toggle() {
        isActive ? stop() : start(for: nil)
    }

    // MARK: - Rules

    /// Runs every 15 seconds and whenever a setting changes.
    func tick() {
        power = PowerSource.current()
        let now = Date()

        // 1. Timer ran out.
        if isActive, let endDate, now >= endDate {
            stop()
        }

        // 2. Battery too low: switch off completely.
        if isActive,
           lowBatteryCutoff > 0,
           power.onBattery,
           let percent = power.batteryPercent,
           percent <= lowBatteryCutoff {
            stop()
        }

        // 3. Schedule: react only when a window opens or closes, so turning
        //    Chai off by hand during the window is respected.
        let inWindow = schedule.contains(now)
        if inWindow && !wasInScheduleWindow && !isActive {
            isActive = true
            trigger = .schedule
            endDate = nil
            selectedPreset = nil
        } else if !inWindow && wasInScheduleWindow && isActive && trigger == .schedule {
            stop()
        }
        wasInScheduleWindow = inWindow

        applyAssertion()

        // 4. Keep apps active: simulate input after 90 s idle (as Caffeine does).
        if keepAppsActive,
           isActive, !isPaused,
           !nudgeOnlyInRemoteApp || ActivityNudger.isRemoteDesktopFrontmost,
           ActivityNudger.systemIdleTime >= Self.idleThreshold,
           ActivityNudger.hasPermission {
            ActivityNudger.nudge()
            lastNudge = Date()
        }
    }

    private func applyAssertion() {
        if isActive && !isPaused {
            sleepController.hold(allowDisplaySleep: allowDisplaySleep)
        } else {
            sleepController.release()
        }
    }

    /// One-line status for "Keep apps active", shown in the menu.
    var appsActiveStatusText: String {
        if !ActivityNudger.hasPermission {
            return "Needs Accessibility access"
        }
        if !isActive {
            return "Waiting: turn on Keep Mac Awake"
        }
        if nudgeOnlyInRemoteApp && !ActivityNudger.isRemoteDesktopFrontmost {
            let front = ActivityNudger.frontmostAppName ?? "another app"
            return "Waiting: \(front) is in front, not Windows App"
        }
        if let lastNudge {
            return "Working · last at \(lastNudge.formatted(date: .omitted, time: .shortened))"
        }
        return "Ready · acts after 90 s idle"
    }

    // MARK: - Helpers

    private func save(_ value: Any, _ key: String) {
        defaults.set(value, forKey: key)
    }

    private var isUpdatingLoginItem = false

    private func updateLoginItem() {
        guard !isUpdatingLoginItem else { return }
        do {
            if launchAtLogin {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            NSLog("Chai: could not update login item: \(error.localizedDescription)")
            // Reflect the real state if the change failed.
            isUpdatingLoginItem = true
            launchAtLogin = SMAppService.mainApp.status == .enabled
            isUpdatingLoginItem = false
        }
    }
}
