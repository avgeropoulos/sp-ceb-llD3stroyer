package com.burnoutguard.core

import java.security.KeyFactory
import java.security.Signature
import java.security.spec.X509EncodedKeySpec
import java.util.Base64

/*
 * Everything the app says that can change without an app update: research
 * findings, articles, the founder's story, links and the newest app versions.
 * The copy built into the app is resources/content/content.json, written by
 * tools/build_content.py. A newer copy can be downloaded; it is used only if
 * its signature checks out against ContentConfig.PUBLIC_KEY (see ContentUpdate).
 * The iOS app has the same rules in Content.swift.
 */

/** Where updates come from. EDIT ME if you host the content somewhere else. */
object ContentConfig {
    /** The signed content file for this app. Its signature is at the same address plus ".sig". */
    val URL: String
        get() = if (Edition.current == Edition.NURSE) {
            "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/nurse/v1/content.json"
        } else {
            "https://avgeropoulos.github.io/sp-ceb-llD3stroyer/content/v1/content.json"
        }

    /** Public half of the signing key (P-256, DER, base64). */
    const val PUBLIC_KEY = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAE/Z8vomxx5l8ob9yHxbfvZHwdn9k0KhMlUbsGZHG9SRt9jMOE4tFx/gKg4K/VBetnZBEqlDh9FQCXZEawHCMWWw=="

    /** Content files with a different format number are ignored. */
    const val SUPPORTED_FORMAT = 1
}

enum class EvidenceTopic { DEFINITION, PREVALENCE, SHIFTS, SLEEP, BREAKS, RECOVERY, HELPS, CAREERS }

data class EvidenceEntry(
    val id: String, val topic: EvidenceTopic, val fields: List<String>, val tags: List<String>,
    val wording: String, val figure: String, val studied: String, val design: String,
    val citation: String, val url: String, val source: String, val causal: Boolean,
    val effect: Double? = null, val effectLow: Double? = null, val effectHigh: Double? = null,
) {
    /** "Albulescu et al., 2022" style label for source lines. */
    val shortSource: String get() = EvidenceLibrary.shortSource(citation)
}

/** A short, plain-language piece of general wellness education. */
data class Article(
    val id: String,
    val title: String,
    val summary: String,
    val minutes: Int,
    val paragraphs: List<String>,
) {
    val byline: String get() = FounderProfile.byline
}

data class AppVersionInfo(val latest: String, val minimum: String, val storeUrl: String)

