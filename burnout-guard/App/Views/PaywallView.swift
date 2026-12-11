import StoreKit
import SwiftUI
import UIKit
import UniformTypeIdentifiers

struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model
    @State private var selectedID = SubscriptionManager.yearlyID
    /// Shiftbloom: a close button when set (docs/SHIFTBLOOM-TRUST.md SB-04). Burnout Guard never passes it.
    var onClose: (() -> Void)?

    var body: some View {
        if AppInfo.isNurse {
            NursePaywall(onClose: onClose)
        } else {
            generalBody
        }
    }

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

    /// Burnout Guard's paywall, unchanged.
    private var generalBody: some View {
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

    /// Burnout Guard only, until the store's prices load. Shiftbloom never shows a price that didn't come from
    /// the store (docs/SHIFTBLOOM-TRUST.md SB-08).
    static let monthlyFallback = "$9.99"
    static let yearlyFallback = "$99.00"

    /// The yearly saving and per-month price, from the store's own prices (Burnout Guard).
    private var yearlyNote: String {
        let yearly = subscriptions.products.first { $0.id == SubscriptionManager.yearlyID }
        guard let yearly else { return "About two months free · $8.25 a month, billed yearly" }
        let perMonth = (yearly.price / 12).formatted(yearly.priceFormatStyle)
        return "About two months free · \(perMonth) a month, billed yearly"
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

/// "Your 12-week plan is ready" (Shiftbloom): the privacy promise, the dated score, the trial range
/// headline, the practice line and the chart with the plan line's band (docs/SHIFTBLOOM-TRUST.md SB-02, SB-03,
/// SB-08). The first three plan steps come further down.
private struct PersonalPaywallHeader: View {
    let projection: NurseMapProjection
    let plan: NurseMapPlanChoice
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(PaywallCopy.personalTitle)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                PaywallPrivacyLine()
            }
            .padding(.top, 32)
            VStack(alignment: .leading, spacing: 12) {
                MapScoreLines(results: model.nurseMapResults)
                ProjectionHeadlineBlock(projection: projection, plan: plan)
            }
            .card()
        }
    }
}

