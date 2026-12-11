import XCTest
@testable import BurnoutGuardCore

/// Shiftbloom's Lifetime purchase: which purchases give access, the access state it gives, the paywall's rows,
/// button and terms per selection, and the yearly per-month line. Burnout Guard shows no Lifetime row.
final class ShiftbloomLifetimeTests: XCTestCase {
    private let lifetimeID = "com.burnoutguard.nurse.lifetime"
    private let monthlyID = "com.burnoutguard.nurse.monthly"
    private let yearlyID = "com.burnoutguard.nurse.yearly"
    private var subs: Set<String> { [monthlyID, yearlyID] }
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func resolve(_ purchases: [StorePurchase]) -> ResolvedEntitlement {
        ShiftbloomEntitlement.resolve(purchases, lifetimeID: lifetimeID, subscriptionIDs: subs, now: now)
    }

    private func state(_ r: ResolvedEntitlement, lifetimeOnRecord: Bool = false, everHadAccess: Bool = true,
                       lastConfirmedAt: Date? = nil) -> AccessState {
        AccessState.resolve(entitlement: r.entitlement, inTrial: r.inTrial, lifetime: r.lifetime,
                            lifetimeOnRecord: lifetimeOnRecord, everHadAccess: everHadAccess,
                            lastAccessWasTrial: false, lastConfirmedAt: lastConfirmedAt, now: now)
    }

    // MARK: Entitlement resolution

    func testLifetimeOnlyIsActive() {
        let r = resolve([StorePurchase(productID: lifetimeID)])
        XCTAssertEqual(r.entitlement, true)
        XCTAssertTrue(r.lifetime)
        XCTAssertFalse(r.subscriptionActive)
        XCTAssertEqual(state(r, everHadAccess: false), .active)
    }

    func testLifetimeWithActiveSubscriptionIsActiveNotTrial() {
        let r = resolve([StorePurchase(productID: lifetimeID),
                         StorePurchase(productID: yearlyID, introductory: true, expiresAt: now.addingTimeInterval(86_400))])
        XCTAssertEqual(r.entitlement, true)
        XCTAssertTrue(r.lifetime)
        XCTAssertTrue(r.subscriptionActive)
        XCTAssertFalse(r.inTrial)
        XCTAssertEqual(state(r), .active)
    }

    func testRevokedLifetimeRemovesAccessLikeALapse() {
        let r = resolve([StorePurchase(productID: lifetimeID, revoked: true)])
        XCTAssertEqual(r.entitlement, false)
        XCTAssertFalse(r.lifetime)
        // The phone saw it before, but the store answered: no offline grace, no lifetime from the record.
        XCTAssertEqual(state(r, lifetimeOnRecord: true, lastConfirmedAt: now.addingTimeInterval(-60)), .lapsed)
        XCTAssertFalse(state(r).hasAccess)
    }

    func testPendingLifetimeGivesNoAccess() {
        let r = resolve([StorePurchase(productID: lifetimeID, pending: true)])
        XCTAssertEqual(r.entitlement, false)
        XCTAssertFalse(r.lifetime)
        XCTAssertTrue(r.lifetimePending)
        XCTAssertEqual(state(r, everHadAccess: false), .neverSubscribed)
        XCTAssertEqual(LifetimeCopy.pending, "Your purchase is pending. You'll get access once it's approved.")
    }

    func testLapsedSubscriptionPlusLifetimeIsActive() {
        let r = resolve([StorePurchase(productID: monthlyID, expiresAt: now.addingTimeInterval(-86_400)),
                         StorePurchase(productID: lifetimeID)])
        XCTAssertFalse(r.subscriptionActive)
        XCTAssertTrue(r.lifetime)
        XCTAssertEqual(state(r), .active)
    }

    func testLapsedSubscriptionAloneStaysLapsed() {
        let r = resolve([StorePurchase(productID: monthlyID, expiresAt: now.addingTimeInterval(-1))])
        XCTAssertEqual(r.entitlement, false)
        XCTAssertEqual(state(r), .lapsed)
    }

    func testTrialSubscriptionWithoutLifetimeIsTrial() {
        let r = resolve([StorePurchase(productID: yearlyID, introductory: true, expiresAt: now.addingTimeInterval(3_600))])
        XCTAssertTrue(r.inTrial)
        XCTAssertEqual(state(r), .trial)
    }

    func testUnverifiedIsUnknownNotNo() {
        let r = resolve([StorePurchase(productID: lifetimeID, verified: false)])
        XCTAssertNil(r.entitlement)
        XCTAssertEqual(state(r, lastConfirmedAt: nil), .offline)
    }

    func testLifetimeSurvivesTheOfflineRule() {
        let unknown = ResolvedEntitlement(entitlement: nil, lifetime: false, lifetimePending: false,
                                          subscriptionActive: false, inTrial: false)
        // Long past the 72 hours: a subscriber is offline, a Lifetime owner keeps access.
        let old = now.addingTimeInterval(-AccessState.offlineGrace * 10)
        XCTAssertEqual(state(unknown, lifetimeOnRecord: false, lastConfirmedAt: old), .offline)
        XCTAssertEqual(state(unknown, lifetimeOnRecord: true, lastConfirmedAt: old), .active)
        XCTAssertEqual(state(unknown, lifetimeOnRecord: true, lastConfirmedAt: nil), .active)
    }

