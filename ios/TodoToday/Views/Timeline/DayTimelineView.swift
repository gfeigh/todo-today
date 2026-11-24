import SwiftUI

/// The scrollable midnight-to-midnight timeline at the bottom of the screen.
/// Owns the drag session: turns finger movement into 15-minute steps, refuses
/// overlaps, and scrolls on its own when a block is held near either edge.
struct DayTimelineView: View {
    let now: Date
    let onPlan: () -> Void

    @Environment(DayStore.self) private var store
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var position = ScrollPosition(edge: .leading)
    @State private var scrollX: CGFloat = 0
    @State private var viewportWidth: CGFloat = 0
    @State private var didScrollToNow = false

    @State private var liftedID: UUID?
    @State private var drag: DragSession?
    @State private var autoScroll: Task<Void, Never>?

    @State private var notice: String?
    @State private var noticeTask: Task<Void, Never>?
    @State private var snapCount = 0
    @State private var blockedCount = 0
    @State private var selectedTask: TodoTask?

    private static let space = "timelineViewport"
    private let rulerHeight: CGFloat = 28
    private var laneHeight: CGFloat { sizeClass == .regular ? 120 : 108 }
    private var hourWidth: CGFloat { sizeClass == .regular ? 160 : 136 }
    private var contentWidth: CGFloat { hourWidth * 24 }
    private var nowMinutes: Double { TimeFormat.minutesNow(now) }
    private var booked: Int { store.tasks.reduce(0) { $0 + $1.duration } }

    private struct DragSession {
        let taskID: UUID
        let mode: DragMode
        let origin: Slot
        let startContentX: CGFloat
        var viewportX: CGFloat
        var lastDelta = 0
        var blocked = false
    }

