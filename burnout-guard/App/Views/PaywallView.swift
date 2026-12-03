import StoreKit
import SwiftUI

struct PaywallView: View {
    @Environment(SubscriptionManager.self) private var subscriptions
    @State private var selectedID = SubscriptionManager.yearlyID

    private var selected: Product? {
        subscriptions.products.first { $0.id == selectedID }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 40, weight: .light))
                    .foregroundStyle(Theme.accent)
                    .padding(.top, 32)
                    .accessibilityHidden(true)
                Text(subscriptions.trialEligible ? "Try \(AppInfo.name) free for 7 days" : "Subscribe to \(AppInfo.name)")
                    .font(.largeTitle.weight(.semibold))

                VStack(alignment: .leading, spacing: 10) {
                    Label(AppInfo.isNurse ? "One-minute check-in that fits around any shift" : "One-minute morning check-in", systemImage: "sun.max")
                    Label("7- and 30-day trends from your own answers", systemImage: "chart.xyaxis.line")
                    Label("One gentle nudge a day", systemImage: "sparkle")
                    Label("A 7-day outlook from your own check-ins", systemImage: "binoculars")
                    Label("What if estimates backed by published research", systemImage: "questionmark.circle")
                    Label("Physician-written articles on stress and recovery", systemImage: "book")
                    Label("Your data stays on your phone", systemImage: "lock")
                }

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
                    .foregroundStyle(.secondary)

                HStack(spacing: 18) {
                    Button("Restore purchases") { Task { await subscriptions.restore() } }
                    Link("Terms", destination: AppLinks.terms)
                    Link("Privacy", destination: AppLinks.privacy)
                }
                .font(.footnote)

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
    /// Burnout Guard: "About two months free · ..."; Nurse Burnout Guard: "Save 28% · ...".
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

private struct PlanRow: View {
    let title: String
    let price: String
    let period: String
    let note: String?
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.headline)
                    if let note {
                        Text(note)
                            .font(.caption)
                            .foregroundStyle(Theme.warm)
                    }
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text(price).font(.headline)
                    Text(period)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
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
