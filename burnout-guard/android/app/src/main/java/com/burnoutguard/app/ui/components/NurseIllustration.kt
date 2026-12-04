package com.burnoutguard.app.ui.components

import androidx.annotation.DrawableRes
import androidx.compose.foundation.Image
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R

/**
 * The nurse app's illustrations (the SVG sources are in art/nurse). Burnout Guard has
 * none: its illus_* drawables are empty stand-ins and [NurseIllustration] draws nothing.
 */
enum class Illustration(@DrawableRes val drawable: Int) {
    WELCOME(R.drawable.illus_welcome),
    NIGHT_SHIFT(R.drawable.illus_night_shift),
    BREAK(R.drawable.illus_break),
    UNWIND(R.drawable.illus_unwind),
    TEAM(R.drawable.illus_team),
    MAP(R.drawable.illus_map),
}

/** From this font scale up the art is left out, so the words stay on screen. */
const val ILLUSTRATION_MAX_FONT_SCALE = 1.5f

/** True when [NurseIllustration] draws something: the nurse app at a font scale below [ILLUSTRATION_MAX_FONT_SCALE]. */
@Composable
fun illustrationsShown(nurse: Boolean = AppEdition.isNurse): Boolean =
    nurse && LocalDensity.current.fontScale < ILLUSTRATION_MAX_FONT_SCALE

/**
 * A decorative banner the width of its container, at most [maxHeight] tall. Shown
 * only in Nurse Burnout Guard, hidden from screen readers, and left out at large
 * text sizes so it never pushes the screen's content away.
 */
@Composable
fun NurseIllustration(
    kind: Illustration,
    modifier: Modifier = Modifier,
    maxHeight: Dp = 170.dp,
    nurse: Boolean = AppEdition.isNurse,
) {
    if (!illustrationsShown(nurse)) return
    Image(
        painter = painterResource(kind.drawable),
        contentDescription = null,
        contentScale = ContentScale.Fit,
        modifier = modifier.fillMaxWidth().heightIn(max = maxHeight),
    )
}
