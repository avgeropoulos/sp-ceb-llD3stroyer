package com.burnoutguard.app.ui.screens

import android.os.Build
import android.view.HapticFeedbackConstants
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.slideInVertically
import androidx.compose.animation.slideOutVertically
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxScope
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBars
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.selectableGroup
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.clipRect
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.drawscope.withTransform
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.pluralStringResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.testTag
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.CARE_POINT_ROWS
import com.burnoutguard.app.CareMoment
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.AppScreen
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.CardDivider
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Eyebrow
import com.burnoutguard.app.ui.components.NavRow
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.components.ValueRow
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.theme.sectionColors
import com.burnoutguard.core.CareProgress
import com.burnoutguard.core.DayKey
import com.burnoutguard.core.EvidenceLibrary
import com.burnoutguard.core.NurseProgress
import com.burnoutguard.core.ReviewMoment
import java.time.format.TextStyle
import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

/*
 * Shiftbloom's care points, streaks and growing plant (docs/NURSE-PROGRESS.md): the
 * plant, the daily goal ring, Today's progress strip, the toast, the goal moment, the level-up
 * sheet and the Your progress screen. Nothing here in Burnout Guard.
 */

// ---------------------------------------------------------------------------------------------
// The plant (§4): drawn in code from the level, in a 100 x 100 box
// ---------------------------------------------------------------------------------------------

/** The plant's colours, light or dark. */
data class PlantColors(
    val pot: Color,
    val rim: Color,
    val soil: Color,
    val seed: Color,
    val stem: Color,
    val leafLight: Color,
    val leafDark: Color,
    val petal: Color,
    val petalEdge: Color,
    val centre: Color,
    val bud: Color,
    val sparkle: Color,
)

fun plantColors(dark: Boolean): PlantColors {
    val today = sectionColors(NurseSection.TODAY, dark).ink
    val plan = sectionColors(NurseSection.PLAN, dark)
    return PlantColors(
        pot = today,
        rim = lerp(today, Color.White, if (dark) 0.35f else 0.3f),
        soil = if (dark) Color(0xFF4A3127) else Color(0xFF6B4A3A),
        seed = Color(0xFFA9774F),
        stem = if (dark) Color(0xFF8FD3C6) else Color(0xFF4E9A8F),
        leafLight = Color(0xFF6FB3A8),
        leafDark = Color(0xFF4E9A8F),
        // The My plan tint, with its ink as a soft edge so the petals read on any card.
        petal = if (dark) sectionColors(NurseSection.PLAN, false).tint else plan.tint,
        petalEdge = plan.ink.copy(alpha = 0.55f),
        centre = today,
        bud = today.copy(alpha = 0.6f),
        sparkle = if (dark) Color(0xFFE8C877) else Color(0xFFE0A526),
    )
}

private const val POT_TOP = 78f
private const val RIM_BOTTOM = 84f

/** How much sky a cropped plant keeps at most off the top of the box. */
private const val MAX_CROP = 36f

/** The top of the drawing at [level], with a little room. */
private fun plantTop(level: Int): Float = when {
    level >= 12 -> 0f
    level == 1 -> POT_TOP - 22f
    else -> POT_TOP - 1f - stemHeight(level) - (if (level >= 6) 12f else if (level == 5) 9f else 8f)
}

private fun stemHeight(level: Int): Float = 8f + 6f * min(level, 10)
private fun leafCount(level: Int): Int = min(level - 1, 8).coerceAtLeast(0)

/**
 * Your plant at [level], in a square. While it grows from [fromLevel] ([grow] from 0 to 1) the
 * stem lengthens and the new leaves, bud, flowers, companions and sparkles open up. [label]
 * is read by screen readers (null keeps it decorative).
 */
@Composable
fun CarePlant(
    level: Int,
    modifier: Modifier = Modifier,
    fromLevel: Int = level,
    grow: Float = 1f,
    label: String? = null,
    /** Leaves out the empty sky above a young plant, so it fills the space it is given. */
    crop: Boolean = false,
) {
    val colors = plantColors(Burnout.isDark)
    val semantics = if (label != null) Modifier.clearAndSetSemantics { contentDescription = label } else Modifier.clearAndSetSemantics { }
    Canvas(modifier.then(semantics)) { drawCarePlant(level, colors, fromLevel, grow, crop) }
}

/**
 * Draws the plant at [level], as large as fits and centred in the draw area ([CarePlant], and
 * the share card's plant). [crop] leaves out the empty sky above a young plant.
 */
fun DrawScope.drawCarePlant(level: Int, colors: PlantColors, fromLevel: Int = level, grow: Float = 1f, crop: Boolean = false) {
    val top = if (crop) plantTop(level.coerceAtLeast(1)).coerceIn(0f, MAX_CROP) else 0f
    val s = min(size.width / 100f, size.height / (100f - top))
    withTransform({
        translate((size.width - 100f * s) / 2f, (size.height - (100f - top) * s) / 2f - top * s)
        scale(s, s, pivot = Offset.Zero)
    }) {
        drawPlant(level.coerceAtLeast(1), fromLevel.coerceIn(1, level.coerceAtLeast(1)), grow.coerceIn(0f, 1f), colors)
    }
}

/**
 * Shiftbloom's welcome (docs/SHIFTBLOOM-POLISH.md §1): the plant sprouting, each part 0 to 1.
 * [pot] fades and rises the pot in, [seed] drops the seed into the soil, [grow] draws the stem
 * upward and unfolds two leaves (level 1 to level 3), and [sparkle] pops a sparkle at the top.
 * All at 1 is the level 3 plant with its sparkle. Fills the draw area like [drawCarePlant] with
 * the sky above the sparkle left out.
 */
fun DrawScope.drawSproutingPlant(pot: Float, seed: Float, grow: Float, sparkle: Float, colors: PlantColors) {
    val top = WELCOME_SKY
    val s = min(size.width / 100f, size.height / (100f - top))
    withTransform({
        translate((size.width - 100f * s) / 2f, (size.height - (100f - top) * s) / 2f - top * s)
        scale(s, s, pivot = Offset.Zero)
    }) {
        // The pot: fades in while rising 10 points.
        if (pot > 0f) {
            withTransform({ translate(0f, (1f - pot) * 10f) }) {
                drawContext.canvas.saveLayer(
                    androidx.compose.ui.geometry.Rect(0f, 0f, 100f, 100f),
                    androidx.compose.ui.graphics.Paint().apply { alpha = pot },
                )
                drawPot(colors)
                drawContext.canvas.restore()
            }
        }
        // The seed drops into the soil, then gives way to the stem.
        val seedAlpha = (seed * 3f).coerceAtMost(1f) * (1f - (grow * 2f).coerceAtMost(1f))
        if (seed > 0f && seedAlpha > 0f) {
            val fall = seed * seed
            val y = (POT_TOP - 34f) + (30.4f) * fall
            withTransform({ rotate(-12f, pivot = Offset(50f, y + 2.6f)) }) {
                drawOval(colors.seed.copy(alpha = seedAlpha), topLeft = Offset(45.5f, y), size = Size(9f, 5.4f))
            }
        }
        // The stem draws upward, then the two leaves unfold as it reaches level 3.
        if (grow > 0f) {
            val reveal = (grow / 0.6f).coerceAtMost(1f)
            val unfold = ((grow - 0.35f) / 0.65f).coerceIn(0f, 1f)
            clipRect(top = POT_TOP - 1f - 36f * reveal, bottom = 100f) { drawGrowth(3, 1, unfold, colors) }
        }
        // A small sparkle pops just above the top, overshooting a little.
        if (sparkle > 0f) {
            val pop = if (sparkle < 0.6f) sparkle / 0.6f * 1.25f else 1.25f - 0.25f * (sparkle - 0.6f) / 0.4f
            drawSparkle(Offset(58f, POT_TOP - 1f - stemHeight(3) - 7f), 4.6f * pop, colors.sparkle)
        }
    }
}

