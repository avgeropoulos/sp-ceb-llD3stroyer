package com.burnoutguard.app.ui.screens

import android.view.HapticFeedbackConstants
import androidx.annotation.StringRes
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseInOut
import androidx.compose.animation.core.Spring
import androidx.compose.animation.core.animateFloatAsState
import androidx.compose.animation.core.snap
import androidx.compose.animation.core.spring
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Rect
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.PathEffect
import androidx.compose.ui.graphics.PathOperation
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.role
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.IntOffset
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.min
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.BreathGarden
import com.burnoutguard.core.BubbleRound
import com.burnoutguard.core.MatchGame
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.roundToInt
import kotlin.math.sin
import kotlin.random.Random
import kotlinx.coroutines.delay

/*
 * "Unwind": three light games for a short break, on Today in Nurse Burnout Guard only
 * (docs/PRODUCT-nurse.md "Unwind"). The rules are in :core (Games.kt); these are the
 * screens. Nothing is saved except the breathing-log day when the garden is finished.
 * No scores to keep, no streaks, no leaderboards.
 */

/** The three games, in the order the Today card lists them. */
enum class UnwindGame(val route: String, @StringRes val title: Int, @StringRes val subtitle: Int) {
    BUBBLES("unwind/bubbles", R.string.unwind_bubbles_title, R.string.unwind_bubbles_subtitle),
    MATCH("unwind/match", R.string.unwind_match_title, R.string.unwind_match_subtitle),
    GARDEN("unwind/garden", R.string.unwind_garden_title, R.string.unwind_garden_subtitle),
}

/** Seconds on a clock that only moves forward. The games take their own clock so tests can drive them. */
val gameClockSeconds: () -> Double = { System.nanoTime() / 1_000_000_000.0 }

/** True when the user turned off animations ("Remove animations" in Android's accessibility settings). */
@Composable
fun rememberReduceMotion(): Boolean {
    val context = LocalContext.current
    return remember(context) { animationsDisabled(context) }
}

// ---------------------------------------------------------------------------------------------
// The card on Today
// ---------------------------------------------------------------------------------------------

/** "Unwind for a minute": the card on Today that opens each game. */
@Composable
fun UnwindCard(onOpen: (UnwindGame) -> Unit, modifier: Modifier = Modifier) {
    BgCard(modifier, spacing = 8) {
        NurseIllustration(Illustration.UNWIND, Modifier.padding(bottom = 4.dp), maxHeight = 150.dp)
        Text(
            stringResource(R.string.unwind_title),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        SecondaryText(stringResource(R.string.unwind_subtitle))
        UnwindGame.entries.forEach { game ->
            Row(
                Modifier
                    .fillMaxWidth()
                    .heightIn(min = 48.dp)
                    .clickable(role = Role.Button) { onOpen(game) }
                    .padding(vertical = 8.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                GameIcon(game, Modifier.size(28.dp))
                Spacer(Modifier.width(14.dp))
                Column(Modifier.weight(1f)) {
                    Text(stringResource(game.title), style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold)
                    SecondaryText(stringResource(game.subtitle), small = true)
                }
                Spacer(Modifier.width(8.dp))
                DecorativeIcon(R.drawable.ic_chevron_right, Modifier.size(20.dp), tint = Burnout.colors.secondaryText)
            }
        }
    }
}

/** A small drawn icon for each game: three bubbles, four cards, a flower. Decorative. */
@Composable
private fun GameIcon(game: UnwindGame, modifier: Modifier) {
    val colors = Burnout.colors
    Canvas(modifier.clearAndSetSemantics {}) {
        val s = size.minDimension
        when (game) {
            UnwindGame.BUBBLES -> {
                drawCircle(colors.accent.copy(alpha = 0.6f), s * 0.24f, Offset(s * 0.32f, s * 0.64f))
                drawCircle(BUBBLE_BLUE.copy(alpha = 0.8f), s * 0.18f, Offset(s * 0.7f, s * 0.4f))
                drawCircle(colors.warm.copy(alpha = 0.6f), s * 0.12f, Offset(s * 0.36f, s * 0.2f))
            }
            UnwindGame.MATCH -> {
                val cell = s * 0.42f
                for (row in 0..1) for (column in 0..1) {
                    drawRoundRect(
                        if (row == column) colors.accent else colors.accent.copy(alpha = 0.35f),
                        topLeft = Offset(s * 0.05f + column * (cell + s * 0.06f), s * 0.05f + row * (cell + s * 0.06f)),
                        size = Size(cell, cell),
                        cornerRadius = CornerRadius(s * 0.08f),
                    )
                }
            }
            UnwindGame.GARDEN -> drawFlower(Offset(s / 2, s / 2), s / 2, colors.warm, colors.accent)
        }
    }
}

// ---------------------------------------------------------------------------------------------
// Shared pieces
// ---------------------------------------------------------------------------------------------

/** A full-screen game: a close button and the title, then the game. */
@Composable
private fun GameFrame(title: String, onClose: () -> Unit, content: @Composable ColumnScope.() -> Unit) {
    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing),
    ) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onClose) {
                Icon(
                    painterResource(R.drawable.ic_back),
                    contentDescription = stringResource(R.string.unwind_close),
                    tint = Burnout.colors.accent,
                )
            }
            Text(
                title,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f).padding(end = 16.dp).semantics { heading() },
            )
        }
        content()
    }
}

