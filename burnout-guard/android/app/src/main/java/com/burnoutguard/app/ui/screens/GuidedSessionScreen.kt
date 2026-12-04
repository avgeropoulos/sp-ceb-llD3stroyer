package com.burnoutguard.app.ui.screens

import android.view.HapticFeedbackConstants
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseInOut
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableDoubleStateOf
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LocalLifecycleOwner
import androidx.lifecycle.repeatOnLifecycle
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.BgCard
import com.burnoutguard.app.ui.components.LinkButton
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.BreathMotion
import com.burnoutguard.core.GuidedSession
import java.util.Locale
import kotlin.math.ceil

private const val SMALL_CIRCLE = 0.45f

/**
 * The shared player for the guided sessions (paced breathing, muscle relaxation, body
 * scan): big text, a progress ring, pause and stop. The screen stays on while it runs,
 * the phone gives a light tick at each new step, and with "Remove animations" on the
 * breathing circle doesn't grow or shrink. Finishing calls [onComplete] once (the app
 * records today in the breathing log, as the breathing exercise does). Time stops while
 * paused or while the screen is not in front. [clock] gives seconds; tests pass their own.
 */
@Composable
fun GuidedSessionScreen(
    session: GuidedSession,
    onComplete: () -> Unit,
    onClose: () -> Unit,
    clock: () -> Double = gameClockSeconds,
    reduceMotion: Boolean = rememberReduceMotion(),
) {
    val colors = Burnout.colors
    val view = LocalView.current
    val lifecycle = LocalLifecycleOwner.current.lifecycle
    var started by rememberSaveable { mutableStateOf(false) }
    var paused by rememberSaveable { mutableStateOf(false) }
    var finished by rememberSaveable { mutableStateOf(false) }
    var elapsed by rememberSaveable { mutableDoubleStateOf(0.0) }
    val latestClock by rememberUpdatedState(clock)
    val latestComplete by rememberUpdatedState(onComplete)
    val total = session.totalSeconds.toDouble()
    val index = session.stepIndexAt(elapsed) ?: session.steps.lastIndex
    val step = session.steps[index]

    // Keep the screen on while the session runs.
    DisposableEffect(view, started, finished) {
        view.keepScreenOn = started && !finished
        onDispose { view.keepScreenOn = false }
    }

    // The clock: runs only while started, not paused, not finished and the screen is in front.
    LaunchedEffect(started, paused, finished, lifecycle) {
        if (!started || paused || finished) return@LaunchedEffect
        lifecycle.repeatOnLifecycle(Lifecycle.State.RESUMED) {
            var last = latestClock()
            while (!finished) {
                withFrameNanos { }
                val now = latestClock()
                elapsed = (elapsed + (now - last).coerceAtLeast(0.0)).coerceAtMost(total)
                last = now
                if (elapsed >= total) {
                    finished = true
                    latestComplete()
                }
            }
        }
    }

    // A light tick on each new step.
    var lastIndex by remember { mutableIntStateOf(index) }
    LaunchedEffect(index) {
        if (index != lastIndex) {
            lastIndex = index
            if (started && !finished) view.performHapticFeedback(HapticFeedbackConstants.CLOCK_TICK)
        }
    }

    // The breathing circle grows on "in", holds, and shrinks on "out".
    val scale = remember { Animatable(if (reduceMotion) 0.8f else SMALL_CIRCLE) }
    LaunchedEffect(index, paused, started) {
        if (reduceMotion || !started || paused) return@LaunchedEffect
        val remaining = ((session.startOf(index) + step.seconds - elapsed) * 1000).toInt().coerceAtLeast(1)
        when (step.motion) {
            BreathMotion.IN -> scale.animateTo(1f, tween(remaining, easing = EaseInOut))
            BreathMotion.OUT -> scale.animateTo(SMALL_CIRCLE, tween(remaining, easing = EaseInOut))
            BreathMotion.HOLD, BreathMotion.NONE -> Unit
        }
    }

    Column(
        Modifier
            .fillMaxSize()
            .background(colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing),
    ) {
        Row(Modifier.fillMaxWidth().padding(horizontal = 4.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onClose) {
                Icon(painterResource(R.drawable.ic_back), contentDescription = stringResource(R.string.unwind_close), tint = colors.accent)
            }
            Text(
                session.title,
                style = MaterialTheme.typography.titleLarge,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier.weight(1f).padding(end = 16.dp).semantics { heading() },
            )
        }
        Column(
            Modifier.weight(1f).fillMaxWidth().verticalScroll(rememberScrollState()).padding(horizontal = 24.dp, vertical = 12.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(20.dp),
        ) {
            when {
                finished -> BgCard(spacing = 12) {
                    Text(
                        stringResource(R.string.guided_done_title),
                        style = MaterialTheme.typography.headlineSmall,
                        fontWeight = FontWeight.SemiBold,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.fillMaxWidth().semantics { liveRegion = LiveRegionMode.Polite },
                    )
                    SecondaryText(stringResource(R.string.guided_done_body), Modifier.fillMaxWidth())
                }
                !started -> BgCard(spacing = 12) {
                    Text(
                        stringResource(R.string.guided_minutes, session.totalSeconds / 60),
                        style = MaterialTheme.typography.bodyLarge,
                    )
                    session.note?.let { Text(it, style = MaterialTheme.typography.bodyLarge, fontWeight = FontWeight.SemiBold) }
                    SecondaryText(session.steps.first().text)
                }
                else -> {
                    val left = formatSeconds(ceil(total - elapsed).toInt())
                    val percent = ((elapsed / total) * 100).toInt()
                    val progressDescription = stringResource(R.string.guided_progress_cd, percent, left)
                    // Smaller at large text sizes, so the words stay on screen.
                    val ring = if (LocalDensity.current.fontScale >= 1.5f) 160.dp else 240.dp
                    Box(Modifier.size(ring).clearAndSetSemantics { contentDescription = progressDescription }, contentAlignment = Alignment.Center) {
                        val breathing = session.steps.any { it.motion != BreathMotion.NONE }
                        Canvas(Modifier.fillMaxSize()) {
                            val stroke = 10.dp.toPx()
                            val inset = stroke / 2
                            val arc = Size(size.width - stroke, size.height - stroke)
                            drawArc(colors.divider, 0f, 360f, false, Offset(inset, inset), arc, style = Stroke(stroke))
                            drawArc(colors.accent, -90f, (360 * elapsed / total).toFloat(), false, Offset(inset, inset), arc, style = Stroke(stroke, cap = StrokeCap.Round))
                            val r = size.minDimension / 2 - stroke * 2
                            drawCircle(colors.accent.copy(alpha = 0.12f), r)
                            if (breathing) {
                                val inner = if (reduceMotion) {
                                    when (step.motion) {
                                        BreathMotion.IN, BreathMotion.HOLD -> 0.85f
                                        else -> 0.6f
                                    }
                                } else {
                                    scale.value
                                }
                                drawCircle(colors.accent.copy(alpha = 0.5f), r * inner)
                            }
                        }
                        if (session.steps.none { it.motion != BreathMotion.NONE }) {
                            Text(left, style = MaterialTheme.typography.headlineMedium, fontWeight = FontWeight.SemiBold)
                        }
                    }
                    Text(
                        step.text,
                        style = MaterialTheme.typography.headlineSmall,
                        fontWeight = FontWeight.SemiBold,
                        textAlign = TextAlign.Center,
                        modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
                    )
                    step.detail?.let { Text(it, style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center, color = colors.secondaryText) }
                    SecondaryText(if (paused) stringResource(R.string.guided_paused) else stringResource(R.string.guided_left, left))
                }
            }
        }
        Column(Modifier.fillMaxWidth().padding(horizontal = 24.dp, vertical = 12.dp), horizontalAlignment = Alignment.CenterHorizontally) {
            when {
                finished -> PrimaryButton(stringResource(R.string.done), onClose)
                !started -> PrimaryButton(stringResource(R.string.guided_start), { started = true })
                else -> {
                    PrimaryButton(stringResource(if (paused) R.string.guided_resume else R.string.guided_pause), { paused = !paused })
                    Spacer(Modifier.size(4.dp))
                    LinkButton(stringResource(R.string.guided_stop), onClose)
                }
            }
        }
    }
}

/** "3:05". */
private fun formatSeconds(seconds: Int): String = String.format(Locale.US, "%d:%02d", seconds / 60, seconds % 60)
