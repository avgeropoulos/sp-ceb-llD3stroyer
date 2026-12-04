package com.burnoutguard.core

/**
 * "Good news" and "hard truths" for Nurse Burnout Guard, bundled as nurse-findings.json.
 * A copy of evidence/nurse-map/findings.json, built by tools/nurse_findings.py from the same
 * model and studies as the burnout map; edit that script, not the copy.
 */
data class NurseFinding(
    val id: String,
    /** The big number on the card, for example "51%" or "+22% odds". */
    val figure: String,
    val headline: String,
    val detail: String,
    /** Optional small chart: the groups compared, each a share from 0 to 1. */
    val compare: List<Pair<String, Double>>,
    val compareLabel: String?,
    val source: String,
    val url: String,
)

data class NurseFindings(
    val checkedOn: String,
    val good: List<NurseFinding>,
    val hard: List<NurseFinding>,
    val note: String,
) {
    /** One finding a day, good news and hard truths taking turns. Null-safe for empty lists. */
    fun ofTheDay(day: DayKey): Pair<Boolean, NurseFinding>? {
        val n = day.date.toEpochDay()
        val isGood = Math.floorMod(n, 2L) == 0L
        val list = if (isGood) good else hard
        if (list.isEmpty()) return null
        return isGood to list[Math.floorMod(n / 2, list.size.toLong()).toInt()]
    }

    companion object {
        /** The copy built into the app. */
        val bundled: NurseFindings by lazy {
            val stream = NurseFindings::class.java.getResourceAsStream("/nurse-findings.json")
                ?: error("nurse-findings.json is missing; run tools/nurse_findings.py")
            stream.use { decode(it.readBytes().toString(Charsets.UTF_8)) }
        }

        @Suppress("UNCHECKED_CAST")
        fun decode(text: String): NurseFindings {
            val root = JsonReader.parse(text) as Map<String, Any?>
            fun item(m: Map<String, Any?>) = NurseFinding(
                id = m["id"] as String,
                figure = m["figure"] as String,
                headline = m["headline"] as String,
                detail = m["detail"] as String,
                compare = (m["compare"] as List<Any?>? ?: emptyList()).map {
                    val b = it as Map<String, Any?>
                    (b["label"] as String) to (b["value"] as Double)
                },
                compareLabel = m["compareLabel"] as String?,
                source = m["source"] as String,
                url = m["url"] as String,
            )
            fun list(k: String) = (root[k] as List<Any?>).map { item(it as Map<String, Any?>) }
            return NurseFindings(root["checkedOn"] as String, list("good"), list("hard"), root["note"] as String)
        }
    }
}