/** The end of a game: one calm sentence, "Again" (when the game has it) and "Done". */
@Composable
private fun GameOver(message: String, onAgain: (() -> Unit)?, onDone: () -> Unit, modifier: Modifier = Modifier) {
    Box(modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Column(Modifier.verticalScroll(rememberScrollState()).padding(24.dp)) {
            BgCard(spacing = 16) {
                Text(
                    message,
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
                )
                if (onAgain != null) PrimaryButton(stringResource(R.string.unwind_again), onAgain)
                LinkButton(stringResource(R.string.done), onDone, Modifier.align(Alignment.CenterHorizontally))
            }
        }
    }
}

/** The light blue of the bubbles (the other two are the theme's accent and warm colours). */
private val BUBBLE_BLUE = Color(0xFF8CB8E6)

/** A five-petal flower centred on [center]. */
private fun DrawScope.drawFlower(center: Offset, radius: Float, petal: Color, middle: Color) {
    val petalRadius = radius * 0.42f
    for (i in 0 until 5) {
        val angle = -PI / 2 + i * 2 * PI / 5
        val at = Offset(center.x + cos(angle).toFloat() * radius * 0.5f, center.y + sin(angle).toFloat() * radius * 0.5f)
        drawCircle(petal, petalRadius, at)
    }
    drawCircle(middle, radius * 0.3f, center)
}

// ---------------------------------------------------------------------------------------------
// 1. Bubble pop
// ---------------------------------------------------------------------------------------------

private const val SPAWN_EVERY = 0.7
private const val STILL_SECONDS = 4.0
private const val FADE_IN_SECONDS = 0.3
private const val POP_SECONDS = 0.18

private class Bubble(
    val id: Int,
    /** Across and (with animations off) down the playing area, 0 to 1. */
    val x: Float,
    val y: Float,
    val sizeDp: Float,
    val born: Double,
    /** Seconds to drift from the bottom to the top. */
    val rise: Double,
    val swayPhase: Float,
    val color: Color,
) {
    var poppedAt by mutableStateOf<Double?>(null)
}

/**
 * One round of bubble pop. Time is the game's own: it stops while the screen is not
 * in front (the app is in the background or the phone is locked), so the 60 seconds are
 * 60 seconds of play.
 */
private class BubblePopState(private val clock: () -> Double, private val random: Random, private val palette: List<Color>) {
    private var pausedTotal = 0.0
    private var pausedSince: Double? = null

    fun now(): Double = clock() - pausedTotal

    fun pause() {
        if (pausedSince == null) pausedSince = clock()
    }

    fun resume() {
        pausedSince?.let { pausedTotal += clock() - it }
        pausedSince = null
    }

    var round by mutableStateOf(BubbleRound(now()))
        private set
    var popped by mutableIntStateOf(0)
        private set
    var time by mutableDoubleStateOf(now())
        private set
    var isOver by mutableStateOf(false)
        private set
    val bubbles = mutableStateListOf<Bubble>()
    private var nextSpawn = time + 0.3
    private var nextId = 0

