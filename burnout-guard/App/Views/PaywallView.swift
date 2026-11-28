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
                Text(subscriptions.trialEligible ? "Try Burnout Guard free for 7 days" : "Subscribe to Burnout Guard")
                    .font(.largeTitle.weight(.semibold))

                VStack(alignment: .leading, spacing: 10) {
                    Label("One-minute morning check-in", systemImage: "sun.max")
                    Label("7- and 30-day trends from your own answers", systemImage: "chart.xyaxis.line")
                    Label("One gentle nudge a day", systemImage: "sparkle")
                    Label("Physician-written articles on stress and recovery", systemImage: "book")
                    Label("Your data stays on your phone", systemImage: "lock")
                }

                PlanRow(title: "Yearly", price: price(SubscriptionManager.yearlyID, fallback: "$99.00"), period: "per year",
                        note: "About two months free", isSelected: selectedID == SubscriptionManager.yearlyID) {
                    selectedID = SubscriptionManager.yearlyID
                }
                PlanRow(title: "Monthly", price: price(SubscriptionManager.monthlyID, fallback: "$9.99"), period: "per month",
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
                     ? "Free for 7 days, then \(price(selectedID, fallback: selectedID == SubscriptionManager.yearlyID ? "$99.00" : "$9.99")) \(selectedID == SubscriptionManager.yearlyID ? "per year" : "per month"). Renews automatically until cancelled. Cancel any time in your Apple ID settings, at least 24 hours before the trial or period ends."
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