/** Sky left out above the welcome's plant: room for the seed to fall and the sparkle. */
private const val WELCOME_SKY = 36f

/** Draws the plant in the 100 x 100 box at the origin. */
fun DrawScope.drawPlant(level: Int, fromLevel: Int, grow: Float, c: PlantColors) {
    /** 1 for a part the old stage already had, else the growth so far. */
    fun appear(minLevel: Int) = if (fromLevel >= minLevel) 1f else if (level >= minLevel) grow else 0f

    // Two companion plants beside the pot (level 11 and up), at 60%.
    val companions = appear(11)
    if (companions > 0f) {
        for ((x, flip) in listOf(14f to true, 86f to false)) {
            withTransform({
                translate(x - 50f * 0.6f, 100f - 100f * 0.6f)
                scale(0.6f, 0.6f, pivot = Offset.Zero)
            }) {
                withTransform({ scale(companions, companions, pivot = Offset(50f, 100f)) }) {
                    drawPot(c)
                    if (flip) {
                        withTransform({ scale(-1f, 1f, pivot = Offset(50f, 50f)) }) { drawGrowth(4, 4, 1f, c) }
                    } else {
                        drawGrowth(4, 4, 1f, c)
                    }
                }
            }
        }
    }

    drawPot(c)
    drawGrowth(level, fromLevel, grow, c)

    // Tiny sparkles above (level 12 and up).
    val sparkles = appear(12)
    if (sparkles > 0f) {
        listOf(Triple(20f, 14f, 5.6f), Triple(83f, 10f, 4.6f), Triple(77f, 30f, 3.4f), Triple(24f, 34f, 3f)).forEach { (x, y, r) ->
            drawSparkle(Offset(x, y), r * sparkles, c.sparkle)
        }
    }
}

/** The soil line, seed or stem, leaves, bud and flowers (everything above the pot rim). */
private fun DrawScope.drawGrowth(level: Int, fromLevel: Int, grow: Float, c: PlantColors) {
    fun appear(minLevel: Int) = if (fromLevel >= minLevel) 1f else if (level >= minLevel) grow else 0f
    if (level == 1) {
        // Seed: a small brown seed in the soil and a single tiny sprout line.
        val sprout = Path().apply {
            moveTo(50f, POT_TOP - 1.5f)
            cubicTo(49.5f, POT_TOP - 6f, 52.5f, POT_TOP - 8.5f, 54.5f, POT_TOP - 10f)
        }
        drawPath(sprout, c.stem, style = Stroke(width = 2f, cap = StrokeCap.Round))
        withTransform({ rotate(-12f, pivot = Offset(50f, POT_TOP - 1f)) }) {
            drawOval(c.seed, topLeft = Offset(45.5f, POT_TOP - 3.6f), size = Size(9f, 5.4f))
            drawOval(Color.White.copy(alpha = 0.3f), topLeft = Offset(47f, POT_TOP - 3f), size = Size(3.2f, 1.6f))
        }
        return
    }
    val h = stemHeight(fromLevel) + (stemHeight(level) - stemHeight(fromLevel)) * grow
    val base = Offset(50f, POT_TOP - 1f)
    val top = Offset(51f, POT_TOP - 1f - h)
    val c1 = Offset(46f, POT_TOP - 1f - h * 0.35f)
    val c2 = Offset(55f, POT_TOP - 1f - h * 0.7f)
    fun at(t: Float): Offset {
        val u = 1 - t
        return Offset(
            u * u * u * base.x + 3 * u * u * t * c1.x + 3 * u * t * t * c2.x + t * t * t * top.x,
            u * u * u * base.y + 3 * u * u * t * c1.y + 3 * u * t * t * c2.y + t * t * t * top.y,
        )
    }

    // Side branches for the second (left, level 8) and third (right, level 10) flowers.
    val second = appear(8)
    val third = appear(10)
    val leftFlower = at(0.62f).let { Offset(it.x - 16f, it.y - 8f) }
    val rightFlower = at(0.48f).let { Offset(it.x + 16f, it.y - 6f) }
    if (second > 0f) drawBranch(at(0.5f), lerpOffset(at(0.5f), leftFlower, second), c.stem)
    if (third > 0f) drawBranch(at(0.36f), lerpOffset(at(0.36f), rightFlower, third), c.stem)

    val stem = Path().apply {
        moveTo(base.x, base.y)
        cubicTo(c1.x, c1.y, c2.x, c2.y, top.x, top.y)
    }
    drawPath(stem, c.stem, style = Stroke(width = 2.6f, cap = StrokeCap.Round))

    // Leaves in pairs up the stem, alternating left and right.
    val n = leafCount(level)
    val pairs = (n + 1) / 2
    for (i in 0 until n) {
        val pair = i / 2
        val side = i % 2
        val t = (pair + 1 + 0.35f * side) / (pairs + 1.1f)
        val scale = if (i < leafCount(fromLevel)) 1f else grow
        if (scale <= 0f) continue
        val color = if ((pair + side) % 2 == 0) c.leafLight else c.leafDark
        drawLeaf(at(t), left = side == 0, color = color, scale = scale)
    }

    // Bud (level 5) and flowers (from level 6).
    val flower = appear(6)
    val bud = appear(5) * (1f - flower)
    if (bud > 0f) {
        drawLeaf(top, left = true, color = c.leafDark, scale = 0.45f * bud)
        drawLeaf(top, left = false, color = c.leafLight, scale = 0.45f * bud)
        drawCircle(c.bud, radius = 5.4f * bud, center = Offset(top.x, top.y - 3f))
        drawCircle(Color.White.copy(alpha = 0.35f), radius = 1.5f * bud, center = Offset(top.x - 1.6f * bud, top.y - 4.6f * bud))
    }
    if (flower > 0f) drawFlower(Offset(top.x, top.y - 1f), 1f * flower, c)
    if (second > 0f) drawFlower(leftFlower, 0.7f * second, c)
    if (third > 0f) drawFlower(rightFlower, 0.7f * third, c)
}