    var body: some View {
        VStack(spacing: 0) {
            bar
            Rectangle().fill(Theme.line).frame(height: 1)

            ScrollView(.horizontal) {
                track
            }
            .scrollIndicators(.visible)
            .scrollPosition($position)
            .scrollDisabled(liftedID != nil)
            .onScrollGeometryChange(for: CGFloat.self) { geo in
                geo.contentOffset.x
            } action: { _, newX in
                scrollX = newX
            }
            .onGeometryChange(for: CGFloat.self) { geo in
                geo.size.width
            } action: { width in
                viewportWidth = width
                if !didScrollToNow && width > 0 {
                    didScrollToNow = true
                    scrollToNow(animated: false)
                }
            }
            .coordinateSpace(.named(Self.space))
        }
        .background(Theme.surface, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Theme.line))
        .shadow(color: Theme.purpleStrong.opacity(0.12), radius: 16, y: 8)
        .sensoryFeedback(.selection, trigger: snapCount)
        .sensoryFeedback(.error, trigger: blockedCount)
        .onChange(of: hourWidth) { scrollToNow(animated: false) }
        .confirmationDialog(
            selectedTask?.name ?? "",
            isPresented: Binding(get: { selectedTask != nil }, set: { if !$0 { selectedTask = nil } }),
            titleVisibility: .visible,
            presenting: selectedTask
        ) { task in
            Button(task.done ? "Mark as not done" : "Mark as done") { store.toggleDone(task.id) }
            Button("Delete task", role: .destructive) { store.remove(task.id) }
        } message: { task in
            Text(TimeFormat.range(start: task.start, duration: task.duration))
        }
    }

    // MARK: - Pieces

    private var bar: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                heading
                Spacer(minLength: 8)
                noticeLabel
                buttons
            }
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    heading
                    Spacer(minLength: 8)
                    noticeLabel
                }
                buttons
            }
        }
        .padding(14)
    }

    private var heading: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text("Timeline")
                .font(Theme.display(18))
                .accessibilityAddTraits(.isHeader)
            Text("Midnight to midnight · \(TimeFormat.duration(booked)) booked")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
    }

    @ViewBuilder
    private var noticeLabel: some View {
        if let notice {
            Text(notice)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.danger)
                .transition(.opacity)
        }
    }

    private var buttons: some View {
        HStack(spacing: 8) {
            Button("Now") { scrollToNow(animated: true) }
                .buttonStyle(GhostButtonStyle())
                .accessibilityLabel("Jump to now")
            Button(store.planned ? "Update plan" : "Plan my Day!", action: onPlan)
                .buttonStyle(CTAButtonStyle())
        }
    }

    private var track: some View {
        let nowX = CGFloat(nowMinutes / 60) * hourWidth

        return ZStack(alignment: .topLeading) {
            TimelineGrid(hourWidth: hourWidth, rulerHeight: rulerHeight)

            Rectangle()
                .fill(Theme.past)
                .frame(width: max(0, nowX), height: laneHeight)
                .offset(y: rulerHeight)
                .allowsHitTesting(false)

            if store.tasks.isEmpty {
                Text("New tasks appear here")
                    .font(.subheadline)
                    .foregroundStyle(Theme.muted)
                    .fixedSize()
                    .offset(x: min(nowX + 16, contentWidth - 200), y: rulerHeight + laneHeight / 2 - 10)
            }

            ForEach(store.tasks) { task in
                let x = CGFloat(task.start) / 60 * hourWidth
                let width = CGFloat(task.duration) / 60 * hourWidth
                TaskBlockView(
                    task: task,
                    width: width,
                    isActive: !task.done && nowMinutes >= Double(task.start) && nowMinutes < Double(task.end),
                    isLifted: liftedID == task.id,
                    isBlocked: drag?.taskID == task.id && drag?.blocked == true,
                    coordinateSpace: Self.space,
                    onLift: { liftedID = task.id },
                    onDragChanged: { mode, startX, currentX in dragChanged(task, mode: mode, startX: startX, currentX: currentX) },
                    onDragEnded: dragEnded,
                    onTap: { selectedTask = task },
                    onDelete: { withAnimation(.easeOut(duration: 0.2)) { store.remove(task.id) } },
                    onNudge: { mode, minutes in nudge(task, mode: mode, minutes: minutes) }
                )
                .frame(width: width, height: laneHeight - 24)
                .offset(x: x, y: rulerHeight + 12)
                .zIndex(liftedID == task.id ? 1 : 0)
                .animation(.easeOut(duration: 0.09), value: task.slot)
            }

            NowLine(minutes: nowMinutes, hourWidth: hourWidth, height: rulerHeight + laneHeight)
        }
        .frame(width: contentWidth, height: rulerHeight + laneHeight, alignment: .topLeading)
    }

    // MARK: - Dragging

    private func dragChanged(_ task: TodoTask, mode: DragMode, startX: CGFloat, currentX: CGFloat) {
        if drag?.taskID != task.id {
            drag = DragSession(
                taskID: task.id,
                mode: mode,
                origin: task.slot,
                startContentX: startX + scrollX,
                viewportX: currentX
            )
            liftedID = task.id
            startAutoScroll()
        } else {
            drag?.viewportX = currentX
        }
        applyDrag()
    }

    /// Converts the finger position into a 15-minute delta and applies it.
    private func applyDrag() {
        guard var session = drag else { return }
        let quarterWidth = hourWidth / 4
        let travelled = session.viewportX + scrollX - session.startContentX
        let delta = Int((travelled / quarterWidth).rounded()) * Schedule.step
        guard delta != session.lastDelta else { return }
        session.lastDelta = delta

        let result = Schedule.applyDrag(store.tasks, id: session.taskID, mode: session.mode, origin: session.origin, delta: delta)
        let newSlot = Slot(start: result.start, duration: result.duration)
        if store.tasks.first(where: { $0.id == session.taskID })?.slot != newSlot {
            store.setSlot(newSlot, for: session.taskID)
            snapCount += 1
        }
        if result.blocked && !session.blocked {
            blockedCount += 1
            showNotice("Tasks can’t overlap")
        }
        session.blocked = result.blocked
        drag = session
    }

    private func dragEnded() {
        autoScroll?.cancel()
        autoScroll = nil
        let hadDrag = drag != nil
        drag = nil
        liftedID = nil
        if hadDrag { store.commit() }
    }

    /// Scrolls the timeline while a block is held near the left or right edge.
    private func startAutoScroll() {
        autoScroll?.cancel()
        autoScroll = Task { @MainActor in
            let edge: CGFloat = 44
            let maxSpeed: CGFloat = 14
            while !Task.isCancelled, let session = drag {
                var speed: CGFloat = 0
                if session.viewportX < edge {
                    speed = -min(maxSpeed, (edge - session.viewportX) / 3)
                } else if session.viewportX > viewportWidth - edge {
                    speed = min(maxSpeed, (session.viewportX - (viewportWidth - edge)) / 3)
                }
                if speed != 0 {
                    let maxX = max(0, contentWidth - viewportWidth)
                    let newX = min(maxX, max(0, scrollX + speed))
                    if newX != scrollX {
                        scrollX = newX
                        position.scrollTo(x: newX)
                        applyDrag()
                    }
                }
                try? await Task.sleep(for: .milliseconds(16))
            }
        }
    }

    /// VoiceOver actions: move or resize by one step.
    private func nudge(_ task: TodoTask, mode: DragMode, minutes: Int) {
        let result = Schedule.applyDrag(store.tasks, id: task.id, mode: mode, origin: task.slot, delta: minutes)
        store.setSlot(Slot(start: result.start, duration: result.duration), for: task.id)
        store.commit()
        if result.blocked { showNotice("Tasks can’t overlap") }
    }

    // MARK: - Helpers

    private func scrollToNow(animated: Bool) {
        let target = CGFloat(TimeFormat.minutesNow() / 60) * hourWidth - viewportWidth * 0.25
        let x = min(max(0, target), max(0, contentWidth - viewportWidth))
        if animated {
            withAnimation(.easeInOut(duration: 0.35)) { position.scrollTo(x: x) }
        } else {
            position.scrollTo(x: x)
        }
    }

    private func showNotice(_ text: String) {
        withAnimation { notice = text }
        noticeTask?.cancel()
        noticeTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation { notice = nil }
        }
    }
}
