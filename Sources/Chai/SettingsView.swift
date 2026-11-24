import SwiftUI

/// All settings, always fully shown (nothing expands or collapses) so the
/// menu bar panel never cuts anything off.
struct SettingsView: View {
    @EnvironmentObject private var session: SessionManager

    /// Calendar weekday numbers in Monday-first order.
    private let weekdayOrder = [2, 3, 4, 5, 6, 7, 1]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            general
            teams
            schedule
            battery
        }
    }

    // MARK: - Sections

    private var general: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "General", symbol: "gearshape")
            VStack(spacing: 10) {
                SwitchRow(title: "Let the display sleep", isOn: $session.allowDisplaySleep) {
                    Text("Screen can turn off; the Mac keeps running")
                }
                Divider()
                SwitchRow(title: "Turn on when Chai opens", isOn: $session.activateOnLaunch)
                Divider()
                SwitchRow(title: "Open Chai at login", isOn: $session.launchAtLogin)
            }
            .chaiCard()
        }
    }

    private var teams: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Keep apps active", symbol: "cursorarrow.rays")
            VStack(alignment: .leading, spacing: 10) {
                SwitchRow(title: "Keep apps active", isOn: $session.keepAppsActive) {
                    appsActiveSubtitle
                }
                Divider()
                SwitchRow(title: "Only when Windows App is in front", isOn: $session.nudgeOnlyInRemoteApp)
                    .disabled(!session.keepAppsActive)
                    .opacity(session.keepAppsActive ? 1 : 0.5)
            }
            .chaiCard()
        }
    }

    /// Same height in every state, so the window never jumps.
    @ViewBuilder
    private var appsActiveSubtitle: some View {
        if session.keepAppsActive && !ActivityNudger.hasPermission {
            Button {
                ActivityNudger.openAccessibilitySettings()
            } label: {
                Label("Allow Accessibility access…", systemImage: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            .buttonStyle(.plain)
        } else if session.keepAppsActive {
            Text(session.appsActiveStatusText)
        } else {
            Text("Keeps Teams and Cloud PC from going Away")
        }
    }

    private var schedule: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Schedule", symbol: "calendar.badge.clock")
            VStack(alignment: .leading, spacing: 10) {
                SwitchRow(title: "Keep awake on a schedule", isOn: $session.schedule.isEnabled)

                Group {
                    HStack(spacing: 5) {
                        ForEach(weekdayOrder, id: \.self) { day in
                            dayChip(day)
                        }
                    }
                    HStack(spacing: 8) {
                        DatePicker("From", selection: minuteBinding(\.startMinute),
                                   displayedComponents: .hourAndMinute)
                        Text("to")
                            .foregroundStyle(.secondary)
                        DatePicker("To", selection: minuteBinding(\.endMinute),
                                   displayedComponents: .hourAndMinute)
                        Spacer()
                    }
                    .labelsHidden()
                    .datePickerStyle(.field)
                }
                .disabled(!session.schedule.isEnabled)
                .opacity(session.schedule.isEnabled ? 1 : 0.45)
            }
            .chaiCard()
        }
    }

    private var battery: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeader(title: "Battery", symbol: "battery.75")
            VStack(spacing: 10) {
                SwitchRow(title: "Pause on battery", isOn: $session.pauseOnBattery)
                Divider()
                HStack {
                    Text("Turn off below")
                    Spacer()
                    Text(session.lowBatteryCutoff == 0 ? "Never" : "\(session.lowBatteryCutoff)%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Stepper("Battery level", value: $session.lowBatteryCutoff, in: 0...50, step: 5)
                        .labelsHidden()
                        .controlSize(.small)
                }
            }
            .chaiCard()
        }
    }

    // MARK: - Pieces

    private func dayChip(_ day: Int) -> some View {
        let symbol = Calendar.current.veryShortWeekdaySymbols[day - 1]
        let isOn = session.schedule.weekdays.contains(day)
        return Button {
            if isOn {
                session.schedule.weekdays.remove(day)
            } else {
                session.schedule.weekdays.insert(day)
            }
        } label: {
            Text(symbol)
                .font(.caption.weight(.semibold))
                .frame(width: 30, height: 26)
                .background(
                    Circle().fill(isOn ? Color.chai : Color.primary.opacity(0.08))
                )
                .foregroundStyle(isOn ? Color.white : Color.primary)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Calendar.current.weekdaySymbols[day - 1])
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func minuteBinding(_ keyPath: WritableKeyPath<Schedule, Int>) -> Binding<Date> {
        Binding(
            get: { Schedule.minuteToDate(session.schedule[keyPath: keyPath]) },
            set: { session.schedule[keyPath: keyPath] = Schedule.dateToMinute($0) }
        )
    }
}