private fun lerpOffset(a: Offset, b: Offset, t: Float) = Offset(a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t)

private fun DrawScope.drawBranch(from: Offset, to: Offset, color: Color) {
    val path = Path().apply {
        moveTo(from.x, from.y)
        quadraticTo(to.x * 0.3f + from.x * 0.7f, to.y, to.x, to.y)
    }
    drawPath(path, color, style = Stroke(width = 1.8f, cap = StrokeCap.Round))
}

/** A 14 x 8 leaf from [at], rotated 35 degrees outwards, with a soft vein. */
private fun DrawScope.drawLeaf(at: Offset, left: Boolean, color: Color, scale: Float) {
    val dir = if (left) -1f else 1f
    val angle = (if (left) 35f else -35f)
    withTransform({
        translate(at.x, at.y)
        rotate(angle, pivot = Offset.Zero)
        scale(dir * scale, scale, pivot = Offset.Zero)
    }) {
        val leaf = Path().apply {
            moveTo(0f, 0f)
            cubicTo(3.5f, -5.4f, 10f, -4.8f, 14f, 0f)
            cubicTo(10f, 4.8f, 3.5f, 5.4f, 0f, 0f)
            close()
        }
        drawPath(leaf, color)
        drawLine(Color.White.copy(alpha = 0.35f), Offset(1.5f, 0f), Offset(11.5f, 0f), strokeWidth = 0.8f, cap = StrokeCap.Round)
    }
}

/** Five petals in the My plan tint around an apricot centre. */
private fun DrawScope.drawFlower(center: Offset, scale: Float, c: PlantColors) {
    if (scale <= 0f) return
    for (i in 0 until 5) {
        val a = (-90f + i * 72f) * (PI / 180f).toFloat()
        val p = Offset(center.x + cos(a) * 5.2f * scale, center.y + sin(a) * 5.2f * scale)
        drawCircle(c.petal, radius = 4.1f * scale, center = p)
        drawCircle(c.petalEdge, radius = 4.1f * scale, center = p, style = Stroke(width = 0.7f))
    }
    drawCircle(c.centre, radius = 3.1f * scale, center = center)
    drawCircle(Color.White.copy(alpha = 0.45f), radius = 0.9f * scale, center = Offset(center.x - 1f * scale, center.y - 1f * scale))
}

private fun DrawScope.drawSparkle(center: Offset, r: Float, color: Color) {
    if (r <= 0f) return
    val path = Path().apply {
        moveTo(center.x, center.y - r)
        quadraticTo(center.x, center.y, center.x + r, center.y)
        quadraticTo(center.x, center.y, center.x, center.y + r)
        quadraticTo(center.x, center.y, center.x - r, center.y)
        quadraticTo(center.x, center.y, center.x, center.y - r)
        close()
    }
    drawPath(path, color)
}

/** The pot: a rounded trapezoid, 44 wide at the top and 34 at the base, 22 high, with a lighter rim. */
private fun DrawScope.drawPot(c: PlantColors) {
    val body = Path().apply {
        moveTo(29f, RIM_BOTTOM - 1f)
        lineTo(71f, RIM_BOTTOM - 1f)
        lineTo(67.6f, 97.5f)
        quadraticTo(67.2f, 100f, 64.6f, 100f)
        lineTo(35.4f, 100f)
        quadraticTo(32.8f, 100f, 32.4f, 97.5f)
        close()
    }
    drawPath(body, c.pot)
    // A soft shine on the left.
    val shine = Path().apply {
        moveTo(34f, RIM_BOTTOM + 2f)
        lineTo(37.5f, RIM_BOTTOM + 2f)
        lineTo(36.6f, 96f)
        lineTo(35.4f, 96f)
        close()
    }
    drawPath(shine, Color.White.copy(alpha = 0.22f))
    drawRoundRect(c.rim, topLeft = Offset(28f, POT_TOP), size = Size(44f, RIM_BOTTOM - POT_TOP), cornerRadius = CornerRadius(2.6f, 2.6f))
    // The soil, just inside the rim.
    drawOval(c.soil, topLeft = Offset(30.5f, POT_TOP - 2.2f), size = Size(39f, 4.6f))
}

// ---------------------------------------------------------------------------------------------
// The daily goal ring
// ---------------------------------------------------------------------------------------------

/**
 * The daily goal ring: fills by today's points out of the goal in the Today ink, with
 * "{today}/{goal}" in its centre; once met, it turns the Insights ink and shows a check.
 */
@Composable
fun GoalRing(
    today: Int,
    goal: Int,
    modifier: Modifier = Modifier,
    size: Dp = 56.dp,
    fill: Float? = null,
    stroke: Dp = 6.dp,
    /** A colour inside the ring (the goal moment's). */
    inside: Color = Color.Transparent,
) {
    val met = today >= goal
    val ink = Burnout.section(if (met) NurseSection.INSIGHTS else NurseSection.TODAY).ink
    val track = Burnout.section(NurseSection.TODAY).ink.copy(alpha = 0.16f)
    val description = NurseProgress.ringDescription(today, goal)
    val fraction = fill ?: (today.toFloat() / goal).coerceIn(0f, 1f)
    Box(modifier.size(size).clearAndSetSemantics { contentDescription = description }, contentAlignment = Alignment.Center) {
        Canvas(Modifier.fillMaxSize()) {
            val w = stroke.toPx()
            val inset = w / 2
            val arcSize = Size(this.size.width - w, this.size.height - w)
            if (inside != Color.Transparent) drawCircle(inside, radius = this.size.minDimension / 2f - w / 2f)
            drawArc(track, 0f, 360f, false, Offset(inset, inset), arcSize, style = Stroke(w))
            if (fraction > 0f) drawArc(ink, -90f, 360f * fraction, false, Offset(inset, inset), arcSize, style = Stroke(w, cap = StrokeCap.Round))
        }
        if (met) {
            DecorativeIcon(R.drawable.ic_check_circle, Modifier.size(size * 0.42f), tint = ink)
        } else {
            // A fixed size, so the ring's words stay inside it with large text (the ring has a description).
            val fontSize = with(LocalDensity.current) { (size.value * 0.24f).dp.toSp() }
            Text("$today/$goal", color = Burnout.colors.text, fontSize = fontSize, fontWeight = FontWeight.Bold, maxLines = 1)
        }
    }
}

/** A thin bar from the level's floor to the next level. */
@Composable
fun LevelBar(fraction: Float, modifier: Modifier = Modifier, height: Dp = 6.dp) {
    val ink = Burnout.section(NurseSection.TODAY).ink
    Box(modifier.fillMaxWidth().height(height).clip(CircleShape).background(ink.copy(alpha = 0.18f))) {
        Box(Modifier.fillMaxWidth(fraction.coerceIn(0f, 1f)).fillMaxHeight().clip(CircleShape).background(ink))
    }
}

