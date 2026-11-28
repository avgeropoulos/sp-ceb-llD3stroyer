package com.burnoutguard.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.ColorScheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.graphics.Color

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

val LocalBurnoutColors = staticCompositionLocalOf { LightBurnoutColors }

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
fun BurnoutGuardTheme(darkTheme: Boolean = isSystemInDarkTheme(), content: @Composable () -> Unit) {
    val colors = if (darkTheme) DarkBurnoutColors else LightBurnoutColors
    androidx.compose.runtime.CompositionLocalProvider(LocalBurnoutColors provides colors) {
        MaterialTheme(colorScheme = scheme(colors, darkTheme)) {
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
}
