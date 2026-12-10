package com.roccoquest.game

/**
 * Nova & Bolt, the two heroes of the 100-level tour.
 *
 *  * **Nova** is a space cadet in an orange suit and a bubble helmet. Hold JUMP in mid-air to
 *    hover on her jetpack; FIRE shoots a laser straight ahead.
 *  * **Bolt** is a tin robot cowboy in a red hat. He has spring legs for a double jump, and
 *    FIRE throws his lasso, which loops back to him and grabs coins on the way.
 *
 * Only one of them is in front at a time; the other follows. SWAP switches who leads. When the
 * leader gets hit, the partner takes over; any power-up brings the knocked-out partner back.
 */
object Duo {
    const val NOVA = 0
    const val BOLT = 1
    val names = arrayOf("NOVA", "BOLT")
    /** Seconds of jetpack hover per jump. */
    const val FUEL = 1.1f

    /**
     * Draws a hero 16 px wide and 24 px tall with its top-left at ([x], [y]), facing right
     * unless [facing] is negative.
     */
    fun draw(
        gfx: Gfx, who: Int, x: Float, y: Float, facing: Int, time: Float,
        walking: Boolean, inAir: Boolean, firing: Boolean, hovering: Boolean, dead: Boolean = false,
    ) {
        val m = Mirror(gfx, x, y, 16f, flip = facing < 0, flipY = dead, h = 24f)
        val step = walking && ((time * 9).toInt() % 2 == 1)
        if (who == NOVA) nova(m, time, step, inAir, firing, hovering) else bolt(m, time, step, inAir, firing)
    }

    private fun nova(m: Mirror, time: Float, step: Boolean, inAir: Boolean, firing: Boolean, hovering: Boolean) {
        val suit = 0xFFFF8A1F.toInt()
        val suitDark = 0xFFC8600C.toInt()
        val white = 0xFFF4F4F8.toInt()
        // Jetpack, with a flame while hovering
        if (hovering) {
            val fl = if ((time * 20).toInt() % 2 == 0) 7f else 5f
            m.oval(0f, 18f, 4f, fl, 0xFFFFD84D.toInt())
            m.oval(0.5f, 18f, 3f, fl - 2, 0xFFFF6A1F.toInt())
        }
        m.rect(0f, 9f, 4f, 10f, 0xFFB8C0CC.toInt())
        m.rect(0f, 10f, 1f, 8f, 0xFF7A8494.toInt())
        // Legs and white boots
        when {
            inAir -> { m.rect(5f, 17f, 3f, 4f, suitDark); m.rect(9f, 18f, 3f, 4f, suit); m.rect(4f, 20f, 4f, 2f, white); m.rect(9f, 21f, 4f, 2f, white) }
            step -> { m.rect(4f, 18f, 3f, 4f, suitDark); m.rect(10f, 18f, 3f, 4f, suit); m.rect(3f, 22f, 4f, 2f, white); m.rect(10f, 22f, 4f, 2f, white) }
            else -> { m.rect(5f, 18f, 3f, 4f, suitDark); m.rect(9f, 18f, 3f, 4f, suit); m.rect(4f, 22f, 4f, 2f, white); m.rect(9f, 22f, 4f, 2f, white) }
        }
        // Body with a navy belt and a gold star badge
        m.rect(4f, 10f, 9f, 8f, suit)
        m.rect(4f, 16f, 9f, 2f, 0xFF2B2F4A.toInt())
        m.poly(floatArrayOf(8.5f, 9.5f, 11f, 9.8f, 10.2f, 8.5f, 6.8f, 7.2f, 6f, 7.5f), floatArrayOf(11f, 12.5f, 12.7f, 13.8f, 15.5f, 14.6f, 15.5f, 13.8f, 12.7f, 12.5f), 0xFFFFD21F.toInt())
        // Arm (pointing forward when firing)
        if (firing) {
            m.rect(11f, 11f, 5f, 3f, suit)
            m.rect(15f, 11f, 2f, 3f, white)
        } else {
            m.rect(11f, 11f, 3f, 5f, suit)
            m.rect(11f, 15f, 3f, 2f, white)
        }
        // Antenna, helmet ring and bubble helmet
        m.rect(8f, -2f, 1f, 3f, 0xFF9AA4B4.toInt())
        m.oval(7f, -4f, 3f, 3f, 0xFFFF4FA0.toInt())
        m.oval(5f, 2f, 8f, 8f, 0xFFC68642.toInt()) // face
        m.rect(5f, 2f, 8f, 2f, 0xFF2A1A10.toInt()) // hair
        m.rect(4.5f, 3f, 2f, 4f, 0xFF2A1A10.toInt())
        m.rect(10f, 5f, 1.5f, 2f, 0xFF101018.toInt()) // eye
        m.rect(9f, 8f, 3f, 1f, 0xFF8A3A2A.toInt()) // smile
        m.oval(2f, 0f, 13f, 11f, 0x5566E0FF)
        m.oval(10f, 1.5f, 3f, 2f, 0xAAFFFFFF.toInt()) // shine
        m.rect(3f, 9f, 11f, 2f, white)
    }

