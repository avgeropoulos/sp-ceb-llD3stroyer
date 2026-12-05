package com.burnoutguard.app.ui.components

import androidx.annotation.DrawableRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.WindowInsetsSides
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.only
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsBottomHeight
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.theme.LocalNurseSection

/*
 * Nurse Burnout Guard's sections (docs/NURSE-NAV.md): the tinted header at the top of
 * each tab, eyebrows in the section's ink, and the tiles that lead from one section to another.
 */

/**
 * A tab's screen: a full-width header band in the [section]'s tint (title, the gear that
 * opens Settings, a subtitle and the tab's illustration) that scrolls away with the cards below.
 */
@Composable
fun NurseTabScreen(
    section: NurseSection,
    title: String,
    subtitle: String,
    onOpenSettings: () -> Unit,
    illustration: Illustration? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    androidx.compose.runtime.CompositionLocalProvider(LocalNurseSection provides section) {
        TabScreenBody(section, title, subtitle, onOpenSettings, illustration, content)
    }
}

@Composable
private fun TabScreenBody(
    section: NurseSection,
    title: String,
    subtitle: String,
    onOpenSettings: () -> Unit,
    illustration: Illustration?,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .verticalScroll(rememberScrollState()),
    ) {
        SectionHeader(section, title, subtitle, onOpenSettings, illustration)
        Column(
            Modifier
                .fillMaxWidth()
                .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Horizontal))
                .padding(horizontal = 20.dp)
                .padding(top = 16.dp, bottom = 24.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp),
        ) {
            content()
            Spacer(Modifier.windowInsetsBottomHeight(WindowInsets.navigationBars))
        }
    }
}

/** The tinted band: title and gear on one row, the subtitle and the illustration under them. */
@Composable
fun SectionHeader(
    section: NurseSection,
    title: String,
    subtitle: String,
    onOpenSettings: () -> Unit,
    illustration: Illustration? = null,
) {
    val colors = Burnout.section(section)
    Column(
        Modifier
            .fillMaxWidth()
            .background(colors.tint, RoundedCornerShape(bottomStart = 24.dp, bottomEnd = 24.dp))
            // The tint runs up behind the status bar; the words stay below it.
            .windowInsetsPadding(WindowInsets.safeDrawing.only(WindowInsetsSides.Top + WindowInsetsSides.Horizontal))
            .padding(start = 20.dp, end = 8.dp, top = 12.dp, bottom = 16.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                title,
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.Bold,
                color = Burnout.colors.text,
                modifier = Modifier.weight(1f).padding(vertical = 4.dp).semantics { heading() },
            )
            IconButton(onClick = onOpenSettings, modifier = Modifier.size(48.dp)) {
                Icon(
                    painterResource(R.drawable.ic_settings),
                    contentDescription = stringResource(R.string.tab_settings),
                    tint = colors.ink,
                )
            }
        }
        Row(Modifier.padding(end = 12.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(
                subtitle,
                style = MaterialTheme.typography.bodyLarge,
                color = Burnout.colors.secondaryText,
                modifier = Modifier.weight(1f).padding(end = 8.dp),
            )
            if (illustration != null && illustrationsShown()) {
                Image(
                    painter = painterResource(illustration.drawable),
                    contentDescription = null,
                    contentScale = ContentScale.Fit,
                    modifier = Modifier.height(72.dp).widthIn(max = 120.dp),
                )
            }
        }
    }
}

/** A card's small heading in its section's ink. */
@Composable
fun Eyebrow(text: String, section: NurseSection, modifier: Modifier = Modifier) {
    Text(
        text,
        color = Burnout.section(section).ink,
        style = MaterialTheme.typography.labelLarge,
        fontWeight = FontWeight.Bold,
        modifier = modifier.semantics { heading() },
    )
}

/** A square-ish tile in a section's tint, with the icon in a soft circle and the title in its ink. */
@Composable
fun SectionTile(
    title: String,
    @DrawableRes icon: Int,
    section: NurseSection,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    line: String? = null,
    minHeight: Int = 96,
) {
    val colors = Burnout.section(section)
    Column(
        modifier
            .heightIn(min = minHeight.dp)
            .clip(RoundedCornerShape(18.dp))
            .background(colors.tint)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(14.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Box(
            Modifier.size(36.dp).background(Burnout.colors.card.copy(alpha = if (Burnout.isDark) 0.18f else 0.75f), CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            DecorativeIcon(icon, Modifier.size(20.dp), tint = colors.ink)
        }
        Spacer(Modifier.weight(1f, fill = false))
        Text(title, color = colors.ink, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
        if (line != null) Text(line, color = Burnout.colors.text, style = MaterialTheme.typography.bodyMedium)
    }
}

/** A wide tile: icon, title and an optional line on one row, with a chevron. */
@Composable
fun SectionRowTile(
    title: String,
    @DrawableRes icon: Int,
    section: NurseSection,
    onClick: () -> Unit,
    modifier: Modifier = Modifier,
    line: String? = null,
) {
    val colors = Burnout.section(section)
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = 64.dp)
            .clip(RoundedCornerShape(18.dp))
            .background(colors.tint)
            .clickable(role = Role.Button, onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            Modifier.size(36.dp).background(Burnout.colors.card.copy(alpha = if (Burnout.isDark) 0.18f else 0.75f), CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            DecorativeIcon(icon, Modifier.size(20.dp), tint = colors.ink)
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(title, color = colors.ink, style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold)
            if (line != null) Text(line, color = Burnout.colors.text, style = MaterialTheme.typography.bodyMedium)
        }
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = colors.ink)
    }
}
