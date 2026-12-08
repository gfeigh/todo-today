import SwiftUI

/// Middle of the screen: arranging tips before planning, the checklist after.
struct PlanPanel: View {
    let now: Date
    @Environment(DayStore.self) private var store

    var body: some View {
        Group {
            if store.planned {
                DayChecklistView(now: now)
            } else {
                DraftSummaryView(now: now)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}

/// Shared heading style for the panel.
struct PanelHeading: View {
    let text: String

    var body: some View {
        Text(text)
            .font(Theme.display(22))
            .accessibilityAddTraits(.isHeader)
    }
}
