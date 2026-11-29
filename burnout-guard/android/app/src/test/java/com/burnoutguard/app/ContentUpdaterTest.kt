package com.burnoutguard.app

import com.burnoutguard.app.content.ContentFetcher
import com.burnoutguard.app.content.ContentUpdater
import com.burnoutguard.core.ContentConfig
import com.burnoutguard.core.ContentLibrary
import com.burnoutguard.core.ContentPack
import com.burnoutguard.core.FounderProfile
import java.io.File
import java.io.IOException
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

/** Plain JVM tests of content downloads, using the signed fixtures and the TEST key. */
class ContentUpdaterTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val fixtures = File(System.getProperty("contentFixtures") ?: error("contentFixtures is not set (see app/build.gradle.kts)"))
    private val testKey = File(fixtures, "test-public-key.txt").readText().trim()
    private val bundledVersion get() = ContentLibrary.bundled.version

    private fun data(name: String) = File(fixtures, "$name.json").readBytes()
    private fun sig(name: String) = File(fixtures, "$name.json.sig").readBytes()

    /** Serves one fixture at ContentConfig.URL, counting requests; or fails every request. */
    private class FakeFetcher(var fixture: String?, private val dir: File) : ContentFetcher {
        val requests = mutableListOf<String>()
        override fun fetch(url: String): ByteArray {
            requests += url
            val name = fixture ?: throw IOException("offline")
            return when (url) {
                ContentConfig.URL -> File(dir, "$name.json").readBytes()
                ContentConfig.URL + ".sig" -> File(dir, "$name.json.sig").readBytes()
                else -> throw IOException("unexpected $url")
            }
        }
    }

    private lateinit var dir: File
    private var now = 1_800_000_000_000L

    private fun updater(fetcher: ContentFetcher) =
        ContentUpdater(dir, fetcher, publicKey = testKey, clock = { now }, io = Dispatchers.Unconfined)

    @Before
    fun setUp() {
        ContentLibrary.useBundled()
        dir = File(temp.root, "content")
    }

    @After
    fun reset() = ContentLibrary.useBundled()

    // Downloads

    @Test
    fun validNewerPackSignedWithTheKeyIsUsedAndSaved() = runBlocking {
        val fetcher = FakeFetcher("valid-newer", fixtures)
        val updater = updater(fetcher).apply { loadSaved() }
        assertEquals(bundledVersion, updater.contentVersion.value)

        assertEquals(ContentUpdater.Result.UPDATED, updater.checkNow())
        assertEquals(ContentLibrary.bundled.version + 1, ContentLibrary.current.version)
        assertEquals(ContentLibrary.bundled.version + 1, updater.contentVersion.value)
        assertEquals("Dr. Updated Name", FounderProfile.NAME)
        assertEquals(now, updater.lastChecked.value)
        assertTrue(data("valid-newer").contentEquals(File(dir, "content.json").readBytes()))
        assertTrue(sig("valid-newer").contentEquals(File(dir, "content.json.sig").readBytes()))
        assertFalse(File(dir, "content.json.tmp").exists())
        // Exactly the file and its signature, with nothing added to the address.
        assertEquals(listOf(ContentConfig.URL, ContentConfig.URL + ".sig"), fetcher.requests)
    }

    @Test
    fun tamperedPackIsIgnored() = runBlocking {
        val updater = updater(FakeFetcher("tampered", fixtures)).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkNow())
        assertEquals(bundledVersion, ContentLibrary.current.version)
        assertEquals(bundledVersion, updater.contentVersion.value)
        assertFalse(File(dir, "content.json").exists())
    }

    @Test
    fun olderPackIsIgnored() = runBlocking {
        val updater = updater(FakeFetcher("older", fixtures)).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkNow())
        assertEquals(bundledVersion, ContentLibrary.current.version)
        assertFalse(File(dir, "content.json").exists())
    }

    @Test
    fun packSignedWithTheTestKeyIsRejectedByTheRealKey() = runBlocking {
        val updater = ContentUpdater(dir, FakeFetcher("valid-newer", fixtures), clock = { now }, io = Dispatchers.Unconfined)
        updater.loadSaved()
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkNow())
        assertEquals(bundledVersion, ContentLibrary.current.version)
    }

    @Test
    fun theSamePackIsNotUsedTwice() = runBlocking {
        val updater = updater(FakeFetcher("valid-newer", fixtures)).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.UPDATED, updater.checkNow())
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkNow())
    }

    @Test
    fun failedDownloadKeepsCurrentContentSilently() = runBlocking {
        val updater = updater(FakeFetcher(null, fixtures)).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.FAILED, updater.checkNow())
        assertEquals(bundledVersion, ContentLibrary.current.version)
        assertNull(updater.lastChecked.value)
    }

    // Saved copy at start

    @Test
    fun savedCopyIsUsedAtNextStart() = runBlocking {
        updater(FakeFetcher("valid-newer", fixtures)).apply { loadSaved() }.checkNow()
        ContentLibrary.useBundled() // a fresh process

        val next = updater(FakeFetcher(null, fixtures))
        next.loadSaved()
        assertEquals(ContentLibrary.bundled.version + 1, ContentLibrary.current.version)
        assertEquals(ContentLibrary.bundled.version + 1, next.contentVersion.value)
        assertEquals(now, next.lastChecked.value)
    }

    @Test
    fun corruptedSavedCopyIsDeleted() {
        dir.mkdirs()
        File(dir, "content.json").writeBytes(data("valid-newer").copyOf(500))
        File(dir, "content.json.sig").writeBytes(sig("valid-newer"))

        updater(FakeFetcher(null, fixtures)).loadSaved()
        assertEquals(bundledVersion, ContentLibrary.current.version)
        assertFalse(File(dir, "content.json").exists())
        assertFalse(File(dir, "content.json.sig").exists())
    }

    @Test
    fun tamperedOrOlderSavedCopyIsDeleted() {
        for (name in listOf("tampered", "older")) {
            dir.mkdirs()
            File(dir, "content.json").writeBytes(data(name))
            File(dir, "content.json.sig").writeBytes(sig(name))
            updater(FakeFetcher(null, fixtures)).loadSaved()
            assertEquals(name, bundledVersion, ContentLibrary.current.version)
            assertFalse(name, File(dir, "content.json").exists())
        }
    }

    @Test
    fun savedCopyWithoutSignatureIsDeleted() {
        dir.mkdirs()
        File(dir, "content.json").writeBytes(data("valid-newer"))
        updater(FakeFetcher(null, fixtures)).loadSaved()
        assertEquals(bundledVersion, ContentLibrary.current.version)
        assertFalse(File(dir, "content.json").exists())
    }

    // Throttle

    @Test
    fun checksAtMostOnceEvery24Hours() = runBlocking {
        val fetcher = FakeFetcher("older", fixtures)
        val updater = updater(fetcher).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkIfDue())
        assertEquals(2, fetcher.requests.size)

        now += 23L * 60 * 60 * 1000
        assertNull(updater.checkIfDue())
        assertEquals(2, fetcher.requests.size)

        now += 60L * 60 * 1000
        assertEquals(ContentUpdater.Result.UP_TO_DATE, updater.checkIfDue())
        assertEquals(4, fetcher.requests.size)
    }

    @Test
    fun failedCheckAlsoWaits24HoursSoThereIsNoRetryLoop() = runBlocking {
        val fetcher = FakeFetcher(null, fixtures)
        val updater = updater(fetcher).apply { loadSaved() }
        assertEquals(ContentUpdater.Result.FAILED, updater.checkIfDue())
        repeat(5) { assertNull(updater.checkIfDue()) }
        assertEquals(1, fetcher.requests.size)
    }

    @Test
    fun throttleSurvivesARestart() = runBlocking {
        updater(FakeFetcher("older", fixtures)).apply { loadSaved() }.checkIfDue()
        now += 60L * 60 * 1000
        val fetcher = FakeFetcher("older", fixtures)
        val restarted = updater(fetcher).apply { loadSaved() }
        assertFalse(restarted.isDue())
        assertNull(restarted.checkIfDue())
        assertTrue(fetcher.requests.isEmpty())
    }

    // Links

    @Test
    fun linksFollowTheContentInUse() {
        val bundled = ContentLibrary.bundled
        assertEquals(bundled.termsUrl, AppLinks.TERMS)
        assertEquals(bundled.privacyUrl, AppLinks.PRIVACY)
        assertEquals(bundled.teamsEmail, AppLinks.TEAMS_EMAIL)

        val updated = ContentPack.decode(data("valid-newer")).copy(
            termsUrl = "https://example.org/new-terms",
            privacyUrl = "https://example.org/new-privacy",
        )
        ContentLibrary.use(updated)
        assertEquals("https://example.org/new-terms", AppLinks.TERMS)
        assertEquals("https://example.org/new-privacy", AppLinks.PRIVACY)
        assertEquals("updated@example.com", AppLinks.TEAMS_EMAIL)

        ContentLibrary.useBundled()
        assertEquals(bundled.teamsEmail, AppLinks.TEAMS_EMAIL)
    }
}
