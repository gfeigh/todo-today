import SwiftUI

/// One task on the timeline.
/// - Press and hold, then drag: move it.
/// - Drag the grip on either edge: change its length.
/// - Tap: options (mark done, delete).
/// - Tap the x in the top-right corner: delete.
/// Positions are reported in the timeline's viewport coordinates; the
/// timeline turns them into 15-minute steps.
struct TaskBlockView: View {
    let task: TodoTask
    let width: CGFloat
    let isActive: Bool
    let isLifted: Bool
    let isBlocked: Bool
    let coordinateSpace: String

    let onLift: () -> Void
    let onDragChanged: (_ mode: DragMode, _ startX: CGFloat, _ currentX: CGFloat) -> Void
    let onDragEnded: () -> Void
    let onTap: () -> Void
    let onDelete: () -> Void
    let onNudge: (_ mode: DragMode, _ minutes: Int) -> Void

    // These reset automatically when a gesture ends or is cancelled.
    @GestureState private var isMoving = false
    @GestureState private var isResizingStart = false
    @GestureState private var isResizingEnd = false

    private var isInteracting: Bool { isMoving || isResizingStart || isResizingEnd }
    private var isCompact: Bool { width < 100 }
    private var range: String { TimeFormat.range(start: task.start, duration: task.duration) }

    private var fill: Color {
        if task.done { return Theme.purpleSoft }
        if isActive { return Theme.orange }
        return Theme.purple
    }

    private var foreground: Color {
        if task.done { return Theme.muted }
        if isActive { return Theme.onOrange }
        return Theme.onPurple
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 12, style: .continuous) }

    /// The block itself: labels, fill and borders, before gestures and overlays.
    private var label: some View {
        VStack(alignment: .leading, spacing: 2) {
            if task.isSample && !isCompact {
                Text("SAMPLE")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(0.8)
                    .opacity(0.8)
            }
            Text(task.name)
                .font(.subheadline.weight(.bold))
                .strikethrough(task.done)
                .lineLimit(2)
            if !isCompact {
                Text(range)
                    .font(Theme.mono(10))
                    .opacity(0.85)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, isCompact ? 12 : 18)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .foregroundStyle(foreground)
        .background(fill, in: shape)
        .overlay {
            if task.isSample && !task.done { shape.strokeBorder(Color.white.opacity(0.55), lineWidth: 2) }
        }
        .overlay {
            if isBlocked { shape.strokeBorder(Theme.danger, lineWidth: 3) }
        }
    }

    var body: some View {
        label
        .contentShape(shape)
        .gesture(moveGesture.exclusively(before: TapGesture().onEnded { onTap() }))
        .overlay(alignment: .leading) { resizeGrip(.start, state: $isResizingStart) }
        .overlay(alignment: .trailing) { resizeGrip(.end, state: $isResizingEnd) }
        .overlay(alignment: .topTrailing) { deleteButton }
        .scaleEffect(isLifted ? 1.04 : 1)
        .shadow(color: Theme.purpleStrong.opacity(isLifted ? 0.45 : 0), radius: isLifted ? 12 : 0, y: isLifted ? 6 : 0)
        .animation(.spring(duration: 0.2), value: isLifted)
        .onChange(of: isInteracting) { _, interacting in
            if interacting { onLift() } else { onDragEnded() }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(task.name), \(range)\(task.done ? ", done" : "")")
        .accessibilityHint("Double-tap for options.")
        .accessibilityAddTraits(.isButton)
//        .accessibilityAction(named: "Move 15 minutes later") { onNudge(.move, Schedule.step) }
//        .accessibilityAction(named: "Move 15 minutes earlier") { onNudge(.move, -Schedule.step) }
        .accessibilityAction(named: "Delete task") { onDelete() }
        .accessibilityAction(named: "Make 15 minutes longer") { onNudge(.end, Schedule.step) }
        .accessibilityAction(named: "Make 15 minutes shorter") { onNudge(.end, -Schedule.step) }
    }

    /// Press and hold briefly to pick the block up, so a quick swipe still scrolls the timeline.
    private var moveGesture: some Gesture {
        LongPressGesture(minimumDuration: 0.25)
            .sequenced(before: DragGesture(minimumDistance: 0, coordinateSpace: .named(coordinateSpace)))
            .updating($isMoving) { value, state, _ in
                if case .second(true, _) = value { state = true }
            }
            .onChanged { value in
                if case .second(true, let drag?) = value {
                    onDragChanged(.move, drag.startLocation.x, drag.location.x)
                }
            }
    }

    /// Small x in the top-right corner. Sits above the resize grip so a tap
    /// here deletes instead of starting a resize.
    private var deleteButton: some View {
        Button(action: onDelete) {
            Image(systemName: "xmark")
                .font(.system(size: 9, weight: .heavy))
                .foregroundStyle(foreground)
                .frame(width: 18, height: 18)
                .background(foreground.opacity(0.18), in: Circle())
                .frame(width: 30, height: 30) // larger tap target
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.top, -2)
        .padding(.trailing, -2)
        .opacity(isInteracting ? 0 : 1)
        .accessibilityHidden(true) // exposed as a "Delete task" action on the block instead
    }

    private func resizeGrip(_ mode: DragMode, state: GestureState<Bool>) -> some View {
        Color.clear
            .frame(width: 18)
            .contentShape(Rectangle())
            .overlay {
                Capsule()
                    .fill(foreground.opacity(0.55))
                    .frame(width: 3, height: 22)
            }
            .highPriorityGesture(
                DragGesture(minimumDistance: 0, coordinateSpace: .named(coordinateSpace))
                    .updating(state) { _, isActive, _ in isActive = true }
                    .onChanged { drag in onDragChanged(mode, drag.startLocation.x, drag.location.x) }
            )
    }
}
