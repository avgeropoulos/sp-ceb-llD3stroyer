package com.burnoutguard.app.billing

import android.app.Activity
import android.content.Context
import com.android.billingclient.api.AcknowledgePurchaseParams
import com.android.billingclient.api.BillingClient
import com.android.billingclient.api.BillingClientStateListener
import com.android.billingclient.api.BillingFlowParams
import com.android.billingclient.api.BillingResult
import com.android.billingclient.api.PendingPurchasesParams
import com.android.billingclient.api.ProductDetails
import com.android.billingclient.api.Purchase
import com.android.billingclient.api.PurchasesUpdatedListener
import com.android.billingclient.api.QueryProductDetailsParams
import com.android.billingclient.api.QueryPurchasesParams
import com.android.billingclient.api.acknowledgePurchase
import com.android.billingclient.api.queryProductDetails
import com.android.billingclient.api.queryPurchasesAsync
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.data.AppSettings
import com.burnoutguard.app.data.SettingsRepository
import com.burnoutguard.app.reminders.ReminderScheduler
import com.burnoutguard.core.AccessState
import java.math.BigDecimal
import java.math.RoundingMode
import java.text.NumberFormat
import java.time.Instant
import java.util.Currency
import java.util.Locale
import kotlin.coroutines.resume
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.SharingStarted
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.combine
import kotlinx.coroutines.flow.distinctUntilChanged
import kotlinx.coroutines.flow.stateIn
import kotlinx.coroutines.flow.transformLatest
import kotlinx.coroutines.launch
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock

/** One base plan of the subscription, as Google Play prices it for this user. */
data class Plan(
    val basePlanId: String,
    /** The recurring price, for example "$99.00", formatted by Google Play. */
    val formattedPrice: String,
    /** Yearly only: the price divided by 12, for example "$8.25". */
    val perMonthPrice: String?,
    /** True when Google Play offers this user the free trial on this plan. */
    val hasFreeTrial: Boolean,
    /** The recurring price in micros (1,000,000 = one unit of [priceCurrencyCode]), as Google Play gives it. */
    val priceAmountMicros: Long,
    /** ISO 4217 code of [priceAmountMicros], for example "USD". */
    val priceCurrencyCode: String,
    internal val offerToken: String = "",
    /** Null only for plans made in tests (a purchase then reloads the products). */
    internal val details: ProductDetails? = null,
    /**
     * The free phase's billing period (ISO-8601, for example "P7D") of the trial offer, or null
     * with no trial. Shiftbloom's paywall dates the trial from it (docs/SHIFTBLOOM-TRUST.md SB-08).
     */
    val freeTrialPeriod: String? = null,
)

/** Where loading the plans from Google Play stands. */
enum class ProductsState { LOADING, LOADED, FAILED }

/**
 * Google Play Billing (Play Billing Library 9): one subscription product with
 * a monthly and a yearly base plan, each with a 7-day free-trial offer set up
 * in Play Console. Entitlement is read from Google Play every time the app
 * starts or comes back to the foreground; nothing is stored on a server.
 */