/// "Your answers never leave this phone. No account. Your employer can't see them."
private struct PaywallPrivacyLine: View {
    var body: some View {
        Text(ShiftbloomGrowth.privacyLine)
            .font(.subheadline)
            .foregroundStyle(Theme.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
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

// MARK: - Shiftbloom's paywall (docs/SHIFTBLOOM-TRUST.md SB-04 and SB-08)

/// The offer for one plan, from the store only: its price, its period and its free phase.
private struct NurseOffer {
    let plan: PaywallPlan
    let price: String?
    let period: PaywallPeriod
    /// Nil when the offer has no free phase, or this Apple ID can't use it (and always for Lifetime): the trial
    /// wording is hidden.
    let trialEnd: DayKey?
    let trialReminder: DayKey?
    let trialDays: Int?
    let today: DayKey

    @MainActor
    init(_ subscriptions: SubscriptionManager, plan: PaywallPlan, today: DayKey = DayKey(Date())) {
        self.plan = plan
        self.today = today
        let id: String = SubscriptionManager.productID(for: plan)
        price = subscriptions.products.first { $0.id == id }?.displayPrice
        period = plan.paywallPeriod ?? .year
        let trial = subscriptions.trialEligible && plan.isSubscription ? subscriptions.trialPeriod(for: id) : nil
        let end: DayKey? = trial.flatMap { TrialOffer.endDay(start: today, unit: $0.unit, value: $0.value) }
        trialEnd = end
        trialReminder = end.map { TrialOffer.reminderDay(start: today, end: $0) }
        trialDays = end.map { $0.days(since: today) }
    }

    func date(_ day: DayKey) -> String { ShiftbloomTrust.paywallDate(day, today: today) }

    /// The terms under the buttons for the selected plan, or nil until the price has loaded.
    var terms: String? {
        guard let price else { return nil }
        return plan.terms(price: price, trialEnd: trialEnd.map(date), platform: .ios)
    }
}

private struct NursePaywall: View {
    let onClose: (() -> Void)?
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model
    @State private var selected: PaywallPlan = .defaultSelection

    /// The title's free days come from the yearly offer (else the monthly one), never from the selected plan,
    /// so choosing Monthly or Lifetime doesn't change the title.
    private var titleTrialDays: Int? {
        NurseOffer(subscriptions, plan: .yearly).trialDays ?? NurseOffer(subscriptions, plan: .monthly).trialDays
    }

    /// The rows the store returned a product for, or all of them while prices load (a plan that isn't for sale
    /// yet is hidden rather than left on "Loading prices...").
    private var rows: [PaywallPlan] {
        let ids = Set(subscriptions.products.map(\.id))
        let available = Set(PaywallPlan.rows(nurse: true).filter { ids.contains(SubscriptionManager.productID(for: $0)) })
        return PaywallPlan.visibleRows(nurse: true, available: available, loading: subscriptions.productsLoading)
    }

    var body: some View {
        let visible = rows
        let plan = PaywallPlan.selection(selected, visible: visible)
        let offer = NurseOffer(subscriptions, plan: plan)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                NursePaywallTop(trialDays: titleTrialDays, onClose: onClose)
                NursePaywallPrices(rows: visible, selected: plan) { selected = $0 }
                NursePaywallBuyButton(offer: offer)
                if let terms = offer.terms {
                    Text(terms)
                        .font(.footnote)
                        .foregroundStyle(Theme.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if offer.trialEnd != nil {
                    NurseTrialTimeline(offer: offer)
                }
                NursePaywallBenefits()
                if let projection = model.paywallProjection {
                    PaywallPlanSteps(steps: NurseSnapshot.firstSteps(projection.startLevel))
                }
                PaywallFooterLinks(restore: { Task { await subscriptions.restore() } })
                PaywallDataButtons()
                PaywallHardShiftButton()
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
        // A purchase from here keeps the plan it showed when none is saved (D.14).
        // Not for a subscriber opening the plans from Settings: accessGranted() would never reset it.
        .onAppear {
            if !subscriptions.hasAccess { model.paywallShown = true }
            subscriptions.paywallsOnScreen += 1
        }
        .onDisappear { subscriptions.paywallsOnScreen = max(subscriptions.paywallsOnScreen - 1, 0) }
        // Stays open while the Lifetime notice is up; closes once it is answered.
        .onChange(of: subscriptions.hasAccess) { _, hasAccess in
            if hasAccess && !subscriptions.lifetimeNoticePending { onClose?() }
        }
        .onChange(of: subscriptions.completedPurchases) { _, _ in
            if subscriptions.hasAccess && !subscriptions.lifetimeNoticePending { onClose?() }
        }
        .modifier(LifetimeNoticeAlert(isActive: true, onDone: {
            if subscriptions.hasAccess { onClose?() }
        }))
        .alert(LifetimeCopy.alertTitle, isPresented: Binding(
            get: { subscriptions.errorMessage != nil },
            set: { if !$0 { subscriptions.errorMessage = nil } }
        )) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(subscriptions.errorMessage ?? "")
        }
    }
}

/// The close button, the title, the privacy line and, with a map result, the personal header.
private struct NursePaywallTop: View {
    let trialDays: Int?
    let onClose: (() -> Void)?
    @Environment(AppModel.self) private var model

    private var title: String {
        if let days = trialDays { return PaywallCopy.trialTitle(days: days) }
        return PaywallCopy.plainTitle
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let onClose {
                PaywallCloseButton(action: onClose)
            }
            if let projection = model.paywallProjection {
                PersonalPaywallHeader(projection: projection, plan: model.paywallPlan)
            } else {
                PaywallIcon()
                Text(title)
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                PaywallPrivacyLine()
            }
        }
    }
}

private struct PaywallCloseButton: View {
    let action: () -> Void

    var body: some View {
        HStack {
            Spacer()
            Button(action: action) {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
        }
        .padding(.top, 8)
    }
}

/// Yearly, Lifetime and Monthly (PaywallPlan.rows), prices from the store only: "Loading prices..." until they
/// load, or the error line with Try again.
private struct NursePaywallPrices: View {
    let rows: [PaywallPlan]
    let selected: PaywallPlan
    let select: (PaywallPlan) -> Void
    @Environment(SubscriptionManager.self) private var subscriptions

    var body: some View {
        if rows.isEmpty || (subscriptions.productsFailed && subscriptions.products.isEmpty) {
            NursePricesFailed()
        } else {
            ForEach(rows) { plan in
                NursePlanRow(plan: plan, isSelected: selected == plan) { select(plan) }
            }
        }
    }
}

/// One plan: the title and its chip, the store's price and the period, and the plan's lines (Yearly: the free
/// trial when this Apple ID can use it, and about how much a month; Lifetime: nothing renews).
private struct NursePlanRow: View {
    let plan: PaywallPlan
    let isSelected: Bool
    let action: () -> Void
    @Environment(SubscriptionManager.self) private var subscriptions

    private var product: Product? {
        subscriptions.products.first { $0.id == SubscriptionManager.productID(for: plan) }
    }

    private var lines: [String] {
        var out: [String] = []
        if plan == .yearly {
            if let days = NurseOffer(subscriptions, plan: .yearly).trialDays { out.append(LifetimeCopy.trialNote(days: days)) }
            if let product {
                let perMonth = PaywallMath.monthlyEquivalent(yearly: product.price).formatted(product.priceFormatStyle)
                out.append(LifetimeCopy.perMonth(perMonth))
            }
        }
        if let subLine = plan.subLine { out.append(subLine) }
        return out
    }

    var body: some View {
        Button(action: action) {
            NursePlanRowContent(plan: plan, price: product?.displayPrice ?? PaywallCopy.loadingPrices, lines: lines)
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

/// The name, chip and lines beside the price; everything in one column at accessibility text sizes.
private struct NursePlanRowContent: View {
    let plan: PaywallPlan
    let price: String
    let lines: [String]
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 6) {
                name
                VStack(alignment: .leading, spacing: 2) { priceLines }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(alignment: .top) {
                name
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) { priceLines }
            }
        }
    }

    private var name: some View {
        VStack(alignment: .leading, spacing: 4) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { title }
                VStack(alignment: .leading, spacing: 4) { title }
            }
            ForEach(lines, id: \.self) { line in
                Text(line)
                    .font(.caption)
                    .foregroundStyle(Theme.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .multilineTextAlignment(.leading)
    }

    @ViewBuilder
    private var title: some View {
        Text(plan.title).font(.headline)
        if let chip = plan.chip {
            Text(chip)
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.warm)
                .padding(.horizontal, 8)
                .padding(.vertical, 2)
                .overlay { Capsule().stroke(Theme.warm, lineWidth: 1) }
        }
    }

    @ViewBuilder
    private var priceLines: some View {
        Text(price).font(.headline)
        Text(plan.period)
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
    }
}

private struct NursePricesFailed: View {
    @Environment(SubscriptionManager.self) private var subscriptions

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(PaywallCopy.pricesFailed)
                .foregroundStyle(Theme.text)
                .fixedSize(horizontal: false, vertical: true)
            Button(PaywallCopy.tryAgain) { Task { await subscriptions.loadProducts() } }
                .frame(minHeight: 44)
                .disabled(subscriptions.productsLoading)
        }
        .card()
    }
}

/// "Start free trial", "Subscribe" or "Buy once" for the selected plan. Disabled until its product has loaded.
private struct NursePaywallBuyButton: View {
    let offer: NurseOffer
    @Environment(SubscriptionManager.self) private var subscriptions

    private var selected: Product? {
        subscriptions.products.first { $0.id == SubscriptionManager.productID(for: offer.plan) }
    }

    var body: some View {
        Button {
            if let selected { Task { await subscriptions.purchase(selected) } }
        } label: {
            if subscriptions.isPurchasing {
                ProgressView()
            } else {
                Text(offer.plan.buttonTitle(hasTrial: offer.trialEnd != nil))
            }
        }
        .buttonStyle(PrimaryButtonStyle())
        .disabled(subscriptions.isPurchasing || selected == nil)
    }
}

/// Today, the reminder 2 days before the end, and the end, with real dates from the store's offer.
private struct NurseTrialTimeline: View {
    let offer: NurseOffer

    private var steps: [(String, String)] {
        var out: [(String, String)] = [("lock.open", PaywallCopy.timelineToday)]
        if let reminder = offer.trialReminder {
            out.append(("bell", PaywallCopy.timelineReminder(offer.date(reminder))))
        }
        if let end = offer.trialEnd, let price = offer.price {
            out.append(("calendar", PaywallCopy.timelineEnd(offer.date(end), price: price, period: offer.period)))
        }
        return out
    }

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

/// The four benefits, then the always-free line from the one constant (ShiftbloomFree.alwaysFreeLine).
private struct NursePaywallBenefits: View {
    private let symbols = ["bed.double", "clock.badge.checkmark", "checkmark.seal", "map"]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(Array(PaywallCopy.benefits.enumerated()), id: \.offset) { i, text in
                Label(text, systemImage: symbols[i % symbols.count])
            }
            Text(ShiftbloomFree.alwaysFreeLine)
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)
        }
    }
}