    /** Called once a frame while the round runs. */
    fun tick(reduceMotion: Boolean) {
        val t = now()
        time = t
        if (round.isOver(t)) {
            isOver = true
            bubbles.clear()
            return
        }
        val gone = bubbles.filter { b ->
            val popped = b.poppedAt
            if (popped != null) reduceMotion || t - popped > POP_SECONDS
            else t - b.born > if (reduceMotion) STILL_SECONDS else b.rise
        }
        if (gone.isNotEmpty()) bubbles.removeAll(gone)
        if (t >= nextSpawn) {
            bubbles += Bubble(
                id = nextId++,
                x = random.nextFloat(),
                y = random.nextFloat(),
                sizeDp = 50f + random.nextFloat() * 40f,
                born = t,
                rise = 6.0 + random.nextDouble() * 3.0,
                swayPhase = random.nextFloat() * 2f * PI.toFloat(),
                color = palette[random.nextInt(palette.size)],
            )
            nextSpawn = t + SPAWN_EVERY * (0.85 + random.nextDouble() * 0.3)
        }
    }

    /** True when the tap popped the bubble (and counted it). */
    fun pop(bubble: Bubble): Boolean {
        val t = now()
        if (isOver || bubble.poppedAt != null || round.isOver(t)) return false
        round.pop(t)
        popped = round.popped
        bubble.poppedAt = t
        return true
    }

    fun restart() {
        resume()
        bubbles.clear()
        round = BubbleRound(now())
        popped = 0
        time = now()
        isOver = false
        nextSpawn = time + 0.3
    }
}

/**
 * Bubble pop: a 60-second round of popping soft bubbles that drift up. With animations
 * turned off, bubbles fade in at random places and stay still until popped or for 4 seconds.
 */
@Composable
fun BubblePopScreen(
    onClose: () -> Unit,
    clock: () -> Double = gameClockSeconds,
    reduceMotion: Boolean = rememberReduceMotion(),
    random: Random = Random.Default,
    /** Each round played to the end (Nurse Burnout Guard's care points). */
    onFinished: () -> Unit = {},
) {
    val colors = Burnout.colors
    val state = remember { BubblePopState(clock, random, listOf(colors.accent, colors.warm, BUBBLE_BLUE)) }
    val finished by rememberUpdatedState(onFinished)
    LaunchedEffect(state.isOver) { if (state.isOver) finished() }
    val view = LocalView.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle

    // The frame loop runs only while the round is on and this screen is in front. It
    // ends when the round does, and is cancelled when the screen goes away.
    LaunchedEffect(state.isOver, lifecycle) {
        if (state.isOver) return@LaunchedEffect
        lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) {
            state.resume()
            try {
                while (!state.isOver) {
                    withFrameNanos { }
                    state.tick(reduceMotion)
                }
            } finally {
                state.pause()
            }
        }
    }

    GameFrame(stringResource(R.string.unwind_bubbles_title), onClose) {
        if (state.isOver) {
            GameOver(
                stringResource(R.string.unwind_bubbles_end, state.popped),
                onAgain = state::restart,
                onDone = onClose,
            )
            return@GameFrame
        }
        // Changes once a second, so the line recomposes once a second, not every frame.
        val secondsLeft by remember(state) { derivedStateOf { ceil(state.round.remaining(state.time)).toInt() } }
        val secondsDescription = stringResource(R.string.unwind_bubbles_seconds_left_cd, secondsLeft)
        Row(Modifier.fillMaxWidth().padding(horizontal = 20.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
            Text(
                stringResource(R.string.unwind_bubbles_popped, state.popped),
                style = MaterialTheme.typography.titleMedium,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f),
            )
            Text(
                stringResource(R.string.unwind_bubbles_seconds_left, secondsLeft),
                style = MaterialTheme.typography.titleMedium,
                color = colors.secondaryText,
                modifier = Modifier.semantics { contentDescription = secondsDescription },
            )
        }
        BoxWithConstraints(Modifier.fillMaxWidth().weight(1f).clipToBounds()) {
            val width = maxWidth
            val height = maxHeight
            state.bubbles.forEach { bubble ->
                key(bubble.id) {
                    BubbleView(bubble, { state.time }, width.value, height.value, reduceMotion) {
                        if (state.pop(bubble)) view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
                    }
                }
            }
        }
    }
}

/**
 * One bubble. Its place and look are read from [time] in the layout and draw phases
 * only, so the drift redraws the bubble each frame without recomposing anything.
 */
