import SwiftUI

/// Always fully shown (nothing expands or collapses) so the menu bar popover
/// never cuts anything off.
struct SettingsView: View {
    @EnvironmentObject private var session: SessionManager

    /// Calendar weekday numbers in Monday-first order.
    private let weekdayOrder = [2, 3, 4, 5, 6, 7, 1]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {

            // Teams / Cloud PC
            sectionTitle("Teams & Cloud PC")
            Toggle("Keep Teams active (tiny key press when idle)", isOn: $session.keepRemoteActive)
                .help("Every minute you're idle, taps Shift and moves the pointer 1 pixel, so Teams in your Cloud PC stays Available.")
            Toggle("Only when Windows App is in front", isOn: $session.nudgeOnlyInRemoteApp)
                .disabled(!session.keepRemoteActive)
                .padding(.leading, 18)
            if session.keepRemoteActive && !ActivityNudger.hasPermission {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("Needs Accessibility permission")
                        .font(.caption)
                    Spacer()
                    Button("Open Settings") {
                        ActivityNudger.openAccessibilitySettings()
                    }
                    .controlSize(.small)
                }
                .padding(.leading, 18)
            }

            // Schedule
            sectionTitle("Schedule")
            Toggle("Keep awake on a schedule", isOn: $session.schedule.isEnabled)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    ForEach(weekdayOrder, id: \.self) { day in
                        dayChip(day)
                    }
                }
                HStack {
                    DatePicker("From", selection: minuteBinding(\.startMinute),
                               displayedComponents: .hourAndMinute)
                    Text("to").foregroundStyle(.secondary)
                    DatePicker("To", selection: minuteBinding(\.endMinute),
                               displayedComponents: .hourAndMinute)
                }
                .labelsHidden()
            }
            .padding(.leading, 18)
            .disabled(!session.schedule.isEnabled)
            .opacity(session.schedule.isEnabled ? 1 : 0.45)

            // Battery
            sectionTitle("Battery")
            Toggle("Pause while on battery", isOn: $session.pauseOnBattery)
            HStack {
                Text("Turn off below")
                Spacer()
                Stepper(
                    session.lowBatteryCutoff == 0 ? "Never" : "\(session.lowBatteryCutoff)%",
                    value: $session.lowBatteryCutoff,
                    in: 0...50,
                    step: 5
                )
            }

            // Startup
            sectionTitle("Startup")
            Toggle("Turn on when Chai starts", isOn: $session.activateOnLaunch)
            Toggle("Start Chai at login", isOn: $session.launchAtLogin)
        }
        .toggleStyle(.checkbox)
        .font(.callout)
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }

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
                .frame(width: 26, height: 22)
                .background(isOn ? Color.accentColor : Color.secondary.opacity(0.15),
                            in: RoundedRectangle(cornerRadius: 5))
                .foregroundStyle(isOn ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
    }

    private func minuteBinding(_ keyPath: WritableKeyPath<Schedule, Int>) -> Binding<Date> {
        Binding(
            get: { Schedule.minuteToDate(session.schedule[keyPath: keyPath]) },
            set: { session.schedule[keyPath: keyPath] = Schedule.dateToMinute($0) }
        )
    }
}