// ---------------------------------------------------------------------------------------------
// Today: the progress strip and the shield row
// ---------------------------------------------------------------------------------------------

/** The "Today" caption under the strip's ring, for tests (TalkBack reads the ring's own label). */
const val RING_CAPTION_TAG = "ringCaption"

/** Under the Today header: the plant, the level and its bar, the goal ring, and the streak and shields. Opens Your progress. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun ProgressStrip(progress: CareProgress, onOpen: () -> Unit, modifier: Modifier = Modifier) {
    val colors = Burnout.section(NurseSection.TODAY)
    val openLabel = stringResource(R.string.progress_open)
    Column(
        modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(18.dp))
            .background(colors.tint)
            .clickable(role = Role.Button, onClickLabel = openLabel, onClick = onOpen)
            .padding(horizontal = 14.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            CarePlant(progress.level, Modifier.size(72.dp), label = NurseProgress.plantLabel(progress.levelName, progress.level), crop = true)
            Spacer(Modifier.width(10.dp))
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(progress.levelName, style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold, color = Burnout.colors.text)
                LevelBar(NurseProgress.barFraction(progress))
                Text(NurseProgress.barLine(progress), style = MaterialTheme.typography.bodySmall, color = Burnout.colors.secondaryText)
            }
            Spacer(Modifier.width(12.dp))
            // A small "Today" under the ring says what it counts (C.11); the ring keeps its own label.
            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp)) {
                GoalRing(progress.today, progress.goal)
                Text(
                    NurseProgress.RING_CAPTION,
                    Modifier.clearAndSetSemantics { testTag = RING_CAPTION_TAG },
                    style = MaterialTheme.typography.labelSmall,
                    color = Burnout.colors.secondaryText,
                    maxLines = 1,
                )
            }
        }
        FlowRow(horizontalArrangement = Arrangement.spacedBy(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically) {
                DecorativeIcon(R.drawable.ic_flame, Modifier.size(20.dp), tint = colors.ink)
                Text(
                    NurseProgress.streakText(progress.streak),
                    Modifier.padding(start = 4.dp),
                    style = MaterialTheme.typography.bodyMedium,
                    fontWeight = FontWeight.SemiBold,
                    color = Burnout.colors.text,
                )
            }
            if (progress.shields > 0) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    repeat(progress.shields) { DecorativeIcon(R.drawable.ic_shield_filled, Modifier.size(16.dp), tint = colors.ink) }
                    Text(
                        NurseProgress.shieldsText(progress.shields),
                        Modifier.padding(start = 4.dp),
                        style = MaterialTheme.typography.bodyMedium,
                        color = Burnout.colors.text,
                    )
                }
            }
        }
        if (progress.atRisk) {
            Text(NurseProgress.AT_RISK, style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.secondaryText)
        }
    }
}

/** Today's one quiet row the first time the app opens after a shield was used. */
@Composable
fun ShieldUsedRow(day: DayKey, onShown: () -> Unit) {
    val shown by rememberUpdatedState(onShown)
    LaunchedEffect(day) { shown() }
    Row(
        Modifier
            .fillMaxWidth()
            .background(Burnout.colors.card, RoundedCornerShape(14.dp))
            .semantics(mergeDescendants = true) {}
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_shield_filled, Modifier.size(20.dp), tint = Burnout.section(NurseSection.TODAY).ink)
        Text(
            NurseProgress.shieldUsedText(day),
            Modifier.padding(start = 10.dp),
            style = MaterialTheme.typography.bodyMedium,
            color = Burnout.colors.text,
        )
    }
}

// ---------------------------------------------------------------------------------------------
// After an action: the toast, the goal moment and the level-up sheet
// ---------------------------------------------------------------------------------------------

/** One moment waiting to show, with an id so the same moment twice still shows twice. */
data class QueuedCareMoment(val id: Long, val moment: CareMoment)

/**
 * Shows the first waiting moment over everything: the toast for about 2 seconds, the goal
 * moment for 2.5 seconds (or until tapped), the level-up sheet until "Keep going". [onDone]
 * removes it, and the next one shows.
 */
@Composable
fun BoxScope.CareMomentsHost(
    moments: List<QueuedCareMoment>,
    onDone: (Long) -> Unit,
    reduceMotion: Boolean = rememberReduceMotion(),
    /** "Share" on the goal moment and the level-up sheet (docs/SHIFTBLOOM-GROWTH.md); null hides it. */
    onShare: (() -> Unit)? = null,
    /** A happy moment ended: the goal moment closed, or "Keep going" (the store review policy decides). */
    onReview: (ReviewMoment) -> Unit = {},
    /** SB-10 Simple mode: no toast, goal moment, confetti or level-up sheet; each moment just ends. */
    simpleMode: Boolean = false,
    /** SB-10: the one-time Simple mode offer on the level-up sheet (true: "Hide them"); null hides it. */
    onSimpleOffer: ((Boolean) -> Unit)? = null,
    /**
     * SB-10: a level-up sheet with the offer was shown. Called once, as it appears, so the offer
     * is used up however the sheet closes ("Keep going", a tap outside or Back).
     */
    onSimpleOfferShown: () -> Unit = {},
) {
    val head = moments.firstOrNull()
    var toast by remember { mutableStateOf<QueuedCareMoment?>(null) }
    var toastVisible by remember { mutableStateOf(false) }
    val latestDone by rememberUpdatedState(onDone)
    val latestReview by rememberUpdatedState(onReview)
    val latestOfferShown by rememberUpdatedState(onSimpleOfferShown)
    // Each moment ends once, even if it is tapped as its time runs out.
    val ended = remember { mutableSetOf<Long>() }
    val done: (Long) -> Unit = { id -> if (ended.add(id)) latestDone(id) }
    val doneAfter: (Long, ReviewMoment) -> Unit = { id, moment ->
        if (ended.add(id)) {
            latestDone(id)
            latestReview(moment)
        }
    }
    LaunchedEffect(head?.id, simpleMode) {
        val item = head ?: return@LaunchedEffect
        if (simpleMode) {
            done(item.id)
            return@LaunchedEffect
        }
        if (item.moment is CareMoment.Toast) {
            toast = item
            toastVisible = true
            delay(TOAST_MILLIS)
            toastVisible = false
            delay(250)
            done(item.id)
        }
    }
    Box(
        Modifier
            .align(Alignment.BottomCenter)
            .windowInsetsPadding(WindowInsets.navigationBars)
            .padding(bottom = 92.dp, start = 24.dp, end = 24.dp),
    ) {
        AnimatedVisibility(
            visible = toastVisible,
            enter = if (reduceMotion) fadeIn() else slideInVertically { it } + fadeIn(),
            exit = if (reduceMotion) fadeOut() else slideOutVertically { it } + fadeOut(),
        ) {
            (toast?.moment as? CareMoment.Toast)?.let { CareToast(it.points, it.level) }
        }
    }
    if (head != null && !simpleMode) {
        val id = head.id
        when (val m = head.moment) {
            is CareMoment.GoalMet -> key(id) {
                GoalMoment(m, onDismiss = { doneAfter(id, ReviewMoment.GOAL_MET) }, reduceMotion = reduceMotion, onShare = onShare)
            }
            is CareMoment.LevelUp -> key(id) {
                // The sheet keeps the offer it appeared with, though saving that it was shown
                // takes the offer away from any later sheet.
                val offer = remember { onSimpleOffer }
                if (offer != null) LaunchedEffect(Unit) { latestOfferShown() }
                LevelUpSheet(
                    m, onDismiss = { done(id) }, reduceMotion = reduceMotion, onShare = onShare,
                    onKeepGoing = { doneAfter(id, ReviewMoment.LEVEL_UP) },
                    onSimpleOffer = offer?.let { answer ->
                        { hide: Boolean ->
                            answer(hide)
                            if (hide) done(id)
                        }
                    },
                )
            }
            is CareMoment.Toast -> Unit
        }
    }
}

