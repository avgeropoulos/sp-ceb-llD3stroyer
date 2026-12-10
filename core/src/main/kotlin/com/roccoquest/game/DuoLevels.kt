package com.roccoquest.game

import kotlin.random.Random

/**
 * Nova & Bolt's tour: 100 levels, built from a fixed seed so every level is the same each time
 * it is played. Levels come in groups of ten ("worlds" 1-10); level 5 of each group ends in a
 * Krag Jr. fight and level 10 is a castle with King Krag. Level 100 is the final showdown.
 */
object DuoLevels {
    const val COUNT = 100

    val all: List<LevelDef> by lazy { (1..COUNT).map { build(it) } }

    private val worldThemes = listOf(
        Theme.OVERWORLD, Theme.UNDERGROUND, Theme.SKY, Theme.DESERT, Theme.SNOW,
        Theme.NIGHT, Theme.OVERWORLD, Theme.UNDERGROUND, Theme.SNOW, Theme.SKY,
    )

    private val firstWords = listOf(
        "STARDUST", "ROCKET", "COMET", "CANYON", "COSMIC", "TUMBLEWEED", "METEOR", "SADDLE", "ORBIT", "LASSO",
    )
    private val placeWords = mapOf(
        Theme.OVERWORLD to listOf("PRAIRIE", "RANCH", "MEADOW", "TRAIL", "FIELDS", "HILLS", "GULCH", "VALLEY", "PASTURE"),
        Theme.UNDERGROUND to listOf("MINE", "CAVERN", "TUNNELS", "BURROW", "VAULT", "DEPTHS", "GROTTO", "SHAFT", "HOLLOW"),
        Theme.SKY to listOf("SKYWAY", "CLOUDS", "HEIGHTS", "AIRSTRIP", "DRIFT", "SUMMIT", "BREEZE", "LOOKOUT", "SPIRE"),
        Theme.DESERT to listOf("MESA", "DUNES", "BADLANDS", "CANYON", "OASIS", "FLATS", "BLUFFS", "SPRINGS", "DESERT"),
        Theme.SNOW to listOf("GLACIER", "PEAKS", "TUNDRA", "ICEFIELD", "SNOWDRIFT", "SLOPES", "FROSTLAND", "POLE", "PASS"),
        Theme.NIGHT to listOf("NEBULA", "STARFIELD", "MOONRISE", "MIDNIGHT", "GALAXY", "TWILIGHT", "COSMOS", "SKYLINE", "AURORA"),
        Theme.CASTLE to listOf("FORTRESS"),
    )

    fun build(n: Int): LevelDef {
        val world = (n - 1) / 10 + 1
        val num = (n - 1) % 10 + 1
        val rnd = Random(7919 * n + 17)
        val d = (n - 1) / 99f // difficulty, 0..1
        return when {
            n == COUNT -> castle(n, world, rnd, d, final = true)
            num == 10 -> castle(n, world, rnd, d, final = false)
            else -> {
                var theme = worldThemes[world - 1]
                // Mix things up inside each group of ten.
                if (num == 4 && theme != Theme.UNDERGROUND) theme = Theme.UNDERGROUND
                if (num == 8 && theme != Theme.SKY) theme = Theme.SKY
                val name = firstWords[(n * 7) % firstWords.size] + " " + placeWords.getValue(theme)[(n * 3 + num) % 9]
                if (theme == Theme.SKY || theme == Theme.NIGHT) sky(n, world, theme, name, rnd, d, jr = num == 5)
                else land(n, world, theme, name, rnd, d, jr = num == 5)
            }
        }
    }

    private fun label(n: Int) = n.toString()

    /** Tracks the top of the ground in each column so enemies and blocks sit on it. */
    private class Plan(val w: Int) {
        val b = LevelBuilder(w)
        val top = IntArray(w) { -1 }
        fun ground(x0: Int, x1: Int, t: Int = 13) {
            b.ground(x0, x1, t)
            for (x in x0..x1) if (x in 0 until w) top[x] = t
        }
    }

