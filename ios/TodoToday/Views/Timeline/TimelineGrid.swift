import SwiftUI

/// The background of the timeline: hour labels, hour lines and faint quarter-hour lines.
/// Midnight is labelled with the day ("Thu 4") so it's clear where tomorrow begins.
struct TimelineGrid: View {
    let window: Schedule.Window
    let hourWidth: CGFloat
    let rulerHeight: CGFloat

    private var hours: [Int] {
        Array(stride(from: window.lower, to: window.upper, by: 60))
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let quarter = hourWidth / 4
                let quarters = (window.upper - window.lower) / Schedule.step
                for i in 0...quarters {
                    let x = CGFloat(i) * quarter + 0.5
                    let isHour = i % 4 == 0
                    let isMidnight = isHour && TimeFormat.isMidnight(window.lower + i * Schedule.step)
                    var line = Path()
                    line.move(to: CGPoint(x: x, y: isHour ? 0 : rulerHeight))
                    line.addLine(to: CGPoint(x: x, y: size.height))
                    let color = isMidnight ? Theme.purple.opacity(0.5)
                        : isHour ? Theme.lineStrong : Theme.lineStrong.opacity(0.45)
                    context.stroke(line, with: .color(color), lineWidth: isMidnight ? 2 : 1)
                }
                var baseline = Path()
                baseline.move(to: CGPoint(x: 0, y: rulerHeight))
                baseline.addLine(to: CGPoint(x: size.width, y: rulerHeight))
                context.stroke(baseline, with: .color(Theme.lineStrong), lineWidth: 1)
            }

            ForEach(hours, id: \.self) { minutes in
                let isMidnight = TimeFormat.isMidnight(minutes)
                Text(isMidnight ? TimeFormat.shortDay(minutes) : TimeFormat.time(minutes))
                    .font(Theme.mono(11, weight: isMidnight ? .bold : .medium))
                    .foregroundStyle(isMidnight ? Theme.purple : Theme.muted)
                    .fixedSize()
                    .frame(height: rulerHeight)
                    .offset(x: CGFloat(minutes - window.lower) / 60 * hourWidth + 6)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The orange line marking the current time.
struct NowLine: View {
    let minutes: Double
    let x: CGFloat
    let height: CGFloat
    let rulerHeight: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(Theme.orange)
                .frame(width: 2, height: height)
                .offset(x: x - 1)
            Text(TimeFormat.time(Int(minutes)))
                .font(Theme.mono(10, weight: .semibold))
                .foregroundStyle(Theme.onOrange)
                .padding(.horizontal, 5)
                .padding(.vertical, 1)
                .background(Theme.orange, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                .fixedSize()
                .frame(height: rulerHeight)
                .offset(x: x + 5)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
