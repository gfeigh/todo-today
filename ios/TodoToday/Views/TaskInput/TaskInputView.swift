import SwiftUI

/// "What are you putting off?" plus a preview of where the task will land.
struct TaskInputView: View {
    let now: Date

    @Environment(DayStore.self) private var store
    @State private var name = ""
    @State private var error: String?
    @FocusState private var isFocused: Bool

    /// Where the next task would go, shown before it's added.
    private var preview: Slot? {
        Schedule.findOpenSlot(
            in: store.tasks,
            from: TimeFormat.nextHalfHour(TimeFormat.minutesNow(now)),
            upper: Schedule.Window(now: now).upper
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                TextField("What are you putting off?", text: $name)
                    .font(.body.weight(.medium))
                    .submitLabel(.done)
                    .focused($isFocused)
                    .onSubmit(add)
                    .onChange(of: name) { error = nil }
                    .padding(.horizontal, 16)
                    .frame(minHeight: 52)
                    .background(Theme.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .strokeBorder(isFocused ? Theme.purple : Theme.lineStrong, lineWidth: 2)
                    )

                Button("Add task", action: add)
                    .buttonStyle(PrimaryButtonStyle())
            }

            hint
                .font(.footnote)
                .padding(.leading, 4)
        }
        .sensoryFeedback(.error, trigger: error) { _, new in new != nil }
    }

    @ViewBuilder
    private var hint: some View {
        if let error {
            Text(error)
                .fontWeight(.semibold)
                .foregroundStyle(Theme.danger)
        } else if let preview {
            let time = Text(TimeFormat.time(preview.start))
                .font(Theme.mono(13, weight: .semibold))
                .foregroundColor(Theme.purple)
            let isToday = Calendar.current.isDate(TimeFormat.date(preview.start), inSameDayAs: now)
            Text("Lands \(isToday ? "" : "tomorrow ")at \(time) for \(TimeFormat.duration(preview.duration)). Drag it anywhere after.")
                .foregroundStyle(Theme.muted)
        } else {
            Text("The next 24 hours are booked.")
                .foregroundStyle(Theme.muted)
        }
    }

    private func add() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            error = "Type a task first."
            return
        }
        guard store.addTask(named: String(trimmed.prefix(80))) else {
            error = "No open time left in the next 24 hours. Shorten or delete a task to make room."
            return
        }
        name = ""
        error = nil
    }
}