private const val TOAST_MILLIS = 2_000L
private const val GOAL_MOMENT_MILLIS = 2_500L

/** "+10 care points" with the plant. */
@Composable
fun CareToast(points: Int, level: Int, modifier: Modifier = Modifier) {
    val text = NurseProgress.toastText(points)
    Row(
        modifier
            .heightIn(min = 48.dp)
            .clip(CircleShape)
            .background(Burnout.colors.text)
            .semantics(mergeDescendants = true) { liveRegion = LiveRegionMode.Polite }
            .padding(start = 8.dp, end = 18.dp, top = 6.dp, bottom = 6.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(Modifier.size(36.dp).background(Burnout.colors.background, CircleShape), contentAlignment = Alignment.Center) {
            CarePlant(level, Modifier.size(30.dp), crop = true)
        }
        Text(
            text,
            Modifier.padding(start = 10.dp),
            color = Burnout.colors.background,
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.Bold,
        )
    }
}

/** True when this phone supports the confirm haptic (Android 11 and later). */
private val confirmHaptic: Int
    get() = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) HapticFeedbackConstants.CONFIRM else HapticFeedbackConstants.KEYBOARD_TAP

/**
 * The goal moment: soft confetti in the five section colours (none with Reduce Motion, just a
 * fade), the ring completing, "Daily goal met!", the streak and, when a shield was earned
 * today, the shield line. Holds 2.5 seconds; a tap closes it. [frame] fixes the animation
 * (0 to 1) for pictures.
 */