@Composable
private fun BubbleView(
    bubble: Bubble,
    time: () -> Double,
    areaWidthDp: Float,
    areaHeightDp: Float,
    reduceMotion: Boolean,
    onPop: () -> Unit,
) {
    val label = stringResource(R.string.unwind_bubble_cd)
    val popLabel = stringResource(R.string.unwind_bubble_pop)
    Box(
        Modifier
            .offset {
                val sizePx = bubble.sizeDp.dp.toPx()
                val areaWidth = areaWidthDp.dp.toPx()
                val areaHeight = areaHeightDp.dp.toPx()
                val left = bubble.x * (areaWidth - sizePx)
                if (reduceMotion) {
                    IntOffset(left.roundToInt(), (bubble.y * (areaHeight - sizePx)).roundToInt())
                } else {
                    val progress = ((time() - bubble.born) / bubble.rise).toFloat()
                    val top = areaHeight - progress * (areaHeight + sizePx)
                    val sway = sin(progress * 6f + bubble.swayPhase) * 14.dp.toPx()
                    IntOffset((left + sway).roundToInt(), top.roundToInt())
                }
            }
            .size(bubble.sizeDp.dp)
            .graphicsLayer {
                val t = time()
                val popped = bubble.poppedAt
                if (popped != null) {
                    // A quick grow-and-fade.
                    val q = ((t - popped) / POP_SECONDS).toFloat().coerceIn(0f, 1f)
                    scaleX = 1f + 0.45f * q
                    scaleY = scaleX
                    alpha = 1f - q
                } else {
                    val age = t - bubble.born
                    val fadeIn = (age / FADE_IN_SECONDS).toFloat().coerceIn(0f, 1f)
                    val fadeOut = if (reduceMotion) ((STILL_SECONDS - age) / FADE_IN_SECONDS).toFloat().coerceIn(0f, 1f) else 1f
                    alpha = minOf(fadeIn, fadeOut)
                }
            }
            .drawBehind {
                val r = size.minDimension / 2
                drawCircle(bubble.color.copy(alpha = 0.6f), r)
                drawCircle(Color.White.copy(alpha = 0.55f), r - 1.dp.toPx(), style = Stroke(1.5.dp.toPx()))
                drawCircle(Color.White.copy(alpha = 0.45f), r * 0.16f, Offset(r * 0.66f, r * 0.66f))
            }
            .semantics { contentDescription = label }
            .clickable(interactionSource = null, indication = null, role = Role.Button, onClickLabel = popLabel, onClick = onPop),
    )
}

// ---------------------------------------------------------------------------------------------
// 2. Calm match
// ---------------------------------------------------------------------------------------------

private const val MISMATCH_MILLIS = 800L
private const val MATCH_COLUMNS = 3
private const val MATCH_ROWS = 4

/** The six calm symbols' names, by pair id. */
private val SYMBOL_NAMES = listOf(
    R.string.unwind_symbol_leaf,
    R.string.unwind_symbol_moon,
    R.string.unwind_symbol_sun,
    R.string.unwind_symbol_drop,
    R.string.unwind_symbol_star,
    R.string.unwind_symbol_cloud,
)

/**
 * Calm match: find the six pairs on 12 cards (3 columns, 4 rows). [newSeed] gives each
 * game's deck; it is a new random one every game unless a test passes its own.
 */
