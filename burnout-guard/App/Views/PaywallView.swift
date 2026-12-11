import StoreKit
import SwiftUI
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

/// The offer for one product, from the store only: its price, its period and its free phase.
private struct NurseOffer {
    let price: String?
    let period: PaywallPeriod
    /// Nil when the offer has no free phase, or this Apple ID can't use it: the trial wording is hidden.
    let trialEnd: DayKey?
    let trialReminder: DayKey?
    let trialDays: Int?
    let today: DayKey

    @MainActor
    init(_ subscriptions: SubscriptionManager, id: String, today: DayKey = DayKey(Date())) {
        self.today = today
        price = subscriptions.products.first { $0.id == id }?.displayPrice
        period = id == SubscriptionManager.yearlyID ? .year : .month
        let trial = subscriptions.trialEligible ? subscriptions.trialPeriod(for: id) : nil
        let end: DayKey? = trial.flatMap { TrialOffer.endDay(start: today, unit: $0.unit, value: $0.value) }
        trialEnd = end
        trialReminder = end.map { TrialOffer.reminderDay(start: today, end: $0) }
        trialDays = end.map { $0.days(since: today) }
    }

    func date(_ day: DayKey) -> String { ShiftbloomTrust.paywallDate(day, today: today) }

    /// The terms under the buttons, or nil until the price has loaded.
    var terms: String? {
        guard let price else { return nil }
        return PaywallCopy.terms(price: price, end: trialEnd.map(date), period: period, platform: .ios)
    }
}

private struct NursePaywall: View {
    let onClose: (() -> Void)?
    @Environment(SubscriptionManager.self) private var subscriptions
    @Environment(AppModel.self) private var model
    @State private var selectedID = SubscriptionManager.yearlyID

    /// The title's free days come from the yearly offer (else the monthly one), never from the selected plan,
    /// so choosing Monthly doesn't change the title.
    private var titleTrialDays: Int? {
        NurseOffer(subscriptions, id: SubscriptionManager.yearlyID).trialDays
            ?? NurseOffer(subscriptions, id: SubscriptionManager.monthlyID).trialDays
    }

    var body: some View {
        let offer = NurseOffer(subscriptions, id: selectedID)
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                NursePaywallTop(trialDays: titleTrialDays, onClose: onClose)
                NursePaywallPrices(selectedID: $selectedID)
                NursePaywallBuyButton(selectedID: selectedID, offer: offer)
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
        .onAppear { model.paywallShown = true }
        .onChange(of: subscriptions.hasAccess) { _, hasAccess in
            if hasAccess { onClose?() }
        }
        .alert("Subscription", isPresented: Binding(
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

/// Both prices with equal weight, from the store only: "Loading prices..." until they load, or the error line
/// with Try again.
private struct NursePaywallPrices: View {
    @Binding var selectedID: String
    @Environment(SubscriptionManager.self) private var subscriptions

    private func price(_ id: String) -> String {
        subscriptions.products.first { $0.id == id }?.displayPrice ?? PaywallCopy.loadingPrices
    }

    var body: some View {
        if subscriptions.productsFailed && subscriptions.products.isEmpty {
            NursePricesFailed()
        } else {
            PlanRow(title: "Yearly", price: price(SubscriptionManager.yearlyID), period: "per year", note: nil,
                    isSelected: selectedID == SubscriptionManager.yearlyID) {
                selectedID = SubscriptionManager.yearlyID
            }
            PlanRow(title: "Monthly", price: price(SubscriptionManager.monthlyID), period: "per month", note: nil,
                    isSelected: selectedID == SubscriptionManager.monthlyID) {
                selectedID = SubscriptionManager.monthlyID
            }
        }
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

/// Disabled until the selected product has loaded from the store.
private struct NursePaywallBuyButton: View {
    let selectedID: String
    let offer: NurseOffer
    @Environment(SubscriptionManager.self) private var subscriptions

    private var selected: Product? { subscriptions.products.first { $0.id == selectedID } }

    var body: some View {
        Button {
            if let selected { Task { await subscriptions.purchase(selected) } }
        } label: {
            if subscriptions.isPurchasing {
                ProgressView()
            } else {
                Text(offer.trialEnd != nil ? "Start free trial" : "Subscribe")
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
