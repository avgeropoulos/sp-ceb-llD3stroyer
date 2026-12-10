package com.burnoutguard.app.growth

import android.content.ActivityNotFoundException
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.Typeface
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.drawscope.CanvasDrawScope
import androidx.compose.ui.graphics.toArgb
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.font.createFontFamilyResolver
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.LayoutDirection
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import com.burnoutguard.app.AppLinks
import com.burnoutguard.app.R
import com.burnoutguard.app.calendar.ShiftCalendarShare
import com.burnoutguard.app.ui.screens.drawCarePlant
import com.burnoutguard.app.ui.screens.plantColors
import com.burnoutguard.app.ui.theme.EditionFontFamily
import com.burnoutguard.app.ui.theme.NurseLightColors
import com.burnoutguard.app.ui.theme.NurseSection
import com.burnoutguard.app.ui.theme.sectionColors
import com.burnoutguard.core.ShareCardChip
import com.burnoutguard.core.ShiftbloomGrowth
import java.io.File

/*
 * Shiftbloom: share your progress as a card image, and invite a nurse friend
 * (docs/SHIFTBLOOM-GROWTH.md parts 2 and 3). Nothing is shared until the user taps Share, and the
 * card never shows health data: only the plant, the level, the streak, care points and the number
 * of milestones. The wording comes from :core's ShiftbloomGrowth. The files go through the nurse
 * app's FileProvider (src/nurse/AndroidManifest.xml), so this is never used in Burnout Guard.
 */

/** What the card shows, and nothing else. */
data class ShareCardData(
    val level: Int,
    val levelName: String,
    val streak: Int,
    val total: Int,
    val milestones: Int,
) {
    val chips: List<ShareCardChip> get() = ShiftbloomGrowth.cardChips(streak, total, milestones)

    /** "Leafy. Level 4. 8 day streak. 320 care points. 6 milestones" */
    val summary: String get() = ShiftbloomGrowth.cardSummary(levelName, level, chips)
}

object ProgressShare {
    /** The cache folder the card is shared from (Delete empties it). */
    const val DIR = "shared-progress"
    private const val MIME_IMAGE = "image/png"
    private const val MIME_TEXT = "text/plain"

    /** The 1080 x 1350 card, always in the light palette, rendered at 1x. */
    fun renderCard(context: Context, data: ShareCardData): Bitmap {
        val w = ShiftbloomGrowth.CARD_WIDTH
        val h = ShiftbloomGrowth.CARD_HEIGHT
        val bitmap = Bitmap.createBitmap(w, h, Bitmap.Config.ARGB_8888)
        val canvas = android.graphics.Canvas(bitmap)
        val page = NurseLightColors
        val today = sectionColors(NurseSection.TODAY, false)
        val plan = sectionColors(NurseSection.PLAN, false)
        val fonts = Fonts(context)

        // The page colour around a panel with a soft gradient from the Today tint to the My plan tint.
        canvas.drawColor(page.background.toArgb())
        val inset = 36f
        val panel = RectF(inset, inset, w - inset, h - inset)
        val gradient = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(0f, panel.top, 0f, panel.bottom, today.tint.toArgb(), plan.tint.toArgb(), Shader.TileMode.CLAMP)
        }
        val r = ShiftbloomGrowth.CARD_CORNER_RADIUS
        canvas.drawRoundRect(panel, r, r, gradient)