    private fun enemyChar(rnd: Random, d: Float): Char {
        val r = rnd.nextFloat()
        return when {
            d > 0.25f && r < 0.06f + d * 0.08f -> 'b'
            r < 0.45f -> 'g'
            r < 0.75f -> 'k'
            else -> 'w'
        }
    }

    private fun itemChar(rnd: Random): Char {
        val r = rnd.nextFloat()
        return when {
            r < 0.12f -> '5' // star
            r < 0.22f -> '9' // 1-Up
            else -> '1' // team-up mushroom: brings your partner back
        }
    }

    // ------------------------------------------------------------------ Ground levels

    private fun land(n: Int, world: Int, theme: Theme, name: String, rnd: Random, d: Float, jr: Boolean): LevelDef {
        val w = 170 + (d * 90).toInt() + (if (jr) 40 else 0)
        val p = Plan(w)
        val under = theme == Theme.UNDERGROUND
        if (under) p.b.fill(0, 0, 2, 12, 'B').fill(6, w - 14, 2, 2, 'B')
        p.ground(0, 14)
        p.b.at(3, 12, '@')
        p.b.row(8, 9, "?" + itemChar(rnd) + "?")
        var x = 16
        val endZone = w - (if (jr) 70 else 30)
        val maxGap = 2 + (d * 2.5f).toInt() // 2..4 tiles, always jumpable
        while (x < endZone) {
            when (rnd.nextInt(7)) {
                0 -> { // a pit
                    val gap = 2 + rnd.nextInt(maxGap - 1)
                    if (theme == Theme.SNOW || rnd.nextFloat() < 0.4f) p.b.clouds(x, x + gap - 1, 9)
                    x += gap
                    val len = 6 + rnd.nextInt(6)
                    p.ground(x, x + len)
                    x += len + 1
                }
                1 -> { // pipes
                    val len = 10 + rnd.nextInt(6)
                    p.ground(x, x + len)
                    p.b.pipe(x + 2, 2 + rnd.nextInt(3))
                    if (rnd.nextFloat() < 0.6f) p.b.at(x + 6, 12, enemyChar(rnd, d))
                    if (len > 12) p.b.pipe(x + 9, 2 + rnd.nextInt(2))
                    x += len + 1
                }
                2 -> { // stairs up and down with coins over the top
                    val s = 3 + rnd.nextInt(3)
                    val len = s * 2 + 4
                    p.ground(x, x + len)
                    p.b.stairsUp(x + 1, s).fill(x + s + 1, x + s + 2, 13 - s, 12, 'X').stairsDown(x + s + 3, s)
                    p.b.row(x + 1, 12 - s - 2, "c".repeat(s * 2 + 2))
                    x += len + 1
                }
                3 -> { // brick row with blocks and enemies under it
                    val len = 12 + rnd.nextInt(6)
                    p.ground(x, x + len)
                    val row = StringBuilder()
                    for (i in 0 until 5) row.append(if (rnd.nextFloat() < 0.35f) '?' else 'B')
                    if (rnd.nextFloat() < 0.35f) row.setCharAt(2, itemChar(rnd))
                    p.b.row(x + 3, 9, row.toString())
                    p.b.row(x + 3, 8, "ccccc".take(rnd.nextInt(6)))
                    val foes = 1 + (rnd.nextFloat() * (1 + d * 3)).toInt()
                    for (i in 0 until foes) p.b.at(x + 4 + i * 3, 12, enemyChar(rnd, d))
                    x += len + 1
                }
                4 -> { // raised ledge
                    val len = 8 + rnd.nextInt(5)
                    p.ground(x, x + 3)
                    p.ground(x + 4, x + 4 + len, 10)
                    p.b.at(x + 6 + rnd.nextInt(len - 3), 9, enemyChar(rnd, d))
                    p.b.row(x + 5, 6, "cccc")
                    p.ground(x + 5 + len, x + 8 + len)
                    x += len + 9
                }
                5 -> { // a puzzle cube or a Skip-a-Doo toilet shortcut
                    val len = 10
                    p.ground(x, x + len)
                    if (rnd.nextBoolean()) p.b.at(x + 5, 12, 'q') else {
                        p.b.at(x + 3, 12, 'T')
                        p.b.row(x + 6, 9, "?B?")
                    }
                    x += len + 1
                }
                else -> { // open ground full of baddies
                    val len = 10 + rnd.nextInt(8)
                    p.ground(x, x + len)
                    val foes = 1 + (rnd.nextFloat() * (2 + d * 4)).toInt()
                    for (i in 0 until foes) p.b.at(x + 3 + i * 2, 12, enemyChar(rnd, d))
                    x += len + 1
                }
            }
        }
        p.ground(x, w - 1)
        if (jr) x = arena(p, x + 6)
        finish(p, theme)
        placeToiletExit(p)
        return p.b.build(name, theme, world, (n - 1) % 10 + 1, label = label(n))
    }

