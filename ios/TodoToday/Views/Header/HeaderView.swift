import SwiftUI
import UIKit

/// Logo, name, today's date, and the notifications and calendar chips.
struct HeaderView: View {
    let now: Date

    var body: some View {
        // Side by side when there's room (iPad), stacked on a phone.
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center) {
                brand
                Spacer(minLength: 16)
                meta
            }
            VStack(alignment: .leading, spacing: 10) {
                brand
                meta
            }
        }
    }

    private var brand: some View {
        HStack(spacing: 12) {
            BrandMark()
            VStack(alignment: .leading, spacing: 0) {
                Text("Todo Today")
                    .font(Theme.display(30))
                    .accessibilityAddTraits(.isHeader)
                Text("A minimalist productivity app for procrastinators")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
            }
        }
    }

    private var meta: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 10) {
                dateLabel
                AlertsChip()
                CalendarChip()
            }
            VStack(alignment: .leading, spacing: 8) {
                dateLabel
                HStack(spacing: 10) {
                    AlertsChip()
                    CalendarChip()
                }
            }
        }
    }

    private var dateLabel: some View {
        Text(TimeFormat.todayLabel(now))
            .font(.subheadline.weight(.semibold))
    }
}

/// A clock face with one quarter hour lit: the app's unit of time.
struct BrandMark: View {
    var size: CGFloat = 40

    var body: some View {
        ZStack {
            Circle().fill(Theme.purple)
            // A circle stroked as thick as its radius draws a pie slice.
            Circle()
                .trim(from: 0, to: 0.25)
                .stroke(Theme.orange, lineWidth: size / 2 - 3)
                .frame(width: size / 2 - 3, height: size / 2 - 3)
                .rotationEffect(.degrees(-90))
        }
        .padding(3)
        .frame(width: size, height: size)
        .overlay(Circle().strokeBorder(Theme.purple, lineWidth: 2))
        .accessibilityHidden(true)
    }
}

/// Shows whether task alerts are on, and offers to turn them on.
private struct AlertsChip: View {
    @Environment(NotificationScheduler.self) private var notifications
    @Environment(\.openURL) private var openURL

    var body: some View {
        switch notifications.status {
        case .unknown:
            EmptyView()
        case .notDetermined:
            Button("Turn on alerts") {
                Task { await notifications.requestPermission() }
            }
            .buttonStyle(ChipStyle(foreground: Theme.purple, background: Theme.purpleSoft))
        case .allowed:
            Label("Alerts on", systemImage: "bell.fill")
                .labelStyle(ChipLabelStyle(foreground: Theme.orangeStrong, background: Theme.orangeSoft))
        case .denied:
            Button("Alerts off · Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(ChipStyle(foreground: Theme.muted, background: Theme.surface2))
        }
    }
}

/// Offers to show the calendar and reminders. Goes away once they're on, since the events
/// speak for themselves. If only one was allowed, the other isn't asked about again.
private struct CalendarChip: View {
    @Environment(CalendarService.self) private var calendar
    @Environment(\.openURL) private var openURL

    var body: some View {
        if calendar.status == .notDetermined {
            askButton("Show calendar")
        } else if calendar.reminderStatus == .notDetermined {
            // Calendar access was settled before reminders were shown.
            askButton("Show reminders")
        } else if calendar.status == .denied && calendar.reminderStatus == .denied {
            Button("Calendar off · Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            .buttonStyle(ChipStyle(foreground: Theme.muted, background: Theme.surface2))
        }
    }

    private func askButton(_ title: String) -> some View {
        Button(title) {
            Task { await calendar.requestAccess() }
        }
        .buttonStyle(ChipStyle(foreground: Theme.purple, background: Theme.purpleSoft))
    }
}

private struct ChipStyle: ButtonStyle {
    let foreground: Color
    let background: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.caption.weight(.semibold))
            .foregroundStyle(foreground)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(background, in: Capsule())
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

private struct ChipLabelStyle: LabelStyle {
    let foreground: Color
    let background: Color

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.imageScale(.small)
            configuration.title
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(foreground)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(background, in: Capsule())
    }
}
