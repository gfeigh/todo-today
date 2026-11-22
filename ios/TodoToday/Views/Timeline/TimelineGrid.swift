import SwiftUI

/// The background of the timeline: hour labels, hour lines and faint quarter-hour lines.
struct TimelineGrid: View {
    let hourWidth: CGFloat
    let rulerHeight: CGFloat

    var body: some View {
        ZStack(alignment: .topLeading) {
            Canvas { context, size in
                let quarter = hourWidth / 4
                for i in 0...(24 * 4) {
                    let x = CGFloat(i) * quarter + 0.5
                    let isHour = i % 4 == 0
                    var line = Path()
                    line.move(to: CGPoint(x: x, y: isHour ? 0 : rulerHeight))
                    line.addLine(to: CGPoint(x: x, y: size.height))
                    context.stroke(line, with: .color(isHour ? Theme.lineStrong : Theme.line), lineWidth: 1)
                }
                var baseline = Path()
                baseline.move(to: CGPoint(x: 0, y: rulerHeight))
                baseline.addLine(to: CGPoint(x: size.width, y: rulerHeight))
                context.stroke(baseline, with: .color(Theme.line), lineWidth: 1)
            }

            ForEach(0..<24, id: \.self) { hour in
                Text(TimeFormat.time(hour * 60))
                    .font(Theme.mono(11))
                    .foregroundStyle(Theme.muted)
                    .fixedSize()
                    .offset(x: CGFloat(hour) * hourWidth + 6, y: 7)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The orange line marking the current time.
struct NowLine: View {
    let minutes: Double
    let hourWidth: CGFloat
    let height: CGFloat

    var body: some View {
        let x = CGFloat(minutes / 60) * hourWidth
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
                .offset(x: x + 5, y: 5)
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
