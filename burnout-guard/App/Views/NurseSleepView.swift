import SwiftUI

// Shiftbloom's Sleep (docs/NURSE-NAV.md §4): My shifts (docs/NURSE-SHIFTS.md), the shift
// sleep planner inline, then "Your shifts lately" from the last 7 days of check-ins. Bodies are kept small so the
// type checker stays fast.

struct NurseSleepView: View {
    @Environment(SubscriptionManager.self) private var subscriptions

    private var header: NurseSectionHeader {
        NurseSectionHeader(section: .sleep, title: "Sleep",
                           subtitle: "Plan rest around your shifts", illustration: .nightShift)
    }

    var body: some View {
        NavigationStack {
            NurseTabPage(header: header) {
                if subscriptions.hasAccess {
                    MyShiftsCard()
                    ShiftSleepPlannerSections()
                } else {
                    SleepLockedCard()
                }
                ShiftsLatelyCard()
            }
        }
    }
}

/// Without access: what the planner does, and the plans.
private struct SleepLockedCard: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @State private var showingPaywall = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Plan sleep around every shift")
                .font(.title3.weight(.semibold))
                .foregroundStyle(Theme.text)
                .accessibilityAddTraits(.isHeader)
            Text("When to stop caffeine, wind down and sleep, from published sleep research.")
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            Button("See plans") { showingPaywall = true }
                .buttonStyle(PrimaryButtonStyle())
        }
        .card()
        .sheet(isPresented: $showingPaywall) {
            PaywallView(onClose: { showingPaywall = false })
        }
        .onChange(of: subscriptions.hasAccess) { _, hasAccess in
            if hasAccess { showingPaywall = false }
        }
    }
}

/// "Your shifts lately": the same counts as Week in review. Left out without shift answers.
private struct ShiftsLatelyCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        if let lately = NurseLayout.shiftsLately(checkIns: model.checkIns, today: model.today) {
            ShiftsLatelyRows(rows: lately.rows)
        }
    }
}

private struct ShiftsLatelyRows: View {
    let rows: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            NurseEyebrow(text: NurseLayout.shiftsLatelyTitle, section: .sleep)
            ForEach(rows, id: \.self) { row in
                Text(row)
                    .font(.subheadline)
                    .foregroundStyle(Theme.text)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card()
    }
}