/// "Export my data" and "Delete all my data" under Restore: they work at once, with no subscription
/// (docs/SHIFTBLOOM-TRUST.md SB-04). Delete keeps its confirmation.
private struct PaywallDataButtons: View {
    @Environment(AppModel.self) private var model
    @State private var exportDocument: JSONExportDocument?
    @State private var showingExporter = false
    @State private var confirmingDelete = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(YourShiftbloomCopy.exportRow) {
                exportDocument = JSONExportDocument(data: model.exportData())
                showingExporter = true
            }
            .frame(minHeight: 44)
            Button(YourShiftbloomCopy.deleteRow, role: .destructive) { confirmingDelete = true }
                .frame(minHeight: 44)
        }
        .font(.footnote)
        .fileExporter(isPresented: $showingExporter, document: exportDocument,
                      contentType: .json, defaultFilename: "shiftbloom-export") { _ in
            exportDocument = nil
        }
        .confirmationDialog("Delete every check-in from this phone? This can't be undone.",
                            isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button(YourShiftbloomCopy.deleteRow, role: .destructive) { model.deleteAllData() }
        }
    }
}

// MARK: - Lifetime bought while a subscription still renews

/// "You now have Shiftbloom for life. Your subscription will still renew until you cancel it." once, with
/// Manage subscription and OK. The subscription is never cancelled for them. `isActive` false leaves it to
/// another screen (the root shows it only when no paywall is on screen).
struct LifetimeNoticeAlert: ViewModifier {
    let isActive: Bool
    var onDone: (() -> Void)?
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(\.openURL) private var openURL

