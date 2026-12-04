import SwiftUI

/// After planning: the tasks as a checklist, in time order.
struct DayChecklistView: View {
    let now: Date
    @Environment(DayStore.self) private var store

    private var ordered: [TodoTask] { store.tasks.sorted { $0.start < $1.start } }
    private var doneCount: Int { store.tasks.filter(\.done).count }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                PanelHeading(text: "Your plan")
                Spacer()
                Text("\(doneCount) of \(store.tasks.count) done")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.muted)
            }

            ProgressBar(value: store.tasks.isEmpty ? 0 : Double(doneCount) / Double(store.tasks.count))
                .accessibilityLabel("\(doneCount) of \(store.tasks.count) tasks done")

            if store.tasks.isEmpty {
                Text("Your plan is empty. Add a task above to get going.")
                    .foregroundStyle(Theme.muted)
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(ordered.enumerated()), id: \.element.id) { index, task in
                        if index > 0 { Divider().overlay(Theme.line) }
                        ChecklistRow(task: task, now: now)
                    }
                }
            }
        }
    }
}

private struct ChecklistRow: View {
    let task: TodoTask
    let now: Date
    @Environment(DayStore.self) private var store

    private enum Status {
        case done, overdue, now, later(Int)
    }

    private var status: Status {
        let nowMinutes = TimeFormat.minutesNow(now)
        if task.done { return .done }
        if nowMinutes >= Double(task.end) { return .overdue }
        if nowMinutes >= Double(task.start) { return .now }
        return .later(Int((Double(task.start) - nowMinutes).rounded(.up)))
    }

    private var isNow: Bool {
        if case .now = status { return true }
        return false
    }

    var body: some View {
        Button {
            withAnimation(.snappy) { store.toggleDone(task.id) }
        } label: {
            HStack(spacing: 14) {
                CheckBox(checked: task.done)

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.name)
                        .font(.body.weight(.semibold))
                        .strikethrough(task.done, color: Theme.orange)
                        .foregroundStyle(task.done ? Theme.muted : Theme.ink)
                        .multilineTextAlignment(.leading)
                    Text("\(TimeFormat.rangeWithDay(start: task.start, duration: task.duration, now: now)) · \(TimeFormat.duration(task.duration))")
                        .font(Theme.mono(12))
                        .foregroundStyle(Theme.muted)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                pill
            }
            .padding(.vertical, 12)
            .padding(.horizontal, isNow ? 10 : 2)
            .background(isNow ? Theme.orangeSoft : .clear, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.success, trigger: task.done) { _, done in done }
        .contextMenu {
            Button(role: .destructive) { store.remove(task.id) } label: {
                Label("Delete task", systemImage: "trash")
            }
        }
        .accessibilityAddTraits(task.done ? .isSelected : [])
    }

    @ViewBuilder
    private var pill: some View {
        switch status {
        case .done:
            Pill(text: "Done", foreground: Theme.muted, background: Theme.surface2)
        case .overdue:
            Pill(text: "Overdue", foreground: Theme.danger, background: .clear, outlined: true)
        case .now:
            Pill(text: "Now", foreground: Theme.onOrange, background: Theme.orange)
        case .later(let minutes):
            Pill(text: "in \(TimeFormat.duration(minutes))", foreground: Theme.purple, background: Theme.purpleSoft)
        }
    }
}

private struct CheckBox: View {
    let checked: Bool

    var body: some View {
        RoundedRectangle(cornerRadius: 8, style: .continuous)
            .fill(checked ? Theme.orange : Theme.surface)
            .overlay(
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .strokeBorder(checked ? Theme.orange : Theme.purple, lineWidth: 2)
            )
            .overlay {
                if checked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Theme.onOrange)
                        .transition(.scale)
                }
            }
            .frame(width: 26, height: 26)
    }
}

private struct Pill: View {
    let text: String
    let foreground: Color
    let background: Color
    var outlined = false

    var body: some View {
        Text(text)
            .font(.caption.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 3)
            .background(background, in: Capsule())
            .overlay { if outlined { Capsule().strokeBorder(foreground, lineWidth: 1.5) } }
            .fixedSize()
    }
}

private struct ProgressBar: View {
    let value: Double

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.surface2)
                Capsule()
                    .fill(LinearGradient(colors: [Theme.purple, Theme.orange], startPoint: .leading, endPoint: .trailing))
                    .frame(width: geo.size.width * value)
                    .animation(.easeOut(duration: 0.3), value: value)
            }
        }
        .frame(height: 8)
    }
}