        // The plant at the user's level, about 520 high, centred on a soft halo. The box is wider
        // than high so a young plant (with its empty sky cropped) still grows to the full height.
        val plantHeight = ShiftbloomGrowth.CARD_PLANT_HEIGHT
        val plantTop = panel.top + 64f
        val box = Size(plantHeight * 1.6f, plantHeight)
        // The halo sits behind the leaves; the pot stands in front of it on a soft shadow.
        val halo = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = Color.White.copy(alpha = 0.5f).toArgb() }
        canvas.drawCircle(w / 2f, plantTop + plantHeight * 0.42f, plantHeight * 0.52f, halo)
        val shadow = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = plan.ink.copy(alpha = 0.08f).toArgb() }
        canvas.drawOval(RectF(w / 2f - 230f, plantTop + plantHeight - 18f, w / 2f + 230f, plantTop + plantHeight + 18f), shadow)
        canvas.save()
        canvas.translate(w / 2f - box.width / 2f, plantTop)
        CanvasDrawScope().draw(Density(1f), LayoutDirection.Ltr, androidx.compose.ui.graphics.Canvas(canvas), box) {
            drawCarePlant(data.level, plantColors(dark = false), crop = true)
        }
        canvas.restore()

        // "Leafy" in large bold type, "Level 4" under it.
        val name = text(fonts.extraBold, 112f, page.text)
        fit(name, data.levelName, panel.width() - 96f)
        val nameBaseline = plantTop + plantHeight + 132f
        canvas.drawText(data.levelName, w / 2f, nameBaseline, name)
        val levelLine = text(fonts.semiBold, 46f, page.secondaryText)
        canvas.drawText(ShiftbloomGrowth.cardLevelLine(data.level), w / 2f, nameBaseline + 70f, levelLine)

        // The wordmark at the bottom: "Shiftbloom" in the My plan ink, "Burnout care for nurses" under it.
        val taglineBaseline = panel.bottom - 72f
        val wordmarkBaseline = taglineBaseline - 62f
        canvas.drawText(context.getString(R.string.growth_card_wordmark), w / 2f, wordmarkBaseline, text(fonts.extraBold, 76f, plan.ink))
        canvas.drawText(context.getString(R.string.growth_card_tagline), w / 2f, taglineBaseline, text(fonts.semiBold, 38f, page.secondaryText))

        // Up to 3 rounded chips between the level and the wordmark: one row, or two when they don't fit.
        val chipText = text(fonts.bold, 36f, page.text).apply { textAlign = Paint.Align.LEFT }
        val chipRows = chipRows(data.chips, chipText, panel.width() - 80f)
        val chipHeight = 88f
        val rowGap = 18f
        val blockTop = nameBaseline + 70f + 24f
        val blockBottom = wordmarkBaseline - 76f
        var y = (blockTop + blockBottom) / 2f - (chipRows.size * chipHeight + (chipRows.size - 1) * rowGap) / 2f
        for (row in chipRows) {
            val widths = row.map { chipWidth(it, chipText) }
            var x = w / 2f - (widths.sum() + CHIP_GAP * (row.size - 1)) / 2f
            row.forEachIndexed { i, chip ->
                drawChip(context, canvas, chip, RectF(x, y, x + widths[i], y + chipHeight), chipText, page.card, today.ink)
                x += widths[i] + CHIP_GAP
            }
            y += chipHeight + rowGap
        }
        return bitmap
    }

    private const val CHIP_PAD = 32f
    private const val CHIP_GAP = 18f
    private const val FLAME = 40f

    private fun chipWidth(chip: ShareCardChip, paint: Paint): Float =
        CHIP_PAD * 2 + paint.measureText(chip.text) + if (chip.kind == ShareCardChip.Kind.STREAK) FLAME + 10f else 0f

    private fun chipRows(chips: List<ShareCardChip>, paint: Paint, width: Float): List<List<ShareCardChip>> {
        val all = chips.sumOf { chipWidth(it, paint).toDouble() } + CHIP_GAP * (chips.size - 1)
        return if (all <= width || chips.size < 2) listOf(chips) else listOf(chips.take(2), chips.drop(2)).filter { it.isNotEmpty() }
    }

    private fun drawChip(context: Context, canvas: android.graphics.Canvas, chip: ShareCardChip, box: RectF, paint: Paint, fill: Color, ink: Color) {
        val background = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = fill.toArgb() }
        canvas.drawRoundRect(box, box.height() / 2f, box.height() / 2f, background)
        var x = box.left + CHIP_PAD
        if (chip.kind == ShareCardChip.Kind.STREAK) {
            ContextCompat.getDrawable(context, R.drawable.ic_flame)?.mutate()?.let { flame ->
                flame.setTint(ink.toArgb())
                val top = (box.centerY() - FLAME / 2f).toInt()
                flame.setBounds(x.toInt(), top, (x + FLAME).toInt(), top + FLAME.toInt())
                flame.draw(canvas)
            }
            x += FLAME + 10f
        }
        val baseline = box.centerY() - (paint.descent() + paint.ascent()) / 2f
        canvas.drawText(chip.text, x, baseline, paint)
    }

    private fun text(typeface: Typeface, size: Float, color: Color) = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        this.typeface = typeface
        textSize = size
        this.color = color.toArgb()
        textAlign = Paint.Align.CENTER
    }

    /** Shrinks [paint] until [text] fits in [width] (a long level name at most halves). */
    private fun fit(paint: Paint, text: String, width: Float) {
        val start = paint.textSize
        while (paint.measureText(text) > width && paint.textSize > start / 2f) paint.textSize -= 2f
    }

    /** Shiftbloom's Nunito, as Android typefaces. */
    private class Fonts(context: Context) {
        private val resolver = createFontFamilyResolver(context)
        private fun resolve(weight: FontWeight, fallback: Typeface): Typeface =
            (resolver.resolve(EditionFontFamily ?: FontFamily.Default, weight).value as? Typeface) ?: fallback

        val semiBold = resolve(FontWeight.SemiBold, Typeface.DEFAULT)
        val bold = resolve(FontWeight.Bold, Typeface.DEFAULT_BOLD)
        val extraBold = resolve(FontWeight.ExtraBold, Typeface.DEFAULT_BOLD)
    }

    /** "Growing with Shiftbloom {link}": the only words that go with the card. */
    val shareText: String get() = ShiftbloomGrowth.shareText(AppLinks.SHARE)

    /** The invite's message, with the link. */
    val inviteText: String get() = ShiftbloomGrowth.inviteText(AppLinks.SHARE)

    /** Writes the card to the app's cache and returns the file. */
    fun writeCard(context: Context, data: ShareCardData): File {
        val dir = File(context.cacheDir, DIR).apply { mkdirs() }
        val file = File(dir, ShiftbloomGrowth.CARD_FILE_NAME)
        val bitmap = renderCard(context, data)
        file.outputStream().use { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }
        bitmap.recycle()
        return file
    }

    /** ACTION_SEND with the card (image/png, read access granted) and the share text. */
    fun shareIntent(context: Context, data: ShareCardData): Intent {
        val file = writeCard(context, data)
        val uri = FileProvider.getUriForFile(context, ShiftCalendarShare.authority(context), file)
        return Intent(Intent.ACTION_SEND).apply {
            type = MIME_IMAGE
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_TEXT, shareText)
            clipData = ClipData.newRawUri(file.name, uri)
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
    }

    /** ACTION_SEND with the invite's text. */
    fun inviteIntent(): Intent = Intent(Intent.ACTION_SEND).apply {
        type = MIME_TEXT
        putExtra(Intent.EXTRA_TEXT, inviteText)
    }

    /** "Share my progress": the card in the system share sheet. False when it couldn't be shown. */
    fun shareProgress(context: Context, data: ShareCardData?): Boolean {
        if (data == null) return false
        val send = try {
            shareIntent(context, data)
        } catch (_: Exception) {
            return false
        }
        return open(context, send)
    }

    /** "Invite a nurse friend": the invite's text in the system share sheet. */
    fun invite(context: Context): Boolean = open(context, inviteIntent())

    private fun open(context: Context, send: Intent): Boolean {
        val chooser = Intent.createChooser(send, null)
        if (context !is android.app.Activity) chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        return try {
            context.startActivity(chooser)
            true
        } catch (_: ActivityNotFoundException) {
            false
        }
    }
}
