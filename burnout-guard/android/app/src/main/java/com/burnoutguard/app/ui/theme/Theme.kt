package com.burnoutguard.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Typography
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import com.burnoutguard.app.AppEdition

/**
 * The same colours as the iOS app's Theme.swift (light and dark), with no
 * dynamic colour so the app looks the same on every phone.
 */
@Immutable
data class BurnoutColors(
    val accent: Color,
    val background: Color,
    val card: Color,
    val warm: Color,
    val text: Color,
    val secondaryText: Color,
    val divider: Color,
    val onAccent: Color,
)

val LightBurnoutColors = BurnoutColors(
    accent = Color(0xFF29736B), // (0.16, 0.45, 0.42)
    background = Color(0xFFF7F7F2), // (0.97, 0.97, 0.95)
    card = Color(0xFFFFFFFF),
    warm = Color(0xFFCC7840), // (0.80, 0.47, 0.25)
    text = Color(0xFF1C1D1F),
    secondaryText = Color(0xFF5C5F66),
    divider = Color(0xFFE3E3DE),
    onAccent = Color(0xFFF7F7F2),
)

val DarkBurnoutColors = BurnoutColors(
    accent = Color(0xFF73C7B8), // (0.45, 0.78, 0.72)
    background = Color(0xFF121417), // (0.07, 0.08, 0.09)
    card = Color(0xFF212429), // (0.13, 0.14, 0.16)
    warm = Color(0xFFEDA873), // (0.93, 0.66, 0.45)
    text = Color(0xFFF2F2F0),
    secondaryText = Color(0xFFA9ADB3),
    divider = Color(0xFF34373D),
    onAccent = Color(0xFF121417),
)

/**
 * Nurse Burnout Guard's own palette, the same as the iOS app's: deep berry for actions,
 * apricot for warnings, a blush-ivory page and plum-tinted text, with soft rose on dark
 * plum at night. Every text colour is at least 4.5:1 against both the page and the cards.
 */
val NurseLightColors = BurnoutColors(
    accent = Color(0xFF8E3B66),
    background = Color(0xFFFBF5F3),
    card = Color(0xFFFFFFFF),
    warm = Color(0xFFB4532A),
    text = Color(0xFF2B1F27),
    secondaryText = Color(0xFF6E5C67),
    divider = Color(0xFFF0E2E6),
    onAccent = Color(0xFFFBF5F3),
)

val NurseDarkColors = BurnoutColors(
    accent = Color(0xFFEFA6C8),
    background = Color(0xFF19131A),
    card = Color(0xFF261D27),
    warm = Color(0xFFF2B38C),
    text = Color(0xFFF7EFF3),
    secondaryText = Color(0xFFC5B4BE),
    divider = Color(0xFF3B2F3C),
    onAccent = Color(0xFF19131A),
)

val LocalBurnoutColors = staticCompositionLocalOf { LightBurnoutColors }

/** The Nurse Burnout Guard section (tab) the content is in, or null outside the tabs and in Burnout Guard. */
val LocalNurseSection = staticCompositionLocalOf<NurseSection?> { null }

/** True when the dark colours are in use (either app). */
val LocalDarkTheme = staticCompositionLocalOf { false }

/**
 * Nurse Burnout Guard's five sections (docs/NURSE-NAV.md §1), one per tab, each with its
 * own colour: a soft tint for the header band, tiles and the tab's indicator, and an ink
 * for the selected tab, eyebrows and tile titles. Every ink is at least 5.2:1 on its tint.
 */
enum class NurseSection { TODAY, PLAN, SLEEP, INSIGHTS, LEARN }

@Immutable
data class SectionColors(val tint: Color, val ink: Color)