@Composable
fun CalmMatchScreen(
    onClose: () -> Unit,
    newSeed: () -> Long = { Random.nextLong() },
    reduceMotion: Boolean = rememberReduceMotion(),
    /** Each game played to the end (Nurse Burnout Guard's care points). */
    onFinished: () -> Unit = {},
) {
    var game by remember { mutableStateOf(MatchGame(newSeed())) }
    // MatchGame isn't observable; this counts its changes so the screen redraws.
    var changes by remember { mutableIntStateOf(0) }
    val finished by rememberUpdatedState(onFinished)
    val complete = changes.let { game.isComplete }
    LaunchedEffect(game, complete) { if (complete) finished() }

    LaunchedEffect(game, changes) {
        if (game.isShowingMismatch) {
            delay(MISMATCH_MILLIS)
            game.hideMismatch()
            changes++
        }
    }

    GameFrame(stringResource(R.string.unwind_match_title), onClose) {
        // Read so the screen recomposes after every flip.
        val cards = changes.let { game.cards.toList() }
        if (game.isComplete) {
            GameOver(
                stringResource(R.string.unwind_match_end, game.moves),
                onAgain = {
                    game = MatchGame(newSeed())
                    changes = 0
                },
                onDone = onClose,
            )
            return@GameFrame
        }
        Text(
            stringResource(R.string.unwind_match_moves, game.moves),
            style = MaterialTheme.typography.titleMedium,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.padding(horizontal = 20.dp, vertical = 8.dp),
        )
        BoxWithConstraints(
            Modifier.fillMaxWidth().weight(1f).padding(horizontal = 20.dp, vertical = 8.dp),
            contentAlignment = Alignment.TopCenter,
        ) {
            val gap = 12.dp
            val byWidth = (maxWidth - gap * (MATCH_COLUMNS - 1)) / MATCH_COLUMNS
            val byHeight = (maxHeight - gap * (MATCH_ROWS - 1)) / MATCH_ROWS * 0.8f
            val cardWidth = min(byWidth, byHeight)
            Column(verticalArrangement = Arrangement.spacedBy(gap)) {
                for (row in 0 until MATCH_ROWS) {
                    Row(horizontalArrangement = Arrangement.spacedBy(gap)) {
                        for (column in 0 until MATCH_COLUMNS) {
                            val index = row * MATCH_COLUMNS + column
                            MatchCard(
                                index = index,
                                state = cards[index],
                                symbol = game.symbols[index],
                                reduceMotion = reduceMotion,
                                modifier = Modifier.size(cardWidth, cardWidth / 0.8f),
                            ) {
                                if (game.flip(index) != MatchGame.FlipResult.IGNORED) changes++
                            }
                        }
                    }
                }
            }
        }
    }
}

@Composable
private fun MatchCard(
    index: Int,
    state: MatchGame.Card,
    symbol: Int,
    reduceMotion: Boolean,
    modifier: Modifier,
    onClick: () -> Unit,
) {
    val colors = Burnout.colors
    val showing = state != MatchGame.Card.FACE_DOWN
    // 0 is face up, 180 face down. Read only while drawing, so a flip doesn't recompose.
    val rotation = animateFloatAsState(
        targetValue = if (showing) 0f else 180f,
        animationSpec = if (reduceMotion) snap() else tween(250, easing = EaseInOut),
        label = "flip",
    )
    val name = stringResource(SYMBOL_NAMES[symbol])
    val label = when (state) {
        MatchGame.Card.FACE_DOWN -> stringResource(R.string.unwind_match_card_down, index + 1)
        MatchGame.Card.FACE_UP -> stringResource(R.string.unwind_match_card_up, index + 1, name)
        MatchGame.Card.MATCHED -> stringResource(R.string.unwind_match_card_matched, name)
    }
    val matched = state == MatchGame.Card.MATCHED
    // The tap target stays still; only the card inside turns, so a tap mid-flip still lands.
    Box(
        modifier
            .semantics { contentDescription = label }
            .clickable(role = Role.Button, onClick = onClick),
    ) {
        Box(
            Modifier
                .fillMaxSize()
                .graphicsLayer {
                    rotationY = rotation.value
                    cameraDistance = 12f * density
                }
                .drawBehind {
                    val corner = CornerRadius(14.dp.toPx())
                    if (rotation.value > 90f) {
                        // The back, in the accent colour, with a soft inner line.
                        drawRoundRect(colors.accent, cornerRadius = corner)
                        val inset = 8.dp.toPx()
                        drawRoundRect(
                            colors.onAccent.copy(alpha = 0.25f),
                            topLeft = Offset(inset, inset),
                            size = Size(size.width - 2 * inset, size.height - 2 * inset),
                            cornerRadius = CornerRadius(8.dp.toPx()),
                            style = Stroke(1.5.dp.toPx()),
                        )
                    } else {
                        drawRoundRect(if (matched) colors.accent.copy(alpha = 0.10f) else colors.card, cornerRadius = corner)
                        drawRoundRect(colors.accent.copy(alpha = 0.35f), cornerRadius = corner, style = Stroke(1.5.dp.toPx()))
                        val box = size.minDimension * 0.55f
                        drawCalmSymbol(symbol, Offset(size.width / 2, size.height / 2), box, if (matched) colors.accent.copy(alpha = 0.5f) else colors.accent)
                    }
                },
        )
    }
}

