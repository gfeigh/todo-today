import SwiftUI

/// "What are you putting off?" plus a preview of where the task will land.
struct TaskInputView: View {
    let now: Date

    @Environment(DayStore.self) private var store
    @State private var name = ""
    @State private var error: String?
    @State private var isPickingTime = false
    @FocusState private var isFocused: Bool

    /// Where the next task would go, shown before it's added.
    private var preview: Slot? {
        Schedule.findOpenSlot(
            in: store.tasks,
            from: store.landingTime(now: now),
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
            // One line when it fits; otherwise the drag tip drops to its own line.
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 5) {
                    landing(preview)
                    Text("Drag it anywhere after.")
                }
                VStack(alignment: .leading, spacing: 4) {
                    landing(preview)
                    Text("Drag it anywhere after.")
                }
            }
            .foregroundStyle(Theme.muted)
            .sheet(isPresented: $isPickingTime) {
                StartTimeSheet(now: now, selected: preview.start)
            }
        } else {
            Text("The next 24 hours are booked.")
                .foregroundStyle(Theme.muted)
        }
    }

    /// "Lands at [9:30 AM] for 1 hr." The time opens the picker.
    private func landing(_ slot: Slot) -> some View {
        let isToday = Calendar.current.isDate(TimeFormat.date(slot.start), inSameDayAs: now)
        return HStack(spacing: 5) {
            Text("Lands \(isToday ? "" : "tomorrow ")at")
            Button {
                isPickingTime = true
            } label: {
                HStack(spacing: 3) {
                    Text(TimeFormat.time(slot.start))
                        .font(Theme.mono(13, weight: .semibold))
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                }
                .foregroundStyle(Theme.purple)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Theme.purpleSoft, in: Capsule())
                // Bigger than it looks, so it's easy to hit.
                .contentShape(Rectangle().inset(by: -10))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Start time, \(TimeFormat.time(slot.start))")
            .accessibilityHint("Choose when new tasks land")
            Text("for \(TimeFormat.duration(slot.duration)).")
        }
        .fixedSize(horizontal: true, vertical: false)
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
