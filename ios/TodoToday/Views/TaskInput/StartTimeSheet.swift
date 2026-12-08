import SwiftUI

/// A wheel of every quarter hour in the next 24 hours, for choosing where new tasks land.
struct StartTimeSheet: View {
    @Environment(DayStore.self) private var store
    @Environment(\.dismiss) private var dismiss

    private let now: Date
    private let initial: Int
    /// Kept in state so the rows don't shift under the finger as the clock ticks.
    @State private var options: [Int]
    @State private var selection: Int

    init(now: Date, selected: Int) {
        self.now = now
        initial = selected
        _options = State(initialValue: Schedule.startTimeOptions(now: now))
        _selection = State(initialValue: selected)
    }

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                Text("Start time")
                    .font(Theme.display(22))
                    .accessibilityAddTraits(.isHeader)
                Text("New tasks land here, then fill the time after it.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }

            Picker("Start time", selection: $selection) {
                ForEach(options, id: \.self) { minutes in
                    Text(label(for: minutes)).tag(minutes)
                }
            }
            .pickerStyle(.wheel)
            .frame(maxHeight: 180)

            HStack(spacing: 10) {
                if store.activeStartTime(now: now) != nil {
                    Button("Use next half hour") {
                        store.setStartTime(nil)
                        dismiss()
                    }
                    .buttonStyle(GhostButtonStyle())
                }
                Button("Set time") {
                    // Leaving the wheel alone shouldn't pin the suggested time.
                    if selection != initial { store.setStartTime(selection) }
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(20)
        .foregroundStyle(Theme.ink)
        .tint(Theme.purple)
        .presentationDetents([.height(370)])
        .presentationDragIndicator(.visible)
        .presentationBackground(Theme.surface)
    }

    /// "9:30 AM", with the day added once the list passes midnight: "9:30 AM · Tomorrow".
    private func label(for minutes: Int) -> String {
        let day = TimeFormat.date(minutes)
        if Calendar.current.isDate(day, inSameDayAs: now) { return TimeFormat.time(minutes) }
        return "\(TimeFormat.time(minutes)) · \(TimeFormat.dayName(day, now: now))"
    }
}
