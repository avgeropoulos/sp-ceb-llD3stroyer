package com.burnoutguard.core

/**
 * A small, strict JSON reader for the content file. Objects become
 * Map<String, Any?>, arrays List<Any?>, numbers Double, plus String, Boolean
 * and null. Written here so core stays free of third-party libraries.
 */
internal class JsonReader private constructor(private val text: String) {
    private var i = 0

    companion object {
        fun parse(text: String): Any? {
            val r = JsonReader(text)
            val v = r.value()
            r.ws()
            if (r.i != text.length) throw IllegalArgumentException("Trailing text at ${r.i}")
            return v
        }
    }

    private fun ws() {
        while (i < text.length && text[i] in " \t\r\n") i++
    }

    private fun value(): Any? {
        ws()
        if (i >= text.length) throw IllegalArgumentException("Unexpected end")
        return when (val c = text[i]) {
            '{' -> obj()
            '[' -> arr()
            '"' -> str()
            't' -> word("true", true)
            'f' -> word("false", false)
            'n' -> word("null", null)
            else -> if (c == '-' || c.isDigit()) num() else throw IllegalArgumentException("Unexpected '$c' at $i")
        }
    }

    private fun word(w: String, v: Any?): Any? {
        if (!text.startsWith(w, i)) throw IllegalArgumentException("Expected $w at $i")
        i += w.length
        return v
    }

    private fun num(): Double {
        val start = i
        if (text[i] == '-') i++
        while (i < text.length && (text[i].isDigit() || text[i] in ".eE+-")) i++
        return text.substring(start, i).toDouble()
    }

    private fun str(): String {
        i++ // opening quote
        val sb = StringBuilder()
        while (true) {
            if (i >= text.length) throw IllegalArgumentException("Unterminated string")
            val c = text[i++]
            when {
                c == '"' -> return sb.toString()
                c == '\\' -> {
                    when (val e = text[i++]) {
                        '"', '\\', '/' -> sb.append(e)
                        'b' -> sb.append('\b')
                        'f' -> sb.append('\u000C')
                        'n' -> sb.append('\n')
                        'r' -> sb.append('\r')
                        't' -> sb.append('\t')
                        'u' -> {
                            sb.append(text.substring(i, i + 4).toInt(16).toChar())
                            i += 4
                        }
                        else -> throw IllegalArgumentException("Bad escape \\$e")
                    }
                }
                else -> sb.append(c)
            }
        }
    }

    private fun obj(): Map<String, Any?> {
        i++
        val m = LinkedHashMap<String, Any?>()
        ws()
        if (text[i] == '}') { i++; return m }
        while (true) {
            ws()
            if (text[i] != '"') throw IllegalArgumentException("Expected key at $i")
            val k = str()
            ws()
            if (text[i++] != ':') throw IllegalArgumentException("Expected : at ${i - 1}")
            m[k] = value()
            ws()
            when (text[i++]) {
                ',' -> continue
                '}' -> return m
                else -> throw IllegalArgumentException("Expected , or } at ${i - 1}")
            }
        }
    }

    private fun arr(): List<Any?> {
        i++
        val l = ArrayList<Any?>()
        ws()
        if (text[i] == ']') { i++; return l }
        while (true) {
            l += value()
            ws()
            when (text[i++]) {
                ',' -> continue
                ']' -> return l
                else -> throw IllegalArgumentException("Expected , or ] at ${i - 1}")
            }
        }
    }
}