/** Draws one of the six calm symbols (leaf, moon, sun, water drop, star, cloud) in a [s] x [s] box. */
private fun DrawScope.drawCalmSymbol(id: Int, c: Offset, s: Float, color: Color) {
    when (id) {
        0 -> rotate(-35f, c) { // leaf
            val leaf = Path().apply {
                moveTo(c.x, c.y - s * 0.48f)
                quadraticTo(c.x + s * 0.42f, c.y, c.x, c.y + s * 0.48f)
                quadraticTo(c.x - s * 0.42f, c.y, c.x, c.y - s * 0.48f)
                close()
            }
            drawPath(leaf, color)
            drawLine(Color.White.copy(alpha = 0.6f), Offset(c.x, c.y - s * 0.3f), Offset(c.x, c.y + s * 0.42f), s * 0.04f, StrokeCap.Round)
        }
        1 -> { // moon: a circle with a circle taken out
            val disc = Path().apply { addOval(Rect(c, s * 0.42f)) }
            val bite = Path().apply { addOval(Rect(Offset(c.x + s * 0.2f, c.y - s * 0.14f), s * 0.36f)) }
            drawPath(Path.combine(PathOperation.Difference, disc, bite), color)
        }
        2 -> { // sun
            drawCircle(color, s * 0.22f, c)
            for (i in 0 until 8) {
                val a = i * PI / 4
                val dx = cos(a).toFloat()
                val dy = sin(a).toFloat()
                drawLine(color, Offset(c.x + dx * s * 0.32f, c.y + dy * s * 0.32f), Offset(c.x + dx * s * 0.46f, c.y + dy * s * 0.46f), s * 0.07f, StrokeCap.Round)
            }
        }
        3 -> { // water drop
            val r = s * 0.28f
            val bottom = Offset(c.x, c.y + s * 0.16f)
            drawCircle(color, r, bottom)
            val tip = Path().apply {
                moveTo(c.x, c.y - s * 0.48f)
                lineTo(c.x + r * 0.866f, bottom.y - r * 0.5f)
                lineTo(c.x - r * 0.866f, bottom.y - r * 0.5f)
                close()
            }
            drawPath(tip, color)
        }
        4 -> { // star
            val star = Path()
            for (i in 0 until 10) {
                val radius = if (i % 2 == 0) s * 0.48f else s * 0.2f
                val a = -PI / 2 + i * PI / 5
                val x = c.x + cos(a).toFloat() * radius
                val y = c.y + sin(a).toFloat() * radius + s * 0.04f
                if (i == 0) star.moveTo(x, y) else star.lineTo(x, y)
            }
            star.close()
            drawPath(star, color)
        }
        else -> { // cloud
            drawCircle(color, s * 0.17f, Offset(c.x - s * 0.22f, c.y + s * 0.06f))
            drawCircle(color, s * 0.24f, Offset(c.x + 0.02f * s, c.y - s * 0.06f))
            drawCircle(color, s * 0.17f, Offset(c.x + s * 0.24f, c.y + s * 0.06f))
            drawRoundRect(
                color,
                topLeft = Offset(c.x - s * 0.4f, c.y + s * 0.02f),
                size = Size(s * 0.8f, s * 0.21f),
                cornerRadius = CornerRadius(s * 0.1f),
            )
        }
    }
}

// ---------------------------------------------------------------------------------------------
// 3. Breathing garden
// ---------------------------------------------------------------------------------------------

private const val SMALL_SCALE = 0.6f
private const val HINT_MILLIS = 2_500L

/**
 * Breathing garden: hold the circle to breathe in, let go to breathe out. Each hold of
 * 2 seconds or more grows a flower; six flowers finish the garden, which calls
 * [onComplete] once (the app records today in the breathing log, as the breathing
 * exercise does). [clock] times the holds; tests pass their own.
 */
