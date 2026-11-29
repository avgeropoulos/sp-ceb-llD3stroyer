package com.burnoutguard.core

import java.io.File
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class ContentTest {
    private val dir = File(System.getProperty("contentFixtures"))
    private val testKey = File(dir, "test-public-key.txt").readText().trim()

    private fun data(name: String) = File(dir, "$name.json").readBytes()
    private fun sig(name: String) = File(dir, "$name.json.sig").readText()

    @After
    fun reset() = ContentLibrary.useBundled()

    @Test
    fun builtInContentLoadsAndMatchesIos() {
        val pack = ContentLibrary.bundled
        assertTrue(pack.isUsable)
        assertEquals(8, pack.articles.size)
        assertEquals(2, pack.founderStory.size)
        assertNotNull(pack.appVersions["android"])
        assertEquals(0.50, EvidenceLibrary.entry("microbreaks-fatigue")!!.effectHigh!!, 0.0)
        // The Android copy must be byte-for-byte the iOS copy.
        val ios = File(System.getProperty("contentFixtures"), "../../../Sources/BurnoutGuardCore/Resources/content.json")
        assertTrue(ios.readBytes().contentEquals(ContentLibrary::class.java.getResourceAsStream("/content/content.json")!!.readBytes()))
    }

    @Test
    fun usingAPackChangesWhatTheAppShowsAndCanBeUndone() {
        ContentLibrary.use(ContentPack.decode(data("valid-newer")))
        assertEquals("Dr. Updated Name", FounderProfile.NAME)
        assertEquals("Updated title from a content update", ArticleLibrary.all.first().title)
        assertEquals("updated@example.com", ContentLibrary.current.teamsEmail)
        ContentLibrary.useBundled()
        assertEquals(ContentLibrary.bundled.founderName, FounderProfile.NAME)
    }

    @Test
    fun signedUpdatesAreAcceptedOnlyWhenValidAndNewer() {
        val current = ContentLibrary.bundled.version
        assertNotNull(ContentUpdate.accept(data("valid-newer"), sig("valid-newer"), current, testKey))
        assertNull("already have it", ContentUpdate.accept(data("valid-newer"), sig("valid-newer"), current + 1, testKey))
        assertNull("real key rejects test signature", ContentUpdate.accept(data("valid-newer"), sig("valid-newer"), current))
        for (name in listOf("tampered", "older", "missing-engine-entry", "future-format")) {
            assertNull(name, ContentUpdate.accept(data(name), sig(name), current, testKey))
        }
        assertNull(ContentUpdate.accept("not json".toByteArray(), "AAAA", 0, testKey))
        assertFalse(ContentPack.decode(data("missing-engine-entry")).isUsable)
    }

    @Test
    fun olderContentWithoutSupportEmailFallsBackToTeamsEmail() {
        val text = String(data("valid-newer")).replace(Regex("\\s*\"supportEmail\": \"[^\"]*\",?"), "")
        val pack = ContentPack.decode(text.toByteArray())
        assertEquals(pack.teamsEmail, pack.supportEmail)
        assertTrue(pack.isUsable)
    }

    @Test
    fun shortSourceUsesThePublicationYear() {
        assertEquals("Shanafelt et al., 2025", EvidenceLibrary.entry("prevalence-physicians")!!.shortSource)
        assertEquals("Albulescu et al., 2022", EvidenceLibrary.entry("microbreaks-fatigue")!!.shortSource)
        assertEquals("Pew Research Center, 2023", EvidenceLibrary.entry("unused-pto")!!.shortSource)
    }

    @Test
    fun versionComparison() {
        assertTrue(ContentUpdate.isOlder("1.0", "1.1"))
        assertTrue(ContentUpdate.isOlder("1.9", "1.10"))
        assertFalse(ContentUpdate.isOlder("1.0", "1.0.0"))
        assertFalse(ContentUpdate.isOlder("2.0", "1.9.9"))
    }

    @Test
    fun readerHandlesEscapesAndRejectsJunk() {
        @Suppress("UNCHECKED_CAST")
        val m = JsonReader.parse("""{"a":"x\"yé\n","b":[1,-2.5e1,true,null]}""") as Map<String, Any?>
        assertEquals("x\"yé\n", m["a"])
        assertEquals(listOf(1.0, -25.0, true, null), m["b"])
        try {
            JsonReader.parse("{\"a\":1} trailing")
            throw AssertionError("should fail")
        } catch (e: IllegalArgumentException) {
            // expected
        }
    }
}
