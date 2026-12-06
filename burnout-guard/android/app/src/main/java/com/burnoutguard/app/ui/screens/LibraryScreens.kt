package com.burnoutguard.app.ui.screens

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.widget.Toast
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.core.net.toUri
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppLazyScreen
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.NavRow
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SectionTitle
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.fullDate
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.Article
import com.burnoutguard.core.ArticleLibrary
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.EvidenceTopic

/** Opens [url] in the user's browser. The app itself never goes online. */
fun openUrl(context: Context, url: String) {
    try {
        context.startActivity(Intent(Intent.ACTION_VIEW, url.toUri()).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
    } catch (_: ActivityNotFoundException) {
        Toast.makeText(context, R.string.settings_no_app, Toast.LENGTH_LONG).show()
    }
}

private val TOPIC_ORDER = listOf(
    EvidenceTopic.DEFINITION to R.string.topic_definition,
    EvidenceTopic.PREVALENCE to R.string.topic_prevalence,
    EvidenceTopic.SHIFTS to R.string.topic_shifts,
    EvidenceTopic.SLEEP to R.string.topic_sleep,
    EvidenceTopic.BREAKS to R.string.topic_breaks,
    EvidenceTopic.RECOVERY to R.string.topic_recovery,
    EvidenceTopic.HELPS to R.string.topic_helps,
)

@Composable
fun LibraryScreen(
    onOpenArticle: (String) -> Unit,
    onOpenSource: (String) -> Unit,
    /** Nurse Burnout Guard: "What the research shows" (the burnout map's charts). */
    onOpenResearch: (() -> Unit)? = null,
    /** Nurse Burnout Guard: "What helps: ranked for you", the first row of the nurse section. */
    onOpenWhatHelps: (() -> Unit)? = null,
    /** Nurse Burnout Guard: "Plan sleep around your next shift", in the "Shifts and staffing" card. */
    onOpenShiftSleep: (() -> Unit)? = null,
) {
    AppScreen(title = stringResource(R.string.tab_library)) {
        LibraryContent(onOpenArticle, onOpenSource, onOpenResearch, onOpenWhatHelps, onOpenShiftSleep)
    }
}

/** The Library screen without its title (Nurse Burnout Guard shows it under Learn). */
@Composable
fun LibraryContent(
    onOpenArticle: (String) -> Unit,
    onOpenSource: (String) -> Unit,
    onOpenResearch: (() -> Unit)? = null,
    onOpenWhatHelps: (() -> Unit)? = null,
    onOpenShiftSleep: (() -> Unit)? = null,
) {
    val context = EvidenceLibrary.tagged("context")
    run {
        SectionTitle(stringResource(R.string.library_by_numbers))
        TOPIC_ORDER.forEach { (topic, heading) ->
            val entries = context.filter { it.topic == topic }
            if (entries.isNotEmpty()) {
                BgCard(spacing = 4) {
                    Text(
                        stringResource(heading),
                        style = MaterialTheme.typography.titleSmall,
                        fontWeight = FontWeight.SemiBold,
                        color = Burnout.currentSection?.ink ?: Burnout.colors.accent,
                    )
                    EvidenceList(entries, onOpenSource)
                    if (topic == EvidenceTopic.SHIFTS && onOpenShiftSleep != null) {
                        CardDivider()
                        NavRow(stringResource(R.string.sleep_card_title), onOpenShiftSleep, color = Burnout.colors.accent)
                    }
                }
            }
        }

        if (onOpenWhatHelps != null) {
            LibraryNavCard(stringResource(R.string.helps_library_title), stringResource(R.string.helps_library_body), onOpenWhatHelps)
        }
        if (onOpenResearch != null) {
            LibraryNavCard(stringResource(R.string.library_research), stringResource(R.string.library_research_body), onOpenResearch)
        }

        SectionTitle(stringResource(R.string.library_articles), Modifier.padding(top = 8.dp))
        ArticleLibrary.all.forEach { article -> ArticleRow(article) { onOpenArticle(article.id) } }
        WellnessDisclaimer()
    }
}

@Composable
private fun LibraryNavCard(title: String, body: String, onClick: () -> Unit) {
    BgCard(
        Modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(role = Role.Button, onClick = onClick),
        spacing = 4,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                SecondaryText(body, Modifier.padding(top = 4.dp))
            }
            DecorativeIcon(R.drawable.ic_chevron_right, tint = Burnout.colors.secondaryText)
        }
    }
}

