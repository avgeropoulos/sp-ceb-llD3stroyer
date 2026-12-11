import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model
    @State private var selectedID = SubscriptionManager.yearlyID

    /// Nurse app with a map result: the personal header (docs/NURSE-HOOK.md part 2).
    private var personalProjection: NurseMapProjection? {
        AppInfo.isNurse ? model.paywallProjection : nil
    }

    private var offerTitle: String {
        subscriptions.trialEligible ? "Try \(AppInfo.name) free for 7 days" : "Subscribe to \(AppInfo.name)"
    }

    private var selected: Product? {
        subscriptions.products.first { $0.id == selectedID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                if let personalProjection {
                    PersonalPaywallHeader(projection: personalProjection, plan: model.paywallPlan)
                } else {
                    PaywallIcon()
                    Text(offerTitle)
                        .font(.largeTitle.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                }

                PaywallBenefits(showsPlan: personalProjection != nil)

                if subscriptions.trialEligible {
                    TrialTimeline()
                }

                PlanRow(title: "Yearly", price: price(SubscriptionManager.yearlyID, fallback: Self.yearlyFallback), period: "per year",
                        note: yearlyNote, isSelected: selectedID == SubscriptionManager.yearlyID) {
                    selectedID = SubscriptionManager.yearlyID
                }
                PlanRow(title: "Monthly", price: price(SubscriptionManager.monthlyID, fallback: Self.monthlyFallback), period: "per month",
                        note: nil, isSelected: selectedID == SubscriptionManager.monthlyID) {
                    selectedID = SubscriptionManager.monthlyID
                }

                if personalProjection != nil {
                    // The trial or subscribe title moves down to the button.
                    Text(offerTitle)
                        .font(.title3.weight(.semibold))
                }

                Button {
                    if let selected {
                        Task { await subscriptions.purchase(selected) }
                    } else {
                        Task { await subscriptions.loadProducts() }
                    }
                } label: {
                    if subscriptions.isPurchasing {
                        ProgressView()
                    } else if selected == nil {
                        Text("Try loading plans again")
                    } else {
                        Text(subscriptions.trialEligible ? "Start 7-day free trial" : "Subscribe")
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .disabled(subscriptions.isPurchasing)

                Text(subscriptions.trialEligible
                     ? "Free for 7 days, then \(price(selectedID, fallback: selectedID == SubscriptionManager.yearlyID ? Self.yearlyFallback : Self.monthlyFallback)) \(selectedID == SubscriptionManager.yearlyID ? "per year" : "per month"). Renews automatically until cancelled. Cancel any time in your Apple ID settings, at least 24 hours before the trial or period ends."
                     : "Renews automatically until cancelled. Cancel any time in your Apple ID settings.")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)

                PaywallFooterLinks(restore: { Task { await subscriptions.restore() } })

                // Nurse app: After a hard shift is free for everyone (docs/NURSE-TOOLS.md part 3), so it stays
                // reachable without access (docs/SHIFTBLOOM-FIRST-WEEK.md A.2).
                if AppInfo.isNurse {
                    PaywallHardShiftButton()
                }

                #if DEBUG
                Button("Continue without subscribing (debug builds only)") {
                    subscriptions.debugBypass = true
                }
                .font(.footnote)
                #endif

                WellnessDisclaimer()
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 24)
        }
        .screenBackground()
        // Nurse app: a purchase from here keeps the snapshot's plan when none is saved (D.14).
        .onAppear { if AppInfo.isNurse { model.paywallShown = true } }
        .alert("Subscription", isPresented: Binding(
            get: { subscriptions.errorMessage != nil },
            set: { if !$0 { subscriptions.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(subscriptions.errorMessage ?? "")
        }
    }

    /// Shown only until the store's prices load.
    static var monthlyFallback: String { AppInfo.isNurse ? "$6.99" : "$9.99" }
    static var yearlyFallback: String { AppInfo.isNurse ? "$59.99" : "$99.00" }

    /// The yearly saving and per-month price, from the store's own prices.
    /// Burnout Guard: "About two months free · ..."; Shiftbloom: "Save 28% · ...".
    private var yearlyNote: String {
        let yearly = subscriptions.products.first { $0.id == SubscriptionManager.yearlyID }
        let monthly = subscriptions.products.first { $0.id == SubscriptionManager.monthlyID }
        guard let yearly else {
            return AppInfo.isNurse ? "Save 28% · $5.00 a month, billed yearly"
                                   : "About two months free · $8.25 a month, billed yearly"
        }
        let perMonth = (yearly.price / 12).formatted(yearly.priceFormatStyle)
        guard AppInfo.isNurse else { return "About two months free · \(perMonth) a month, billed yearly" }
        let saving = monthly.map { Self.savingPercent(yearly: yearly.price, monthly: $0.price) } ?? 28
        return "Save \(saving)% · \(perMonth) a month, billed yearly"
    }

    /// Percent saved by paying yearly instead of 12 monthly payments, rounded half away from zero.
    static func savingPercent(yearly: Decimal, monthly: Decimal) -> Int {
        let fullYear = NSDecimalNumber(decimal: monthly * 12).doubleValue
        guard fullYear > 0 else { return 0 }
        return Int((100 * (1 - NSDecimalNumber(decimal: yearly).doubleValue / fullYear)).rounded())
    }

    private func price(_ id: String, fallback: String) -> String {
        subscriptions.products.first { $0.id == id }?.displayPrice ?? fallback
    }
}

/// The shield at the top of the plain paywall. Decorative; it grows with the text size.
private struct PaywallIcon: View {
    @ScaledMetric(relativeTo: .largeTitle) private var size: CGFloat = 40

    var body: some View {
        Image(systemName: "shield.lefthalf.filled")
            .font(.system(size: size, weight: .light))
            .foregroundStyle(Theme.accent)
            .padding(.top, 32)
            .accessibilityHidden(true)
    }
}

/// Restore, Terms and Privacy in a row, or one under another when the row does not fit.
private struct PaywallFooterLinks: View {
    let restore: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { links }
            VStack(alignment: .leading, spacing: 4) { links }
        }
        .font(.footnote)
    }

    @ViewBuilder
    private var links: some View {
        Button("Restore purchases", action: restore)
            .frame(minHeight: 44)
        Link("Terms", destination: AppLinks.terms)
            .frame(minHeight: 44)
        Link("Privacy", destination: AppLinks.privacy)
            .frame(minHeight: 44)
    }
}

/// The benefits list. Nurse app: the 12-week plan (with a map result) and the shift sleep
/// planner come first; Burnout Guard's list is unchanged.
private struct PaywallBenefits: View {
    let showsPlan: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if AppInfo.isNurse {
                // Care points go after the first line (docs/NURSE-PROGRESS.md §7).
                if showsPlan {
                    Label(NurseSnapshot.planBenefit, systemImage: "map")
                    Label(NurseProgress.paywallBenefit, systemImage: "leaf")
                }
                Label(NurseSnapshot.sleepBenefit, systemImage: "bed.double")
                if !showsPlan {
                    Label(NurseProgress.paywallBenefit, systemImage: "leaf")
                }
                Label(NurseSnapshot.payBenefit, systemImage: "clock.badge.checkmark")
                Label(NurseSnapshot.credentialsBenefit, systemImage: "checkmark.seal")
            }
            Label(AppInfo.isNurse ? "One-minute check-in that fits around any shift" : "One-minute morning check-in", systemImage: "sun.max")
            Label("7- and 30-day trends from your own answers", systemImage: "chart.xyaxis.line")
            Label("One gentle nudge a day", systemImage: "sparkle")
            Label("A 7-day outlook from your own check-ins", systemImage: "binoculars")
            Label("What if estimates backed by published research", systemImage: "questionmark.circle")
            Label("Physician-written articles on stress and recovery", systemImage: "book")
            Label("Your data stays on your phone", systemImage: "lock")
        }
    }
}

