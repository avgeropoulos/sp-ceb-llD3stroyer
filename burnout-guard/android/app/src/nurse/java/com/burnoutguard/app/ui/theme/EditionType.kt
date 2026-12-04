package com.burnoutguard.app.ui.theme

import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import com.burnoutguard.app.R

/**
 * Nurse Burnout Guard's type: Nunito, a rounded, very legible face (SIL Open Font
 * License, see licenses/Nunito-OFL.txt). Static weights cut from the variable font.
 */
internal val EditionFontFamily: FontFamily? = FontFamily(
    Font(R.font.nunito_regular, FontWeight.Normal),
    Font(R.font.nunito_semibold, FontWeight.Medium),
    Font(R.font.nunito_semibold, FontWeight.SemiBold),
    Font(R.font.nunito_bold, FontWeight.Bold),
    Font(R.font.nunito_extrabold, FontWeight.ExtraBold),
    Font(R.font.nunito_extrabold, FontWeight.Black),
)