class SubscriptionManager(
    private val context: Context,
    private val scope: CoroutineScope,
    private val reminders: ReminderScheduler,
    private val isDebugBuild: Boolean,
    /** Shiftbloom: where the access facts are kept (docs/SHIFTBLOOM-TRUST.md 0.2). Null in Burnout Guard. */
    private val accessStore: SettingsRepository? = null,
) : PurchasesUpdatedListener {

    companion object {
        const val PRODUCT_ID = "burnout_guard_premium"
        const val MONTHLY = "monthly"
        const val YEARLY = "yearly"
        /** The trial length used only when the offer's own period could not be read. */
        private const val TRIAL_DAYS_FALLBACK = 7L

        /** When a free trial bought at [purchaseTime] with the free phase [isoPeriod] ends; null when the period can't be read. */
        fun trialEndsAt(purchaseTime: Long, isoPeriod: String?, zone: java.time.ZoneId = java.time.ZoneId.systemDefault()): Long? {
            val start = Instant.ofEpochMilli(purchaseTime).atZone(zone)
            val startDay = com.burnoutguard.core.DayKey(start.toLocalDate())
            val endDay = com.burnoutguard.core.TrialOffer.endDay(startDay, isoPeriod) ?: return null
            return start.plusDays(endDay.daysSince(startDay).toLong()).toInstant().toEpochMilli()
        }

        /**
         * True when a purchase that was saved as a trial has become a paid one by [now]: its free
         * period (saved at purchase in [trialEndsAt]) is over. With no saved end, the fallback length.
         */
        fun trialIsOver(lastWasTrial: Boolean, trialEndsAt: Long?, purchaseTime: Long, now: Long): Boolean {
            if (!lastWasTrial) return false
            val end = trialEndsAt ?: (purchaseTime + java.time.Duration.ofDays(TRIAL_DAYS_FALLBACK).toMillis())
            return now >= end
        }
    }

    private val _plans = MutableStateFlow<List<Plan>>(emptyList())
    val plans: StateFlow<List<Plan>> = _plans.asStateFlow()

    private val _isSubscribed = MutableStateFlow(false)
    val isSubscribed: StateFlow<Boolean> = _isSubscribed.asStateFlow()

    private val _entitlement = MutableStateFlow<Boolean?>(null)

    /** What Google Play last said: null until asked, or when asking failed (offline). */
    val entitlement: StateFlow<Boolean?> = _entitlement.asStateFlow()

    private val _productsState = MutableStateFlow(ProductsState.LOADING)

    /** Whether the plans are loading, loaded or failed (Shiftbloom's paywall shows each). */
    val productsState: StateFlow<ProductsState> = _productsState.asStateFlow()

    private val _isLoading = MutableStateFlow(true)
    val isLoading: StateFlow<Boolean> = _isLoading.asStateFlow()

    private val _isPurchasing = MutableStateFlow(false)
    val isPurchasing: StateFlow<Boolean> = _isPurchasing.asStateFlow()

    private val _errorMessage = MutableStateFlow<String?>(null)
    val errorMessage: StateFlow<String?> = _errorMessage.asStateFlow()

    private val _debugBypass = MutableStateFlow(false)

    /** Debug builds only: lets you explore the app without Google Play set up. */
    val debugBypass: StateFlow<Boolean> = _debugBypass.asStateFlow()

    val hasAccess: StateFlow<Boolean> = combine(_isSubscribed, _debugBypass) { subscribed, bypass -> subscribed || bypass }
        .stateIn(scope, SharingStarted.Eagerly, false)

    /**
     * Shiftbloom (docs/SHIFTBLOOM-TRUST.md 0.2): the one access state the app's root and the Next
     * shift widget read, from what Google Play said, the facts stored on the phone and the clock
     * (the 72-hour offline grace ends on time, with nothing else changing). Null in Burnout Guard,
     * and until the stored facts are read.
     */
    val accessState: StateFlow<AccessState?> =
        if (accessStore == null || !AppEdition.isNurse) {
            MutableStateFlow<AccessState?>(null).asStateFlow()
        } else {
            accessStates(_entitlement, _debugBypass, accessStore.settings) { Instant.now() }
                .stateIn(scope, SharingStarted.Eagerly, null)
        }

    private val client: BillingClient = BillingClient.newBuilder(context)
        .setListener(this)
        .enablePendingPurchases(PendingPurchasesParams.newBuilder().enableOneTimeProducts().build())
        .enableAutoServiceReconnection()
        .build()

    private val connectMutex = Mutex()
    private var started = false

    /** Set while a purchase that starts with the free trial is in Google Play's sheet. */
    private var launchedTrialOffer = false
    private var launchedTrialPeriod: String? = null

    fun setDebugBypass(value: Boolean) {
        if (isDebugBuild) _debugBypass.value = value
    }

    fun clearError() {
        _errorMessage.value = null
    }

    /** Connects, reads the current entitlement, then loads the plans. Safe to call more than once. */
    fun start() {
        if (started) return
        started = true
        scope.launch { load() }
    }

    suspend fun load() {
        refreshEntitlement()
        _isLoading.value = false
        loadProducts()
    }

    private suspend fun connect(): Boolean = connectMutex.withLock {
        if (client.isReady) return@withLock true
        suspendCancellableCoroutine { continuation ->
            var resumed = false
            client.startConnection(object : BillingClientStateListener {
                override fun onBillingSetupFinished(result: BillingResult) {
                    if (!resumed) {
                        resumed = true
                        continuation.resume(result.responseCode == BillingClient.BillingResponseCode.OK)
                    }
                }

                override fun onBillingServiceDisconnected() {
                    // With automatic reconnection on, the library reconnects on the next call.
                    if (!resumed) {
                        resumed = true
                        continuation.resume(false)
                    }
                }
            })
        }
    }

    suspend fun loadProducts() {
        _productsState.value = ProductsState.LOADING
        if (!connect()) {
            loadFailed()
            return
        }
        val params = QueryProductDetailsParams.newBuilder()
            .setProductList(
                listOf(
                    QueryProductDetailsParams.Product.newBuilder()
                        .setProductId(PRODUCT_ID)
                        .setProductType(BillingClient.ProductType.SUBS)
                        .build()
                )
            )
            .build()
        val result = client.queryProductDetails(params)
        val details = result.productDetailsList.orEmpty().firstOrNull { it.productId == PRODUCT_ID }
        val plans = details?.let(::plansFrom).orEmpty()
        _plans.value = plans
        if (result.billingResult.responseCode != BillingClient.BillingResponseCode.OK || plans.isEmpty()) {
            loadFailed()
        } else {
            _productsState.value = ProductsState.LOADED
        }
    }

    /** Shiftbloom's paywall says so in place (with Try again); Burnout Guard keeps its alert. */
    private fun loadFailed() {
        _productsState.value = ProductsState.FAILED
        if (!AppEdition.isNurse) _errorMessage.value = context.getString(R.string.subscription_error_load)
    }

    /**
     * Reads active subscriptions from Google Play. Pending purchases don't count.
     * Returns false if Google Play couldn't be asked.
     */
    suspend fun refreshEntitlement(): Boolean {
        if (!connect()) {
            _entitlement.value = null
            return false
        }
        val result = client.queryPurchasesAsync(
            QueryPurchasesParams.newBuilder().setProductType(BillingClient.ProductType.SUBS).build()
        )
        if (result.billingResult.responseCode != BillingClient.BillingResponseCode.OK) {
            _entitlement.value = null
            return false
        }
        val active = result.purchasesList.filter { it.isActiveSubscription() }
        active.forEach { acknowledgeIfNeeded(it) }
        _isSubscribed.value = active.isNotEmpty()
        _entitlement.value = active.isNotEmpty()
        if (active.isNotEmpty()) recordAccess(active.maxOf { it.purchaseTime }, wasTrial = null)
        // License reminders are the user's own dates: they keep firing whatever the access (SB-04).
        if (active.isEmpty()) reminders.cancelTrialReminder()
        return true
    }

    /**
     * Shiftbloom: Google Play said yes. [wasTrial] is known at purchase (Plan.hasFreeTrial), and
     * then the trial's end is saved from the offer's own free period ([trialPeriod]). Later checks
     * pass null: a trial purchase past that saved end has become a paid one, so the next lapse
     * reads "Your subscription has ended".
     */
    private suspend fun recordAccess(purchaseTime: Long, wasTrial: Boolean?, trialPeriod: String? = null) {
        val store = accessStore ?: return
        if (!AppEdition.isNurse) return
        try {
            val now = System.currentTimeMillis()
            if (wasTrial != null) {
                val ends = if (wasTrial) trialEndsAt(purchaseTime, trialPeriod) else null
                store.recordAccessConfirmed(now, wasTrial, ends)
            } else {
                val saved = store.current()
                val trialOver = trialIsOver(saved.lastAccessWasTrial, saved.trialEndsAt, purchaseTime, now)
                store.recordAccessConfirmed(now, if (trialOver) false else null)
            }
        } catch (e: kotlinx.coroutines.CancellationException) {
            throw e
        } catch (_: Exception) {
            // Only the home's status line depends on it.
        }
    }

    /** Opens Google Play's purchase sheet for [basePlanId], with the free trial when it is offered. */
    fun purchase(activity: Activity, basePlanId: String) {
        val plan = _plans.value.firstOrNull { it.basePlanId == basePlanId }
        val details = plan?.details
        if (plan == null || details == null) {
            scope.launch { loadProducts() }
            return
        }
        _isPurchasing.value = true
        scope.launch {
            if (!connect()) {
                _isPurchasing.value = false
                _errorMessage.value = context.getString(R.string.subscription_error_purchase)
                return@launch
            }
            val params = BillingFlowParams.newBuilder()
                .setProductDetailsParamsList(
                    listOf(
                        BillingFlowParams.ProductDetailsParams.newBuilder()
                            .setProductDetails(details)
                            .setOfferToken(plan.offerToken)
                            .build()
                    )
                )
                .build()
            launchedTrialOffer = plan.hasFreeTrial
            launchedTrialPeriod = plan.freeTrialPeriod
            val result = client.launchBillingFlow(activity, params)
            when (result.responseCode) {
                BillingClient.BillingResponseCode.OK -> Unit // The outcome arrives in onPurchasesUpdated.
                BillingClient.BillingResponseCode.USER_CANCELED -> _isPurchasing.value = false
                BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> {
                    _isPurchasing.value = false
                    refreshEntitlement()
                }
                else -> {
                    _isPurchasing.value = false
                    _errorMessage.value = context.getString(R.string.subscription_error_purchase)
                }
            }
        }
    }

    override fun onPurchasesUpdated(result: BillingResult, purchases: MutableList<Purchase>?) {
        scope.launch {
            when (result.responseCode) {
                BillingClient.BillingResponseCode.OK -> handlePurchases(purchases.orEmpty())
                BillingClient.BillingResponseCode.USER_CANCELED -> Unit
                BillingClient.BillingResponseCode.ITEM_ALREADY_OWNED -> refreshEntitlement()
                else -> _errorMessage.value = context.getString(R.string.subscription_error_purchase)
            }
            launchedTrialOffer = false
            _isPurchasing.value = false
        }
    }

    private suspend fun handlePurchases(purchases: List<Purchase>) {
        val ours = purchases.filter { PRODUCT_ID in it.products }
        for (purchase in ours) {
            when (purchase.purchaseState) {
                Purchase.PurchaseState.PURCHASED -> {
                    acknowledgeIfNeeded(purchase)
                    _isSubscribed.value = true
                    _entitlement.value = true
                    recordAccess(purchase.purchaseTime, wasTrial = launchedTrialOffer, trialPeriod = launchedTrialPeriod)
                    if (launchedTrialOffer) {
                        reminders.scheduleTrialReminder(Instant.ofEpochMilli(purchase.purchaseTime), launchedTrialPeriod)
                    }
                }
                Purchase.PurchaseState.PENDING ->
                    _errorMessage.value = context.getString(R.string.subscription_error_pending)
                else -> Unit
            }
        }
        refreshEntitlement()
    }

    /** Google Play refunds purchases that aren't acknowledged within 3 days. */
    private suspend fun acknowledgeIfNeeded(purchase: Purchase) {
        if (purchase.purchaseState != Purchase.PurchaseState.PURCHASED || purchase.isAcknowledged) return
        // If this fails it is retried on the next refresh (app start or resume).
        client.acknowledgePurchase(
            AcknowledgePurchaseParams.newBuilder().setPurchaseToken(purchase.purchaseToken).build()
        )
    }

    suspend fun restore() {
        val ok = refreshEntitlement()
        if (!ok) {
            _errorMessage.value = context.getString(R.string.subscription_error_restore)
        } else if (!_isSubscribed.value) {
            _errorMessage.value = context.getString(R.string.subscription_error_none_found)
        }
    }

    private fun Purchase.isActiveSubscription(): Boolean =
        PRODUCT_ID in products && purchaseState == Purchase.PurchaseState.PURCHASED

    private fun plansFrom(details: ProductDetails): List<Plan> {
        val offers = details.subscriptionOfferDetails.orEmpty()
        return listOf(YEARLY, MONTHLY).mapNotNull { basePlanId ->
            val forPlan = offers.filter { it.basePlanId == basePlanId }
            if (forPlan.isEmpty()) return@mapNotNull null
            // Google Play only returns offers this user is eligible for.
            val trial = forPlan.firstOrNull { offer ->
                offer.offerId != null && offer.pricingPhases.pricingPhaseList.firstOrNull()?.priceAmountMicros == 0L
            }
            val base = forPlan.firstOrNull { it.offerId == null }
            val chosen = trial ?: base ?: forPlan.first()
            val recurring = (base ?: chosen).pricingPhases.pricingPhaseList.lastOrNull { it.priceAmountMicros > 0 }
                ?: return@mapNotNull null
            Plan(
                basePlanId = basePlanId,
                formattedPrice = recurring.formattedPrice,
                perMonthPrice = if (basePlanId == YEARLY) {
                    perMonth(recurring.priceAmountMicros, recurring.priceCurrencyCode)
                } else {
                    null
                },
                hasFreeTrial = trial != null,
                freeTrialPeriod = trial?.pricingPhases?.pricingPhaseList?.firstOrNull { it.priceAmountMicros == 0L }?.billingPeriod,
                priceAmountMicros = recurring.priceAmountMicros,
                priceCurrencyCode = recurring.priceCurrencyCode,
                offerToken = chosen.offerToken,
                details = details,
            )
        }
    }
}

