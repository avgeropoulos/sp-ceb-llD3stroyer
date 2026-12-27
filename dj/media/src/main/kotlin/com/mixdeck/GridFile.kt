package com.mixdeck

import com.mixdeck.engine.SongMap
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * What doesn't fit in a song's own JSON: where every beat is when the tempo moves, and the song map
 * (its parts, and drums, bass and vocals bar by bar). Kept beside the song as `<id>.grid`, a small
 * JSON file. A file that can't be read counts as missing: the song still plays on its steady grid.
 */
internal object GridFile {
    class Grid(val beats: DoubleArray?, val beatZero: Int, val map: SongMap?)

    fun write(f: File, g: Grid) {
        if (g.beats == null && g.map == null) { f.delete(); return }
        val o = JSONObject()
        g.beats?.let { b ->
            // Milliseconds with one decimal: exact enough (0.05 ms) and short.
            o.put("beats", JSONArray().apply { b.forEach { put(Math.round(it * 10_000) / 10.0) } }).put("zero", g.beatZero)
        }
        g.map?.let { o.put("map", mapToJson(it)) }
        f.replaceSafely { it.writeText(o.toString()) }
    }

    fun read(f: File): Grid? = runCatching {
        if (!f.exists()) return null
        val o = JSONObject(f.readText())
        val beats = o.optJSONArray("beats")?.let { a -> DoubleArray(a.length()) { a.getDouble(it) / 1000 } }
        val ok = beats != null && beats.size >= 2 && (1 until beats.size).all { beats[it] > beats[it - 1] }
        Grid(beats?.takeIf { ok }, o.optInt("zero", 0).coerceIn(0, maxOf(0, (beats?.size ?: 1) - 1)), o.optJSONObject("map")?.let(::mapFromJson))
    }.getOrNull()

    fun mapToJson(m: SongMap): JSONObject {
        fun pct(a: FloatArray) = JSONArray().apply { a.forEach { put(Math.round(it.coerceIn(0f, 1f) * 100)) } }
        return JSONObject().put("first", m.firstBar)
            .put("loud", pct(m.loud)).put("drums", pct(m.drums)).put("bass", pct(m.bass)).put("vocals", pct(m.vocals))
            .put("sections", JSONArray().apply { m.sections.forEach { put(JSONArray().put(it.kind.name).put(it.start).put(it.end)) } })
    }

    fun mapFromJson(o: JSONObject): SongMap? = runCatching {
        fun arr(k: String) = o.getJSONArray(k).let { a -> FloatArray(a.length()) { a.getInt(it) / 100f } }
        val s = o.getJSONArray("sections")
        val loud = arr("loud"); val drums = arr("drums"); val bass = arr("bass"); val vocals = arr("vocals")
        require(drums.size == loud.size && bass.size == loud.size && vocals.size == loud.size)
        SongMap(o.getInt("first"), loud, drums, bass, vocals, (0 until s.length()).map {
            val x = s.getJSONArray(it)
            SongMap.Section(SongMap.Kind.valueOf(x.getString(0)), x.getInt(1), x.getInt(2))
        })
    }.getOrNull()
}