@Composable
fun GoalMoment(
    moment: CareMoment.GoalMet,
    onDismiss: () -> Unit,
    reduceMotion: Boolean = rememberReduceMotion(),
    frame: Float? = null,
    /** "Share" (docs/SHIFTBLOOM-GROWTH.md): once tapped, the moment stays open until it is tapped again. */
    onShare: (() -> Unit)? = null,
) {
    val view = LocalView.current
    val dismiss by rememberUpdatedState(onDismiss)
    // Shared: the goal moment stays open while the share sheet shows.
    var held by remember { mutableStateOf(false) }
    val time = remember { Animatable(frame ?: 0f) }
    val appear = remember { Animatable(if (frame != null) 1f else 0f) }
    LaunchedEffect(Unit) {
        if (frame != null) return@LaunchedEffect
        view.performHapticFeedback(confirmHaptic)
        launch { appear.animateTo(1f, tween(if (reduceMotion) 400 else 250)) }
        if (!reduceMotion) launch { time.animateTo(1f, tween(GOAL_MOMENT_MILLIS.toInt(), easing = LinearEasing)) }
        delay(GOAL_MOMENT_MILLIS)
        if (!held) dismiss()
    }
    BackHandler(onBack = { dismiss() })
    val closeLabel = stringResource(R.string.progress_close)
    val ringFill = if (reduceMotion) 1f else (0.55f + 0.45f * FastOutSlowInEasing.transform((time.value / 0.35f).coerceIn(0f, 1f)))
    val todayInk = Burnout.section(NurseSection.TODAY).ink
    Box(
        Modifier
            .fillMaxSize()
            .alpha(appear.value)
            .background(Burnout.colors.background.copy(alpha = 0.97f))
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                role = Role.Button,
                onClickLabel = closeLabel,
                onClick = { dismiss() },
            ),
        contentAlignment = Alignment.Center,
    ) {
        if (!reduceMotion) Confetti(time.value, Modifier.fillMaxSize())
        Column(
            Modifier
                .windowInsetsPadding(WindowInsets.safeDrawing)
                .verticalScroll(rememberScrollState())
                .padding(32.dp)
                .widthIn(max = 420.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            GoalRing(
                moment.today, moment.goal, size = 148.dp, stroke = 14.dp,
                fill = if (ringFill >= 1f) 1f else ringFill,
                inside = Burnout.section(NurseSection.INSIGHTS).tint,
            )
            Spacer(Modifier.height(4.dp))
            Text(
                NurseProgress.GOAL_MET,
                Modifier.semantics { heading(); liveRegion = LiveRegionMode.Polite },
                style = MaterialTheme.typography.headlineMedium,
                fontWeight = FontWeight.ExtraBold,
                textAlign = TextAlign.Center,
                color = Burnout.colors.text,
            )
            Row(verticalAlignment = Alignment.CenterVertically) {
                DecorativeIcon(R.drawable.ic_flame, Modifier.size(24.dp), tint = todayInk)
                Text(
                    NurseProgress.streakText(moment.streak),
                    Modifier.padding(start = 6.dp),
                    style = MaterialTheme.typography.titleLarge,
                    fontWeight = FontWeight.Bold,
                    color = todayInk,
                )
            }
            if (moment.shieldEarned) {
                Row(
                    Modifier
                        .background(Burnout.section(NurseSection.TODAY).tint, RoundedCornerShape(16.dp))
                        .padding(horizontal = 16.dp, vertical = 12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    DecorativeIcon(R.drawable.ic_shield_filled, Modifier.size(28.dp), tint = todayInk)
                    Text(
                        NurseProgress.SHIELD_EARNED,
                        Modifier.padding(start = 12.dp),
                        style = MaterialTheme.typography.bodyLarge,
                        color = Burnout.colors.text,
                    )
                }
            }
            if (onShare != null) {
                ShareTextButton({
                    held = true
                    onShare()
                })
            }
        }
    }
}

/** One piece of confetti: where it starts, how it falls and sways, its size, shape and colour. */
private data class Piece(
    val x: Float, val delay: Float, val fall: Float, val sway: Float, val phase: Float,
    val w: Float, val h: Float, val spin: Float, val round: Boolean, val color: Int,
)

private val PIECES: List<Piece> = kotlin.random.Random(20261207).let { r ->
    List(72) {
        Piece(
            x = r.nextFloat(), delay = r.nextFloat() * 0.35f, fall = 0.75f + r.nextFloat() * 0.55f,
            sway = 0.015f + r.nextFloat() * 0.035f, phase = r.nextFloat() * 6.28f,
            w = 5f + r.nextFloat() * 5f, h = 9f + r.nextFloat() * 7f, spin = (r.nextFloat() - 0.5f) * 720f,
            round = r.nextFloat() < 0.35f, color = it % 5,
        )
    }
}

/** Soft confetti in the five section inks, falling over [time] (0 to 1). */
@Composable
private fun Confetti(time: Float, modifier: Modifier) {
    val dark = Burnout.isDark
    val inks = NurseSection.entries.map { sectionColors(it, dark).ink }
    Canvas(modifier.clearAndSetSemantics { }) {
        val d = density
        for (p in PIECES) {
            val t = ((time - p.delay) / (1f - p.delay)).coerceIn(0f, 1f)
            if (time < p.delay) continue
            val y = -0.08f * size.height + t * p.fall * size.height * 1.15f
            val x = p.x * size.width + sin(p.phase + t * 9f) * p.sway * size.width
            val alpha = (if (t > 0.8f) (1f - t) / 0.2f else 1f).coerceIn(0f, 1f) * 0.85f
            val color = inks[p.color].copy(alpha = alpha)
            if (p.round) {
                drawCircle(color, radius = p.w * 0.6f * d, center = Offset(x, y))
            } else {
                rotate(p.spin * t + p.phase * 30f, pivot = Offset(x, y)) {
                    drawRoundRect(
                        color, topLeft = Offset(x - p.w * d / 2, y - p.h * d / 2), size = Size(p.w * d, p.h * d * 0.6f),
                        cornerRadius = CornerRadius(1.5f * d, 1.5f * d),
                    )
                }
            }
        }
    }
}

/**
 * The level-up sheet: the plant growing from its old stage to its new one (a cross-fade with
 * Reduce Motion), "You grew to {name}!", the level's line and "Keep going". [grow] fixes the
 * growth (0 to 1) for pictures.
 */
@Composable
fun LevelUpSheet(
    moment: CareMoment.LevelUp,
    onDismiss: () -> Unit,
    reduceMotion: Boolean = rememberReduceMotion(),
    grow: Float? = null,
    /** Room under "Keep going" (more in the store pictures, where the phone's gesture bar would be). */
    bottomSpace: Dp = 8.dp,
    /** "Share" under "Keep going" (docs/SHIFTBLOOM-GROWTH.md); null hides it. */
    onShare: (() -> Unit)? = null,
    /** "Keep going" (it closes the sheet). */
    onKeepGoing: () -> Unit = onDismiss,
    /**
     * SB-10: "Prefer it simpler? You can hide the plant and points." with "Keep it" and "Hide
     * them" (true), on the first level-up sheet only; null hides it.
     */
    onSimpleOffer: ((Boolean) -> Unit)? = null,
) {
    val view = LocalView.current
    var offerOpen by remember { mutableStateOf(onSimpleOffer != null) }
    val dismiss by rememberUpdatedState(onDismiss)
    val growth = remember { Animatable(grow ?: 0f) }
    val appear = remember { Animatable(if (grow != null) 1f else 0f) }
    LaunchedEffect(Unit) {
        if (grow != null) return@LaunchedEffect
        view.performHapticFeedback(confirmHaptic)
        launch { appear.animateTo(1f, tween(300)) }
        delay(250)
        growth.animateTo(1f, tween(if (reduceMotion) 700 else 1_800, easing = FastOutSlowInEasing))
    }
    BackHandler(onBack = { dismiss() })
    val closeLabel = stringResource(R.string.progress_close)
    Box(Modifier.fillMaxSize()) {
        Box(
            Modifier
                .fillMaxSize()
                .alpha(appear.value)
                .background(Color.Black.copy(alpha = 0.38f))
                // The dimmed page behind the sheet: a tap closes it, but screen readers skip it
                // (it has no words of its own) and use "Keep going" or Back instead.
                .clearAndSetSemantics { }
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClickLabel = closeLabel,
                    onClick = { dismiss() },
                ),
        )
        Column(
            Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .padding(top = 48.dp)
                .clip(RoundedCornerShape(topStart = 28.dp, topEnd = 28.dp))
                .background(Burnout.colors.card)
                .windowInsetsPadding(WindowInsets.navigationBars)
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 24.dp, vertical = 16.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(12.dp),
        ) {
            Box(Modifier.size(width = 36.dp, height = 4.dp).background(Burnout.colors.divider, CircleShape))
            val label = NurseProgress.plantLabel(moment.name, moment.to)
            Box(
                Modifier
                    .size(196.dp)
                    .background(Burnout.section(NurseSection.TODAY).tint, CircleShape)
                    .clearAndSetSemantics { contentDescription = label },
                contentAlignment = Alignment.Center,
            ) {
                if (reduceMotion) {
                    CarePlant(moment.from, Modifier.size(168.dp).alpha(1f - growth.value))
                    CarePlant(moment.to, Modifier.size(168.dp).alpha(growth.value))
                } else {
                    CarePlant(moment.to, Modifier.size(168.dp), fromLevel = moment.from, grow = growth.value)
                }
            }
            Text(
                NurseProgress.levelUpTitle(moment.name),
                Modifier.semantics { heading(); liveRegion = LiveRegionMode.Polite },
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.ExtraBold,
                textAlign = TextAlign.Center,
                color = Burnout.colors.text,
            )
            Text(
                NurseProgress.levelUpLine(moment.to),
                style = MaterialTheme.typography.bodyLarge,
                textAlign = TextAlign.Center,
                color = Burnout.colors.secondaryText,
            )
            Spacer(Modifier.height(4.dp))
            PrimaryButton(stringResource(R.string.progress_keep_going), onKeepGoing)
            if (onShare != null) ShareTextButton(onShare)
            if (offerOpen && onSimpleOffer != null) SimpleModeOffer { hide ->
                offerOpen = false
                onSimpleOffer(hide)
            }
            Spacer(Modifier.height(bottomSpace))
        }
    }
}

