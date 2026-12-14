import SwiftUI

/// A calendar event: a muted purple block behind the tasks, titled along its top edge so the
/// title still shows when a task covers it. It ignores touches, so swipes on it scroll.
struct EventBlockView: View {
    static let titleHeight: CGFloat = 16

    let event: CalendarEvent
    let now: Date

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 6, style: .continuous) }

    var body: some View {
        Text(event.title)
            // Fixed size, because it has to fit in the strip above the tasks.
            .font(.system(size: 10, weight: .semibold))
            .lineLimit(1)
            .foregroundStyle(Theme.onEvent)
            .padding(.horizontal, 5)
            .frame(height: Self.titleHeight)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(Theme.event, in: shape)
            .clipShape(shape)
            .overlay(shape.strokeBorder(Theme.eventLine))
            .allowsHitTesting(false)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                "Calendar event: \(event.title), "
                    + TimeFormat.rangeWithDay(start: event.start, duration: event.end - event.start, now: now)
            )
    }
}