    func body(content: Content) -> some View {
        content.alert(LifetimeCopy.stillRenewing, isPresented: Binding(
            get: { isActive && subscriptions.lifetimeNoticePending },
            set: { if !$0 { subscriptions.lifetimeNoticePending = false } }
        )) {
            Button(LifetimeCopy.manageSubscription) { manage() }
            Button(LifetimeCopy.ok, role: .cancel) { onDone?() }
        }
    }

    /// Waits for the alert to finish dismissing, then shows Apple's sheet; if there is no scene or StoreKit
    /// can't present it, opens the subscriptions page instead, so the button always does something.
    private func manage() {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            let scene = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first { $0.activationState == .foregroundActive }
            var shown = false
            if let scene {
                do {
                    try await AppStore.showManageSubscriptions(in: scene)
                    shown = true
                } catch {
                    // A presentation already in progress, or StoreKit unavailable: the page below instead.
                }
            }
            if !shown, let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                openURL(url)
            }
            onDone?()
        }
    }
}

/// Shiftbloom's root: the notice above when Lifetime was bought and the paywall closed before it showed. Its
/// own view, so only it (not the whole root) follows the paywalls on screen.
struct RootLifetimeNotice: ViewModifier {
    @Environment(SubscriptionManager.self) private var subscriptions

    func body(content: Content) -> some View {
        content.modifier(LifetimeNoticeAlert(isActive: subscriptions.paywallsOnScreen == 0))
    }
}