    private fun bolt(m: Mirror, time: Float, step: Boolean, inAir: Boolean, firing: Boolean) {
        val steel = 0xFF8FA6BF.toInt()
        val steelLight = 0xFFB9CADB.toInt()
        val steelDark = 0xFF5B708A.toInt()
        val red = 0xFFC0392B.toInt()
        // Spring legs
        val legY = if (inAir) 18f else 18f
        val legH = if (inAir) 5f else 4f
        val l1 = if (step) 4f else 5f
        val l2 = if (step) 10f else 9f
        for (lx in floatArrayOf(l1, l2)) {
            m.rect(lx, legY, 2f, legH, 0xFF9AA0A8.toInt())
            for (k in 0 until 3) m.rect(lx - 0.5f, legY + k * 1.5f + 0.5f, 3f, 0.7f, 0xFF60666E.toInt())
            m.rect(lx - 1f, 22f, 4f, 2f, 0xFF3A3F4A.toInt())
        }
        // Tin body, control panel, belt with a gold buckle
        m.rect(3f, 11f, 10f, 8f, steel)
        m.rect(3f, 11f, 1f, 8f, steelLight)
        m.rect(5f, 12f, 6f, 3f, steelDark)
        val blink = (time * 3).toInt() % 3
        for (k in 0 until 3) m.rect(5.5f + k * 2, 13f, 1f, 1f, if (k == blink) 0xFF6CFF6C.toInt() else 0xFF2F5F2F.toInt())
        m.rect(3f, 17f, 10f, 2f, 0xFF6B3E1E.toInt())
        m.rect(7f, 17f, 2f, 2f, 0xFFFFD21F.toInt())
        // Yellow neckerchief
        m.poly(floatArrayOf(4f, 12f, 8f), floatArrayOf(10f, 10f, 14f), 0xFFFFC21F.toInt())
        // Arm, swinging the lasso overhead when throwing
        if (firing) {
            m.rect(11f, 6f, 3f, 6f, steel)
            m.oval(11f, 4f, 3f, 3f, steelLight)
        } else {
            m.rect(11f, 12f, 3f, 5f, steel)
            m.oval(11f, 16f, 3f, 3f, steelLight)
        }
        // Square head with LED eyes and a grille mouth
        m.rect(4f, 3f, 9f, 8f, steelLight)
        m.rect(4f, 10f, 9f, 1f, steelDark)
        m.oval(6f, 5f, 3f, 3f, 0xFF4FF0FF.toInt())
        m.oval(10f, 5f, 3f, 3f, 0xFF4FF0FF.toInt())
        m.rect(7f, 9f, 5f, 1f, 0xFF3A3F4A.toInt())
        m.rect(3f, 6f, 1f, 3f, steelDark) // ear bolt
        // Big red cowboy hat
        m.rect(0f, 3f, 16f, 2f, red)
        m.rect(4f, -1f, 9f, 4f, red)
        m.rect(4f, 1.5f, 9f, 1f, 0xFF3A1A10.toInt())
        m.rect(7f, -2f, 3f, 1f, red)
    }

