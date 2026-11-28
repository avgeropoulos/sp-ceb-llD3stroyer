package com.burnoutguard.app.ui.screens

import android.content.Context
import android.provider.Settings
import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.EaseInOut
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.LiveRegionMode
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.liveRegion
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SecondaryText
import com.burnoutguard.app.ui.theme.Burnout
import kotlinx.coroutines.delay

const val BREATHS = 6
private const val IN_MILLIS = 4_000
private const val OUT_MILLIS = 6_000

private enum class Phase { READY, IN, OUT, DONE }

/** True when the user turned off animations in the system settings. */
fun animationsDisabled(context: Context): Boolean =
    Settings.Global.getFloat(context.contentResolver, Settings.Global.ANIMATOR_DURATION_SCALE, 1f) == 0f

/** One minute of paced breathing: in for 4 seconds, out for 6, six times. */
@Composable
fun BreathingScreen(onFinishedAllBreaths: () -> Unit, onClose: () -> Unit) {
    val context = LocalContext.current
    val reduceMotion = remember { animationsDisabled(context) }
    var phase by rememberSaveable { mutableStateOf(Phase.READY) }
    var breath by rememberSaveable { mutableIntStateOf(0) }
    val scale = remember { Animatable(if (reduceMotion) 0.8f else 0.45f) }
    val finished by rememberUpdatedState(onFinishedAllBreaths)

    LaunchedEffect(Unit) {
        if (phase == Phase.DONE) return@LaunchedEffect
        delay(1_500)
        for (i in 1..BREATHS) {
            breath = i
            phase = Phase.IN
            if (reduceMotion) delay(IN_MILLIS.toLong()) else scale.animateTo(1f, tween(IN_MILLIS, easing = EaseInOut))
            phase = Phase.OUT
            if (reduceMotion) delay(OUT_MILLIS.toLong()) else scale.animateTo(0.45f, tween(OUT_MILLIS, easing = EaseInOut))
        }
        phase = Phase.DONE
        finished()
    }

    val colors = Burnout.colors
    Column(
        Modifier
            .fillMaxSize()
            .background(colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(24.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(32.dp),
    ) {
        Spacer(Modifier.weight(1f))
        Box(
            Modifier
                .fillMaxWidth()
                .widthIn(max = 260.dp)
                .size(260.dp)
                .clearAndSetSemantics {},
            contentAlignment = Alignment.Center,
        ) {
            Canvas(Modifier.fillMaxSize()) {
                val radius = size.minDimension / 2
                drawCircle(colors.accent.copy(alpha = 0.15f), radius)
                drawCircle(colors.accent.copy(alpha = 0.55f), radius * scale.value)
            }
        }
        val prompt = stringResource(
            when (phase) {
                Phase.READY -> R.string.breathing_get_comfortable
                Phase.IN -> R.string.breathing_in
                Phase.OUT -> R.string.breathing_out
                Phase.DONE -> R.string.breathing_done_prompt
            }
        )
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Text(
                prompt,
                style = MaterialTheme.typography.headlineSmall,
                fontWeight = FontWeight.SemiBold,
                textAlign = TextAlign.Center,
                modifier = Modifier.semantics { liveRegion = LiveRegionMode.Polite },
            )
            if (phase == Phase.IN || phase == Phase.OUT) {
                SecondaryText(stringResource(R.string.breathing_progress, breath, BREATHS), Modifier.padding(top = 8.dp))
            }
        }
        Spacer(Modifier.weight(1f))
        PrimaryButton(
            stringResource(if (phase == Phase.DONE) R.string.done else R.string.breathing_end_early),
            onClose,
        )
    }
}
