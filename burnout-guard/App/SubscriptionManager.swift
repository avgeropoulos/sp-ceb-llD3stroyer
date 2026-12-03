import Foundation
import Observation
import StoreKit

/// StoreKit 2 subscriptions: $9.99 monthly or $99 yearly, each with a 7-day
/// free trial. Prices and the trial are configured on the products themselves
/// (Config/Products.storekit for local testing, App Store Connect for release).
@MainActor
@Observable
final class SubscriptionManager {
    /// Each app has its own products in App Store Connect.
    static var monthlyID: String { AppInfo.isNurse ? "com.burnoutguard.nurse.monthly" : "com.burnoutguard.app.monthly" }
    static var yearlyID: String { AppInfo.isNurse ? "com.burnoutguard.nurse.yearly" : "com.burnoutguard.app.yearly" }
    static var productIDs: Set<String> { [monthlyID, yearlyID] }

    private(set) var products: [Product] = []
    private(set) var trialEligible = true
    private(set) var isSubscribed = false
    private(set) var isLoading = true
    private(set) var isPurchasing = false
    var errorMessage: String?

    /// Debug builds only: lets you explore the app without StoreKit set up.
    var debugBypass = false

    var hasAccess: Bool { isSubscribed || debugBypass }

    @ObservationIgnored private var updates: Task<Void, Never>?

    init() {
        updates = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refreshEntitlement()
            }
        }
        Task { await load() }
    }

    func load() async {
        await refreshEntitlement()
        isLoading = false
        await loadProducts()
    }

    func loadProducts() async {
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
            if let subscription = products.first?.subscription {
                trialEligible = await subscription.isEligibleForIntroOffer
            }
        } catch {
            errorMessage = "Subscription options couldn't be loaded. Check your connection and try again."
        }
    }

    func refreshEntitlement() async {
        var active = false
        for await entitlement in Transaction.currentEntitlements {
            if case .verified(let transaction) = entitlement,
               Self.productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isSubscribed = active
        if !active { ReminderScheduler.cancelTrialReminder() }
    }

    private static func startedFreeTrial(_ transaction: Transaction) -> Bool {
        if #available(iOS 17.2, *) {
            return transaction.offer?.type == .introductory
        } else {
            return transaction.offerType == .introductory
        }
    }

    func purchase(_ product: Product) async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            switch try await product.purchase() {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    if Self.startedFreeTrial(transaction), await ReminderScheduler.requestPermission() {
                        await ReminderScheduler.scheduleTrialReminder(trialStart: transaction.purchaseDate)
                    }
                    await refreshEntitlement()
                } else {
                    errorMessage = "The purchase couldn't be verified."
                }
            case .pending:
                errorMessage = "Your purchase is waiting for approval."
            case .userCancelled:
                break
            @unknown default:
                break
            }
        } catch {
            errorMessage = "The purchase didn't go through. You have not been charged."
        }
    }

    func restore() async {
        do {
            try await AppStore.sync()
        } catch {
            errorMessage = "Purchases couldn't be restored right now."
        }
        await refreshEntitlement()
        if !isSubscribed, errorMessage == nil {
            errorMessage = "No active subscription was found for this Apple ID."
        }
    }
}
