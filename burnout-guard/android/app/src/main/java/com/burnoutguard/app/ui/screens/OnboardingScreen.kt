package com.burnoutguard.app.ui.screens

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.burnoutguard.app.AppEdition
import com.burnoutguard.app.R
import com.burnoutguard.app.ui.components.DecorativeIcon
import com.burnoutguard.app.ui.components.Illustration
import com.burnoutguard.app.ui.components.NurseIllustration
import com.burnoutguard.app.ui.components.PrimaryButton
import com.burnoutguard.app.ui.components.SwitchRow
import com.burnoutguard.app.ui.components.WellnessDisclaimer
import com.burnoutguard.app.ui.components.illustrationsShown
import com.burnoutguard.app.ui.theme.Burnout
import com.burnoutguard.core.FounderProfile
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch

private const val PAGES = 5

/**
 * Five pages: welcome, the founder's story (two pages), privacy, and an
 * optional morning reminder. [onFinish] gets whether notifications may be
 * shown (permission already asked) and the chosen time.
 *
 * Shiftbloom (docs/SHIFTBLOOM-FIRST-WEEK.md A.3): only the sprouting welcome ([WelcomeScreen],
 * docs/SHIFTBLOOM-POLISH.md §1); the snapshot intro and its questions follow. The founder story
 * moved to Settings > About, and the reminder is offered on Today after the first check-in, so
 * onboarding finishes with no reminder.
 */
@Composable
fun OnboardingScreen(
    onFinish: (wantsReminder: Boolean, allowed: Boolean, hour: Int, minute: Int) -> Unit,
) {
    if (AppEdition.isNurse) {
        WelcomeScreen(onStart = { onFinish(false, false, 7, 30) })
        return
    }
    val pages = PAGES
    val pager = rememberPagerState { pages }
    val scope = rememberCoroutineScope()
    var wantsReminder by rememberSaveable { mutableStateOf(true) }
    var hour by rememberSaveable { mutableIntStateOf(7) }
    var minute by rememberSaveable { mutableIntStateOf(30) }

    val askPermission = rememberNotificationPermissionRequest { allowed -> onFinish(true, allowed, hour, minute) }

    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.colors.background)
            .windowInsetsPadding(WindowInsets.safeDrawing),
    ) {
        HorizontalPager(pager, Modifier.weight(1f).fillMaxWidth()) { index ->
            when (val page = index) {
                0 -> OnboardingPage(
                    R.drawable.ic_shield,
                    stringResource(R.string.app_name),
                    illustration = Illustration.WELCOME,
                ) {
                    Text(stringResource(R.string.onboarding_welcome_line1), style = MaterialTheme.typography.bodyLarge)
                    Text(stringResource(R.string.onboarding_welcome_line2), style = MaterialTheme.typography.bodyLarge)
                }
                1, 2 -> {
                    val screen = FounderProfile.story[page - 1]
                    OnboardingPage(if (page == 1) R.drawable.ic_story else R.drawable.ic_heart, screen.title) {
                        screen.paragraphs.forEach { Text(it, style = MaterialTheme.typography.bodyLarge) }
                        Text(
                            FounderProfile.byline,
                            color = Burnout.colors.accent,
                            style = MaterialTheme.typography.titleSmall,
                            fontWeight = FontWeight.SemiBold,
                        )
                    }
                }
                3 -> OnboardingPage(R.drawable.ic_lock, stringResource(R.string.onboarding_privacy_title)) {
                    IconLine(R.drawable.ic_phone, stringResource(R.string.onboarding_privacy_device))
                    // General only (docs/SHIFTBLOOM-TRUST.md SB-03); Shiftbloom's onboarding never shows this page.
                    if (!AppEdition.isNurse) IconLine(R.drawable.ic_hand, stringResource(R.string.onboarding_privacy_optional))
                    IconLine(R.drawable.ic_shield, stringResource(R.string.privacy_downloads))
                    IconLine(R.drawable.ic_trash, stringResource(R.string.onboarding_privacy_delete))
                    WellnessDisclaimer(Modifier.padding(top = 8.dp))
                }
                else -> OnboardingPage(R.drawable.ic_bell, stringResource(R.string.onboarding_reminder_title)) {
                    Text(stringResource(R.string.onboarding_reminder_body), style = MaterialTheme.typography.bodyLarge)
                    SwitchRow(stringResource(R.string.onboarding_reminder_toggle), wantsReminder) { wantsReminder = it }
                    if (wantsReminder) {
                        TimeRow(hour, minute) { h, m ->
                            hour = h
                            minute = m
                        }
                    }
                }
            }
        }

        PageDots(pager.currentPage, pages)

        PrimaryButton(
            stringResource(if (pager.currentPage == pages - 1) R.string.onboarding_get_started else R.string.onboarding_continue),
            onClick = {
                if (pager.currentPage < pages - 1) {
                    scope.launch { pager.animateScrollToPage(pager.currentPage + 1) }
                } else if (wantsReminder) {
                    askPermission()
                } else {
                    onFinish(false, false, hour, minute)
                }
            },
            modifier = Modifier.padding(horizontal = 24.dp, vertical = 16.dp),
        )
    }
}