/** A yearly price in micros as a monthly price in the same currency, for example "$8.25". */
internal fun perMonth(yearlyMicros: Long, currencyCode: String, locale: Locale = Locale.getDefault()): String? = try {
    val currency = Currency.getInstance(currencyCode)
    val format = NumberFormat.getCurrencyInstance(locale).apply { this.currency = currency }
    val digits = currency.defaultFractionDigits.coerceAtLeast(0)
    val monthly = BigDecimal.valueOf(yearlyMicros).divide(BigDecimal.valueOf(12_000_000L), digits, RoundingMode.HALF_UP)
    format.maximumFractionDigits = digits
    format.minimumFractionDigits = digits
    format.format(monthly)
} catch (_: IllegalArgumentException) {
    null
}

/**
 * Shiftbloom's "Save {p}%" on the yearly plan (docs/PRODUCT-nurse.md):
 * p = roundHalfAway(100 * (1 - yearly / (12 * monthly))), from Google Play's prices
 * in micros. Worked out exactly with BigDecimal; RoundingMode.HALF_UP rounds halves
 * away from zero (2.5 to 3, -2.5 to -3). Null when a price is missing or not positive.
 */
internal fun yearlySavingsPercent(monthlyMicros: Long, yearlyMicros: Long): Int? {
    if (monthlyMicros <= 0L || yearlyMicros <= 0L) return null
    val twelveMonths = BigDecimal.valueOf(monthlyMicros).multiply(BigDecimal.valueOf(12L))
    return BigDecimal.valueOf(100L)
        .multiply(twelveMonths.subtract(BigDecimal.valueOf(yearlyMicros)))
        .divide(twelveMonths, 0, RoundingMode.HALF_UP)
        .intValueExact()
}