    func testVerifiedSubscriptionWithUnverifiedLifetimeKeepsTheRecord() {
        let r = resolve([StorePurchase(productID: yearlyID, expiresAt: now.addingTimeInterval(86_400)),
                         StorePurchase(productID: lifetimeID, verified: false)])
        XCTAssertEqual(r.entitlement, true)
        XCTAssertFalse(r.lifetime)
        XCTAssertTrue(r.lifetimeUnconfirmed)
        // The store never said there was no Lifetime: leave the phone's record alone.
        XCTAssertNil(r.lifetimeRecord)
    }

    func testLifetimeRecordFollowsTheStoresAnswer() {
        XCTAssertEqual(resolve([StorePurchase(productID: lifetimeID)]).lifetimeRecord, true)
        // Verified Lifetime wins over an unverified copy.
        XCTAssertEqual(resolve([StorePurchase(productID: lifetimeID),
                                StorePurchase(productID: lifetimeID, verified: false)]).lifetimeRecord, true)
        // The store answered with no Lifetime at all: cleared, with or without a subscription.
        XCTAssertEqual(resolve([]).lifetimeRecord, false)
        XCTAssertEqual(resolve([StorePurchase(productID: monthlyID,
                                              expiresAt: now.addingTimeInterval(86_400))]).lifetimeRecord, false)
        XCTAssertEqual(resolve([StorePurchase(productID: lifetimeID, revoked: true)]).lifetimeRecord, false)
        // Couldn't check: kept.
        XCTAssertNil(resolve([StorePurchase(productID: lifetimeID, verified: false)]).lifetimeRecord)
        XCTAssertNil(resolve([StorePurchase(productID: yearlyID, verified: false)]).lifetimeRecord)
        // An unverified subscription says nothing about Lifetime.
        XCTAssertFalse(resolve([StorePurchase(productID: yearlyID, verified: false)]).lifetimeUnconfirmed)
    }

    func testOtherProductsAndNoLifetimeProductAreIgnored() {
        XCTAssertEqual(resolve([StorePurchase(productID: "something.else")]).entitlement, false)
        let general = ShiftbloomEntitlement.resolve([StorePurchase(productID: lifetimeID)], lifetimeID: nil,
                                                    subscriptionIDs: ["com.burnoutguard.app.monthly"], now: now)
        XCTAssertEqual(general.entitlement, false)
        XCTAssertFalse(general.lifetime)
    }

    func testTheOldResolveIsUnchanged() {
        XCTAssertEqual(AccessState.resolve(entitlement: false, everHadAccess: true, lastAccessWasTrial: true,
                                           lastConfirmedAt: nil, now: now), .trialEnded)
        XCTAssertEqual(AccessState.resolve(entitlement: true, inTrial: true, lifetime: false, everHadAccess: true,
                                           lastAccessWasTrial: true, lastConfirmedAt: nil, now: now), .trial)
    }

    // MARK: Paywall rows

    func testShiftbloomRowsOrderAndDefault() {
        XCTAssertEqual(PaywallPlan.rows(nurse: true), [.yearly, .lifetime, .monthly])
        XCTAssertEqual(PaywallPlan.defaultSelection, .yearly)
        XCTAssertEqual(PaywallPlan.yearly.chip, "Best value")
        XCTAssertEqual(PaywallPlan.lifetime.chip, "Pay once")
        XCTAssertNil(PaywallPlan.monthly.chip)
        XCTAssertEqual(PaywallPlan.lifetime.subLine, "One payment. No subscription, nothing renews.")
        XCTAssertEqual(PaywallPlan.rows(nurse: true).map(\.title), ["Yearly", "Lifetime", "Monthly"])
    }

    func testVisibleRowsHideAPlanTheStoreDidNotReturn() {
        let all: Set<PaywallPlan> = [.yearly, .lifetime, .monthly]
        // While loading, every row shows its placeholder.
        XCTAssertEqual(PaywallPlan.visibleRows(nurse: true, available: [], loading: true), [.yearly, .lifetime, .monthly])
        XCTAssertEqual(PaywallPlan.visibleRows(nurse: true, available: all, loading: false), [.yearly, .lifetime, .monthly])
        // Lifetime not cleared for sale: hidden once loading is done, never "Loading prices..." forever.
        let noLifetime = PaywallPlan.visibleRows(nurse: true, available: [.yearly, .monthly], loading: false)
        XCTAssertEqual(noLifetime, [.yearly, .monthly])
        XCTAssertEqual(PaywallPlan.selection(.lifetime, visible: noLifetime), .yearly)
        XCTAssertEqual(PaywallPlan.selection(.monthly, visible: noLifetime), .monthly)
        let noYearly = PaywallPlan.visibleRows(nurse: true, available: [.lifetime, .monthly], loading: false)
        XCTAssertEqual(PaywallPlan.selection(.yearly, visible: noYearly), .lifetime)
        XCTAssertEqual(PaywallPlan.visibleRows(nurse: false, available: all, loading: false), [.yearly, .monthly])
        XCTAssertEqual(LifetimeCopy.alertTitle, "Purchase")
    }

