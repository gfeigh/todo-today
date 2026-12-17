import SwiftUI

/// A calendar event or reminder: a muted purple block behind the tasks, titled along its top edge so the
/// title still shows when a task covers it. Tapping any visible part shows the full title and time,
/// since long ones get cut off. Taps don't block scrolling, so swipes on it still scroll.
///
/// When more events overlap than there are title rows, this block can hide others in its row.
/// A "+N" badge says so, and the popover lists them too.
struct EventBlockView: View {
    static let titleHeight: CGFloat = 24

    let event: CalendarEvent
    /// Events this block is drawn over, from `EventLayout.Placed.covered`.
    var covered: [CalendarEvent] = []
    let now: Date

    @State private var showsDetails = false
    /// Where the block was tapped, so the popover points there even on a block wider than the screen.
    @State private var tapPoint: CGPoint = .zero

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 6, style: .continuous) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            shape
                .fill(Theme.event)
                .overlay(shape.strokeBorder(Theme.eventLine))

            HStack(spacing: 4) {
                Text(event.title)
                    // Fixed size, because it has to fit in the strip above the tasks.
                    .font(.system(size: 14, weight: .semibold))
                    .lineLimit(1)
                    .foregroundStyle(Theme.onEvent)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if !covered.isEmpty {
                    // Never squeezed out by the title: it's the only sign the others exist.
                    Text("+\(covered.count)")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.onPurple)
                        .padding(.horizontal, 5)
                        .frame(height: 16)
                        .background(Theme.purple, in: Capsule())
                        .fixedSize()
                        .layoutPriority(1)
                }
            }
            .padding(.horizontal, 5)
            .frame(height: Self.titleHeight)
        }
        .clipShape(shape)
        // Tasks sit on top, so only the parts of the block they don't cover get these taps.
        .contentShape(shape)
        .onTapGesture { location in
            tapPoint = location
            showsDetails = true
        }
        .popover(
            isPresented: $showsDetails,
            attachmentAnchor: .rect(.rect(CGRect(origin: tapPoint, size: .zero))),
            arrowEdge: .bottom
        ) {
            EventDetailsList(events: [event] + covered.reversed(), now: now)
                // A small bubble on iPhone too, rather than a sheet.
                .presentationCompactAdaptation(.popover)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { showsDetails = true }
    }

    private var accessibilityText: String {
        let main = "\(Self.kindLabel(event)): \(event.title), \(Self.when(event, now: now))"
        guard !covered.isEmpty else { return main }
        return main + ", and \(covered.count) more overlapping"
    }

    static func kindLabel(_ event: CalendarEvent) -> String {
        event.kind == .reminder ? "Reminder" : "Calendar event"
    }

    /// Reminders only have a due time; their 30-minute length is just for drawing.
    static func when(_ event: CalendarEvent, now: Date) -> String {
        switch event.kind {
        case .event:
            return TimeFormat.rangeWithDay(start: event.start, duration: event.end - event.start, now: now)
        case .reminder:
            // "Due 3 PM", or "Due Tomorrow · 3 PM".
            let day = TimeFormat.date(event.start)
            let time = TimeFormat.time(event.start)
            if Calendar.current.isDate(day, inSameDayAs: now) { return "Due \(time)" }
            return "Due \(TimeFormat.dayName(day, now: now)) · \(time)"
        }
    }
}

/// The popover: the tapped event first, then any it hides, each with its kind, whole title and time.
private struct EventDetailsList: View {
    let events: [CalendarEvent]
    let now: Date

    var body: some View {
        // Scrolls only if a very busy stack is taller than the screen.
        ViewThatFits(in: .vertical) {
            list
            ScrollView { list }
        }
        .frame(maxWidth: 280, alignment: .leading)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(events.enumerated()), id: \.element.id) { index, event in
                if index > 0 { Divider() }
                EventDetails(event: event, now: now)
            }
        }
        .padding(14)
    }
}

private struct EventDetails: View {
    let event: CalendarEvent
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(
                EventBlockView.kindLabel(event),
                systemImage: event.kind == .reminder ? "checklist" : "calendar"
            )
            .font(.caption.weight(.semibold))
            .foregroundStyle(Theme.muted)

            Text(event.title)
                .font(.headline)
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text(EventBlockView.when(event, now: now))
                .font(.subheadline)
                .foregroundStyle(Theme.muted)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
