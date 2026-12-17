# Todo Today for iOS

The SwiftUI version of Todo Today, for iPhone and iPad (iOS 18 or later).

## Run it

1. Open `ios/TodoToday.xcodeproj` in Xcode 16 or later.
2. Select the **TodoToday** target, open **Signing & Capabilities**, and pick your team.
   If the bundle ID `com.gfeigh.TodoToday` is taken, change it to something unique.
3. Choose a simulator or your iPhone and press **Run** (⌘R).

## Using it

- **Add a task:** type it and tap **Add task**. It lands at the next half hour for 1 hour,
  or the next open gap after that.
- **Choose the start time:** tap the time under the text box and pick any quarter hour in
  the next 24 hours. New tasks land there, filling the time after it, until that time
  passes. Then they go back to the next half hour.
- **Move a block:** press and hold it for a moment, then drag. A quick swipe scrolls the
  timeline instead, and so does any swipe on the time labels above the blocks. Hold a block near either edge and the timeline scrolls along with it.
- **Change the length:** drag the grip on the left or right edge, in 15-minute steps.
- **Overlaps** are never allowed: a block snaps to the nearest free spot, and edges stop
  at the neighbouring block. You'll feel a buzz and see "Tasks can't overlap".
- **Tap a block** to mark it done or delete it. Long-press a checklist row to delete it.
- **Plan my Day!** asks for notification permission and turns the timeline into a checklist.
- **Notifications** are scheduled with iOS, so they arrive at each task's start even when
  the app is closed.
- **Show calendar** asks for calendar access, then shows your events as muted purple blocks behind
  the tasks. They're only a visual reminder: they can't be moved, tasks can overlap them,
  and they don't count as booked, appear in the checklist or send notifications. There's
  no login: the app sees the calendars synced to the device (Settings › Apps › Calendar ›
  Calendar Accounts). All-day, canceled and declined events are left out.
  Tap an event to see the whole title and its time, for titles too long for the block.
  Overlapping events stack up to 2 rows deep; past that they share a row, and a **+N** badge
  shows how many are hidden underneath. Tapping it lists them all.
- **Reminders** are asked for at the same time and shown the same way, as 30-minute blocks
  starting at their due time. Only unfinished reminders with a due time are shown; ones due
  on a day but not at a time are left out. If calendar access was already settled, the chip
  reads **Show reminders** instead.
- **The Calendar toggle** above the timeline hides events and reminders, or shows them again.
  It doesn't change any permissions, and the choice is remembered.
- **The timeline** covers the next 24 hours, plus the last 12 so overdue tasks stay in view.
  Tasks can be scheduled any time in that window, including past midnight.
- **Tasks are removed** 12 hours after they end, done or not. This is checked when the app opens.

## How the code is organised

```
ios/
├── TodoToday.xcodeproj        Xcode project (folders sync automatically: new files are picked up)
└── TodoToday/
    ├── App/
    │   └── TodoTodayApp.swift       Entry point; creates the store and notification scheduler
    ├── Model/
    │   ├── TodoTask.swift           A task: name, start, duration, done
    │   ├── CalendarEvent.swift      A read-only event or reminder from the user's calendars
    │   └── DayStore.swift           The tasks, saving, and removing expired tasks
    ├── Logic/                       Plain Swift, no UI
    │   ├── EventLayout.swift        Title rows for overlapping calendar events
    │   ├── Schedule.swift           Overlap checks, finding free slots, drag rules
    │   └── TimeFormat.swift         Time helpers (minutes since 1970) and labels
    ├── Services/
    │   ├── CalendarService.swift    Reads events and reminders from the device
    │   └── NotificationScheduler.swift   Schedules an alert for each task start
    ├── Theme/
    │   └── Theme.swift              Colors (light + dark), fonts, button styles
    ├── Views/
    │   ├── ContentView.swift        The screen layout, clock tick, and toasts
    │   ├── Header/                  Logo, date, alerts and calendar chips
    │   ├── TaskInput/               "What are you putting off?" field
    │   ├── Plan/                    Draft summary (before) and checklist (after planning)
    │   ├── Timeline/                The scrolling grid, task and event blocks, drag handling
    │   └── Shared/                  Toast message, tap-to-dismiss keyboard
    └── Assets.xcassets              App icon and accent color
```

Times are **whole minutes since 1970** (`TodoTask.start`), so tasks can cross midnight.
Labels are shown in local time. The scheduling rules in `Logic/Schedule.swift` mirror
`src/utils/schedule.js`, but are bounded by a rolling window instead of a single day.