    /** Tiny head icon for the HUD. */
    fun head(gfx: Gfx, who: Int, x: Float, y: Float, knockedOut: Boolean) {
        if (who == NOVA) {
            gfx.oval(x + 1, y + 1, 8f, 8f, 0xFFC68642.toInt())
            gfx.rect(x + 1, y + 1, 8f, 2f, 0xFF2A1A10.toInt())
            gfx.oval(x - 1, y - 1, 12f, 11f, 0x6666E0FF)
        } else {
            gfx.rect(x + 1, y + 3, 8f, 7f, 0xFFB9CADB.toInt())
            gfx.rect(x + 3, y + 5, 2f, 2f, 0xFF4FF0FF.toInt())
            gfx.rect(x + 6, y + 5, 2f, 2f, 0xFF4FF0FF.toInt())
            gfx.rect(x - 1, y + 2, 12f, 2f, 0xFFC0392B.toInt())
            gfx.rect(x + 2, y - 1, 6f, 3f, 0xFFC0392B.toInt())
        }
        if (knockedOut) {
            gfx.rect(x - 2, y - 2, 14f, 14f, 0x99000000.toInt())
            gfx.text("x", x + 5, y + 9, 10f, 0xFFFF5050.toInt(), 1)
        }
    }
}

/** Nova's laser: flies straight ahead and zaps the first enemy it touches. */
class Laser(x: Float, y: Float, private val dir: Int) : Entity(x, y, 14f, 3f) {
    init { vx = dir * 430f; active = true }

    override fun update(g: Game, dt: Float) {
        if (g.level.moveX(this, vx * dt)) { removed = true; g.puff(cx - 8, cy - 8); return }
        if (x + w < g.camX - 8 || x > g.camX + g.viewW + 8) { removed = true; return }
        for (e in g.entities) {
            if (e is Enemy && !e.dying && e.active && e.overlaps(this)) {
                if (e is Grumbler && e.isSquashed) continue
                if (e.fireHit(g)) { removed = true; g.puff(cx - 8, cy - 8); return }
            }
        }
    }

    override fun draw(g: Game, gfx: Gfx, ox: Float) {
        gfx.rect(x + ox - 1, y - 1, w + 2, h + 2, 0x66FF4FA0)
        gfx.rect(x + ox, y, w, h, 0xFFFF7FC8.toInt())
        gfx.rect(x + ox + 2, y + 1, w - 4, 1f, 0xFFFFFFFF.toInt())
    }
}

/** Bolt's lasso: a rope loop that flies out, comes back like a boomerang and grabs coins. */
class Lasso(x: Float, y: Float, dir: Int) : Boomerang(x, y, dir) {
    override fun draw(g: Game, gfx: Gfx, ox: Float) {
        val h = g.hero
        val rope = 0xFFD8B070.toInt()
        // Rope from Bolt's hand to the loop, drawn as a chain of dots
        val hx = h.cx
        val hy = h.y + 6
        val steps = 10
        for (i in 1 until steps) {
            val f = i / steps.toFloat()
            gfx.rect(hx + (cx - hx) * f + ox - 1, hy + (cy - hy) * f - 1, 2f, 2f, rope)
        }
        val wob = kotlin.math.sin(t * 25f) * 1.5f
        for (k in 0 until 14) {
            val a = k / 14f * 6.2832f + t * 8f
            gfx.rect(cx + ox + kotlin.math.cos(a) * 7f - 1, cy + wob + kotlin.math.sin(a) * 5f - 1, 2.2f, 2.2f, rope)
        }
    }
}
