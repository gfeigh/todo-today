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
- **Move a block:** press and hold it for a moment, then drag. A quick swipe scrolls the
  timeline instead. Hold a block near either edge and the timeline scrolls along with it.
- **Change the length:** drag the grip on the left or right edge, in 15-minute steps.
- **Overlaps** are never allowed: a block snaps to the nearest free spot, and edges stop
  at the neighbouring block. You'll feel a buzz and see "Tasks can't overlap".
- **Tap a block** to mark it done or delete it. Long-press a checklist row to delete it.
- **Plan my Day!** asks for notification permission and turns the timeline into a checklist.
- **Notifications** are scheduled with iOS, so they arrive at each task's start even when
  the app is closed.
- **At midnight** the timeline clears for a new day.

## How the code is organised

```
ios/
├── TodoToday.xcodeproj        Xcode project (folders sync automatically: new files are picked up)
└── TodoToday/
    ├── App/
    │   └── TodoTodayApp.swift       Entry point; creates the store and notification scheduler
    ├── Model/
    │   ├── TodoTask.swift           A task: name, start, duration, done
    │   └── DayStore.swift           Today's tasks, saving, and the midnight reset
    ├── Logic/                       Plain Swift, no UI
    │   ├── Schedule.swift           Overlap checks, finding free slots, drag rules
    │   └── TimeFormat.swift         Minutes-since-midnight helpers and labels
    ├── Services/
    │   └── NotificationScheduler.swift   Schedules an alert for each task start
    ├── Theme/
    │   └── Theme.swift              Colors (light + dark), fonts, button styles
    ├── Views/
    │   ├── ContentView.swift        The screen layout, clock tick, and toasts
    │   ├── Header/                  Logo, date, alerts chip
    │   ├── TaskInput/               "What are you putting off?" field
    │   ├── Plan/                    Draft summary (before) and checklist (after planning)
    │   ├── Timeline/                The scrolling grid, task blocks, drag handling
    │   └── Shared/                  Toast message
    └── Assets.xcassets              App icon and accent color
```

Times are **minutes since midnight** (0–1440) everywhere, the same as the web app,
so `Logic/Schedule.swift` mirrors `src/utils/schedule.js` rule for rule.
