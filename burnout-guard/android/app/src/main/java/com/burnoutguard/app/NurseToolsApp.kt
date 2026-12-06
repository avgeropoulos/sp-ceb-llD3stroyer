package com.burnoutguard.app

import com.burnoutguard.app.reminders.CredentialReminder
import com.burnoutguard.app.reminders.ReminderKind
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseTools
import com.burnoutguard.core.NurseToolsRecord
import java.math.BigDecimal
import java.math.RoundingMode
import java.text.NumberFormat
import java.time.LocalTime
import java.time.ZonedDateTime
import java.util.Locale

/*
 * Nurse Burnout Guard's nurse tools (docs/NURSE-TOOLS.md): what the app works out on this
 * phone's clock and in its currency. The engine and the wording are in :core (NurseTools.kt).
 */

/** Credential reminders go off at 9:00 on their day. */
val CREDENTIAL_REMINDER_TIME: LocalTime = LocalTime.of(9, 0)

/** Most credentials that get reminders (3 each, in [ReminderKind.CREDENTIAL]'s fixed range). */
const val MAX_CREDENTIAL_REMINDERS = ReminderKind.CREDENTIAL_SLOTS / 3

/**
 * The reminders for every credential whose switch is on: 9:00 on the dates the engine gives
 * (90, 30 and 7 days before expiry), still ahead of [now]. Credentials are placed by expiry, so
 * slot = place * 3 + the reminder's index (0 for 90 days, 1 for 30, 2 for 7).
 */
fun credentialReminders(record: NurseToolsRecord, now: ZonedDateTime): List<CredentialReminder> {
    val today = DayKey(now.toLocalDate())
    return record.sortedCredentials.filter { it.reminders }.take(MAX_CREDENTIAL_REMINDERS).flatMapIndexed { place, credential ->
        val dates = record.status(credential, today).reminders
        NurseTools.REMIND_DAYS.mapIndexedNotNull { i, days ->
            val date = credential.expires.adding(-days)
            if (date !in dates) return@mapIndexedNotNull null
            val at = ZonedDateTime.of(date.date, CREDENTIAL_REMINDER_TIME, now.zone)
            if (at.isAfter(now)) CredentialReminder(place * 3 + i, credential.id, days, at) else null
        }
    }
}

/** The title and body of a credential's reminder on [today], or null when it no longer applies (deleted, switched off or expired). */
fun credentialReminderText(record: NurseToolsRecord, credentialId: String, today: DayKey): Pair<String, String>? {
    val credential = record.credential(credentialId)?.takeIf { it.reminders } ?: return null
    val status = record.status(credential, today)
    if (status.daysLeft < 0) return null
    return NurseTools.reminderTitle(credential.name, status.daysLeft) to NurseTools.reminderBody(status)
}

/** Cents as the phone's currency: "$2,301.00". */
fun formatMoney(cents: Long, locale: Locale = Locale.getDefault()): String =
    NumberFormat.getCurrencyInstance(locale).format(BigDecimal.valueOf(cents, 2))

/** An amount for a text field, without the currency sign: "42.50" (empty for null). */
fun amountText(cents: Long?): String = cents?.let { BigDecimal.valueOf(it, 2).toPlainString() }.orEmpty()

/**
 * What the nurse typed as an amount, in cents: "42.5", "42,50" or "$42.50". Blank is null;
 * anything unreadable or negative is [INVALID_AMOUNT].
 */
fun parseAmount(text: String): Long? {
    val cleaned = text.filter { it.isDigit() || it == '.' || it == ',' }
    if (text.isBlank()) return null
    if (cleaned.isEmpty() || cleaned.count { it == '.' || it == ',' } > 1) return INVALID_AMOUNT
    return try {
        BigDecimal(cleaned.replace(',', '.')).movePointRight(2).setScale(0, RoundingMode.HALF_UP).longValueExact().takeIf { it <= MAX_AMOUNT_CENTS }
            ?: INVALID_AMOUNT
    } catch (_: Exception) {
        INVALID_AMOUNT
    }
}

const val INVALID_AMOUNT = -1L
private const val MAX_AMOUNT_CENTS = 100_000_00L
