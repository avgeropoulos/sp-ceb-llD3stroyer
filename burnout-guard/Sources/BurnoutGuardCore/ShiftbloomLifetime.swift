import Foundation

// Shiftbloom's one-time Lifetime purchase, beside the monthly and yearly subscriptions (nurse edition only;
// Burnout Guard keeps its two subscription rows). Prices never live here: every price is the store's own
// localized string. What is here: which purchases give access, the paywall's rows, button and terms, the
// yearly per-month line, and the few new lines of copy, so both screens and the tests read one source.

// MARK: - Entitlement resolution

/// One purchase as the store reports it, reduced to what decides access.
public struct StorePurchase: Sendable, Equatable {
    public var productID: String
    /// The store's signature checked out on this phone. An unverified one is "couldn't check", not "no".
    public var verified: Bool
    /// Refunded or revoked (iOS revocationDate set).
    public var revoked: Bool
    /// Android only: a PENDING one-time purchase (a parent's approval, a cash payment). No access yet.
    public var pending: Bool
    /// The current transaction started on an introductory (free trial) offer.
    public var introductory: Bool
    /// When a subscription period ends. Nil for a one-time purchase, or when the store gave none.
    public var expiresAt: Date?

    public init(productID: String, verified: Bool = true, revoked: Bool = false, pending: Bool = false,
                introductory: Bool = false, expiresAt: Date? = nil) {
        self.productID = productID
        self.verified = verified
        self.revoked = revoked
        self.pending = pending
        self.introductory = introductory
        self.expiresAt = expiresAt
    }
}

/// What the store's purchases add up to.
public struct ResolvedEntitlement: Sendable, Equatable {
    /// True with access, false when the store confirmed none, nil when it couldn't be checked.
    public var entitlement: Bool?
    /// A verified, non-revoked, non-pending Lifetime purchase: permanent access.
    public var lifetime: Bool
    /// A Lifetime purchase waiting for approval (Android). It gives no access yet.
    public var lifetimePending: Bool
    /// A verified subscription that has not expired.
    public var subscriptionActive: Bool
    /// The subscription is in its free trial. Always false with Lifetime, which counts as plain active.
    public var inTrial: Bool
    /// A Lifetime purchase the phone couldn't verify right now: unknown, not "no", even when a subscription
    /// gives access meanwhile.
    public var lifetimeUnconfirmed: Bool

    public init(entitlement: Bool?, lifetime: Bool, lifetimePending: Bool, subscriptionActive: Bool, inTrial: Bool,
                lifetimeUnconfirmed: Bool = false) {
        self.entitlement = entitlement
        self.lifetime = lifetime
        self.lifetimePending = lifetimePending
        self.subscriptionActive = subscriptionActive
        self.inTrial = inTrial
        self.lifetimeUnconfirmed = lifetimeUnconfirmed
    }

    /// What to keep in the phone's Lifetime record: true when the store confirmed Lifetime, false only when it
    /// answered and had no Lifetime purchase at all (verified or not), nil to leave the record as it is.
    public var lifetimeRecord: Bool? {
        if lifetime { return true }
        if entitlement == nil || lifetimeUnconfirmed { return nil }
        return false
    }
}

public enum ShiftbloomEntitlement {
    /// Purchases of other products are ignored. `lifetimeID` nil (Burnout Guard) means no Lifetime product.
    public static func resolve(_ purchases: [StorePurchase], lifetimeID: String?, subscriptionIDs: Set<String>,
                               now: Date) -> ResolvedEntitlement {
        var lifetime = false
        var pending = false
        var subscription = false
        var trial = false
        var unconfirmed = false
        var lifetimeUnconfirmed = false
        for purchase in purchases {
            let isLifetime: Bool = lifetimeID != nil && purchase.productID == lifetimeID
            guard isLifetime || subscriptionIDs.contains(purchase.productID) else { continue }
            guard purchase.verified else {
                unconfirmed = true
                if isLifetime { lifetimeUnconfirmed = true }
                continue
            }
            if purchase.revoked { continue }
            if isLifetime {
                if purchase.pending { pending = true } else { lifetime = true }
                continue
            }
            if purchase.pending { continue }
            if let end = purchase.expiresAt, end <= now { continue }
            subscription = true
            trial = trial || purchase.introductory
        }
        let active: Bool = lifetime || subscription
        return ResolvedEntitlement(entitlement: active ? true : (unconfirmed ? nil : false),
                                   lifetime: lifetime, lifetimePending: pending && !lifetime,
                                   subscriptionActive: subscription,
                                   inTrial: subscription && trial && !lifetime,
                                   lifetimeUnconfirmed: lifetimeUnconfirmed && !lifetime)
    }
}

public extension AccessState {
    /// The access state with Lifetime: a Lifetime the store confirms now, or (only while the store can't be
    /// checked) one this phone saw confirmed before, is `.active` and never expires, so the 72-hour offline
    /// rule doesn't apply to it. When the store answers without one (refunded, revoked), the rest resolves as
    /// before, so a refund reads like a lapse.
    static func resolve(entitlement: Bool?, inTrial: Bool = false, lifetime: Bool, lifetimeOnRecord: Bool = false,
                        everHadAccess: Bool, lastAccessWasTrial: Bool, lastConfirmedAt: Date?, now: Date,
                        debugBypass: Bool = false) -> AccessState {
        if lifetime || (entitlement == nil && lifetimeOnRecord) { return .active }
        return resolve(entitlement: entitlement, inTrial: inTrial, everHadAccess: everHadAccess,
                       lastAccessWasTrial: lastAccessWasTrial, lastConfirmedAt: lastConfirmedAt, now: now,
                       debugBypass: debugBypass)
    }
}

// MARK: - The paywall's plans