@Composable
fun BreathingGardenScreen(
    onComplete: () -> Unit,
    onClose: () -> Unit,
    clock: () -> Double = gameClockSeconds,
    reduceMotion: Boolean = rememberReduceMotion(),
) {
    val colors = Burnout.colors
    val garden = remember { BreathGarden() }
    var flowers by remember { mutableIntStateOf(0) }
    var holding by remember { mutableStateOf(false) }
    var started by remember { mutableStateOf(false) }
    var hintShownAt by remember { mutableIntStateOf(0) }
    var showHint by remember { mutableStateOf(false) }
    var recorded by rememberSaveable { mutableStateOf(false) }
    val scale = remember { Animatable(SMALL_SCALE) }
    val latestClock by rememberUpdatedState(clock)
    val latestComplete by rememberUpdatedState(onComplete)

    LaunchedEffect(holding, started) {
        if (reduceMotion || !started) return@LaunchedEffect
        // The circle slowly grows while held and shrinks after.
        if (holding) scale.animateTo(1f, tween(4_000, easing = EaseInOut))
        else scale.animateTo(SMALL_SCALE, tween(5_000, easing = EaseInOut))
    }
    LaunchedEffect(hintShownAt) {
        if (showHint) {
            delay(HINT_MILLIS)
            showHint = false
        }
    }

    fun release() {
        holding = false
        if (garden.release(latestClock())) {
            flowers = garden.flowers
            showHint = false
            if (garden.isComplete && !recorded) {
                recorded = true
                latestComplete()
            }
        } else if (!garden.isComplete) {
            showHint = true
            hintShownAt++
        }
    }

    GameFrame(stringResource(R.string.unwind_garden_title), onClose) {
        FlowerRow(flowers, reduceMotion, Modifier.align(Alignment.CenterHorizontally).padding(top = 8.dp))
        if (flowers >= BreathGarden.GOAL) {
            GameOver(stringResource(R.string.unwind_garden_end), onAgain = null, onDone = onClose)
            return@GameFrame
        }
        Column(
            Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(24.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(24.dp),
        ) {
            val circleDescription = stringResource(R.string.unwind_garden_circle_cd)
            Box(
                Modifier
                    .size(240.dp)
                    .drawBehind {
                        val r = size.minDimension / 2
                        drawCircle(colors.accent.copy(alpha = 0.15f), r)
                        if (reduceMotion) {
                            // No growing or shrinking: the circle only gets deeper while held.
                            drawCircle(colors.accent.copy(alpha = if (holding) 0.8f else 0.45f), r * 0.8f)
                        } else {
                            drawCircle(colors.accent.copy(alpha = 0.55f), r * scale.value)
                        }
                    }
                    .semantics {
                        contentDescription = circleDescription
                        role = Role.Button
                    }
                    .pointerInput(Unit) {
                        detectTapGestures(
                            onPress = {
                                if (!garden.isComplete) {
                                    garden.press(latestClock())
                                    holding = true
                                    started = true
                                    showHint = false
                                }
                                tryAwaitRelease()
                                if (holding) release()
                            },
                        )
                    },
            )
            if (started) {
                Text(
                    stringResource(if (holding) R.string.unwind_garden_in else R.string.unwind_garden_out),
                    style = MaterialTheme.typography.headlineSmall,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center,
                )
            }
            Text(
                stringResource(if (showHint) R.string.unwind_garden_longer else R.string.unwind_garden_subtitle),
                style = MaterialTheme.typography.bodyLarge,
                color = if (showHint) colors.warm else colors.secondaryText,
                textAlign = TextAlign.Center,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
        }
    }
}

/** Six slots that fill with flowers as the garden grows. */
@Composable
private fun FlowerRow(flowers: Int, reduceMotion: Boolean, modifier: Modifier = Modifier) {
    val colors = Burnout.colors
    val description = stringResource(R.string.unwind_garden_flowers_cd, flowers, BreathGarden.GOAL)
    Row(
        modifier.clearAndSetSemantics { contentDescription = description },
        horizontalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        for (i in 0 until BreathGarden.GOAL) {
            val grown = animateFloatAsState(
                targetValue = if (i < flowers) 1f else 0f,
                animationSpec = if (reduceMotion) snap() else spring(dampingRatio = Spring.DampingRatioMediumBouncy, stiffness = Spring.StiffnessLow),
                label = "flower",
            )
            Canvas(Modifier.size(36.dp)) {
                val r = size.minDimension / 2
                drawCircle(colors.secondaryText.copy(alpha = 0.5f), r - 2.dp.toPx(), style = Stroke(1.5.dp.toPx(), pathEffect = PathEffect.dashPathEffect(floatArrayOf(4.dp.toPx(), 4.dp.toPx()))))
                val g = grown.value
                if (g > 0f) drawFlower(center, r * g, colors.warm, colors.accent)
            }
        }
    }
}
