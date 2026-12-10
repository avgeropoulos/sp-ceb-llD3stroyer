package com.burnoutguard.app.calendar

import android.Manifest
import android.annotation.SuppressLint
import android.content.ClipData
import android.content.ContentUris
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.CalendarContract
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.burnoutguard.app.R
import com.burnoutguard.core.CalendarEvent
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.ShiftCalendarFile
import com.burnoutguard.core.ShiftRoster
import java.io.File
import java.time.Instant
import java.time.LocalDate
import java.time.LocalDateTime
import java.time.ZoneId
import java.time.ZoneOffset
import java.time.ZonedDateTime
import java.util.Date
import java.util.TimeZone

/*
 * Shiftbloom's calendar import and export (docs/NURSE-CALENDAR.md parts 1 and 2). The
 * READ_CALENDAR permission is declared only in the nurse app's manifest (src/nurse), and only
 * the nurse app shows the rows that use this. Event titles are read for the preview and never
 * stored.
 */

/** A calendar on the phone, for the picker. */
data class PhoneCalendar(val id: Long, val name: String)

/** Reads the phone's calendars. An interface so tests can supply their own. */
interface CalendarReader {
    fun calendars(): List<PhoneCalendar>

    /** Events in [calendarIds] that start on [from] .. [from] + [days] - 1 in [zone], in local time. */
    fun events(calendarIds: Set<Long>, from: LocalDate, days: Int, zone: ZoneId): List<CalendarEvent>
}

/** True when the app may read the calendar. */
fun canReadCalendar(context: Context): Boolean =
    ContextCompat.checkSelfPermission(context, Manifest.permission.READ_CALENDAR) == PackageManager.PERMISSION_GRANTED

/** The phone's calendar provider. Every call returns nothing without the permission. */
class ContentCalendarReader(context: Context) : CalendarReader {
    private val context = context.applicationContext

    // Guarded by canReadCalendar; the permission is declared in the nurse app only.
    @SuppressLint("MissingPermission")
    override fun calendars(): List<PhoneCalendar> {
        if (!canReadCalendar(context)) return emptyList()
        val projection = arrayOf(CalendarContract.Calendars._ID, CalendarContract.Calendars.CALENDAR_DISPLAY_NAME)
        return try {
            context.contentResolver.query(
                CalendarContract.Calendars.CONTENT_URI, projection,
                "${CalendarContract.Calendars.VISIBLE} = 1", null, "${CalendarContract.Calendars.CALENDAR_DISPLAY_NAME} ASC",
            )?.use { c ->
                buildList {
                    while (c.moveToNext()) add(PhoneCalendar(c.getLong(0), c.getString(1).orEmpty()))
                }
            }.orEmpty()
        } catch (_: SecurityException) {
            emptyList()
        }
    }

    @SuppressLint("MissingPermission")
    override fun events(calendarIds: Set<Long>, from: LocalDate, days: Int, zone: ZoneId): List<CalendarEvent> {
        if (!canReadCalendar(context) || calendarIds.isEmpty()) return emptyList()
        val begin = from.atStartOfDay(zone).toInstant().toEpochMilli()
        val end = from.plusDays(days.toLong()).atStartOfDay(zone).toInstant().toEpochMilli()
        val uri = CalendarContract.Instances.CONTENT_URI.buildUpon().also {
            ContentUris.appendId(it, begin)
            ContentUris.appendId(it, end)
        }.build()
        val projection = arrayOf(
            CalendarContract.Instances.TITLE, CalendarContract.Instances.BEGIN, CalendarContract.Instances.END,
            CalendarContract.Instances.ALL_DAY, CalendarContract.Instances.CALENDAR_ID,
        )
        val ids = calendarIds.toList()
        val selection = "${CalendarContract.Instances.CALENDAR_ID} IN (${ids.joinToString(",") { "?" }})"
        return try {
            context.contentResolver.query(uri, projection, selection, ids.map { it.toString() }.toTypedArray(), "${CalendarContract.Instances.BEGIN} ASC")
                ?.use { c ->
                    buildList {
                        while (c.moveToNext()) {
                            event(c.getString(0).orEmpty(), c.getLong(1), c.getLong(2), c.getInt(3) == 1, zone)
                                // Only events that start in the range (not ones already under way).
                                ?.takeIf { !it.start.toLocalDate().isBefore(from) }
                                ?.let(::add)
                        }
                    }
                }.orEmpty()
        } catch (_: SecurityException) {
            emptyList()
        }
    }

    companion object {
        /** An instance in local time; all-day events are stored at midnight UTC. */
        fun event(title: String, begin: Long, end: Long, allDay: Boolean, zone: ZoneId): CalendarEvent? {
            if (end < begin) return null
            val at = if (allDay) ZoneOffset.UTC else zone
            return CalendarEvent(
                title = title,
                start = LocalDateTime.ofInstant(Instant.ofEpochMilli(begin), at),
                end = LocalDateTime.ofInstant(Instant.ofEpochMilli(end), at),
                allDay = allDay,
            )
        }
    }
}

/** "Add to your calendar": the .ics of the strip's shifts, shared through the nurse app's FileProvider. */
object ShiftCalendarShare {
    /** Declared in the nurse app's manifest (src/nurse/AndroidManifest.xml). */
    fun authority(context: Context): String = "${context.packageName}.shifts"

    /** The cache folder the file is shared from (Delete empties it). */
    const val DIR = "shared-shifts"

    /**
     * Writes the file to the app's cache and returns an ACTION_SEND intent for it (text/calendar,
     * read access granted to the receiving app), or null when there is no shift to add.
     */
    fun intent(context: Context, roster: ShiftRoster, commute: Int, now: ZonedDateTime): Intent? {
        val shifts = ShiftCalendarFile.shifts(roster, DayKey(now.toLocalDate()))
        if (shifts.isEmpty()) return null
        val format = android.text.format.DateFormat.getTimeFormat(context).apply { timeZone = TimeZone.getTimeZone(ZoneOffset.UTC) }
        val text = ShiftCalendarFile.write(shifts, commute, now.toInstant()) { minute ->
            val m = Math.floorMod(minute, 1440)
            format.format(Date((m * 60_000).toLong()))
        }
        val dir = File(context.cacheDir, DIR).apply { mkdirs() }
        val file = File(dir, ShiftCalendarFile.FILE_NAME)
        file.writeText(text, Charsets.UTF_8)
        val uri = FileProvider.getUriForFile(context, authority(context), file)
        return Intent(Intent.ACTION_SEND).apply {
            type = ShiftCalendarFile.MIME_TYPE
            putExtra(Intent.EXTRA_STREAM, uri)
            clipData = ClipData.newRawUri(file.name, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
    }

    /** Opens the share sheet; false when there was nothing to share or it couldn't be written. */
    fun share(context: Context, roster: ShiftRoster, commute: Int, now: ZonedDateTime): Boolean {
        val send = try {
            intent(context, roster, commute, now)
        } catch (_: Exception) {
            null
        } ?: return false
        val chooser = Intent.createChooser(send, context.getString(R.string.cal_export_row))
        if (context !is android.app.Activity) chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(chooser)
            true
        } catch (_: android.content.ActivityNotFoundException) {
            false
        }
    }
}