fun sectionColors(section: NurseSection, dark: Boolean): SectionColors = when (section) {
    NurseSection.TODAY -> if (dark) SectionColors(Color(0xFF3A2419), Color(0xFFF2B38C)) else SectionColors(Color(0xFFFDEBDD), Color(0xFFA3461F))
    NurseSection.PLAN -> if (dark) SectionColors(Color(0xFF3A1F2E), Color(0xFFEFA6C8)) else SectionColors(Color(0xFFF7E3EC), Color(0xFF8E3B66))
    NurseSection.SLEEP -> if (dark) SectionColors(Color(0xFF262340), Color(0xFFC3B8F2)) else SectionColors(Color(0xFFE8E5F6), Color(0xFF54458F))
    NurseSection.INSIGHTS -> if (dark) SectionColors(Color(0xFF17302C), Color(0xFF8FD3C6)) else SectionColors(Color(0xFFDDF0EC), Color(0xFF22695F))
    NurseSection.LEARN -> if (dark) SectionColors(Color(0xFF332A14), Color(0xFFE8C877)) else SectionColors(Color(0xFFFBF0D5), Color(0xFF7A5C0E))
}

/** Material's type scale in the edition's font (Nunito for nurses, the system font otherwise). */
private fun typography(family: FontFamily?): Typography {
    val base = Typography()
    if (family == null) return base
    fun TextStyle.f() = copy(fontFamily = family)
    return Typography(
        displayLarge = base.displayLarge.f(), displayMedium = base.displayMedium.f(), displaySmall = base.displaySmall.f(),
        headlineLarge = base.headlineLarge.f(), headlineMedium = base.headlineMedium.f(), headlineSmall = base.headlineSmall.f(),
        titleLarge = base.titleLarge.f(), titleMedium = base.titleMedium.f(), titleSmall = base.titleSmall.f(),
        bodyLarge = base.bodyLarge.f(), bodyMedium = base.bodyMedium.f(), bodySmall = base.bodySmall.f(),
        labelLarge = base.labelLarge.f(), labelMedium = base.labelMedium.f(), labelSmall = base.labelSmall.f(),
    )
}

private fun scheme(c: BurnoutColors, dark: Boolean): ColorScheme {
    val base = if (dark) darkColorScheme() else lightColorScheme()
    return base.copy(
        primary = c.accent,
        onPrimary = c.onAccent,
        primaryContainer = c.accent.copy(alpha = 0.18f),
        onPrimaryContainer = c.text,
        secondary = c.accent,
        onSecondary = c.onAccent,
        secondaryContainer = c.accent.copy(alpha = 0.18f),
        onSecondaryContainer = c.text,
        tertiary = c.warm,
        background = c.background,
        onBackground = c.text,
        surface = c.background,
        onSurface = c.text,
        surfaceVariant = c.card,
        onSurfaceVariant = c.secondaryText,
        surfaceContainerLowest = c.card,
        surfaceContainerLow = c.card,
        surfaceContainer = c.card,
        surfaceContainerHigh = c.card,
        surfaceContainerHighest = c.card,
        outline = c.secondaryText,
        outlineVariant = c.divider,
    )
}

@Composable
fun BurnoutGuardTheme(
    darkTheme: Boolean = isSystemInDarkTheme(),
    nurse: Boolean = AppEdition.isNurse,
    content: @Composable () -> Unit,
) {
    val colors = when {
        nurse && darkTheme -> NurseDarkColors
        nurse -> NurseLightColors
        darkTheme -> DarkBurnoutColors
        else -> LightBurnoutColors
    }
    val type = remember(nurse) { typography(if (nurse) EditionFontFamily else null) }
    androidx.compose.runtime.CompositionLocalProvider(LocalBurnoutColors provides colors, LocalDarkTheme provides darkTheme) {
        MaterialTheme(colorScheme = scheme(colors, darkTheme), typography = type) {
            // Text without an explicit colour follows the theme (there is no Surface at the root).
            androidx.compose.runtime.CompositionLocalProvider(
                androidx.compose.material3.LocalContentColor provides colors.text,
                content = content,
            )
        }
    }
}

object Burnout {
    val colors: BurnoutColors
        @Composable get() = LocalBurnoutColors.current

    /** True when the dark colours are in use. */
    val isDark: Boolean
        @Composable get() = LocalDarkTheme.current

    /** A Nurse Burnout Guard section's tint and ink, light or dark as the theme is. */
    @Composable
    fun section(section: NurseSection): SectionColors = sectionColors(section, LocalDarkTheme.current)

    /** The colours of the tab the content is in, or null outside Nurse Burnout Guard's tabs. */
    val currentSection: SectionColors?
        @Composable get() = LocalNurseSection.current?.let { sectionColors(it, LocalDarkTheme.current) }
}