/** The yearly plan's saving against twelve months of the monthly plan, or null when the two can't be compared. */
internal fun yearlySavingsPercent(monthly: Plan, yearly: Plan): Int? =
    if (monthly.priceCurrencyCode != yearly.priceCurrencyCode) null
    else yearlySavingsPercent(monthly.priceAmountMicros, yearly.priceAmountMicros)

/**
 * Shiftbloom's access state (0.2) from Google Play's answer ([entitlement], null when it could
 * not be asked), the debug switch and the stored facts. While the offline grace is what keeps
 * access, it is worked out again the moment the grace runs out.
 */
@OptIn(kotlinx.coroutines.ExperimentalCoroutinesApi::class)
internal fun accessStates(
    entitlement: Flow<Boolean?>,
    debugBypass: Flow<Boolean>,
    stored: Flow<AppSettings>,
    now: () -> Instant,
): Flow<AccessState> = combine(entitlement, debugBypass, stored) { e, bypass, s -> Triple(e, bypass, s) }
    .transformLatest { (e, bypass, s) ->
        val confirmed = s.lastAccessConfirmedAt?.let(Instant::ofEpochMilli)
        while (true) {
            val at = now()
            val state = AccessState.resolve(e, s.everHadAccess, s.lastAccessWasTrial, confirmed, at, debugBypass = bypass)
            emit(state)
            // Only the offline grace changes with the clock alone.
            if (e != null || bypass || confirmed == null || state != AccessState.ACTIVE) break
            val left = java.time.Duration.between(at, confirmed.plus(AccessState.OFFLINE_GRACE)).toMillis()
            delay(left.coerceAtLeast(0L) + 1)
        }
    }
    .distinctUntilChanged()
