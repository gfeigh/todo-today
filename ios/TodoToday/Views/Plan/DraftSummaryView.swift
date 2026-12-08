import SwiftUI

/// Before planning: how to arrange the timeline, and a quick tally.
struct DraftSummaryView: View {
    let now: Date
    @Environment(DayStore.self) private var store

    private var nowMinutes: Double { TimeFormat.minutesNow(now) }
    private var upper: Int { Schedule.Window(now: now).upper }
    private var booked: Int { Schedule.booked(store.tasks, from: nowMinutes, until: upper) }
    /// Open time between now and the end of the window, rounded down to 15 minutes.
    private var free: Int {
        let open = max(0, Int(Double(upper) - nowMinutes) - booked)
        return open / Schedule.step * Schedule.step
    }

    var body: some View {
        if store.tasks.isEmpty {
            VStack(alignment: .leading, spacing: 6) {
                PanelHeading(text: "Nothing on the list yet")
                Text("Type the first thing you’ve been putting off. It lands on the timeline at the time shown under the box, and you can drag it from there.")
                    .foregroundStyle(Theme.muted)
            }
        } else {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    PanelHeading(text: "Arrange your day")
                    Text("Press and hold a block, then drag to move it. Drag its left or right edge to change how long it runs, 15 minutes at a time. Tap a block to delete it. When it looks right, tap \(Text("Plan my Day!").fontWeight(.bold).foregroundColor(Theme.orangeStrong))")
                        .foregroundStyle(Theme.muted)
                }

                HStack(spacing: 8) {
                    StatTile(label: "Tasks", value: "\(store.tasks.count)")
                    StatTile(label: "Booked", value: TimeFormat.duration(booked))
                    StatTile(label: "Open time", value: TimeFormat.duration(free))
                }

                if store.tasks.contains(where: \.isSample) {
                    HStack(spacing: 12) {
                        Text("Blocks marked SAMPLE are there to try dragging.")
                            .font(.footnote)
                            .foregroundStyle(Theme.muted)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button {
                            withAnimation(.easeOut(duration: 0.2)) { store.clearSamples() }
                        } label: {
                            Label("Clear samples", systemImage: "trash")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Theme.onPurple)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 36)
                                .background(Theme.purple, in: Capsule())
                                .fixedSize()
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(12)
                    .background(Theme.purpleSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
    }
}

private struct StatTile: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.caption2.weight(.bold))
                .tracking(0.6)
                .foregroundStyle(Theme.muted)
                .lineLimit(2, reservesSpace: true)
            Text(value)
                .font(Theme.mono(16, weight: .semibold))
                .foregroundStyle(Theme.purple)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