/** SB-10: the one-time Simple mode offer, under "Keep going". */
@Composable
private fun SimpleModeOffer(onAnswer: (Boolean) -> Unit) {
    Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp)) {
        Text(
            stringResource(R.string.levelup_simple_offer_nurse),
            style = MaterialTheme.typography.bodyMedium,
            textAlign = TextAlign.Center,
            color = Burnout.colors.secondaryText,
        )
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            LinkButton(stringResource(R.string.levelup_keep_nurse), { onAnswer(false) })
            LinkButton(stringResource(R.string.levelup_hide_nurse), { onAnswer(true) })
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Your progress (§5)
// ---------------------------------------------------------------------------------------------

/**
 * Your progress: the large plant, the level and its bar, total care points, the streak, best
 * streak and shields, this week's points against the goal, what earns care points, and a link
 * to Milestones.
 */
@Composable
fun YourProgressScreen(
    progress: CareProgress,
    today: DayKey,
    onBack: () -> Unit,
    onOpenMilestones: () -> Unit,
    onOpenSource: (String) -> Unit = {},
    /** "Share my progress" (docs/SHIFTBLOOM-GROWTH.md part 2); null hides it. */
    onShare: (() -> Unit)? = null,
    /** "Invite a nurse friend" at the bottom (part 3); null hides it. */
    onInvite: (() -> Unit)? = null,
) {
    val colors = Burnout.section(NurseSection.TODAY)
    AppScreen(title = stringResource(R.string.progress_title), onBack = onBack) {
        Column(
            Modifier.fillMaxWidth().background(colors.tint, RoundedCornerShape(24.dp)).padding(20.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(10.dp),
        ) {
            CarePlant(progress.level, Modifier.size(width = 200.dp, height = 124.dp), label = NurseProgress.plantLabel(progress.levelName, progress.level), crop = true)
            // Plant levels are "stages" (docs/SHIFTBLOOM-FIRST-WEEK.md C.9): "Stage 4: Leafy".
            Text(NurseProgress.levelLine(progress), style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.ExtraBold, color = Burnout.colors.text)
            LevelBar(NurseProgress.barFraction(progress), height = 8.dp)
            Text(NurseProgress.barLine(progress), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.secondaryText)
        }
        if (onShare != null) ShareProgressButton(onShare)
        BgCard(spacing = 10) {
            ValueRow(stringResource(R.string.progress_total), "${progress.total}")
            ValueRow(stringResource(R.string.progress_streak), pluralStringResource(R.plurals.progress_days, progress.streak, progress.streak))
            ValueRow(stringResource(R.string.progress_best_streak), pluralStringResource(R.plurals.progress_days, progress.bestStreak, progress.bestStreak))
            ValueRow(stringResource(R.string.progress_shields), "${progress.shields}")
        }
        BgCard(spacing = 12) {
            Eyebrow(stringResource(R.string.progress_this_week), NurseSection.TODAY)
            WeekColumns(progress.week, progress.goal, today)
        }
        BgCard(spacing = 8) {
            Eyebrow(stringResource(R.string.progress_earn_title), NurseSection.TODAY)
            CARE_POINT_ROWS.forEachIndexed { i, (text, kind) ->
                if (i > 0) CardDivider()
                Row(Modifier.fillMaxWidth().semantics(mergeDescendants = true) {}.padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                    Column(Modifier.weight(1f)) {
                        Text(stringResource(text), style = MaterialTheme.typography.bodyLarge, color = Burnout.colors.text)
                        SecondaryText(
                            stringResource(if (kind.perDay > 1) R.string.progress_earn_twice else R.string.progress_earn_once, kind.points),
                            small = true,
                        )
                    }
                    Spacer(Modifier.width(12.dp))
                    Text(
                        "+${kind.points}",
                        Modifier.clearAndSetSemantics { },
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                        color = colors.ink,
                    )
                }
            }
            EvidenceLibrary.entry(NurseProgress.SOURCE_ID)?.let { entry ->
                Box(
                    Modifier.heightIn(min = 48.dp).clickable(role = Role.Button) { onOpenSource(entry.id) },
                    contentAlignment = Alignment.CenterStart,
                ) {
                    Text(stringResource(R.string.chart_source, entry.shortSource), style = MaterialTheme.typography.bodyMedium, color = Burnout.colors.accent)
                }
            }
        }
        BgCard(spacing = 0) {
            NavRow(stringResource(R.string.milestones_title), onOpenMilestones)
        }
        if (onInvite != null) {
            BgCard(spacing = 0) { InviteFriendRow(onInvite) }
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Sharing and inviting (docs/SHIFTBLOOM-GROWTH.md parts 2 and 3)
// ---------------------------------------------------------------------------------------------

/** "Share my progress" on Your progress: an outlined button in the Today ink, read as "Share my progress as an image". */
@Composable
fun ShareProgressButton(onClick: () -> Unit, modifier: Modifier = Modifier) {
    val ink = Burnout.section(NurseSection.TODAY).ink
    val label = stringResource(R.string.growth_share_progress_cd)
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = 52.dp)
            .clip(RoundedCornerShape(14.dp))
            .background(Burnout.colors.card)
            .border(1.5.dp, ink.copy(alpha = 0.5f), RoundedCornerShape(14.dp))
            .clickable(role = Role.Button, onClick = onClick)
            .clearAndSetSemantics {
                contentDescription = label
                role = Role.Button
                onClick { onClick(); true }
            }
            .padding(horizontal = 16.dp, vertical = 14.dp),
        horizontalArrangement = Arrangement.Center,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_share, Modifier.size(20.dp), tint = ink)
        Spacer(Modifier.width(10.dp))
        Text(stringResource(R.string.growth_share_progress), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.Bold, color = ink)
    }
}

/** The smaller "Share" text button on the goal moment and the level-up sheet. */
@Composable
fun ShareTextButton(onClick: () -> Unit, modifier: Modifier = Modifier) {
    val ink = Burnout.section(NurseSection.TODAY).ink
    val label = stringResource(R.string.growth_share_progress_cd)
    Row(
        modifier
            .heightIn(min = 48.dp)
            .clip(CircleShape)
            .clickable(role = Role.Button, onClick = onClick)
            .clearAndSetSemantics {
                contentDescription = label
                role = Role.Button
                onClick { onClick(); true }
            }
            .padding(horizontal = 16.dp, vertical = 10.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        DecorativeIcon(R.drawable.ic_share, Modifier.size(18.dp), tint = ink)
        Spacer(Modifier.width(8.dp))
        Text(stringResource(R.string.growth_share), style = MaterialTheme.typography.titleMedium, fontWeight = FontWeight.SemiBold, color = ink)
    }
}

/** "Invite a nurse friend", with its line, in Settings and at the bottom of Your progress. */
@Composable
fun InviteFriendRow(onClick: () -> Unit, modifier: Modifier = Modifier) {
    Row(
        modifier
            .fillMaxWidth()
            .heightIn(min = 48.dp)
            .clickable(role = Role.Button, onClick = onClick)
            .semantics(mergeDescendants = true) {}
            .padding(vertical = 8.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            Modifier.size(40.dp).background(Burnout.section(NurseSection.PLAN).tint, CircleShape),
            contentAlignment = Alignment.Center,
        ) {
            DecorativeIcon(R.drawable.ic_share, Modifier.size(20.dp), tint = Burnout.section(NurseSection.PLAN).ink)
        }
        Spacer(Modifier.width(14.dp))
        Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
            Text(stringResource(R.string.growth_invite_title), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold, color = Burnout.colors.text)
            SecondaryText(stringResource(R.string.growth_invite_line), small = true)
        }
        Spacer(Modifier.width(8.dp))
        DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
    }
}

/** This week as 7 small columns of points, the goal as a dashed line, with weekday letters. */
@Composable
private fun WeekColumns(week: List<Int>, goal: Int, today: DayKey) {
    val todayInk = Burnout.section(NurseSection.TODAY).ink
    val metInk = Burnout.section(NurseSection.INSIGHTS).ink
    val line = Burnout.colors.secondaryText
    val top = max(goal, week.maxOrNull() ?: 0).coerceAtLeast(1) * 1.15f
    val locale = androidx.compose.ui.platform.LocalConfiguration.current.locales[0]
    Column(verticalArrangement = Arrangement.spacedBy(6.dp)) {
        Box(Modifier.fillMaxWidth().height(112.dp)) {
            Canvas(Modifier.fillMaxSize()) {
                val y = size.height * (1f - goal / top)
                drawLine(line, Offset(0f, y), Offset(size.width, y), strokeWidth = 1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(10f, 8f)))
            }
            Row(Modifier.fillMaxSize(), horizontalArrangement = Arrangement.SpaceEvenly, verticalAlignment = Alignment.Bottom) {
                week.forEachIndexed { i, points ->
                    val day = today.adding(i - 6)
                    val name = day.date.dayOfWeek.getDisplayName(TextStyle.FULL, locale)
                    val description = stringResource(R.string.progress_week_day_cd, name, points)
                    Box(
                        Modifier.weight(1f).fillMaxHeight().clearAndSetSemantics { contentDescription = description },
                        contentAlignment = Alignment.BottomCenter,
                    ) {
                        val fraction = (points / top).coerceIn(0f, 1f)
                        Box(
                            Modifier
                                .width(22.dp)
                                .fillMaxHeight(fraction.coerceAtLeast(if (points > 0) 0.04f else 0.02f))
                                .clip(RoundedCornerShape(topStart = 6.dp, topEnd = 6.dp))
                                .background(
                                    when {
                                        points >= goal -> metInk
                                        points > 0 -> todayInk
                                        else -> line.copy(alpha = 0.25f)
                                    },
                                ),
                        )
                    }
                }
            }
        }
        Row(Modifier.fillMaxWidth().clearAndSetSemantics { }, horizontalArrangement = Arrangement.SpaceEvenly) {
            week.indices.forEach { i ->
                val day = today.adding(i - 6)
                Text(
                    day.date.dayOfWeek.getDisplayName(TextStyle.NARROW, locale),
                    Modifier.weight(1f),
                    textAlign = TextAlign.Center,
                    style = MaterialTheme.typography.labelMedium,
                    fontWeight = if (i == 6) FontWeight.Bold else FontWeight.Normal,
                    color = if (i == 6) todayInk else Burnout.colors.secondaryText,
                )
            }
        }
        SecondaryText(stringResource(R.string.progress_week_goal, goal), small = true)
    }
}

// ---------------------------------------------------------------------------------------------
// Settings: Daily care goal and Streak reminder (§2, §6)
// ---------------------------------------------------------------------------------------------

/** "Daily care goal": 10, 20, 30 or 50, the help line, then the "Streak reminder" switch. */
@OptIn(ExperimentalLayoutApi::class)
@Composable
fun CareGoalSettings(
    goal: Int,
    onGoal: (Int) -> Unit,
    reminder: Boolean,
    onReminder: (Boolean) -> Unit,
    /** SB-10: the Simple mode switch; null hides it. */
    simpleMode: Boolean? = null,
    onSimpleMode: (Boolean) -> Unit = {},
    /** SB-10: the Time off row; null hides it. */
    onOpenTimeOff: (() -> Unit)? = null,
) {
    val context = LocalContext.current
    val ink = Burnout.section(NurseSection.TODAY).ink
    BgCard(spacing = 8) {
        SecondaryText(stringResource(R.string.progress_goal_help))
        FlowRow(Modifier.selectableGroup(), horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            NurseProgress.GOALS.forEach { option ->
                val selected = option == goal
                val description = stringResource(R.string.progress_goal_option_cd, option)
                Box(
                    Modifier
                        .heightIn(min = 48.dp)
                        .widthIn(min = 64.dp)
                        .clip(RoundedCornerShape(50))
                        .background(if (selected) ink else Burnout.section(NurseSection.TODAY).tint)
                        .selectable(selected = selected, role = Role.RadioButton, onClick = { onGoal(option) })
                        .semantics { contentDescription = description }
                        .padding(horizontal = 18.dp, vertical = 10.dp),
                    contentAlignment = Alignment.Center,
                ) {
                    Text(
                        "$option",
                        color = if (selected) Burnout.section(NurseSection.TODAY).tint else ink,
                        style = MaterialTheme.typography.titleMedium,
                        fontWeight = FontWeight.Bold,
                    )
                }
            }
        }
        CardDivider()
        SwitchRow(stringResource(R.string.progress_streak_reminder), reminder, onCheckedChange = onReminder)
        SecondaryText(
            stringResource(R.string.progress_streak_reminder_footer, formatTime(context, NurseProgress.REMINDER_HOUR, NurseProgress.REMINDER_MINUTE)),
            small = true,
        )
        if (simpleMode != null) {
            CardDivider()
            SwitchRow(stringResource(R.string.settings_simple_mode_nurse), simpleMode, onCheckedChange = onSimpleMode)
            SecondaryText(stringResource(R.string.settings_simple_mode_footer_nurse), small = true)
        }
        if (onOpenTimeOff != null) {
            CardDivider()
            NavRow(stringResource(R.string.settings_time_off_nurse), onOpenTimeOff)
            SecondaryText(stringResource(R.string.settings_time_off_footer_nurse), small = true)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// The twelve stages side by side (android/store/plant-stages.png)
// ---------------------------------------------------------------------------------------------

/** Every stage from Seed to Forest, each with its name and level. */
@Composable
fun PlantStages(modifier: Modifier = Modifier) {
    Row(
        modifier.background(Burnout.colors.background).padding(horizontal = 20.dp, vertical = 16.dp),
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        (1..12).forEach { level ->
            Column(horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Box(Modifier.size(104.dp).background(Burnout.section(NurseSection.TODAY).tint, RoundedCornerShape(22.dp)), contentAlignment = Alignment.Center) {
                    CarePlant(level, Modifier.size(88.dp))
                }
                Text(NurseProgress.levelName(level), style = MaterialTheme.typography.titleSmall, fontWeight = FontWeight.Bold, color = Burnout.colors.text)
                Text("$level", style = MaterialTheme.typography.labelMedium, color = Burnout.colors.secondaryText)
            }
        }
    }
}