    func testGeneralAppHasNoLifetimeRow() {
        XCTAssertEqual(PaywallPlan.rows(nurse: false), [.yearly, .monthly])
        XCTAssertFalse(PaywallPlan.rows(nurse: false).contains(.lifetime))
    }

    func testButtonTitlePerSelection() {
        XCTAssertEqual(PaywallPlan.yearly.buttonTitle(hasTrial: true), "Start free trial")
        XCTAssertEqual(PaywallPlan.yearly.buttonTitle(hasTrial: false), "Subscribe")
        XCTAssertEqual(PaywallPlan.monthly.buttonTitle(hasTrial: false), "Subscribe")
        XCTAssertEqual(PaywallPlan.lifetime.buttonTitle(hasTrial: true), "Buy once")
        XCTAssertEqual(PaywallPlan.lifetime.buttonTitle(hasTrial: false), "Buy once")
    }

    func testTermsPerSelection() {
        XCTAssertEqual(PaywallPlan.lifetime.terms(price: "$39.99", trialEnd: nil, platform: .ios),
                       "One-time purchase of $39.99. No subscription, nothing renews. Restore it any time on this Apple ID.")
        XCTAssertEqual(PaywallPlan.lifetime.terms(price: "$39.99", trialEnd: "Dec 25", platform: .android),
                       "One-time purchase of $39.99. No subscription, nothing renews. Restore it any time on this Google account.")
        XCTAssertEqual(PaywallPlan.yearly.terms(price: "$24.99", trialEnd: "Dec 25", platform: .ios),
                       PaywallCopy.terms(price: "$24.99", end: "Dec 25", period: .year, platform: .ios))
        XCTAssertEqual(PaywallPlan.monthly.terms(price: "$3.99", trialEnd: nil, platform: .ios),
                       "$3.99 a month, renewing until you cancel in your Apple ID settings.")
    }

    func testNoEmDashesInNewCopy() {
        let lines = [LifetimeCopy.subLine, LifetimeCopy.pending, LifetimeCopy.stillRenewing,
                     LifetimeCopy.restoreNotFound(.ios), LifetimeCopy.terms(price: "$1", platform: .ios),
                     LifetimeCopy.perMonth("$2.08"), LifetimeCopy.trialNote(days: 14)]
            + PaywallPlan.allCases.flatMap { [$0.title, $0.period, $0.chip ?? "", $0.buttonTitle(hasTrial: true)] }
        for line in lines { XCTAssertFalse(line.contains("\u{2014}"), line) }
    }

    // MARK: Per-month equivalent

    func testPerMonthMath() {
        XCTAssertEqual(PaywallMath.monthlyEquivalent(yearly: Decimal(string: "24.99")!), Decimal(string: "2.08")!)
        XCTAssertEqual(PaywallMath.monthlyEquivalent(yearly: Decimal(string: "59.99")!), Decimal(string: "5")!)
        XCTAssertEqual(PaywallMath.monthlyEquivalent(yearly: Decimal(string: "12.06")!), Decimal(string: "1.01")!)
        // Half up: 0.30 / 12 = 0.025.
        XCTAssertEqual(PaywallMath.monthlyEquivalent(yearly: Decimal(string: "0.30")!), Decimal(string: "0.03")!)
        XCTAssertEqual(PaywallMath.monthlyEquivalent(yearly: Decimal(3000), fractionDigits: 0), Decimal(250))
        XCTAssertEqual(LifetimeCopy.perMonth("$2.08"), "about $2.08 a month")
    }

    // MARK: Other copy

    func testRestoreNotFoundAndNotice() {
        XCTAssertEqual(LifetimeCopy.restoreNotFound(.ios), "No Shiftbloom purchase was found for this Apple ID.")
        XCTAssertEqual(LifetimeCopy.restoreNotFound(.android), "No Shiftbloom purchase was found for this Google account.")
        XCTAssertTrue(LifetimeCopy.showsStillRenewing(boughtLifetime: true, autoRenewingSubscription: true))
        XCTAssertFalse(LifetimeCopy.showsStillRenewing(boughtLifetime: true, autoRenewingSubscription: false))
        XCTAssertFalse(LifetimeCopy.showsStillRenewing(boughtLifetime: false, autoRenewingSubscription: true))
        XCTAssertEqual(LifetimeCopy.stillRenewing,
                       "You now have Shiftbloom for life. Your subscription will still renew until you cancel it.")
        XCTAssertEqual(LifetimeCopy.planRowValue(lifetime: true), "Lifetime")
        XCTAssertNil(LifetimeCopy.planRowValue(lifetime: false))
        XCTAssertEqual(LifetimeCopy.trialNote(days: 14), "14 days free")
        XCTAssertEqual(LifetimeCopy.trialNote(days: 1), "1 day free")
    }
}
