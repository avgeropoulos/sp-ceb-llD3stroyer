package com.burnoutguard.core

import java.util.Locale
import kotlin.math.abs
import kotlin.math.floor

/**
 * A very small JSON writer, so core needs no JSON library. It only writes.
 *
 * Values may be: a Map with String keys, a List, a String, an Int, a Long,
 * a Double or a Boolean.
 */
internal object Json {

    fun string(value: String): String {
        val out = StringBuilder(value.length + 2)
        out.append('"')
        for (char in value) {
            when (char) {
                '"' -> out.append("\\\"")
                '\\' -> out.append("\\\\")
                '\n' -> out.append("\\n")
                '\r' -> out.append("\\r")
                '\t' -> out.append("\\t")
                '\b' -> out.append("\\b")
                '\u000C' -> out.append("\\f")
                else ->
                    if (char < ' ') {
                        out.append(String.format(Locale.ROOT, "\\u%04x", char.code))
                    } else {
                        out.append(char)
                    }
            }
        }
        out.append('"')
        return out.toString()
    }

    /** Whole numbers are written without a decimal point (4, not 4.0), as the iOS app does. */
    fun number(value: Double): String {
        require(value.isFinite()) { "JSON cannot hold $value" }
        return if (value == floor(value) && abs(value) < 1e15) value.toLong().toString() else value.toString()
    }

    /**
     * Human-readable JSON: two-space indent, keys in alphabetical order and
     * `"key" : value` spacing, the layout the iOS export uses.
     */
    fun pretty(value: Any?): String = StringBuilder().also { write(value, depth = 0, out = it) }.toString()

    private fun write(value: Any?, depth: Int, out: StringBuilder) {
        when (value) {
            is Map<*, *> -> {
                if (value.isEmpty()) {
                    out.append("{}")
                    return
                }
                out.append("{\n")
                val keys = value.keys.map { it as String }.sorted()
                keys.forEachIndexed { index, key ->
                    indent(depth + 1, out)
                    out.append(string(key)).append(" : ")
                    write(value[key], depth + 1, out)
                    out.append(if (index < keys.lastIndex) ",\n" else "\n")
                }
                indent(depth, out)
                out.append('}')
            }

            is List<*> -> {
                if (value.isEmpty()) {
                    out.append("[]")
                    return
                }
                out.append("[\n")
                value.forEachIndexed { index, element ->
                    indent(depth + 1, out)
                    write(element, depth + 1, out)
                    out.append(if (index < value.lastIndex) ",\n" else "\n")
                }
                indent(depth, out)
                out.append(']')
            }

            is String -> out.append(string(value))
            is Boolean -> out.append(if (value) "true" else "false")
            is Int -> out.append(value.toString())
            is Long -> out.append(value.toString())
            is Double -> out.append(number(value))
            else -> throw IllegalArgumentException("Cannot write $value as JSON")
        }
    }

    private fun indent(depth: Int, out: StringBuilder) {
        repeat(depth) { out.append("  ") }
    }
}