    // ------------------------------------------------------------------ Sky levels

    private fun sky(n: Int, world: Int, theme: Theme, name: String, rnd: Random, d: Float, jr: Boolean): LevelDef {
        val w = 170 + (d * 80).toInt() + (if (jr) 40 else 0)
        val p = Plan(w)
        p.ground(0, 12)
        p.b.at(3, 12, '@')
        p.b.row(6, 9, "?" + itemChar(rnd) + "?")
        var x = 13
        var lastTop = 13
        val endZone = w - (if (jr) 70 else 30)
        while (x < endZone) {
            val gap = 2 + rnd.nextInt(2 + (d * 1.5f).toInt()) // 2..4
            x += gap
            if (rnd.nextFloat() < 0.5f) {
                // Cloud hops, staying within one jump of the last platform
                val y = (lastTop - 2 + rnd.nextInt(4)).coerceIn(6, 12)
                val len = 3 + rnd.nextInt(3)
                p.b.clouds(x, x + len - 1, y)
                if (rnd.nextFloat() < 0.4f) p.b.row(x, y - 2, "c".repeat(len))
                if (rnd.nextFloat() < 0.25f + d * 0.3f) p.b.at(x + 1, y - 1, 'w')
                lastTop = y
                x += len
            } else {
                // A floating island
                val t = (lastTop - 2 + rnd.nextInt(4)).coerceIn(8, 13)
                val len = 6 + rnd.nextInt(6)
                p.ground(x, x + len, t)
                if (rnd.nextFloat() < 0.6f) p.b.at(x + 2 + rnd.nextInt(len - 3), t - 1, enemyChar(rnd, d))
                if (rnd.nextFloat() < 0.35f && t >= 11) p.b.row(x + 2, t - 4, "?" + (if (rnd.nextBoolean()) itemChar(rnd) else 'B') + "?")
                lastTop = t
                x += len + 1
            }
        }
        x += 2
        if (lastTop < 11) { p.b.clouds(x - 2, x - 1, 11) }
        p.ground(x, w - 1)
        if (jr) x = arena(p, x + 4)
        finish(p, theme)
        return p.b.build(name, theme, world, (n - 1) % 10 + 1, label = label(n))
    }

    /**
     * Every Skip-a-Doo toilet needs an exit further along: put one on clear ground near the end,
     * or drop the toilets if there's no room for one.
     */
    private fun placeToiletExit(p: Plan) {
        val lastT = (0 until p.w).lastOrNull { p.b.charAt(it, 12) == 'T' } ?: return
        val spot = (p.w - 26 downTo lastT + 8).firstOrNull { tx ->
            p.top[tx] == 13 && p.b.charAt(tx, 12) == '.' && p.b.charAt(tx, 11) == '.' && p.b.charAt(tx, 13) == '#'
        }
        if (spot != null) p.b.at(spot, 12, 'U')
        else for (tx in 0 until p.w) if (p.b.charAt(tx, 12) == 'T') p.b.at(tx, 12, '.')
    }