/// The plans on the paywall. Declaration order is Shiftbloom's display order.
public enum PaywallPlan: String, CaseIterable, Sendable, Identifiable {
    case yearly, lifetime, monthly

    public var id: String { rawValue }

    /// The rows in order: Shiftbloom shows Yearly, Lifetime, Monthly; Burnout Guard Yearly, Monthly as before.
    public static func rows(nurse: Bool) -> [PaywallPlan] {
        nurse ? [.yearly, .lifetime, .monthly] : [.yearly, .monthly]
    }

    /// Selected when the paywall opens.
    public static let defaultSelection: PaywallPlan = .yearly

    /// The rows to show. While prices load every row shows (with "Loading prices..."); once loading has
    /// finished, a plan the store didn't return (not yet cleared for sale, held back in a storefront) is hidden,
    /// so no row waits forever.
    public static func visibleRows(nurse: Bool, available: Set<PaywallPlan>, loading: Bool) -> [PaywallPlan] {
        let rows = rows(nurse: nurse)
        return loading ? rows : rows.filter(available.contains)
    }

    /// The selection to use with these rows: the current one while it shows, else the first row shown
    /// (Yearly when it is there).
    public static func selection(_ current: PaywallPlan, visible: [PaywallPlan]) -> PaywallPlan {
        visible.contains(current) ? current : (visible.first ?? current)
    }

    public var isSubscription: Bool { self != .lifetime }

    public var title: String {
        switch self {
        case .yearly: return "Yearly"
        case .lifetime: return "Lifetime"
        case .monthly: return "Monthly"
        }
    }

    /// The small label beside the title.
    public var chip: String? {
        switch self {
        case .yearly: return "Best value"
        case .lifetime: return "Pay once"
        case .monthly: return nil
        }
    }

    /// The line under the price ("per year"), or the Lifetime promise.
    public var period: String {
        switch self {
        case .yearly: return "per year"
        case .lifetime: return "one time"
        case .monthly: return "per month"
        }
    }

    /// The fixed sub-line (Lifetime only). Yearly's lines come from the store (trial, per month).
    public var subLine: String? {
        self == .lifetime ? LifetimeCopy.subLine : nil
    }

    /// The paywall period for the subscription terms. Nil for Lifetime.
    public var paywallPeriod: PaywallPeriod? {
        switch self {
        case .yearly: return .year
        case .monthly: return .month
        case .lifetime: return nil
        }
    }

    /// The buy button: "Start free trial" for a subscription with a free phase this account can use,
    /// "Subscribe" without, "Buy once" for Lifetime.
    public func buttonTitle(hasTrial: Bool) -> String {
        switch self {
        case .lifetime: return "Buy once"
        case .yearly, .monthly: return hasTrial ? "Start free trial" : "Subscribe"
        }
    }

    /// The terms under the button for this plan. `trialEnd` is the formatted last free day, or nil.
    public func terms(price: String, trialEnd: String?, platform: PaywallPlatform) -> String {
        guard let period = paywallPeriod else { return LifetimeCopy.terms(price: price, platform: platform) }
        return PaywallCopy.terms(price: price, end: trialEnd, period: period, platform: platform)
    }
}

// MARK: - Per-month equivalent

public enum PaywallMath {
    /// A yearly price divided by 12, rounded half up to `fractionDigits` (2 for dollars). $24.99 gives $2.08.
    public static func monthlyEquivalent(yearly: Decimal, fractionDigits: Int = 2) -> Decimal {
        var raw: Decimal = yearly / 12
        var rounded = Decimal()
        NSDecimalRound(&rounded, &raw, max(fractionDigits, 0), .plain)
        return rounded
    }
}

// MARK: - Copy

public enum LifetimeCopy {
    public static let subLine = "One payment. No subscription, nothing renews."

    /// "about $2.08 a month", under Yearly's price.
    public static func perMonth(_ formatted: String) -> String { "about \(formatted) a month" }

    /// Yearly's trial line when this account can use the free phase: "14 days free" ("1 day free").
    public static func trialNote(days: Int) -> String {
        days == 1 ? "1 day free" : "\(days) days free"
    }

    public static func account(_ platform: PaywallPlatform) -> String {
        platform == .ios ? "Apple ID" : "Google account"
    }

    /// "One-time purchase of $39.99. No subscription, nothing renews. Restore it any time on this Apple ID."
    public static func terms(price: String, platform: PaywallPlatform) -> String {
        "One-time purchase of \(price). No subscription, nothing renews. Restore it any time on this \(account(platform))."
    }

    /// The title of the paywall's message alert (pending, restore, errors): not every purchase is a subscription.
    public static let alertTitle = "Purchase"

    public static let pending = "Your purchase is pending. You'll get access once it's approved."

    /// Restore found nothing (Shiftbloom).
    public static func restoreNotFound(_ platform: PaywallPlatform) -> String {
        "No Shiftbloom purchase was found for this \(account(platform))."
    }

    /// Shown once, after buying Lifetime with a subscription that still renews. Never cancelled for them.
    public static let stillRenewing = "You now have Shiftbloom for life. Your subscription will still renew until you cancel it."
    public static let manageSubscription = "Manage subscription"
    public static let ok = "OK"

    /// True when the "still renewing" notice should show: Lifetime was just bought while an auto-renewing
    /// subscription was active.
    public static func showsStillRenewing(boughtLifetime: Bool, autoRenewingSubscription: Bool) -> Bool {
        boughtLifetime && autoRenewingSubscription
    }

    /// The Settings plan row: "Lifetime" when owned (there is no renewal date), else nil so the existing
    /// subscription status shows.
    public static let planRowTitle = "Plan"
    public static func planRowValue(lifetime: Bool) -> String? { lifetime ? "Lifetime" : nil }
}