@Composable
private fun PageDots(current: Int, count: Int) {
    val description = stringResource(R.string.onboarding_page, current + 1, count)
    Row(
        Modifier
            .fillMaxWidth()
            .padding(top = 8.dp)
            .clearAndSetSemantics { contentDescription = description },
        horizontalArrangement = Arrangement.Center,
    ) {
        repeat(count) { index ->
            Box(
                Modifier
                    .padding(horizontal = 4.dp)
                    .size(8.dp)
                    .background(
                        if (index == current) Burnout.colors.accent else Burnout.colors.divider,
                        CircleShape,
                    )
            )
        }
    }
}

@Composable
private fun IconLine(icon: Int, text: String) {
    Row(verticalAlignment = Alignment.Top) {
        DecorativeIcon(icon, Modifier.padding(top = 2.dp).size(22.dp))
        Spacer(Modifier.width(12.dp))
        Text(text, style = MaterialTheme.typography.bodyLarge)
    }
}

@Composable
private fun OnboardingPage(
    icon: Int,
    title: String,
    /** Shiftbloom's art in place of the icon (not at large text sizes, where the icon stays). */
    illustration: Illustration? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 28.dp)
            .padding(top = 48.dp, bottom = 24.dp),
        verticalArrangement = Arrangement.spacedBy(18.dp),
    ) {
        if (illustration != null && illustrationsShown()) {
            NurseIllustration(illustration, maxHeight = 180.dp)
        } else {
            DecorativeIcon(icon, Modifier.size(44.dp))
        }
        Text(
            title,
            style = MaterialTheme.typography.headlineLarge,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.semantics { heading() },
        )
        content()
    }
}

// ---------------------------------------------------------------------------------------------
// Shiftbloom's welcome: your plant sprouts (docs/SHIFTBLOOM-POLISH.md §1)
// ---------------------------------------------------------------------------------------------

/** The welcome's length, about 2.4 s: pot, seed, growth, sparkle; the words fade in at the end. */
const val WELCOME_MILLIS = 2_400

/**
 * The animated welcome on the Today tint: the pot fades and rises in, a seed drops into the
 * soil, the plant grows from level 1 to level 3 (a light haptic as the leaves open) and a small
 * sparkle pops at the top; then the words fade in. With animations off ([reduceMotion]) the
 * grown plant fades in at once. [frame] (0 to 1) draws one fixed moment, for pictures and tests.
 * The plant is decorative; the title is read first.
 */
@Composable
fun WelcomeScreen(
    onStart: () -> Unit,
    reduceMotion: Boolean = rememberReduceMotion(),
    frame: Float? = null,
) {
    val view = androidx.compose.ui.platform.LocalView.current
    val time = remember { Animatable(frame ?: if (reduceMotion) 1f else 0f) }
    val fade = remember { Animatable(if (frame != null || !reduceMotion) 1f else 0f) }
    LaunchedEffect(Unit) {
        if (frame != null) return@LaunchedEffect
        if (reduceMotion) {
            fade.animateTo(1f, tween(400))
            return@LaunchedEffect
        }
        launch {
            // The leaves open about halfway through the growth.
            delay(WELCOME_LEAVES_MILLIS)
            view.performHapticFeedback(android.view.HapticFeedbackConstants.CLOCK_TICK)
        }
        time.animateTo(1f, tween(WELCOME_MILLIS, easing = LinearEasing))
    }
    val ms = time.value * WELCOME_MILLIS
    fun phase(start: Int, length: Int) = ((ms - start) / length).coerceIn(0f, 1f)
    val colors = plantColors(Burnout.isDark)
    val textIn = phase(1_800, 600)
    Column(
        Modifier
            .fillMaxSize()
            .background(Burnout.section(com.burnoutguard.app.ui.theme.NurseSection.TODAY).tint)
            .windowInsetsPadding(WindowInsets.safeDrawing),
    ) {
        Column(
            Modifier
                .weight(1f)
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 28.dp)
                .padding(top = 40.dp, bottom = 24.dp)
                .alpha(fade.value),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Canvas(Modifier.size(220.dp).clearAndSetSemantics { }) {
                drawSproutingPlant(
                    pot = FastOutSlowInEasing.transform(phase(0, 400)),
                    seed = phase(400, 300),
                    grow = FastOutSlowInEasing.transform(phase(700, 1_200)),
                    sparkle = phase(1_900, 300),
                    colors = colors,
                )
            }
            Column(
                Modifier.fillMaxWidth().alpha(textIn),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                Text(
                    stringResource(R.string.welcome_title),
                    style = MaterialTheme.typography.headlineLarge,
                    fontWeight = FontWeight.SemiBold,
                    textAlign = TextAlign.Center,
                    modifier = Modifier.semantics { heading() },
                )
                Text(stringResource(R.string.welcome_line), style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center)
                // docs/SHIFTBLOOM-TRUST.md SB-03: the privacy promise, under the welcome line.
                Text(stringResource(R.string.privacy_promise_nurse), style = MaterialTheme.typography.bodyLarge, textAlign = TextAlign.Center)
                Text(
                    stringResource(R.string.welcome_small),
                    style = MaterialTheme.typography.bodyMedium,
                    color = Burnout.colors.secondaryText,
                    textAlign = TextAlign.Center,
                )
            }
        }
        PrimaryButton(
            stringResource(R.string.welcome_start),
            onClick = onStart,
            modifier = Modifier.padding(horizontal = 24.dp, vertical = 16.dp).alpha(maxOf(textIn, if (reduceMotion) 1f else 0f) * fade.value),
        )
    }
}

/** When the leaves open: growth starts at 0.7 s and the leaves unfold from about a third of it. */
private const val WELCOME_LEAVES_MILLIS = 1_150L
