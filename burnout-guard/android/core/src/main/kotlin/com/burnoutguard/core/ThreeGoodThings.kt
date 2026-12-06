package com.burnoutguard.core

/*
 * Three good things (docs/NURSE-SHIFTS.md part 2), Nurse Burnout Guard only: a short evening
 * reflection. Entries are private text: they stay on the phone (left out of backups like the
 * check-ins), are written into the export and are removed by Delete.
 */

/** One good thing: what went well, and (optionally) why. */
data class GoodThing(val what: String, val why: String = "")

/** One evening's entry. One per date; editing replaces it. */
data class GoodThingsEntry(val date: DayKey, val items: List<GoodThing>) {
    fun toValue(): Map<String, Any> = mapOf(
        "date" to date.toString(),
        "items" to items.map { mapOf("what" to it.what, "why" to it.why) },
    )
}

/** The saved entries (oldest first) and the evening reminder. */
data class GoodThingsRecord(
    val entries: List<GoodThingsEntry> = emptyList(),
    val reminderEnabled: Boolean = false,
    val reminderHour: Int = ThreeGoodThings.DEFAULT_REMINDER_HOUR,
    val reminderMinute: Int = ThreeGoodThings.DEFAULT_REMINDER_MINUTE,
) {
    /** Nothing written and the reminder as it starts: left out of the export. */
    val isEmpty: Boolean get() = this == GoodThingsRecord()

    fun entry(on: DayKey): GoodThingsEntry? = entries.firstOrNull { it.date == on && it.items.isNotEmpty() }

    /** True when tonight's entry is saved. */
    fun isDone(today: DayKey): Boolean = entry(today) != null

    /** The record with [items] saved for [date], replacing any entry for that date. Saving no text removes it. */
    fun saving(date: DayKey, items: List<GoodThing>): GoodThingsRecord {
        val clean = ThreeGoodThings.cleaned(items)
        val kept = entries.filter { it.date != date }
        return copy(entries = (if (clean.isEmpty()) kept else kept + GoodThingsEntry(date, clean)).sortedBy { it.date })
    }

    /** Entries from the last 30 days (today and the 29 before it), newest first. */
    fun recent(today: DayKey): List<GoodThingsEntry> =
        entries.filter { today.daysSince(it.date) in 0 until ThreeGoodThings.WINDOW_DAYS && it.items.isNotEmpty() }
            .sortedByDescending { it.date }

    /** Good things noted in the last 30 days. */
    fun count(today: DayKey): Int = recent(today).sumOf { it.items.size }

    /** Plain values for the JSON export and for storage (keys sorted by the writer). */
    fun toValue(): Map<String, Any> = mapOf(
        "entries" to entries.sortedBy { it.date }.map { it.toValue() },
        "reminderEnabled" to reminderEnabled,
        "reminderTime" to String.format(java.util.Locale.ROOT, "%02d:%02d", reminderHour, reminderMinute),
    )

    fun encode(): String = Json.pretty(toValue())

    companion object {
        /** Reads what [encode] wrote. Unreadable entries are skipped; unreadable text gives an empty record. */
        @Suppress("UNCHECKED_CAST")
        fun decode(text: String?): GoodThingsRecord {
            if (text.isNullOrBlank()) return GoodThingsRecord()
            return try {
                val v = JsonReader.parse(text) as Map<String, Any?>
                val entries = (v["entries"] as List<Any?>? ?: emptyList()).mapNotNull { raw ->
                    val e = raw as? Map<String, Any?> ?: return@mapNotNull null
                    val date = DayKey.parse(e["date"] as? String ?: return@mapNotNull null) ?: return@mapNotNull null
                    val items = (e["items"] as List<Any?>? ?: emptyList()).mapNotNull { item ->
                        val m = item as? Map<String, Any?> ?: return@mapNotNull null
                        GoodThing(m["what"] as? String ?: "", m["why"] as? String ?: "")
                    }
                    GoodThingsEntry(date, ThreeGoodThings.cleaned(items)).takeIf { it.items.isNotEmpty() }
                }
                val time = (v["reminderTime"] as? String)?.split(":")?.mapNotNull { it.toIntOrNull() }
                GoodThingsRecord(
                    entries = entries.associateBy { it.date }.values.sortedBy { it.date },
                    reminderEnabled = v["reminderEnabled"] as? Boolean ?: false,
                    reminderHour = time?.getOrNull(0)?.coerceIn(0, 23) ?: ThreeGoodThings.DEFAULT_REMINDER_HOUR,
                    reminderMinute = time?.getOrNull(1)?.coerceIn(0, 59) ?: ThreeGoodThings.DEFAULT_REMINDER_MINUTE,
                )
            } catch (_: Exception) {
                GoodThingsRecord()
            }
        }
    }
}

object ThreeGoodThings {
    const val FIELD_COUNT = 3
    const val MAX_LENGTH = 200
    /** The days counted and listed. */
    const val WINDOW_DAYS = 30
    /** The Today row shows from this hour on. */
    const val TODAY_ROW_HOUR = 18
    const val DEFAULT_REMINDER_HOUR = 21
    const val DEFAULT_REMINDER_MINUTE = 0

    /** The card's source line. */
    const val SOURCE_ID = "three-good-things-hcw"
    /** The entries "See the research" opens. */
    val RESEARCH_IDS = listOf("three-good-things-hcw", "three-good-things-nurses-rct")

    /** Cuts a field to 200 characters. */
    fun limited(text: String): String = if (text.length > MAX_LENGTH) text.take(MAX_LENGTH) else text

    /** Trimmed, limited items, leaving out those with neither field filled. */
    fun cleaned(items: List<GoodThing>): List<GoodThing> = items.take(FIELD_COUNT).mapNotNull { item ->
        val what = limited(item.what.trim())
        val why = limited(item.why.trim())
        if (what.isEmpty() && why.isEmpty()) null else GoodThing(what, why)
    }

    /** Save is enabled when at least one field has text. */
    fun canSave(items: List<GoodThing>): Boolean = cleaned(items).isNotEmpty()

    /** The Today tab's row: after 18:00 when tonight's three are not done. */
    fun showsTodayRow(hour: Int, done: Boolean): Boolean = hour >= TODAY_ROW_HOUR && !done

    /** The fields to edit: the saved items, padded to three. */
    fun editableItems(entry: GoodThingsEntry?): List<GoodThing> {
        val items = entry?.items.orEmpty().take(FIELD_COUNT)
        return items + List(FIELD_COUNT - items.size) { GoodThing("") }
    }

    /** The index of the first field with no "what", where the prompt chips show; null when all are filled. */
    fun firstEmptyIndex(items: List<GoodThing>): Int? = items.indexOfFirst { it.what.isBlank() }.takeIf { it >= 0 }
}