@Composable
private fun ArticleRow(article: Article, onClick: () -> Unit) {
    BgCard(
        Modifier
            .clip(RoundedCornerShape(18.dp))
            .clickable(role = Role.Button, onClick = onClick),
        spacing = 4,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                Text(article.title, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold)
                SecondaryText(article.summary, Modifier.padding(top = 4.dp))
                SecondaryText(
                    pluralStringResource(R.plurals.article_minutes, article.minutes, article.minutes),
                    Modifier.padding(top = 4.dp),
                    small = true,
                )
            }
            DecorativeIcon(R.drawable.ic_chevron_right, tint = Burnout.colors.secondaryText)
        }
    }
}

@Composable
fun ArticleScreen(articleId: String, onBack: () -> Unit) {
    val article = ArticleLibrary.all.firstOrNull { it.id == articleId }
    AppScreen(title = article?.title, onBack = onBack) {
        if (article == null) return@AppScreen
        SecondaryText(
            stringResource(
                R.string.article_byline,
                article.byline,
                pluralStringResource(R.plurals.article_minutes, article.minutes, article.minutes),
            )
        )
        article.paragraphs.forEach { paragraph ->
            Text(paragraph, style = MaterialTheme.typography.bodyLarge.copy(lineHeight = MaterialTheme.typography.bodyLarge.lineHeight * 1.15f))
        }
        CardDivider()
        SecondaryText(ArticleLibrary.DISCLAIMER, small = true)
    }
}

/** Every published source behind the app's numbers. Opens at [focusId] when given. */
@Composable
fun SourcesScreen(focusId: String?, onBack: () -> Unit) {
    val context = LocalContext.current
    // Several ids ("a,b", as from Three good things' "See the research"): just those entries.
    val only = focusId?.split(',')?.takeIf { it.size > 1 }
    val entries = if (only == null) EvidenceLibrary.all else EvidenceLibrary.all.filter { it.id in only }
    val state = rememberLazyListState()
    LaunchedEffect(focusId) {
        val index = entries.indexOfFirst { it.id == focusId }
        // +2: the title and the header come first.
        if (index >= 0) state.scrollToItem(index + 2)
    }
    val checked = DayKey.parse(EvidenceLibrary.CHECKED_ON)?.fullDate() ?: EvidenceLibrary.CHECKED_ON

    AppLazyScreen(title = stringResource(R.string.sources_title), onBack = onBack, state = state) {
        item { SecondaryText(stringResource(R.string.sources_header, checked)) }
        entries.forEach { entry ->
            item(key = entry.id) {
                BgCard(spacing = 8) {
                    Text(entry.wording, style = MaterialTheme.typography.bodyLarge)
                    Text(entry.figure, style = MaterialTheme.typography.bodyMedium, fontWeight = FontWeight.SemiBold)
                    SecondaryText(stringResource(R.string.sources_studied, entry.studied))
                    SecondaryText(stringResource(R.string.sources_design, entry.design))
                    SecondaryText(entry.citation, small = true)
                    val openDescription = stringResource(R.string.sources_open_cd, entry.shortSource)
                    Row(
                        Modifier
                            .fillMaxWidth()
                            .heightIn(min = 48.dp)
                            .clickable(role = Role.Button) { openUrl(context, entry.url) }
                            .semantics(mergeDescendants = true) { contentDescription = openDescription },
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        Text(
                            stringResource(R.string.sources_open),
                            color = Burnout.colors.accent,
                            style = MaterialTheme.typography.bodyLarge,
                            modifier = Modifier.weight(1f, fill = false),
                        )
                        DecorativeIcon(R.drawable.ic_open_in_new, Modifier.padding(start = 6.dp).size(18.dp))
                    }
                    SecondaryText(stringResource(R.string.sources_read_in, entry.source), small = true)
                }
            }
        }
        item { WellnessDisclaimer() }
    }
}