data class ContentPack(
    val format: Int,
    val version: Long,
    /** "general" or "nurse"; older files have none and count as general. */
    val edition: String,
    val checkedOn: String,
    val evidence: List<EvidenceEntry>,
    val articlesDisclaimer: String,
    val articles: List<Article>,
    val founderName: String,
    val founderCredentials: String,
    val founderStory: List<FounderProfile.StoryScreen>,
    val termsUrl: String,
    val privacyUrl: String,
    val teamsEmail: String,
    /** Where "Send feedback" goes. Older content files have none; teamsEmail is used then. */
    val supportEmail: String,
    /**
     * What Shiftbloom's share cards and invites link to (docs/SHIFTBLOOM-GROWTH.md). Optional:
     * older files and Burnout Guard's have none.
     */
    val shareUrl: String? = null,
    val appVersions: Map<String, AppVersionInfo>,
    val updateMessage: String,
) {
    /** True when the app can safely use this content. */
    val isUsable: Boolean
        get() {
            if (format != ContentConfig.SUPPORTED_FORMAT || articles.isEmpty() || founderStory.size != 2) return false
            // A download must be for this app: never show nurse content in Burnout Guard, or the reverse.
            if (edition != Edition.current.key) return false
            if (!termsUrl.startsWith("https://") || !privacyUrl.startsWith("https://")) return false
            for (id in listOf("microbreaks-fatigue", "breathwork-stress")) {
                val e = evidence.firstOrNull { it.id == id } ?: return false
                val d = e.effect ?: return false
                val lo = e.effectLow ?: return false
                val hi = e.effectHigh ?: return false
                if (!(0 < lo && lo < d && d < hi)) return false
            }
            return evidence.map { it.id }.toSet().size == evidence.size
        }

    companion object {
        /** Reads a content file. Throws if it is not in the expected shape. */
        @Suppress("UNCHECKED_CAST")
        fun decode(bytes: ByteArray): ContentPack {
            val root = JsonReader.parse(bytes.toString(Charsets.UTF_8)) as Map<String, Any?>
            fun Map<String, Any?>.obj(k: String) = this[k] as Map<String, Any?>
            fun Map<String, Any?>.str(k: String) = this[k] as String
            fun Map<String, Any?>.num(k: String) = (this[k] as Double)
            fun Map<String, Any?>.strings(k: String) = (this[k] as List<Any?>).map { it as String }
            fun Map<String, Any?>.list(k: String) = (this[k] as List<Any?>).map { it as Map<String, Any?> }

            val ev = root.obj("evidence")
            val arts = root.obj("articles")
            val founder = root.obj("founder")
            val links = root.obj("links")
            return ContentPack(
                format = root.num("format").toInt(),
                version = root.num("version").toLong(),
                edition = (root["edition"] as String?) ?: "general",
                checkedOn = ev.str("checkedOn"),
                evidence = ev.list("entries").map { e ->
                    EvidenceEntry(
                        id = e.str("id"), topic = EvidenceTopic.valueOf(e.str("topic").uppercase()),
                        fields = e.strings("fields"), tags = e.strings("tags"),
                        wording = e.str("wording"), figure = e.str("figure"), studied = e.str("studied"),
                        design = e.str("design"), citation = e.str("citation"), url = e.str("url"),
                        source = e.str("source"), causal = e["causal"] as Boolean,
                        effect = e["d"] as Double?, effectLow = e["dLow"] as Double?, effectHigh = e["dHigh"] as Double?,
                    )
                },
                articlesDisclaimer = arts.str("disclaimer"),
                articles = arts.list("items").map { a ->
                    Article(a.str("id"), a.str("title"), a.str("summary"), a.num("minutes").toInt(), a.strings("paragraphs"))
                },
                founderName = founder.str("name"),
                founderCredentials = founder.str("credentials"),
                founderStory = founder.list("story").map { FounderProfile.StoryScreen(it.str("title"), it.strings("paragraphs")) },
                termsUrl = links.str("terms"),
                privacyUrl = links.str("privacy"),
                teamsEmail = links.str("teamsEmail"),
                supportEmail = (links["supportEmail"] as String?) ?: links.str("teamsEmail"),
                shareUrl = links["share"] as? String,
                appVersions = root.obj("appVersions").mapValues { (_, v) ->
                    val m = v as Map<String, Any?>
                    AppVersionInfo(m.str("latest"), m.str("minimum"), m.str("storeUrl"))
                },
                updateMessage = root.str("updateMessage"),
            )
        }
    }
}

/** The content the app is using right now: a verified download, or the built-in copy. */
object ContentLibrary {
    @Volatile private var override: ContentPack? = null

    private val generalPack: ContentPack by lazy { load("/content/content.json") }
    private val nursePack: ContentPack by lazy { load("/content/content-nurse.json") }

    /** The copy built into this app (it depends on [Edition.current]). */
    val bundled: ContentPack get() = if (Edition.current == Edition.NURSE) nursePack else generalPack

    private fun load(path: String): ContentPack {
        val stream = ContentLibrary::class.java.getResourceAsStream(path)
            ?: error("$path is missing from the app; run tools/build_content.py")
        return stream.use { ContentPack.decode(it.readBytes()) }
    }

    val current: ContentPack get() = override ?: bundled

    /** Switches to a downloaded pack. Callers must have checked it with [ContentUpdate]. */
    fun use(pack: ContentPack) {
        override = pack
    }