    /** A flat stretch where Krag Jr. swoops down; returns where it ends. */
    private fun arena(p: Plan, x: Int): Int {
        p.ground(x, x + 40)
        p.b.row(x + 3, 9, "B1")
        p.b.row(x + 12, 8, "BB")
        p.b.at(x + 20, 6, 'J')
        return x + 40
    }

    /** Stairs, then a flag and castle (or an exit door underground). */
    private fun finish(p: Plan, theme: Theme) {
        val w = p.w
        if (theme == Theme.UNDERGROUND) {
            p.b.fill(w - 12, w - 1, 2, 9, 'X').fill(w - 6, w - 6, 10, 12, '.').at(w - 6, 12, 'E').fill(w - 5, w - 1, 10, 12, 'X')
        } else {
            p.b.stairsUp(w - 22, 5).fill(w - 17, w - 17, 8, 12, 'X')
            p.b.fill(w - 16, w - 1, 0, 12, '.')
            p.b.flagAndCastle(w - 10)
        }
    }

    // ------------------------------------------------------------------ Castles

    private fun castle(n: Int, world: Int, rnd: Random, d: Float, final: Boolean): LevelDef {
        val w = 120 + world * 6 + (if (final) 40 else 0)
        val b = LevelBuilder(w)
        b.fill(0, w - 1, 2, 2, '#').fill(0, 12, 3, 5, '#')
        b.ground(0, 12, 10).at(2, 9, '@').row(7, 6, "1")
        var x = 13
        val bridgeLen = 16 + world / 3
        val bossZone = w - bridgeLen - 30 - (if (final) 0 else 0)
        var jrPlaced = false
        while (x < bossZone) {
            val lavaW = 2 + rnd.nextInt(2 + (d * 2).toInt()).coerceAtMost(2) // 2..4
            b.lava(x, x + lavaW - 1).at(x + lavaW / 2, 13, 'p')
            x += lavaW
            if (final && !jrPlaced && x > bossZone - 50) {
                // Krag Jr. guards the way to the throne room.
                b.ground(x, x + 30, 10).row(x + 6, 7, "B1").row(x + 16, 7, "BB").at(x + 20, 5, 'J')
                jrPlaced = true
                x += 31
                continue
            }
            val len = 5 + rnd.nextInt(8)
            // No raised ledge right after the low ceiling of the starting room.
            val t = if (rnd.nextFloat() < 0.3f && x > 20) 8 else 10
            b.ground(x, x + len, t)
            if (len > 6) b.at(x + 2 + rnd.nextInt(len - 3), t - 1, enemyChar(rnd, d))
            if (rnd.nextFloat() < 0.3f && t == 10) b.row(x + 1, 6, "?" + itemChar(rnd) + "?")
            if (rnd.nextFloat() < 0.3f && t == 10) b.fill(x + 1, x + len - 1, 3, 4, '#')
            x += len + 1
        }
        b.ground(x, x + 4, 10)
        x += 5
        // King Krag on the bridge over the lava
        b.lava(x, x + bridgeLen - 1).fill(x, x + bridgeLen - 1, 10, 10, '=')
        b.at(x + bridgeLen - 5, 9, 'K')
        x += bridgeLen
        b.ground(x, w - 1, 10).at(x, 9, 'A').fill(x, x + 2, 3, 7, '#')
        b.at(minOf(x + 14, w - 4), 9, 'E')
        b.fill(w - 1, w - 1, 3, 9, '#')
        val hp = if (final) 24 else 4 + world * 2
        val name = if (final) "KRAG'S LAST HOEDOWN" else "KRAG'S ${listOf("FORTRESS", "KEEP", "CITADEL", "TOWER", "STRONGHOLD")[world % 5]} ${roman(world)}"
        return b.build(name, Theme.CASTLE, world, 10, bossHp = hp, label = label(n))
    }

    private fun roman(n: Int) = listOf("I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X")[n - 1]
}
