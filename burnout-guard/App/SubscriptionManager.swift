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
    /// Shiftbloom's paywall: true while the products are being asked for, and after a failed load
    /// (docs/SHIFTBLOOM-TRUST.md SB-08). Prices only ever come from the store.
    private(set) var productsLoading = true
    private(set) var productsFailed = false
    /// What the store said about access: nil until asked, or when it could not confirm (SB-04).
    private(set) var entitlement: Bool?
    /// The current transaction is an introductory offer (a free trial).
    private(set) var inTrial = false
    var errorMessage: String?

    /// Debug builds only: lets you explore the app without StoreKit set up.
    var debugBypass = false

    /// Shiftbloom also keeps access for 72 hours after the last confirmation when the store couldn't be checked
    /// (docs/SHIFTBLOOM-TRUST.md 0.2). Burnout Guard: subscribed or the debug bypass, as before.
    var hasAccess: Bool {
        isSubscribed || debugBypass || (AppInfo.isNurse && !isLoading && entitlement == nil && accessState.hasAccess)
    }

    /// Shiftbloom: active, trial, trial ended, lapsed, never subscribed or offline (docs/SHIFTBLOOM-TRUST.md 0.2).
    /// Burnout Guard reads only `hasAccess`.
    var accessState: AccessState {
        let record = AccessRecord.load()
        return AccessState.resolve(entitlement: entitlement, inTrial: inTrial, everHadAccess: record.everHadAccess,
                                   lastAccessWasTrial: record.lastAccessWasTrial, lastConfirmedAt: record.lastConfirmedAt,
                                   now: Date(), debugBypass: debugBypass)
    }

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
        productsLoading = true
        productsFailed = false
        do {
            products = try await Product.products(for: Self.productIDs).sorted { $0.price < $1.price }
            if let subscription = products.first?.subscription {
                trialEligible = await subscription.isEligibleForIntroOffer
            }
            productsFailed = products.isEmpty
        } catch {
            productsFailed = true
            // Shiftbloom shows its own line next to the prices, with Try again.
            if !AppInfo.isNurse {
                errorMessage = "Subscription options couldn't be loaded. Check your connection and try again."
            }
        }
        productsLoading = false
    }

    /// The free trial on a product's introductory offer, if it has one (SB-08).
    func trialPeriod(for id: String) -> (unit: TrialUnit, value: Int)? {
        guard let offer = products.first(where: { $0.id == id })?.subscription?.introductoryOffer,
              offer.paymentMode == .freeTrial else { return nil }
        let unit: TrialUnit
        switch offer.period.unit {
        case .day: unit = .day
        case .week: unit = .week
        case .month: unit = .month
        case .year: unit = .year
        @unknown default: return nil
        }
        return (unit, offer.period.value)
    }

    func refreshEntitlement() async {
        var active = false
        var trial = false
        var unconfirmed = false
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                if Self.productIDs.contains(transaction.productID), transaction.revocationDate == nil {
                    active = true
                    trial = trial || Self.startedFreeTrial(transaction)
                }
            case .unverified(let transaction, _):
                // An entitlement the phone couldn't verify right now: unknown, not "no".
                if Self.productIDs.contains(transaction.productID) { unconfirmed = true }
            }
        }
        // Before the state below changes, so the screen that state opens already reads the seeded record.
        if AppInfo.isNurse && AccessRecord.needsSeed() { await seedAccessRecord(active: active) }
        isSubscribed = active
        inTrial = active && trial
        // StoreKit 2 keeps signed entitlements on the phone, so it can answer offline; only an entitlement it
        // could not verify counts as "couldn't check" (docs/SHIFTBLOOM-TRUST.md 0.2).
        entitlement = active ? true : (unconfirmed ? nil : false)
        if AppInfo.isNurse && active { AccessRecord.confirm(wasTrial: trial) }
        // Credential reminders are the user's own dates: they are never cancelled here (SB-04).
        if !active { ReminderScheduler.cancelTrialReminder() }
    }

    /// Once, for a nurse whose trial or subscription ended before the access record existed: the phone's own
    /// StoreKit history (no new network call) says whether there was access, and whether the last was a trial.
    private func seedAccessRecord(active: Bool) async {
        guard !active else {
            AccessRecord.seed(pastAccess: false, wasTrial: false)
            return
        }
        var last: Transaction?
        for await result in Transaction.all {
            guard case .verified(let transaction) = result, Self.productIDs.contains(transaction.productID) else { continue }
            if last.map({ transaction.purchaseDate > $0.purchaseDate }) ?? true { last = transaction }
        }
        AccessRecord.seed(pastAccess: last != nil, wasTrial: last.map(Self.startedFreeTrial) ?? false)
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
                        await ReminderScheduler.scheduleTrialReminder(trialStart: transaction.purchaseDate,
                                                                      reminderDay: trialReminderDay(product, start: transaction.purchaseDate))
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

    /// Shiftbloom: two days before the end of the store's free phase (TrialOffer.reminderDay). Nil keeps 5 days.
    private func trialReminderDay(_ product: Product, start: Date) -> DayKey? {
        guard AppInfo.isNurse, let period = trialPeriod(for: product.id) else { return nil }
        let first = DayKey(start)
        guard let end = TrialOffer.endDay(start: first, unit: period.unit, value: period.value) else { return nil }
        return TrialOffer.reminderDay(start: first, end: end)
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