    fun useBundled() {
        override = null
    }
}

object ContentSignature {
    /** Checks an ECDSA P-256 / SHA-256 signature (DER, base64) against a public key (DER, base64). */
    fun isValid(data: ByteArray, signatureBase64: String, publicKeyBase64: String): Boolean = try {
        val key = KeyFactory.getInstance("EC").generatePublic(X509EncodedKeySpec(Base64.getDecoder().decode(publicKeyBase64.trim())))
        Signature.getInstance("SHA256withECDSA").run {
            initVerify(key)
            update(data)
            verify(Base64.getDecoder().decode(signatureBase64.trim()))
        }
    } catch (e: Exception) {
        false
    }
}

object ContentUpdate {
    /**
     * Returns the pack if it is signed with the given key, readable, usable and
     * newer than [currentVersion]. Otherwise null, and the app keeps what it has.
     */
    fun accept(data: ByteArray, signature: String, currentVersion: Long, publicKey: String = ContentConfig.PUBLIC_KEY): ContentPack? {
        if (!ContentSignature.isValid(data, signature, publicKey)) return null
        val pack = try { ContentPack.decode(data) } catch (e: Exception) { return null }
        return if (pack.version > currentVersion && pack.isUsable) pack else null
    }

    /** Compares dotted versions such as "1.10" and "1.9" (missing parts count as 0). */
    fun isOlder(installed: String, other: String): Boolean {
        val a = installed.split('.').map { it.toIntOrNull() ?: 0 }
        val b = other.split('.').map { it.toIntOrNull() ?: 0 }
        for (i in 0 until maxOf(a.size, b.size)) {
            val x = a.getOrElse(i) { 0 }
            val y = b.getOrElse(i) { 0 }
            if (x != y) return x < y
        }
        return false
    }
}

object EvidenceLibrary {
    val CHECKED_ON: String get() = ContentLibrary.current.checkedOn
    val all: List<EvidenceEntry> get() = ContentLibrary.current.evidence

    fun entry(id: String): EvidenceEntry? = all.firstOrNull { it.id == id }

    fun tagged(tag: String): List<EvidenceEntry> = all.filter { tag in it.tags }

    /** Entries for a professional field: those for that field first, then those for everyone. */
    fun forField(field: String?, tag: String): List<EvidenceEntry> {
        val tagged = tagged(tag)
        val own = if (field == null) emptyList() else tagged.filter { field in it.fields }
        val general = tagged.filter { "all" in it.fields && it !in own }
        return own + general
    }

    internal fun shortSource(citation: String): String {
        if (citation.startsWith("World Health Organization")) return "World Health Organization, 2019"
        if (citation.startsWith("Pew Research Center")) return "Pew Research Center, 2023"
        val first = citation.substringBefore(" ")
        val authors = citation.substringBefore(". ")
        // The publication year: the one before a journal volume (";"), else before "." or "(",
        // else the first year. Titles can mention other years.
        val year = listOf("(19|20)\\d\\d(?=;)", "(19|20)\\d\\d(?=[.(])", "(19|20)\\d\\d")
            .firstNotNullOfOrNull { Regex(it).find(citation) }?.value ?: ""
        return if ("," in authors) "$first et al., $year" else "$first, $year"
    }
}

object ArticleLibrary {
    val DISCLAIMER: String get() = ContentLibrary.current.articlesDisclaimer
    val all: List<Article> get() = ContentLibrary.current.articles
}

/** The physician founder. Edit content/founder.json, not this file. */
object FounderProfile {
    data class StoryScreen(val title: String, val paragraphs: List<String>)

    val NAME: String get() = ContentLibrary.current.founderName
    val CREDENTIALS: String get() = ContentLibrary.current.founderCredentials
    val byline: String get() = "$NAME, $CREDENTIALS"

    /** Shown as onboarding screens 2 and 3. */
    val story: List<StoryScreen> get() = ContentLibrary.current.founderStory
}
