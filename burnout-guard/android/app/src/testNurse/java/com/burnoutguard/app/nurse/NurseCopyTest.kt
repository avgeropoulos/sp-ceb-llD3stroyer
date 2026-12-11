package com.burnoutguard.app.nurse

import android.content.Context
import androidx.datastore.preferences.core.PreferenceDataStoreFactory
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.burnoutguard.app.R
import com.burnoutguard.app.data.NurseToolsRepository
import com.burnoutguard.core.Credential
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.NurseToolsRecord
import java.io.File
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.runBlocking
import org.json.JSONArray
import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Assert.fail
import org.junit.Test
import org.junit.runner.RunWith

/**
 * docs/SHIFTBLOOM-TRUST.md SB-01: every string the nurse app shows is US English, says
 * "Shiftbloom" and has no em dash. Every string and plural resolved with the nurse app's own
 * resources, and the nurse content pack, are checked. There is no allowlist.
 */
@RunWith(AndroidJUnit4::class)
class NurseCopyTest {
    private val context: Context get() = ApplicationProvider.getApplicationContext()

    private fun problem(text: String): String? = BANNED.find(text)?.value

    @Test
    fun everyNurseStringIsUsEnglishShiftbloomAndHasNoEmDash() {
        val res = context.resources
        val found = mutableListOf<String>()
        var checked = 0
        for (field in R.string::class.java.fields) {
            val text = res.getString(field.getInt(null))
            checked++
            problem(text)?.let { found += "${field.name}: \"$it\" in \"$text\"" }
        }
        for (field in R.plurals::class.java.fields) {
            for (quantity in listOf(1, 2)) {
                val text = res.getQuantityText(field.getInt(null), quantity).toString()
                checked++
                problem(text)?.let { found += "${field.name} ($quantity): \"$it\" in \"$text\"" }
            }
        }
        assertTrue("checked $checked strings", checked > 1000)
        if (found.isNotEmpty()) fail("Nurse strings that break SB-01:\n" + found.joinToString("\n"))
        assertEquals("Shiftbloom", context.getString(R.string.app_name))
    }

    @Test
    fun theNurseContentPackIsUsEnglishShiftbloomAndHasNoEmDash() {
        val text = NurseCopyTest::class.java.getResourceAsStream("/content/content-nurse.json")!!.use { it.readBytes().toString(Charsets.UTF_8) }
        val found = mutableListOf<String>()
        fun walk(value: Any?, path: String) {
            when (value) {
                is JSONObject -> value.keys().forEach { walk(value.get(it), "$path.$it") }
                is JSONArray -> for (i in 0 until value.length()) walk(value.get(i), "$path[$i]")
                is String -> problem(value)?.let { found += "$path: \"$it\"" }
            }
        }
        val root = JSONObject(text)
        // Articles, evidence wording, the founder story and the update message.
        for (key in listOf("articles", "evidence", "founder", "updateMessage")) assertTrue(key, root.has(key))
        walk(root, "")
        if (found.isNotEmpty()) fail("Nurse content that breaks SB-01:\n" + found.joinToString("\n"))
    }

    @Test
    fun thePatternsCatchWhatTheyShould() {
        for (bad in listOf("RN licence", "Burnout Guard", "a — b", "Cancelled", "honour", "your favourite", "practise", "expiry date")) {
            assertTrue(bad, problem(bad) != null)
        }
        for (good in listOf("RN license", "Shiftbloom", "practice", "canceled", "licensed", "honor")) {
            assertEquals(good, null, problem(good))
        }
    }

    /** SB-01: once, a saved "RN licence" becomes "RN license"; other text stays as the user wrote it. */
    @Test
    fun savedLicenceNamesAreRenamedOnce() {
        val dir = File(context.cacheDir, "copy-test-${System.nanoTime()}").apply { mkdirs() }
        val scope = CoroutineScope(SupervisorJob() + Dispatchers.IO)
        try {
            val repo = NurseToolsRepository(PreferenceDataStoreFactory.create(scope = scope) { File(dir, "tools.preferences_pb") })
            val day = DayKey(2027, 6, 30)
            runBlocking {
                repo.update {
                    NurseToolsRecord(
                        credentials = listOf(
                            Credential("rn", "RN licence", day),
                            Credential("lpn", "LPN/LVN licence", day),
                            Credential("notes", "RN Licence notes", day),
                        ),
                    )
                }
                repo.migrateUsSpelling()
                assertEquals(listOf("RN license", "LPN/LVN license", "RN Licence notes"), repo.current().credentials.map { it.name })
                // Only once: a name typed after the update is the user's own.
                repo.update { it.copy(credentials = it.credentials + Credential("again", "RN licence", day)) }
                repo.migrateUsSpelling()
                assertEquals("RN licence", repo.current().credentials.first { it.id == "again" }.name)
            }
        } finally {
            scope.cancel()
            dir.deleteRecursively()
        }
    }

    companion object {
        /** SB-01's scan: the name, the em dash and the British spellings, on whole words. "license" and "practice" pass. */
        val BANNED = Regex(
            "Burnout Guard|—|\\b(licen[c]e\\w*|honour\\w*|colour\\w*|favourite\\w*|cancelled|cancelling|practis\\w*|centre\\w*|" +
                "expiry|programme\\w*|whilst|towards|behaviour\\w*|organis\\w*|recognis\\w*|realis\\w*|labelled|judgement\\w*|" +
                "catalogue\\w*|defence|travell\\w*|counsell\\w*|modell\\w*|enrol|fulfil)\\b",
            RegexOption.IGNORE_CASE,
        )
    }
}
