package com.burnoutguard.app.ui.screens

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
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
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
import kotlinx.coroutines.launch

private const val PAGES = 5

/**
 * Five pages: welcome, the founder's story (two pages), privacy, and an
 * optional morning reminder. [onFinish] gets whether notifications may be
 * shown (permission already asked) and the chosen time.
 */
@Composable
fun OnboardingScreen(onFinish: (wantsReminder: Boolean, allowed: Boolean, hour: Int, minute: Int) -> Unit) {
    val pager = rememberPagerState { PAGES }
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
        HorizontalPager(pager, Modifier.weight(1f).fillMaxWidth()) { page ->
            when (page) {
                0 -> OnboardingPage(
                    R.drawable.ic_shield,
                    // Shiftbloom: "Welcome to Shiftbloom" (docs/SHIFTBLOOM-GROWTH.md part 4).
                    stringResource(if (AppEdition.isNurse) R.string.onboarding_welcome_title_nurse else R.string.app_name),
                    illustration = Illustration.WELCOME,
                ) {
                    // Shiftbloom has its own welcome; the title is each app's own name.
                    val nurse = AppEdition.isNurse
                    Text(
                        stringResource(if (nurse) R.string.onboarding_welcome_line1_nurse else R.string.onboarding_welcome_line1),
                        style = MaterialTheme.typography.bodyLarge,
                    )
                    Text(
                        stringResource(if (nurse) R.string.onboarding_welcome_line2_nurse else R.string.onboarding_welcome_line2),
                        style = MaterialTheme.typography.bodyLarge,
                    )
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
                    IconLine(R.drawable.ic_hand, stringResource(R.string.onboarding_privacy_optional))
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

        PageDots(pager.currentPage)

        PrimaryButton(
            stringResource(if (pager.currentPage == PAGES - 1) R.string.onboarding_get_started else R.string.onboarding_continue),
            onClick = {
                if (pager.currentPage < PAGES - 1) {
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
private fun PageDots(current: Int) {
    val description = stringResource(R.string.onboarding_page, current + 1, PAGES)
    Row(
        Modifier
            .fillMaxWidth()
            .padding(top = 8.dp)
            .clearAndSetSemantics { contentDescription = description },
        horizontalArrangement = Arrangement.Center,
    ) {
        repeat(PAGES) { index ->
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
