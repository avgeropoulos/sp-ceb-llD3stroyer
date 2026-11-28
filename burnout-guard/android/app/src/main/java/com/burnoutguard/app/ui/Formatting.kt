package com.burnoutguard.app.ui

import com.burnoutguard.core.DayKey
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.format.TextStyle
import java.util.Locale
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.withSign

/** Rounds halves away from zero (2.5 becomes 3), like the iOS app and the engines. */
fun roundHalfAway(value: Double): Double {
    if (value.isNaN() || value.isInfinite()) return value
    val magnitude = abs(value)
    val whole = floor(magnitude)
    val rounded = if (magnitude - whole >= 0.5) whole + 1 else whole
    return rounded.withSign(value)
}

/** A whole number for display. */
fun Double.whole(): Int = roundHalfAway(this).toInt()

/** One decimal place, for example "3.4". */
fun oneDecimal(value: Double, locale: Locale = Locale.getDefault()): String =
    String.format(locale, "%.1f", roundHalfAway(value * 10) / 10)

/** One decimal below 10, a whole number from 10 up. */
fun directShareText(value: Double, locale: Locale = Locale.getDefault()): String =
    if (roundHalfAway(value * 10) / 10 < 10) oneDecimal(value, locale) else value.whole().toString()

fun DayKey.weekdayShort(locale: Locale = Locale.getDefault()): String =
    date.dayOfWeek.getDisplayName(TextStyle.SHORT, locale)

fun DayKey.weekdayLong(locale: Locale = Locale.getDefault()): String =
    date.dayOfWeek.getDisplayName(TextStyle.FULL, locale)

/** For example "Saturday, November 28". */
fun DayKey.longHeading(locale: Locale = Locale.getDefault()): String =
    DateTimeFormatter.ofPattern(android.text.format.DateFormat.getBestDateTimePattern(locale, "EEEEMMMMd"), locale)
        .format(date)

/** For example "Nov 28". */
fun DayKey.shortDate(locale: Locale = Locale.getDefault()): String =
    DateTimeFormatter.ofPattern(android.text.format.DateFormat.getBestDateTimePattern(locale, "MMMd"), locale)
        .format(date)

/** For example "November 28, 2026". */
fun DayKey.fullDate(locale: Locale = Locale.getDefault()): String =
    DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG).withLocale(locale).format(date)