/// "Your 12-week plan is ready": a summary card with a small two-line chart and the
/// first three plan steps, from the latest map result.
private struct PersonalPaywallHeader: View {
    let projection: NurseMapProjection
    let plan: NurseMapPlanChoice

    private var endDate: String {
        NurseSnapshot.endDate(from: Date()).formatted(.dateTime.month(.abbreviated).day())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(NurseSnapshot.paywallTitle)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                // Shiftbloom (docs/SHIFTBLOOM-GROWTH.md part 4); no user count until there is a real one.
                Text(ShiftbloomGrowth.paywallJoinLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 32)
            VStack(alignment: .leading, spacing: 12) {
                Text(NurseSnapshot.paywallSummary(projection, date: endDate, plan: plan))
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                ProjectionMiniChart(projection: projection)
            }
            .card()
            PaywallPlanSteps(steps: NurseSnapshot.firstSteps(projection.startLevel))
        }
    }
}

private struct PaywallPlanSteps: View {
    let steps: [NurseMapPlanStep]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Your plan")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ForEach(steps) { step in
                PaywallPlanStepRow(step: step)
            }
        }
        .card()
    }
}

private struct PaywallPlanStepRow: View {
    let step: NurseMapPlanStep

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: PlanStepLabel.symbol(step))
                .foregroundStyle(Theme.accent)
                .iconColumn()
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(step.title)
                Text(step.line)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Had a hard shift? Take a moment (free)": opens After a hard shift, which needs no access.
private struct PaywallHardShiftButton: View {
    @State private var showing = false

    var body: some View {
        Button(FirstWeek.paywallHardShift) { showing = true }
            .font(.footnote.weight(.semibold))
            .frame(minHeight: 44, alignment: .leading)
            .sheet(isPresented: $showing) {
                HardShiftFlowView()
            }
    }
}

private struct PlanRow: View {
    let title: String
    let price: String
    let period: String
    let note: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            PlanRowContent(title: title, price: price, period: period, note: note)
                .padding(16)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(isSelected ? Theme.accent : Color.clear, lineWidth: 2)
                }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// The plan name and note beside the price; the price under them at accessibility text sizes.
private struct PlanRowContent: View {
    let title: String
    let price: String
    let period: String
    let note: String?
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                name
                VStack(alignment: .leading, spacing: 2) { priceLines }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack {
                name
                Spacer()
                VStack(alignment: .trailing, spacing: 2) { priceLines }
            }
        }
    }

    private var name: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline)
            if let note {
                Text(note)
                    .font(.caption)
                    .foregroundStyle(Theme.warm)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private var priceLines: some View {
        Text(price).font(.headline)
        Text(period)
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
    }
}

private struct TrialTimeline: View {
    private let steps = [
        ("lock.open", "Today: full access, free."),
        ("bell", "Day 5: we remind you the trial is ending."),
        ("calendar", "Day 7: your plan starts unless you cancel before then."),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(steps, id: \.1) { symbol, text in
                Label(text, systemImage: symbol)
                    .font(.subheadline)
            }
        }
        .card()
    }
}
