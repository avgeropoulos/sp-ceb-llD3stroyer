package com.roccoquest.game

import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sign
import kotlin.math.sin

/**
 * Rocco's Quest: the whole game simulation and its rendering, independent of Android.
 * Call [update] at a fixed 60 Hz and [render] once per frame.
 */
class Game(
    val input: Input,
    private val sound: SoundSink = SoundSink {},
    private val storage: Storage = Storage.Memory(),
) {
    enum class State { TITLE, INTRO, PLAYING, DYING, FLAG, DOOR, AXE, WARP, WORLD_CLEAR, DONUT, GAME_OVER, VICTORY, ALL_CLEAR }

    var state = State.TITLE
        private set
    var viewW = 400f
    var time = 0f
        private set
    private var stateTime = 0f
    var paused = false
        private set

    var levelIndex = 0
        private set
    var level = Level(Levels.all[0])
        private set
    var hero = Hero(0f, 0f)
        private set
    val entities = ArrayList<Entity>()
    private val pending = ArrayList<Entity>()
    private val particles = ArrayList<Particle>()
    private val bumps = ArrayList<Bump>()

    var score = 0
        private set
    var coins = 0
        private set
    var lives = 3
        private set
    var camX = 0f
        private set
    var bossDefeated = false
        private set
    private var bossBannerTime = 0f
    private var bannerTitle = ""
    private var bannerSub = ""
    /** While Krag Jr. is attacking, the camera is locked so the fight stays on one screen. */
    private var camLock: Float? = null

    /** Wonder mode: the level goes wild until Rocco finds the Wonder Seed. */
    var wonderMode = false
        private set
    private var spikeRain = 0f
    private var coinRain = 0f
    private var flyerRain = 0f

    // ---------------------------------------------------------------- Nova & Bolt: 100 levels
    /** Playing Nova & Bolt's 100-level tour instead of Rocco's quest. */
    var duo = false
        private set
    /** Who is in front: [Duo.NOVA] or [Duo.BOLT]. */
    var activeChar = Duo.NOVA
        private set
    /** False while the partner is knocked out (a power-up brings them back). */
    var partnerUp = true
        private set
    private var hoverFuel = 0f
    private var hovering = false
    private var doubleJumped = false
    private var prevSwap = false
    private val trailN = 14
    private val trailX = FloatArray(trailN)
    private val trailB = FloatArray(trailN)
    private val trailF = IntArray(trailN)
    private val trailAir = BooleanArray(trailN)
    private var trailI = 0
    private var trailWalk = false

    /** The level list being played. */
    val levels: List<LevelDef> get() = if (duo) DuoLevels.all else Levels.all
    fun duoSavedLevel() = storage.load("duo_level") - 1

    private fun startDuo() {
        duo = true
        slot = 0
        val saved = duoSavedLevel()
        activeChar = Duo.NOVA
        partnerUp = true
        if (saved < 0) {
            newGame(0)
        } else {
            val savedScore = storage.load("duo_score")
            val savedLives = storage.load("duo_lives").coerceAtLeast(3)
            newGame(saved)
            score = savedScore
            lives = savedLives
            saveDuo()
        }
    }

    private fun saveDuo() {
        storage.save("duo_level", levelIndex + 1)
        storage.save("duo_score", score)
        storage.save("duo_lives", lives)
    }

    /** Switches which of the two heroes is in front. */
    fun swapHeroes() {
        if (!duo || !partnerUp || state != State.PLAYING) return
        activeChar = 1 - activeChar
        hovering = false
        hero.flash = 0.3f
        puff(hero.cx - 8, hero.cy - 8)
        sfx(Sound.KICK)
        say(hero.cx, hero.y - 6, if (activeChar == Duo.NOVA) "Nova, go!" else "Yee-haw, Bolt!", 1.2f)
    }

    val bestScore get() = storage.load("best")
    val wonderUnlocked get() = storage.load("wonder") == 1
    private val bonusStart get() = Levels.all.indexOfFirst { it.world == Levels.BONUS_WORLD }

    private fun saveBest() {
        if (score > bestScore) storage.save("best", score)
    }

    // ---------------------------------------------------------------- Save slots
    /** The save slot (1-3) being played. Progress is saved at the start of every level. */
    var slot = 1
        private set
    fun slotLevel(n: Int) = storage.load("slot${n}_level") - 1
    private fun saveSlot() {
        if (slot == 0) return // Wonder World from the title screen isn't tied to a slot
        storage.save("slot${slot}_level", levelIndex + 1)
        storage.save("slot${slot}_score", score)
        storage.save("slot${slot}_lives", lives)
    }

    private fun startSlot(n: Int) {
        slot = n
        val saved = slotLevel(n)
        if (saved < 0) {
            newGame(0)
        } else {
            // Read these before newGame(), which saves the fresh score and lives over them.
            val savedScore = storage.load("slot${n}_score")
            val savedLives = storage.load("slot${n}_lives").coerceAtLeast(3)
            newGame(saved)
            score = savedScore
            lives = savedLives
            saveSlot()
        }
    }

    // ---------------------------------------------------------------- Guest stars & gags
    private var zapTimer = 20f
    private var frogTimer = -1f
    private var grabTimer = 0f
    private var grabbed: Krag? = null
    private var warpTarget: Toilet? = null
    private var saidDonutLine = false

    fun say(x: Float, y: Float, text: String, dur: Float = 1.8f) { particles += Speech(x, y, text, dur) }

    private var flagX = -1f
    private var flagTopY = 0f
    private var flagBaseY = 0f
    private var flagY = 0f
    private var castleX = -1f
    private var castleBase = 0f
    private var collapse = ArrayList<Int>()
    private var collapseTimer = 0f

    private var prevJump = false
    private var prevFire = false
    private var prevPause = false
    private var prevDown = false
    private var prevDir = 0
    private var lastTapDir = 0
    private var lastTapTime = -10f
    private var prevMusicToggle = false
    var musicOn = true
        private set
    private var currentMusic = Music.NONE
    private var heroPrevBottom = 0f

    private class Bump(val tx: Int, val ty: Int) { var t = 0f }

    fun sfx(s: Sound) = sound.play(s)
    fun spawn(e: Entity) { pending += e }
    fun puff(x: Float, y: Float) { particles += Puff(x, y) }
    fun explosion(x: Float, y: Float) {
        particles += Explosion(x, y)
        sfx(Sound.BREAK)
    }
    fun debris(x: Float, y: Float, c: Int) {
        particles += Debris(x, y, -60f, -320f, c)
        particles += Debris(x + 8, y, 60f, -320f, c)
        particles += Debris(x, y + 8, -60f, -220f, c)
        particles += Debris(x + 8, y + 8, 60f, -220f, c)
    }
    fun addScore(n: Int, x: Float, y: Float) {
        score += n
        particles += FloatText(x, y, n.toString())
    }
    fun isOnScreen(b: Body) = b.x + b.w > camX && b.x < camX + viewW

    // ==================================================================== Flow

    fun newGame(fromLevel: Int = 0) {
        score = 0
        coins = 0
        lives = 3
        partnerUp = true
        hero = Hero(0f, 0f)
        startLevel(fromLevel)
    }

    /** Index of the first level in the current world (where a continue restarts). */
    private fun worldStart(): Int = levels.indexOfFirst { it.world == level.def.world }

    private fun setState(s: State) {
        state = s
        stateTime = 0f
    }

    fun startLevel(index: Int) {
        levelIndex = index
        level = Level(levels[index])
        val power = if (duo) Power.BIG else hero.power
        hovering = false
        doubleJumped = false
        entities.clear(); pending.clear(); particles.clear(); bumps.clear(); collapse.clear()
        flagX = -1f
        castleX = -1f
        bossDefeated = false
        bossBannerTime = 0f
        camLock = null
        wonderMode = false
        camX = 0f
        zapTimer = 20f
        frogTimer = if (index % 2 == 1) 6f else -1f
        grabbed = null
        grabTimer = 0f
        for (ty in 0 until level.h) for (tx in 0 until level.w) {
            val px = tx * TILE.toFloat()
            val py = ty * TILE.toFloat()
            val bottom = py + TILE
            when (level.def.rows[ty][tx]) {
                '@' -> hero = Hero(px + 2, bottom - Hero.SMALL_H).also { it.power = power }
                'g' -> entities += Grumbler(px, bottom)
                'w' -> entities += Grumbler(px, bottom, winged = true)
                'M' -> entities += Pip(px, bottom)
                'k' -> entities += Shellback(px, bottom)
                'c' -> entities += Coin(px, py)
                'p' -> entities += Podoboo(px, py)
                'K' -> entities += Krag(px, bottom, level.def.bossHp)
                'J' -> entities += KragJr(px, bottom)
                'W' -> entities += WonderFlower(px, bottom)
                'b' -> entities += Boomadaboom(px, bottom)
                'q' -> entities += PuzzleCube(px, bottom)
                'T' -> entities += Toilet(px, bottom, entry = true)
                'U' -> entities += Toilet(px, bottom, entry = false)
                'Z' -> entities += WonderSeed(px, bottom)
                'R' -> entities += Princess(px, bottom)
                'A' -> entities += Axe(px, bottom)
                'E' -> entities += Door(px, bottom)
                'F' -> {
                    flagX = px; flagTopY = py
                    var by = ty
                    while (by < level.h && !level.solid(tx, by)) by++
                    flagBaseY = by * TILE.toFloat()
                    flagY = flagTopY + 10
                }
                'C' -> { castleX = px; castleBase = bottom }
            }
        }
        if (duo) saveDuo() else saveSlot()
        for (i in 0 until trailN) { trailX[i] = hero.x; trailB[i] = hero.bottom; trailF[i] = 1; trailAir[i] = false }
        setState(State.INTRO)
    }

    /** Goes to the next level, or to the final screen after the last one. */
    private fun advance() {
        if (levelIndex + 1 >= levels.size) {
            saveBest()
            setState(State.ALL_CLEAR)
        } else {
            startLevel(levelIndex + 1)
        }
    }

    private fun loseLife() {
        lives--
        if (lives <= 0) {
            saveBest()
            setState(State.GAME_OVER)
        } else {
            hero.power = Power.SMALL
            partnerUp = true
            startLevel(levelIndex)
        }
    }

    // ==================================================================== Update

    fun update(dt: Float) {
        time += dt
        val jumpPressed = input.jump && !prevJump
        val firePressed = input.fire && !prevFire
        val pausePressed = input.pause && !prevPause
        val downPressed = input.down && !prevDown
        prevDown = input.down
        if (input.musicToggle && !prevMusicToggle) musicOn = !musicOn
        prevMusicToggle = input.musicToggle
        prevJump = input.jump
        prevFire = input.fire
        prevPause = input.pause
        val swapPressed = input.swap && !prevSwap
        prevSwap = input.swap
        Controls.showSwap = duo && state == State.PLAYING
        val tap = input.tap
        input.tap = false
        val tapX = input.tapX

        val inPlay = state == State.PLAYING || state == State.DYING || state == State.FLAG ||
            state == State.DOOR || state == State.AXE
        if (inPlay && pausePressed) paused = !paused
        if (paused) { updateMusic(); return }
        stateTime += dt

        when (state) {
            State.TITLE -> if (tap && stateTime > 0.3f) {
                val buttons = titleButtons()
                val i = if (tapX < 0) 0 else ((tapX - titleButtonsX()) / titleButtonW()).toInt().coerceIn(0, buttons - 1)
                duo = false
                when {
                    i == 3 -> startDuo()
                    i == 4 -> { slot = 0; newGame(bonusStart) }
                    else -> startSlot(i + 1)
                }
            }
            State.INTRO -> if (stateTime > 2.2f) setState(State.PLAYING)
            State.PLAYING -> {
                if (swapPressed) swapHeroes()
                updateHero(dt, jumpPressed, firePressed, downPressed)
                if (duo) recordTrail()
                if (wonderMode) updateWonder(dt)
                updateGuests(dt)
                updateWorld(dt)
                if (state == State.PLAYING) interact(dt)
                updateCamera()
            }
            State.DYING -> {
                if (stateTime > 0.5f) {
                    hero.vy += 900f * dt
                    hero.y += hero.vy * dt
                }
                if (stateTime > 3f) loseLife()
            }
            State.FLAG -> updateFlag(dt)
            State.DOOR -> {
                hero.visible = stateTime < 0.4f
                updateParticles(dt)
                if (stateTime > 1.6f) advance()
            }
            State.AXE -> updateAxe(dt)
            State.WORLD_CLEAR -> {
                updateParticles(dt)
                if (stateTime > 6f || (stateTime > 2f && tap)) { saidDonutLine = false; setState(State.DONUT) }
            }
            State.DONUT -> {
                // Snack time! Rocco munches a donut between worlds.
                if (stateTime > 2.6f && !saidDonutLine) {
                    saidDonutLine = true
                    sound.say("That's-a great!")
                }
                if ((stateTime in 0.8f..0.82f) || (stateTime in 1.4f..1.42f) || (stateTime in 2.0f..2.02f)) sfx(Sound.CHOMP)
                if (stateTime > 5.5f || (stateTime > 3f && tap)) advance()
            }
            State.WARP -> {
                updateParticles(dt)
                if (stateTime > 1.1f) finishWarp()
            }
            State.GAME_OVER -> if (stateTime > 2f && tap) newGame(worldStart())
            State.VICTORY -> {
                updateParticles(dt)
                if (stateTime > 3f && tap) startLevel(bonusStart) // on to the bonus Wonder World
            }
            State.ALL_CLEAR -> if (stateTime > 3f && tap) {
                if (duo) storage.save("duo_level", 0) // the tour starts over next time
                duo = false
                hero = Hero(0f, 0f); level = Level(Levels.all[0]); camX = 0f; setState(State.TITLE)
            }
        }
        if (bossBannerTime > 0) bossBannerTime -= dt
        updateMusic()
    }

    /** King Krag, if Rocco is right behind him and can grab his tail. */
    private fun grabbableKrag(): Krag? {
        val h = hero
        if (!h.onGround || h.power == Power.MINI) return null
        for (e in entities) {
            if (e !is Krag || !e.active || e.dying || e.grabbed) continue
            val behind = (h.cx - e.cx) * e.facing < 0
            if (behind && abs(h.cx - e.tailX) < 26f && abs(h.bottom - e.bottom) < 12f) return e
        }
        return null
    }

    private fun updateGrab(dt: Float) {
        val k = grabbed ?: return
        val h = hero
        grabTimer += dt
        // Swing him round and round...
        val ang = grabTimer * (6f + grabTimer * 10f)
        k.x = h.cx + kotlin.math.cos(ang) * 34f - k.w / 2
        k.y = h.cy - k.h / 2 - 8f + sin(ang) * 6f
        h.facing = if (kotlin.math.cos(ang) > 0) 1 else -1
        if (grabTimer > 1.5f) {
            // ...and throw him into the sky!
            k.throwToSky(h.facing)
            h.grabbing = false
            grabbed = null
            sfx(Sound.BOSS_HIT)
            say(h.cx, h.y - 6, "Bye-bye, Krag!")
        }
    }

    private fun toiletUnder(h: Hero): Toilet? = entities.firstOrNull {
        it is Toilet && it.entry && h.onGround && abs(h.bottom - it.y) < 1f && h.cx > it.x && h.cx < it.x + it.w
    } as Toilet?

    private fun startWarp(t: Toilet) {
        val exit = entities.filterIsInstance<Toilet>().filter { !it.entry && it.x > t.x }.minByOrNull { it.x } ?: return
        warpTarget = exit
        t.flush = 1f
        hero.visible = false
        hero.vx = 0f
        sfx(Sound.FLUSH)
        say(t.cx, t.y - 18, "Skip-a-doo!")
        setState(State.WARP)
    }

    private fun finishWarp() {
        val exit = warpTarget ?: return
        val h = hero
        h.x = exit.cx - h.w / 2
        h.y = exit.y - h.h
        h.vy = -260f
        h.visible = true
        exit.flush = 1f
        camX = max(camX, (h.cx - viewW * 0.4f).coerceAtMost(max(0f, level.pixelW - viewW))).toInt().toFloat()
        sfx(Sound.FLUSH)
        setState(State.PLAYING)
    }

    /** Builder Rocco's hammer smashes blocks (even silver ones) and bad guys in front of him. */
    private fun swingHammer(h: Hero) {
        val x0 = if (h.facing > 0) h.x + h.w else h.x - 18f
        val area = Body(x0, h.y - 4f, 18f, h.h + 4f)
        var hit = false
        for (ty in tileOf(area.y)..tileOf(area.bottom - 0.01f)) for (tx in tileOf(area.x)..tileOf(area.x + area.w - 0.01f)) {
            when (level[tx, ty]) {
                T.BRICK, T.HARD, T.USED -> if (tx in 0 until level.w) { smashTile(tx, ty); hit = true }
                T.QCOIN, T.QPOWER -> { hitBlock(tx, ty, fromAbove = true); hit = true }
            }
        }
        for (e in entities) {
            if (e !is Enemy || e.dying || !e.active || !e.overlaps(area)) continue
            when (e) {
                is Krag -> e.damage(this, 1)
                is KragJr -> e.damage(this, 2)
                is Boomadaboom -> e.damage(this, 2)
                is Podoboo -> {}
                else -> { e.knockOut(this); addScore(200, e.cx, e.y) }
            }
            hit = true
        }
        sfx(if (hit) Sound.BREAK else Sound.KICK)
    }

    private fun updateHero(dt: Float, jumpPressed: Boolean, firePressed: Boolean, downPressed: Boolean) {
        val h = hero
        if (grabbed != null) { updateGrab(dt); return }
        if (downPressed) toiletUnder(h)?.let { startWarp(it); return }
        val mini = h.power == Power.MINI
        var dir = (if (input.right) 1 else 0) - (if (input.left) 1 else 0)

        // Double-tap a direction (and keep holding it) to run.
        if (dir != 0 && dir != prevDir) {
            h.running = dir == lastTapDir && time - lastTapTime < 0.35f
            lastTapDir = dir
            lastTapTime = time
        }
        if (dir == 0) h.running = false
        prevDir = dir
        val running = h.running || input.run
        h.shellDash = h.power == Power.SHELL && running && h.onGround && abs(h.vx) > 140f && !h.crouching

        // Hold down on the ground to crouch (big Rocco stays down under low ceilings).
        val wantCrouch = input.down && h.onGround && !h.slamming && !duo
        if (wantCrouch && !h.crouching) h.crouching = true
        if (!wantCrouch && h.crouching && !(h.power.isBig && ceilingAbove(h))) h.crouching = false
        if (h.crouching && h.onGround) dir = 0

        // Swipe down in mid-air for a butt slam.
        if (downPressed && !h.onGround && !h.slamming) {
            h.slamming = true
            h.slamPause = 0.18f
            h.crouching = false
            h.vx = 0f
            h.vy = 0f
        }

        val slippery = level.def.theme.slippery && h.onGround
        if (h.slamming) {
            h.vx = 0f
        } else if (dir != 0) {
            val acc = if (!h.onGround) 420f else if (slippery) 260f else 600f
            // Nova can hover for a while, so don't let air speed creep past the top speed.
            val cap = if (running) Hero.RUN_SPEED else Hero.MAX_SPEED
            if (!duo || h.vx * dir < cap) h.vx += dir * acc * dt
            if (h.onGround && h.vx * dir < 0) h.vx += dir * acc * dt // skid
            h.facing = dir
        } else {
            val friction = when {
                !h.onGround -> 120f
                slippery -> 110f
                h.crouching -> 300f
                else -> 520f
            }
            h.vx = approach(h.vx, 0f, friction * dt)
        }
        val maxV = if (running) Hero.RUN_SPEED else Hero.MAX_SPEED
        if (abs(h.vx) > maxV) h.vx = approach(h.vx, sign(h.vx) * maxV, 400f * dt)

        h.coyote = if (h.onGround) 0.1f else h.coyote - dt
        h.jumpBuffer = if (jumpPressed) 0.12f else h.jumpBuffer - dt
        var groundJump = false
        if (h.jumpBuffer > 0 && h.coyote > 0 && !h.slamming) {
            groundJump = true
            h.vy = (if (mini) -300f else Hero.JUMP_V) - abs(h.vx) * 0.15f
            h.jumpBuffer = 0f
            h.coyote = 0f
            h.onGround = false
            sfx(Sound.JUMP)
        }
        h.jumpHeld = input.jump
        if (duo) {
            if (h.onGround) { hoverFuel = Duo.FUEL; doubleJumped = false }
            // Bolt's spring legs: jump again in mid-air.
            if (activeChar == Duo.BOLT && jumpPressed && !groundJump && !h.onGround && !doubleJumped && !h.slamming) {
                doubleJumped = true
                h.vy = Hero.JUMP_V * 0.92f
                h.jumpBuffer = 0f
                puff(h.cx - 8, h.bottom - 6)
                sfx(Sound.JUMP)
            }
            // Nova's jetpack: hold JUMP while falling to hover.
            hovering = activeChar == Duo.NOVA && !h.onGround && input.jump && h.vy > -20f && hoverFuel > 0 && !h.slamming
            if (hovering) hoverFuel -= dt
        }
        if (h.slamming) {
            if (h.slamPause > 0) { h.slamPause -= dt; h.vy = 0f } else h.vy = 480f
        } else {
            var grav = if (h.vy < 0 && h.jumpHeld) 600f else 1500f
            var maxFall = 420f
            if (mini) { grav *= 0.55f; maxFall = 200f } // Mini Rocco floats
            if (wonderMode) grav *= 0.75f
            if (hovering) { grav = 300f; maxFall = 30f }
            h.vy = min(h.vy + grav * dt, maxFall)
        }

        heroPrevBottom = h.bottom
        val vxBefore = h.vx
        if (level.moveX(h, h.vx * dt)) {
            // A spinning Blue Shell smashes the bricks it runs into.
            h.vx = if (h.shellDash && breakSide(h, sign(vxBefore).toInt())) vxBefore else 0f
        }
        if (h.x < camX) { h.x = camX; if (h.vx < 0) h.vx = 0f }
        if (camLock != null && h.x + h.w > camX + viewW) { h.x = camX + viewW - h.w; if (h.vx > 0) h.vx = 0f }
        val ceilX = level.moveY(h, h.vy * dt)
        if (ceilX != null && !h.slamming) {
            h.vy = 30f
            hitBlock(ceilX, tileOf(h.y - 1))
        }
        landOnFrozenBlocks(h)
        if (h.slamming && h.onGround) slamImpact(h)
        h.walkAnim += abs(h.vx) * dt / 7f

        val grab = if (firePressed) grabbableKrag() else null
        if (grab != null) {
            grabbed = grab
            grab.grabbed = true
            grabTimer = 0f
            h.grabbing = true
            h.vx = 0f
            sfx(Sound.KICK)
            say(h.cx, h.y - 6, "Gotcha!")
        } else if (duo && firePressed && !h.slamming) {
            fun count(pred: (Entity) -> Boolean) = entities.count(pred) + pending.count(pred)
            if (activeChar == Duo.NOVA) {
                if (count { it is Laser } < 3) {
                    spawn(Laser(if (h.facing > 0) h.x + h.w else h.x - 14, h.y + 9, h.facing))
                    sfx(Sound.ZAP)
                    h.throwAnim = 0.18f
                }
            } else if (count { it is Boomerang } == 0) {
                spawn(Lasso(if (h.facing > 0) h.x + h.w else h.x - 12, h.y + 2, h.facing))
                sfx(Sound.KICK)
                h.throwAnim = 0.35f
            }
        } else if (firePressed && h.power == Power.HAMMER && !h.slamming && h.throwAnim <= 0) {
            swingHammer(h)
            h.throwAnim = 0.3f
        } else if (firePressed && h.power.canThrow && !h.crouching && !h.slamming) {
            val fx = if (h.facing > 0) h.x + h.w else h.x - 8
            val shots = entities.count { it is Fireball } + pending.count { it is Fireball }
            fun count(pred: (Entity) -> Boolean) = entities.count(pred) + pending.count(pred)
            when (h.power) {
                Power.BOOM -> if (count { it is Boomerang } == 0) { spawn(Boomerang(fx, h.y + 5, h.facing)); sfx(Sound.KICK) }
                Power.SHELL -> if (count { it is HomingShell } == 0) { spawn(HomingShell(fx, h.y, h.facing)); sfx(Sound.KICK) }
                Power.HAMMER -> {}
                Power.CANNON -> if (count { it is BlasterBullet } < 2 && h.throwAnim <= 0) {
                    spawn(BlasterBullet(if (h.facing > 0) h.x + h.w else h.x - 16, h.y + 4, h.facing))
                    sfx(Sound.BOSS_HIT)
                    h.throwAnim = 0.45f
                }
                else -> if (shots < 2) {
                    spawn(Fireball(fx, h.y + 6, h.facing, ice = h.power == Power.ICE))
                    sfx(Sound.FIRE)
                }
            }
            if (h.power != Power.CANNON && h.power != Power.HAMMER) h.throwAnim = 0.15f
        }
        h.throwAnim -= dt
        h.invuln -= dt
        h.flash -= dt
        h.starTime -= dt

        if (level.isLavaAt(h.cx, h.bottom - 3) || h.y > level.h * TILE + 8) die()
    }

    /** Breaks bricks directly beside Rocco; returns true if any broke. */
    private fun breakSide(h: Hero, dir: Int): Boolean {
        val tx = if (dir > 0) tileOf(h.x + h.w + 1) else tileOf(h.x - 1)
        var broke = false
        for (ty in tileOf(h.y)..tileOf(h.y + h.h - 0.01f)) {
            if (level[tx, ty] == T.BRICK) { breakBrick(tx, ty); broke = true }
            else if (level[tx, ty] == T.QCOIN || level[tx, ty] == T.QPOWER) hitBlock(tx, ty, fromAbove = true)
        }
        return broke
    }

    /** True if there is no room for big Rocco to stand up. */
    private fun ceilingAbove(h: Hero): Boolean {
        val top = tileOf(h.bottom - Hero.BIG_H)
        val bot = tileOf(h.y - 0.01f)
        for (ty in top..bot) for (tx in tileOf(h.x)..tileOf(h.x + h.w - 0.01f)) if (level.solid(tx, ty)) return true
        return false
    }

    /** Frozen enemies are platforms; a butt slam shatters them. */
    private fun landOnFrozenBlocks(h: Hero) {
        if (h.vy < 0) return
        for (e in entities) {
            if ((e !is FrozenBlock && e !is Toilet) || e.removed) continue
            if (h.x + h.w <= e.x || h.x >= e.x + e.w || heroPrevBottom > e.y + 0.5f || h.bottom < e.y) continue
            if (e is FrozenBlock && h.slamming && h.slamPause <= 0) {
                e.shatter(this)
                addScore(100, e.cx, e.y)
                continue
            }
            h.y = e.y - h.h
            h.vy = 0f
            h.onGround = true
        }
    }

    /** A butt slam smashes bricks (and keeps going), opens ? blocks and shakes enemies loose. */
    private fun slamImpact(h: Hero) {
        val row = tileOf(h.bottom + 1)
        var broke = false
        for (tx in tileOf(h.x)..tileOf(h.x + h.w - 0.01f)) {
            when (level[tx, row]) {
                T.BRICK -> if (h.power != Power.MINI) { breakBrick(tx, row); broke = true }
                T.QCOIN, T.QPOWER -> hitBlock(tx, row, fromAbove = true)
            }
        }
        if (broke) {
            h.onGround = false
            return
        }
        h.slamming = false
        puff(h.cx - 8, h.bottom - 2)
        puff(h.cx + 8, h.bottom - 2)
        sfx(Sound.STOMP)
        for (e in entities) {
            if (e is Enemy && !e.dying && e.active && !e.spiky && e !is KragJr &&
                abs(e.bottom - h.bottom) < 4f && abs(e.cx - h.cx) < 44f
            ) {
                e.knockOut(this)
                addScore(100, e.cx, e.y)
            }
        }
    }

    /** Smashes a brick or (with a hammer or Zoom) a silver block. */
    fun smashTile(tx: Int, ty: Int) {
        if (level[tx, ty] == T.BRICK) { breakBrick(tx, ty); return }
        level[tx, ty] = T.EMPTY
        debris(tx * TILE.toFloat(), ty * TILE.toFloat(), 0xFF9A9AAE.toInt())
        score += 50
        sfx(Sound.BREAK)
    }

    private fun breakBrick(tx: Int, ty: Int) {
        level[tx, ty] = T.EMPTY
        val c = if (level.def.theme == Theme.UNDERGROUND) 0xFF2C64B8.toInt() else 0xFFC84C0C.toInt()
        debris(tx * TILE.toFloat(), ty * TILE.toFloat(), c)
        score += 50
        sfx(Sound.BREAK)
    }

    private fun hitBlock(tx: Int, ty: Int, fromAbove: Boolean = false) {
        when (level[tx, ty]) {
            T.QCOIN -> {
                level[tx, ty] = T.USED
                bumps += Bump(tx, ty)
                particles += CoinPop(tx * TILE.toFloat(), ty * TILE - 16f)
                collectCoin(tx * TILE + 8f, ty * TILE - 20f)
            }
            T.QPOWER -> {
                val item = level.itemAt(tx, ty)
                level[tx, ty] = T.USED
                bumps += Bump(tx, ty)
                spawn(PowerItem(tx * TILE.toFloat(), ty * TILE.toFloat(), item))
                sfx(Sound.BUMP)
            }
            T.BRICK -> {
                if (hero.power.isBig) {
                    breakBrick(tx, ty)
                } else {
                    bumps += Bump(tx, ty)
                    sfx(Sound.BUMP)
                }
            }
            else -> sfx(Sound.BUMP)
        }
        if (fromAbove) return
        // Enemies standing on a bumped block get knocked out.
        val top = ty * TILE.toFloat()
        for (e in entities) {
            if (e is Enemy && !e.dying && e.active && abs(e.bottom - top) < 3f &&
                e.x + e.w > tx * TILE && e.x < (tx + 1) * TILE
            ) {
                e.knockOut(this)
                addScore(100, e.cx, e.y)
            }
        }
    }

    fun collectCoin(x: Float, y: Float) {
        coins++
        score += 200
        if (coins >= 100) {
            coins -= 100
            lives++
            sfx(Sound.ONEUP)
            particles += FloatText(x, y, "1UP")
        } else {
            sfx(Sound.COIN)
        }
    }

    private fun updateWorld(dt: Float) {
        for (e in entities) {
            if (!e.active && e.x < camX + viewW + 48 && e.x + e.w > camX - 48) e.active = true
            if (e.active && !e.removed) e.update(this, dt)
            if (e is Enemy && e !is Krag && e !is KragJr && e.x + e.w < camX - 96) e.removed = true
        }
        entities += pending
        pending.clear()
        entities.removeAll { it.removed }
        updateParticles(dt)
    }

    private fun updateParticles(dt: Float) {
        for (p in particles) p.update(dt)
        particles.removeAll { it.removed }
        for (b in bumps) b.t += dt
        bumps.removeAll { it.t > 0.2f }
    }

    private fun interact(dt: Float) {
        val h = hero
        if (grabbed != null) return
        for (e in entities) {
            if (!e.active || e.removed || !e.overlaps(h)) continue
            when (e) {
                is Enemy -> {
                    if (e.dying || (e is Grumbler && e.isSquashed)) continue
                    if (h.starTime > 0) { e.starHit(this); continue }
                    if (h.shellDash && !e.spiky && e !is KragJr) {
                        e.knockOut(this)
                        addScore(200, e.cx, e.y)
                        continue
                    }
                    val fromAbove = h.vy > 0 && heroPrevBottom <= e.y + 6
                    if (fromAbove && h.slamming && !e.spiky) {
                        if (e is KragJr || e is Boomadaboom) {
                            if (e is KragJr) e.damage(this, 3) else (e as Boomadaboom).damage(this, 2)
                            h.slamming = false
                            h.vy = -320f
                            placeAbove(h, e.y)
                        } else {
                            // The slam ploughs straight through.
                            e.knockOut(this)
                            addScore(200, e.cx, e.y)
                        }
                    } else if (fromAbove && e.stompable) {
                        e.stomp(this)
                        h.slamming = false
                        h.vy = if (input.jump) -340f else -210f
                        placeAbove(h, e.y)
                    } else {
                        e.touchHero(this)
                    }
                }
                is PowerItem -> if (e.ready) {
                    e.removed = true
                    collectItem(e)
                }
                is Coin -> { e.removed = true; collectCoin(e.cx, e.y) }
                is PuzzleCube -> if (h.vy > 0 && heroPrevBottom <= e.y + 6) {
                    e.bounced(this)
                    h.vy = -470f
                    placeAbove(h, e.y)
                }
                is WonderFlower -> { e.removed = true; startWonder() }
                is WonderSeed -> {
                    e.removed = true
                    endWonder()
                    addScore(5000, e.cx, e.y)
                }
                is Axe -> { e.removed = true; startCollapse() }
                is Pip -> if (bossDefeated) {
                    h.vx = 0f
                    sfx(Sound.CLEAR)
                    setState(State.WORLD_CLEAR)
                }
                is Princess -> if (bossDefeated) {
                    h.vx = 0f
                    h.facing = if (e.cx > h.cx) 1 else -1
                    sfx(Sound.VICTORY)
                    storage.save("wonder", 1)
                    saveBest()
                    setState(State.VICTORY)
                }
                is Door -> if (h.onGround) {
                    sfx(Sound.CLEAR)
                    setState(State.DOOR)
                }
                else -> {}
            }
            if (state != State.PLAYING) return
        }
        if (flagX >= 0 && h.x + h.w >= flagX - 1 && h.y < flagBaseY + TILE) {
            val height = flagBaseY - h.bottom
            val bonus = when {
                height > 120 -> 5000
                height > 90 -> 2000
                height > 60 -> 800
                height > 30 -> 400
                else -> 100
            }
            addScore(bonus, flagX + 8, h.y)
            h.x = flagX + 7 - h.w
            h.vx = 0f; h.vy = 0f
            h.facing = 1
            sfx(Sound.CLEAR)
            setState(State.FLAG)
        }
    }

    /** Puts Rocco on top of something he bounced on, unless that would push him into blocks. */
    private fun placeAbove(h: Hero, top: Float) {
        val newY = top - h.h
        for (ty in tileOf(newY)..tileOf(newY + h.h - 0.01f)) {
            for (tx in tileOf(h.x)..tileOf(h.x + h.w - 0.01f)) if (level.solid(tx, ty)) return
        }
        h.y = newY
    }

    private fun collectItem(item: PowerItem) {
        val h = hero
        if (item.kind == Item.ONEUP) {
            lives++
            particles += FloatText(item.cx, item.y, "1UP")
            sfx(Sound.ONEUP)
            return
        }
        if (duo) {
            // Nova & Bolt keep their own gear: power-ups bring a knocked-out partner back.
            if (item.kind == Item.STAR) h.starTime = Hero.STAR_TIME
            else if (!partnerUp) {
                partnerUp = true
                say(h.cx, h.y - 6, "${Duo.names[1 - activeChar]} is back!")
            }
            h.flash = 0.6f
            addScore(1000, item.cx, item.y)
            sfx(Sound.POWERUP)
            return
        }
        when (item.kind) {
            Item.MUSHROOM -> if (!h.power.isBig) h.power = Power.BIG
            Item.FIRE -> h.power = Power.FIRE
            Item.ICE -> h.power = Power.ICE
            Item.BOOM -> h.power = Power.BOOM
            Item.MINI -> h.power = Power.MINI
            Item.STAR -> h.starTime = Hero.STAR_TIME
            Item.SHELL -> h.power = Power.SHELL
            Item.CANNON -> h.power = Power.CANNON
            Item.HAMMER -> h.power = Power.HAMMER
            Item.ONEUP -> {}
        }
        h.flash = 0.6f
        addScore(1000, item.cx, item.y)
        sfx(Sound.POWERUP)
    }

    /** Flower powers drop back to big Rocco, big Rocco to small; small or mini Rocco loses a life. */
    fun hurtHero() {
        val h = hero
        if (h.invuln > 0 || h.starTime > 0 || state != State.PLAYING) return
        if (duo) {
            if (!partnerUp) { die(); return }
            // The leader is knocked out and the partner takes over.
            partnerUp = false
            val out = activeChar
            activeChar = 1 - activeChar
            hovering = false
            h.invuln = 2f
            sfx(Sound.HURT)
            say(h.cx, h.y - 6, "Take over, ${Duo.names[activeChar]}!")
            if (out == Duo.NOVA) debris(h.cx - 4, h.y, 0xFFFF8A1F.toInt()) else debris(h.cx - 4, h.y, 0xFF8FA6BF.toInt())
            return
        }
        when {
            h.power.canThrow -> h.power = Power.BIG
            h.power == Power.BIG -> h.power = Power.SMALL
            else -> { die(); return }
        }
        h.invuln = 2f
        sfx(Sound.HURT)
    }

    private fun die() {
        if (state != State.PLAYING) return
        hero.crouching = false
        hero.slamming = false
        hero.starTime = 0f
        hero.power = if (duo) Power.BIG else Power.SMALL
        hovering = false
        hero.vy = -330f
        hero.invuln = 0f
        sfx(Sound.DIE)
        setState(State.DYING)
    }

    private fun startWonder() {
        wonderMode = true
        spikeRain = 2.5f
        coinRain = 0f
        flyerRain = 4f
        bannerTitle = "WONDER!"
        bannerSub = "Find the Wonder Seed!"
        bossBannerTime = 2.5f
        sfx(Sound.POWERUP)
        for (e in entities) if (e is Grumbler && isOnScreen(e)) e.giveWings()
    }

    private fun endWonder() {
        wonderMode = false
        for (e in entities) if (e is SpikeBall) e.knockOut(this)
        bannerTitle = "WONDER SEED GET!"
        bannerSub = "+5000"
        bossBannerTime = 2.5f
        sfx(Sound.ONEUP)
    }

    /** While in Wonder mode, spike balls, coins and flyers rain down. */
    private fun updateWonder(dt: Float) {
        spikeRain -= dt
        coinRain -= dt
        flyerRain -= dt
        val rx = camX + 24 + kotlin.random.Random.nextFloat() * (viewW - 48)
        if (spikeRain <= 0) { spawn(SpikeBall(rx, -14f).also { it.active = true }); spikeRain = 1.5f }
        if (coinRain <= 0) { spawn(Coin(rx, -16f, falling = true)); coinRain = 0.4f }
        if (flyerRain <= 0) {
            spawn(Grumbler(camX + viewW + 4, 80f, winged = true).also { it.active = true })
            flyerRain = 3.5f
        }
    }

    /** Captain Zap and Ring-Ding Frog drop in every now and then. */
    private fun updateGuests(dt: Float) {
        zapTimer -= dt
        if (zapTimer <= 0 && !duo) { // Nova is the space hero on Nova & Bolt's tour
            zapTimer = 30f
            val target = entities.filterIsInstance<Enemy>().firstOrNull {
                it.active && !it.dying && isOnScreen(it) && it !is Krag && it !is KragJr && it !is KragFlame && it !is Podoboo
            }
            if (target != null) {
                spawn(CaptainZap(target, camX - 30f))
                bannerTitle = "CAPTAIN ZAP!"
                bannerSub = "Space ranger to the rescue!"
                bossBannerTime = 2f
            } else zapTimer = 5f
        }
        if (frogTimer > 0) {
            frogTimer -= dt
            if (frogTimer <= 0) spawn(RingDingFrog(camX - 30f, hero.bottom - 50f))
        }
    }

    val frogSinging get() = entities.any { it is RingDingFrog }

    fun onKragThrown(k: Krag) {
        particles += Twinkle(k.cx, 30f)
        addScore(10000, k.cx, 40f)
        onBossDefeated()
        bannerTitle = "KRAG WAS THROWN INTO THE SKY!"
    }

    fun onJrEngaged() {
        camLock = camX
    }

    fun onJrDefeated() {
        camLock = null
        for (e in entities) if (e is SpikeBall) e.knockOut(this)
        bannerTitle = "KRAG JR. RETREATS!"
        bannerSub = "Onward, Rocco!"
        bossBannerTime = 3f
        sfx(Sound.CLEAR)
    }

    fun onBossDefeated() {
        if (bossDefeated) return
        bossDefeated = true
        bannerTitle = "KING KRAG IS DEFEATED!"
        bannerSub = if (level.def.rows.any { 'R' in it }) "Go to Princess Rosalie!" else "Go see what Pip has to say!"
        bossBannerTime = 3.5f
        // A wall still blocks the princess... here comes Zoom the Hedgehog!
        val princess = entities.firstOrNull { it is Princess }
        if (princess != null) {
            spawn(Zoomer(camX - 40f, princess.y + princess.h, princess.x - 60f))
            bannerSub = "Here comes ZOOM THE HEDGEHOG!"
        }
        for (e in entities) if (e is KragFlame) e.removed = true
        sfx(Sound.CLEAR)
    }

    private fun desiredMusic(): Music {
        if (!musicOn || paused) return Music.NONE
        return when (state) {
            State.TITLE -> Music.OVERWORLD
            State.PLAYING, State.AXE -> {
                val krag = entities.firstOrNull { it is Krag }
                when {
                    hero.starTime > 0 -> Music.STAR
                    frogSinging -> Music.FROG
                    wonderMode -> Music.WONDER
                    entities.any { it is KragJr && it.engaged } -> Music.BOSS
                    krag != null && krag.active && !bossDefeated -> Music.BOSS
                    else -> level.def.theme.music
                }
            }
            else -> Music.NONE
        }
    }

    private fun updateMusic() {
        val m = desiredMusic()
        if (m != currentMusic) {
            currentMusic = m
            sound.music(m)
        }
    }

    private fun updateCamera() {
        val target = hero.cx - viewW * 0.4f
        var maxCam = max(0f, level.pixelW - viewW)
        camLock?.let { maxCam = min(maxCam, it) }
        camX = max(camX, target).coerceIn(0f, maxCam)
        camX = camX.toInt().toFloat()
    }

    private fun updateFlag(dt: Float) {
        val h = hero
        val slideDone = h.bottom >= flagBaseY - 0.5f
        if (!slideDone) h.y = min(h.y + 130f * dt, flagBaseY - h.h)
        flagY = min(flagY + 130f * dt, flagBaseY - 18f)
        if (slideDone && stateTime > 0.9f) {
            h.vx = 70f
            h.walkAnim += 70f * dt / 7f
            level.moveX(h, h.vx * dt)
            h.vy = min(h.vy + 1500f * dt, 420f)
            level.moveY(h, h.vy * dt)
            val door = castleX + 2.5f * TILE
            if (castleX >= 0 && h.cx >= door) h.visible = false
        } else {
            h.vx = 0f
        }
        updateParticles(dt)
        updateCamera()
        if (stateTime > 5f) startLevel(levelIndex + 1)
    }

    private fun startCollapse() {
        collapse.clear()
        for (tx in level.w - 1 downTo 0) for (ty in 0 until level.h) {
            if (level[tx, ty] == T.BRIDGE) collapse += tx * 1000 + ty
        }
        collapseTimer = 0.4f
        hero.vx = 0f
        setState(State.AXE)
    }

    private fun updateAxe(dt: Float) {
        collapseTimer -= dt
        if (collapseTimer <= 0 && collapse.isNotEmpty()) {
            val c = collapse.removeAt(0)
            level[c / 1000, c % 1000] = T.EMPTY
            if (collapse.size % 3 == 0) sfx(Sound.BREAK)
            collapseTimer = 0.05f
        }
        updateWorld(dt)
        if (collapse.isEmpty() && (bossDefeated || stateTime > 4f)) {
            if (!bossDefeated) onBossDefeated()
            setState(State.PLAYING)
        }
    }

    // ==================================================================== Render

    fun render(gfx: Gfx) {
        when (state) {
            State.TITLE -> renderTitle(gfx)
            State.INTRO -> renderIntro(gfx)
            else -> {
                renderWorld(gfx)
                renderHud(gfx)
                when (state) {
                    State.GAME_OVER -> renderGameOver(gfx)
                    State.VICTORY -> renderVictory(gfx)
                    State.ALL_CLEAR -> renderAllClear(gfx)
                    State.DONUT -> renderDonut(gfx)
                    State.WORLD_CLEAR -> renderWorldClear(gfx)
                    else -> {
                        if (state == State.PLAYING || state == State.AXE || state == State.DYING) {
                            val canGrab = grabbableKrag() != null
                            Controls.draw(
                                gfx, input, viewW, hero.power.canThrow || canGrab || duo,
                                when {
                                    canGrab -> "GRAB"
                                    duo -> if (activeChar == Duo.NOVA) "LASER" else "LASSO"
                                    hero.power == Power.HAMMER -> "SMASH"
                                    else -> "FIRE"
                                },
                            )
                        }
                        Controls.drawPause(gfx, viewW, musicOn)
                        if (duo && state == State.PLAYING) Controls.drawSwap(gfx, input, viewW, partnerUp)
                    }
                }
                if (bossBannerTime > 0) {
                    gfx.shadowText(bannerTitle, viewW / 2, 80f, 14f, 0xFFFFD21F.toInt(), 1)
                    gfx.shadowText(bannerSub, viewW / 2, 98f, 10f, 0xFFFFB8DC.toInt(), 1)
                }
                if (paused) {
                    gfx.rect(0f, 0f, viewW, VIEW_H, 0x99000000.toInt())
                    gfx.shadowText("PAUSED", viewW / 2, 110f, 20f, 0xFFFFFFFF.toInt(), 1)
                    gfx.shadowText("Tap the pause button to resume", viewW / 2, 132f, 9f, 0xFFDDDDDD.toInt(), 1)
                    Controls.drawPause(gfx, viewW, musicOn)
                }
            }
        }
    }

    private fun renderBackground(gfx: Gfx, cam: Float) {
        when (level.def.theme) {
            Theme.OVERWORLD -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF6FB6FF.toInt())
                gfx.rect(0f, 150f, viewW, 90f, 0xFF8CC8FF.toInt())
                // Hills (parallax 0.5)
                val hp = cam * 0.5f
                var i = (hp / 300f).toInt() - 1
                while (i * 300f - hp < viewW + 300f) {
                    val hx = i * 300f - hp
                    gfx.oval(hx - 2, 136f, 184f, 144f, 0xFF2E7D1F.toInt())
                    gfx.oval(hx, 138f, 180f, 140f, 0xFF5CC84A.toInt())
                    gfx.oval(hx + 60, 152f, 10f, 18f, 0xFF2E7D1F.toInt())
                    gfx.oval(hx + 100, 160f, 10f, 18f, 0xFF2E7D1F.toInt())
                    gfx.oval(hx + 170, 172f, 120f, 80f, 0xFF4CB531.toInt())
                    i++
                }
                // Clouds (parallax 0.3)
                val cp = cam * 0.3f
                i = (cp / 230f).toInt() - 1
                while (i * 230f - cp < viewW + 230f) {
                    val cx = i * 230f - cp
                    val cy = 40f + (i * 37 % 3) * 18f
                    cloud(gfx, cx, cy)
                    i++
                }
            }
            Theme.SNOW -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFFBFE1FF.toInt())
                gfx.rect(0f, 120f, viewW, 120f, 0xFFDDEEFF.toInt())
                layer(cam, 0.25f, 300f) { i, x ->
                    val hgt = 90f + (i * 17 % 3) * 25f
                    gfx.poly(floatArrayOf(x, x + 110, x + 220), floatArrayOf(210f, 210f - hgt, 210f), 0xFF8FA8C8.toInt())
                    gfx.poly(
                        floatArrayOf(x + 110 - 30, x + 110, x + 110 + 30, x + 110 + 10, x + 110 - 8),
                        floatArrayOf(210f - hgt + 30, 210f - hgt, 210f - hgt + 30, 210f - hgt + 24, 210f - hgt + 32),
                        0xFFFFFFFF.toInt(),
                    )
                }
                layer(cam, 0.5f, 180f) { i, x ->
                    gfx.poly(floatArrayOf(x + 20, x + 35, x + 50), floatArrayOf(208f, 160f, 208f), 0xFF2E6E4A.toInt())
                    gfx.poly(floatArrayOf(x + 24, x + 35, x + 46), floatArrayOf(178f, 156f, 178f), 0xFFFFFFFF.toInt())
                }
                // Falling snow
                for (k in 0 until 40) {
                    val sx = ((k * 97f + time * 12f + sin(time + k) * 10f) % (viewW + 20f) + viewW + 20f) % (viewW + 20f) - 10f
                    val sy = (k * 53f + time * (20f + k % 5 * 6f)) % VIEW_H
                    gfx.rect(sx, sy, 2f, 2f, 0xDDFFFFFF.toInt())
                }
            }
            Theme.SKY -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF8FD0FF.toInt())
                gfx.rect(0f, 120f, viewW, 120f, 0xFFB4E2FF.toInt())
                layer(cam, 0.2f, 260f) { i, x -> bigCloud(gfx, x, 150f + (i * 29 % 3) * 14f, 0xFFE6F5FF.toInt()) }
                layer(cam, 0.35f, 340f) { i, x -> island(gfx, x + 40, 90f + (i * 31 % 3) * 26f) }
                layer(cam, 0.5f, 200f) { i, x -> cloud(gfx, x, 30f + (i * 37 % 4) * 22f) }
            }
            Theme.NIGHT -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF0E1433.toInt())
                gfx.rect(0f, 140f, viewW, 100f, 0xFF1A2350.toInt())
                layer(cam, 0.05f, 37f) { i, x ->
                    val y = 30f + (i * 71 % 11) * 13f
                    val tw = if (sin(time * 3 + i * 1.7f) > 0.6f) 2f else 1f
                    gfx.rect(x, y, tw, tw, 0xFFFFFFE0.toInt())
                }
                val mx = viewW * 0.8f - cam * 0.02f
                gfx.oval(mx, 34f, 30f, 30f, 0xFFFFF4C0.toInt())
                gfx.oval(mx + 9, 30f, 26f, 26f, 0xFF0E1433.toInt())
                layer(cam, 0.35f, 340f) { i, x -> island(gfx, x + 40, 100f + (i * 31 % 3) * 26f) }
                layer(cam, 0.5f, 240f) { i, x -> bigCloud(gfx, x, 60f + (i * 37 % 4) * 24f, 0x55AFC0FF) }
            }
            Theme.DESERT -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFFFF9E5E.toInt())
                gfx.rect(0f, 60f, viewW, 60f, 0xFFFFB877.toInt())
                gfx.rect(0f, 120f, viewW, 120f, 0xFFFFD39A.toInt())
                gfx.oval(viewW * 0.7f - cam * 0.03f, 60f, 54f, 54f, 0xFFFFF0B0.toInt())
                layer(cam, 0.25f, 380f) { i, x ->
                    val h = 70f + (i * 13 % 3) * 20f
                    gfx.poly(floatArrayOf(x, x + h, x + h * 2), floatArrayOf(208f, 208f - h, 208f), 0xFFE0A060.toInt())
                    gfx.poly(floatArrayOf(x + h, x + h * 2, x + h * 1.3f), floatArrayOf(208f - h, 208f, 208f), 0xFFC48446.toInt())
                }
                layer(cam, 0.5f, 260f) { i, x ->
                    gfx.oval(x, 170f, 220f, 90f, 0xFFF2C46E.toInt())
                    val cx = x + 70 + (i * 41 % 3) * 30
                    gfx.rect(cx, 160f, 6f, 30f, 0xFF3E9A3A.toInt())
                    gfx.rect(cx - 7, 168f, 6f, 4f, 0xFF3E9A3A.toInt())
                    gfx.rect(cx - 7, 160f, 4f, 10f, 0xFF3E9A3A.toInt())
                    gfx.rect(cx + 6, 172f, 6f, 4f, 0xFF3E9A3A.toInt())
                    gfx.rect(cx + 8, 164f, 4f, 10f, 0xFF3E9A3A.toInt())
                }
            }
            Theme.UNDERGROUND -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF0B0B1E.toInt())
                val cp = cam * 0.4f
                var i = (cp / 120f).toInt() - 1
                while (i * 120f - cp < viewW + 120f) {
                    val x = i * 120f - cp
                    val y = 70f + (i * 53 % 5) * 20f
                    val c = argb(70 + (sin(time * 2 + i) * 40).toInt(), 0x7FE8FF)
                    gfx.poly(floatArrayOf(x, x + 5, x + 10, x + 5), floatArrayOf(y, y - 10, y, y + 10), c)
                    i++
                }
            }
            Theme.CASTLE -> {
                gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF1C1018.toInt())
                val wp = cam * 0.5f
                var i = (wp / 160f).toInt() - 1
                while (i * 160f - wp < viewW + 160f) {
                    val x = i * 160f - wp
                    gfx.rect(x + 40, 70f, 18f, 30f, 0xFF2E1A28.toInt())
                    gfx.oval(x + 40, 62f, 18f, 18f, 0xFF2E1A28.toInt())
                    val flick = (sin(time * 9 + i * 2) * 2)
                    gfx.rect(x + 108, 96f, 4f, 14f, 0xFF5A3A20.toInt())
                    gfx.oval(x + 105, 86f - flick, 10f, 12f + flick, 0xFFFF8A00.toInt())
                    gfx.oval(x + 107, 90f - flick, 6f, 7f, 0xFFFFE14D.toInt())
                    i++
                }
                gfx.rect(0f, 200f, viewW, 40f, 0x40FF5000)
            }
        }
    }

    /** Calls [draw] for each repeat of a parallax layer that is on screen. */
    private inline fun layer(cam: Float, factor: Float, spacing: Float, draw: (Int, Float) -> Unit) {
        val p = cam * factor
        var i = (p / spacing).toInt() - 1
        while (i * spacing - p < viewW + spacing) {
            draw(i, i * spacing - p)
            i++
        }
    }

    private fun bigCloud(gfx: Gfx, x: Float, y: Float, c: Int) {
        gfx.oval(x, y, 70f, 30f, c)
        gfx.oval(x + 30, y - 14, 60f, 40f, c)
        gfx.oval(x + 70, y - 2, 60f, 30f, c)
    }

    private fun island(gfx: Gfx, x: Float, y: Float) {
        gfx.poly(floatArrayOf(x, x + 60, x + 30), floatArrayOf(y + 8, y + 8, y + 40), 0xFF9A6A3A.toInt())
        gfx.oval(x - 4, y, 68f, 14f, 0xFF4CB531.toInt())
        gfx.oval(x + 12, y - 14, 18f, 18f, 0xFF2E7D1F.toInt())
        gfx.rect(x + 19, y - 2, 4f, 6f, 0xFF6A3A12.toInt())
    }

    private fun cloud(gfx: Gfx, x: Float, y: Float) {
        val c = 0xFFFFFFFF.toInt()
        gfx.oval(x, y + 6, 30f, 18f, c)
        gfx.oval(x + 14, y - 4, 30f, 26f, c)
        gfx.oval(x + 34, y + 4, 30f, 20f, c)
        gfx.rect(x + 10, y + 14, 46f, 10f, c)
    }

    private fun tileSprite(t: Int, tx: Int, ty: Int): Sprite? {
        val theme = level.def.theme
        return when (t) {
            T.GROUND -> when (theme) {
                Theme.OVERWORLD, Theme.SKY, Theme.NIGHT -> if (!level.solid(tx, ty - 1)) Sprites.grassTop else Sprites.dirt
                Theme.DESERT -> if (!level.solid(tx, ty - 1)) Sprites.sandTop else Sprites.sandstone
                Theme.SNOW -> if (!level.solid(tx, ty - 1)) Sprites.snowTop else Sprites.frozenDirt
                Theme.UNDERGROUND -> Sprites.hardBlue
                Theme.CASTLE -> Sprites.stone
            }
            T.BRICK -> if (theme == Theme.UNDERGROUND) Sprites.brickBlue else Sprites.brick
            T.QCOIN, T.QPOWER -> if ((time * 3).toInt() % 3 == 0) Sprites.question2 else Sprites.question1
            T.USED -> Sprites.used
            T.HARD -> when (theme) {
                Theme.UNDERGROUND -> Sprites.hardBlue
                Theme.CASTLE -> Sprites.hardGrey
                else -> Sprites.hard
            }
            T.PIPE_TL -> Sprites.pipeTL
            T.PIPE_TR -> Sprites.pipeTR
            T.PIPE_L -> Sprites.pipeL
            T.PIPE_R -> Sprites.pipeR
            T.LAVA -> if (level[tx, ty - 1] == T.LAVA) Sprites.lava else Sprites.lavaTop
            T.BRIDGE -> Sprites.bridge
            T.CLOUD -> Sprites.cloud
            else -> null
        }
    }

    private fun renderTiles(gfx: Gfx, cam: Float, firstRow: Int = 0) {
        val x0 = tileOf(cam)
        val x1 = tileOf(cam + viewW)
        val lavaFlip = (time * 2).toInt() % 2 == 0
        for (ty in firstRow until level.h) for (tx in x0..x1) {
            val t = level[tx, ty]
            if (t == T.EMPTY || tx < 0 || tx >= level.w) continue
            val s = tileSprite(t, tx, ty) ?: continue
            var dy = if (wonderMode) sin(time * 5f + tx * 0.7f) * 2f else 0f
            for (b in bumps) if (b.tx == tx && b.ty == ty) dy = -sin(b.t / 0.2f * kotlin.math.PI.toFloat()) * 5f
            gfx.sprite(s, tx * TILE - cam, ty * TILE + dy, flipX = t == T.LAVA && lavaFlip)
        }
    }

    private fun renderFlagAndCastle(gfx: Gfx, ox: Float) {
        if (flagX >= 0) {
            val px = flagX + ox
            gfx.rect(px + 7, flagTopY + 6, 2f, flagBaseY - flagTopY - 6, 0xFFB8F0A0.toInt())
            gfx.oval(px + 4, flagTopY, 8f, 8f, 0xFF2EA043.toInt())
            gfx.poly(floatArrayOf(px + 7, px - 13, px + 7), floatArrayOf(flagY, flagY + 8, flagY + 16), 0xFFFFFFFF.toInt())
            gfx.oval(px - 4, flagY + 5, 7f, 7f, 0xFFE52521.toInt())
        }
        if (castleX >= 0) {
            val x = castleX + ox
            val b = castleBase
            for (r in 1..3) for (c in 0 until 5) gfx.sprite(Sprites.brick, x + c * TILE, b - r * TILE)
            for (c in 0 until 5) gfx.rect(x + c * TILE + 2, b - 3 * TILE - 7, 10f, 7f, 0xFFC84C0C.toInt())
            for (r in 4..5) for (c in 1..3) gfx.sprite(Sprites.brick, x + c * TILE, b - r * TILE)
            for (c in 1..3) gfx.rect(x + c * TILE + 3, b - 5 * TILE - 7, 10f, 7f, 0xFFC84C0C.toInt())
            gfx.rect(x + 2 * TILE, b - 20, 16f, 20f, 0xFF101010.toInt())
            gfx.oval(x + 2 * TILE, b - 28, 16f, 16f, 0xFF101010.toInt())
            gfx.rect(x + 1.5f * TILE, b - 4.5f * TILE, 6f, 10f, 0xFF101010.toInt())
            gfx.rect(x + 3.1f * TILE, b - 4.5f * TILE, 6f, 10f, 0xFF101010.toInt())
            // Little pink pennant
            gfx.rect(x + 2.5f * TILE - 1, b - 5 * TILE - 24, 2f, 18f, 0xFF606060.toInt())
            gfx.poly(
                floatArrayOf(x + 2.5f * TILE + 1, x + 2.5f * TILE + 13, x + 2.5f * TILE + 1),
                floatArrayOf(b - 5 * TILE - 24, b - 5 * TILE - 20, b - 5 * TILE - 16), 0xFFFF6FB5.toInt(),
            )
        }
    }

    private fun renderWorld(gfx: Gfx) {
        val cam = camX
        renderBackground(gfx, cam)
        if (level.def.world == Levels.BONUS_WORLD) {
            // Wonder World is tinted purple above and green below.
            gfx.rect(0f, 0f, viewW, 120f, 0x406A2FBF)
            gfx.rect(0f, 120f, viewW, 120f, 0x402FBF6A)
        }
        if (wonderMode) {
            val purpleGreen = intArrayOf(0x8A3FFF, 0xB05CFF, 0x5CFF9A, 0x2FBF6A, 0x7B3FBF, 0x3FFFB0, 0x9A4FE0, 0x4CE07A)
            for (i in 0 until 8) {
                val by = (i * 30f + time * 25f) % VIEW_H - 30f
                gfx.rect(0f, by, viewW, 30f, argb(60, purpleGreen[(i + (time * 2).toInt()) % 8]))
            }
            for (k in 0 until 14) {
                val sx = (k * 61f + time * 30f) % viewW
                val sy = (k * 37f + sin(time * 2 + k) * 30f + 120f) % VIEW_H
                gfx.text("\u2726", sx, sy, 8f, argb(200, rainbow(time, k / 14f)), 1)
            }
        }
        for (e in entities) if (e is PowerItem && !e.ready) e.draw(this, gfx, -cam)
        renderFlagAndCastle(gfx, -cam)
        renderTiles(gfx, cam)
        for (e in entities) {
            if (e is PowerItem && !e.ready) continue
            if (e.x + e.w < cam - 32 || e.x > cam + viewW + 32) continue
            e.draw(this, gfx, -cam)
        }
        if (duo) drawDuo(gfx, -cam)
        else if (state != State.DOOR || hero.visible) hero.draw(gfx, -cam, state == State.DYING, time)
        for (p in particles) p.draw(this, gfx, -cam)
    }

    /** Remembers where the leader has been, so the partner can follow a few steps behind. */
    private fun recordTrail() {
        trailI = (trailI + 1) % trailN
        trailX[trailI] = hero.x
        trailB[trailI] = hero.bottom
        trailF[trailI] = hero.facing
        trailAir[trailI] = !hero.onGround
        trailWalk = abs(hero.vx) > 5f
    }

    private fun drawDuo(gfx: Gfx, ox: Float) {
        val h = hero
        if (!h.visible || (state == State.DOOR && stateTime > 0.4f)) return
        val dead = state == State.DYING
        // The partner tags along behind (unless knocked out).
        if (partnerUp && !dead) {
            val i = (trailI + 1) % trailN // oldest sample
            val f = trailF[i]
            val px = trailX[i] - f * 6f
            Duo.draw(gfx, 1 - activeChar, px - 2 + ox, trailB[i] - 24f, f, time + 0.3f, trailWalk, trailAir[i], false, false)
        }
        if (h.invuln > 0 && ((h.invuln * 20).toInt() % 2 == 0)) return
        val sx = h.cx - 8 + ox
        val sy = h.bottom - 24f
        if (h.starTime > 0) {
            val glow = listOf(0xFFFFE14D, 0xFFFF6FB5, 0xFF6FD3FF, 0xFF7ED957)[(time * 10).toInt() % 4].toInt()
            gfx.oval(sx - 3, sy - 3, 22f, 30f, argb(110, glow))
        }
        Duo.draw(
            gfx, activeChar, sx, sy, h.facing, time,
            walking = abs(h.vx) > 5f, inAir = !h.onGround, firing = h.throwAnim > 0, hovering = hovering, dead = dead,
        )
        if (h.flash > 0) gfx.oval(sx - 2, sy - 2, 20f, 28f, argb((h.flash * 300).toInt().coerceIn(0, 200), 0xFFF3A0))
    }

    private fun renderHud(gfx: Gfx) {
        val white = 0xFFFFFFFF.toInt()
        if (duo) {
            Duo.head(gfx, activeChar, 14f, 4f, false)
            Duo.head(gfx, 1 - activeChar, 30f, 4f, !partnerUp)
            gfx.shadowText(Duo.names[activeChar], 46f, 13f, 9f, 0xFFFFD21F.toInt())
        } else gfx.shadowText("ROCCO", 14f, 13f, 9f, white)
        gfx.shadowText(score.toString().padStart(6, '0'), 14f, 25f, 9f, white)
        val cx = viewW * 0.30f
        gfx.sprite(Sprites.coin, cx - 4, 10f, w = 12f, h = 12f)
        gfx.shadowText("x" + coins.toString().padStart(2, '0'), cx + 8, 20f, 9f, white)
        val wx = viewW * 0.52f
        gfx.shadowText(if (duo) "LEVEL" else "WORLD", wx, 13f, 9f, white, 1)
        gfx.shadowText(level.def.label, wx, 25f, 9f, white, 1)
        val lx = viewW * 0.72f
        if (duo) Duo.head(gfx, Duo.BOLT, lx - 6, 9f, false)
        else gfx.sprite(Sprites.smallStand, lx - 6, 8f, w = 12f, h = 12f)
        gfx.shadowText("x$lives", lx + 8, 20f, 9f, white)

        val krag = entities.firstOrNull { it is Krag } as Krag?
        if (krag != null && krag.active && !krag.dying && !bossDefeated) {
            val bw = 120f
            val bx = viewW / 2 - bw / 2
            gfx.shadowText("KING KRAG", viewW / 2, 40f, 8f, 0xFFFFB0A0.toInt(), 1)
            gfx.rect(bx - 1, 43f, bw + 2, 7f, 0xFF000000.toInt())
            gfx.rect(bx, 44f, bw * krag.hp / krag.maxHp, 5f, 0xFFE53A1E.toInt())
        }
    }

    private fun renderTitle(gfx: Gfx) {
        if (level.def !== Levels.all[0]) level = Level(Levels.all[0])
        camX = 0f
        renderBackground(gfx, time * 20f)
        renderTiles(gfx, 0f, firstRow = 13)
        val cx = viewW / 2
        gfx.rect(cx - 150, 34f, 300f, 74f, 0xCC3A1A08.toInt())
        gfx.rect(cx - 147, 37f, 294f, 68f, 0xCCC84C0C.toInt())
        gfx.shadowText("ROCCO'S QUEST", cx, 72f, 28f, 0xFFFFD21F.toInt(), 1)
        gfx.shadowText("and the Blaze Blossom", cx, 96f, 11f, 0xFFFFFFFF.toInt(), 1)

        // Cast of characters standing on the ground.
        val ground = 13 * TILE.toFloat()
        val bob = if ((time * 3).toInt() % 2 == 0) 0f else 1f
        gfx.sprite(Sprites.fireStand, cx - 120, ground - 24 - bob)
        gfx.sprite(Sprites.blossom1, cx - 92, ground - 16)
        titleKrag.draw(this, gfx, cx - 18 - titleKrag.x)
        gfx.sprite(Sprites.princess, cx + 100, ground - 24, flipX = true)
        gfx.text("♥", cx + 108, ground - 30 - (time * 10) % 10, 10f, 0xFFFF6FB5.toInt(), 1)

        gfx.shadowText("Save Princess Rosalie from King Krag!", cx, 130f, 10f, 0xFFFFFFFF.toInt(), 1)
        // Save slots, Nova & Bolt's 100 levels, and Wonder World once unlocked
        val n = titleButtons()
        val bw = titleButtonW()
        val x0 = titleButtonsX()
        for (i in 0 until n) {
            val bx = x0 + i * bw
            if (i == 3) {
                gfx.rect(bx + 3, 134f, bw - 6, 30f, 0xDD10183A.toInt())
                gfx.rect(bx + 5, 136f, bw - 10, 26f, 0xDD2A4FBF.toInt())
                gfx.shadowText("NOVA & BOLT", bx + bw / 2, 146f, 8f, 0xFFFFD21F.toInt(), 1)
                val dl = duoSavedLevel()
                gfx.shadowText(if (dl < 0) "100 LEVELS" else "LEVEL ${dl + 1}", bx + bw / 2, 158f, 8f, 0xFFFFFFFF.toInt(), 1)
                continue
            }
            if (i == 4) {
                gfx.rect(bx + 3, 134f, bw - 6, 30f, argb(220, rainbow(time)))
                gfx.shadowText("\u2605 WONDER", bx + bw / 2, 146f, 9f, 0xFFFFFFFF.toInt(), 1)
                gfx.shadowText("WORLD", bx + bw / 2, 158f, 9f, 0xFFFFFFFF.toInt(), 1)
                continue
            }
            gfx.rect(bx + 3, 134f, bw - 6, 30f, 0xDD3A1A08.toInt())
            gfx.rect(bx + 5, 136f, bw - 10, 26f, 0xDDC84C0C.toInt())
            gfx.shadowText("SLOT ${i + 1}", bx + bw / 2, 146f, 9f, 0xFFFFD21F.toInt(), 1)
            val lv = slotLevel(i + 1)
            val label = if (lv < 0) "NEW GAME" else "WORLD ${Levels.all[lv.coerceAtMost(Levels.all.size - 1)].label}"
            gfx.shadowText(label, bx + bw / 2, 158f, 8f, 0xFFFFFFFF.toInt(), 1)
        }
        if (bestScore > 0) gfx.shadowText("BEST ${bestScore.toString().padStart(6, '0')}", cx, 174f, 8f, 0xFFFFD21F.toInt(), 1)
        gfx.shadowText("Left side: move (double-tap to run)   Right side: JUMP / FIRE", cx, 222f, 7f, 0xFFFFFFFF.toInt(), 1)
        gfx.shadowText("Swipe down: crouch, or butt slam in mid-air", cx, 233f, 7f, 0xFFFFFFFF.toInt(), 1)
    }

    private val titleKrag = Krag(0f, 13f * TILE).also { it.onGround = true }

    private fun titleButtons() = if (wonderUnlocked) 5 else 4
    private fun titleButtonW() = min(86f, (viewW - 12f) / titleButtons())
    private fun titleButtonsX() = viewW / 2 - titleButtons() * titleButtonW() / 2

    private fun renderIntro(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF000000.toInt())
        renderHud(gfx)
        val cx = viewW / 2
        if (duo) {
            gfx.text("LEVEL ${level.def.label} / ${DuoLevels.COUNT}", cx, 96f, 16f, 0xFFFFFFFF.toInt(), 1)
            gfx.text("NOVA & BOLT TEAM UP!", cx, 70f, 11f, 0xFF6FD3FF.toInt(), 1)
            gfx.text(level.def.name, cx, 116f, 11f, 0xFFFFD21F.toInt(), 1)
            Duo.draw(gfx, activeChar, cx - 40, 126f, 1, time, false, false, false, false)
            if (partnerUp) Duo.draw(gfx, 1 - activeChar, cx - 60, 126f, 1, time, false, false, false, false)
            gfx.text("x  $lives", cx - 8, 146f, 12f, 0xFFFFFFFF.toInt())
            if (level.def.rows.any { 'J' in it }) gfx.text("Watch the skies... Krag Jr. is coming!", cx, 196f, 9f, 0xFFFFD93D.toInt(), 1)
            if (level.def.rows.any { 'K' in it }) gfx.text("King Krag awaits! Laser him, lasso him, or grab the axe!", cx, 180f, 9f, 0xFFFF8A8A.toInt(), 1)
            gfx.text("SWAP switches heroes  -  Nova hovers, Bolt double-jumps", cx, 214f, 8f, 0xFFDDDDDD.toInt(), 1)
            return
        }
        gfx.text("WORLD ${level.def.label}", cx, 96f, 16f, 0xFFFFFFFF.toInt(), 1)
        if (level.def.world == Levels.BONUS_WORLD) {
            gfx.text("BONUS: WONDER WORLD", cx, 70f, 11f, argb(255, rainbow(time)), 1)
        }
        gfx.text(level.def.name, cx, 116f, 11f, 0xFFFFD21F.toInt(), 1)
        val s = when (hero.power) {
            Power.FIRE -> Sprites.fireStand
            Power.ICE -> Sprites.iceStand
            Power.BOOM -> Sprites.boomStand
            Power.SHELL -> Sprites.shellStand
            Power.CANNON -> Sprites.cannonStand
            Power.BIG -> Sprites.bigStand
            else -> Sprites.smallStand
        }
        gfx.sprite(s, cx - 28, 150f - s.h)
        gfx.text("x  $lives", cx + 4, 146f, 12f, 0xFFFFFFFF.toInt())
        if (level.def.rows.any { 'J' in it }) {
            gfx.text("Watch the skies... Krag Jr. is coming!", cx, 196f, 9f, 0xFFFFD93D.toInt(), 1)
        }
        if (level.def.rows.any { 'K' in it }) {
            gfx.text("King Krag awaits... Use the Blaze Blossom's fire!", cx, 180f, 9f, 0xFFFF8A8A.toInt(), 1)
        }
    }

    private fun renderGameOver(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xCC000000.toInt())
        gfx.shadowText("GAME OVER", viewW / 2, 110f, 22f, 0xFFFFFFFF.toInt(), 1)
        gfx.shadowText("Score: $score", viewW / 2, 134f, 11f, 0xFFFFD21F.toInt(), 1)
        if (stateTime > 2f) {
            gfx.shadowText("Tap to continue from WORLD ${level.def.worldLabel}-1", viewW / 2, 160f, 10f, 0xFFFFFFFF.toInt(), 1)
        }
    }

    private fun renderWorldClear(gfx: Gfx) {
        gfx.rect(0f, 54f, viewW, 104f, 0xAA000000.toInt())
        gfx.sprite(Sprites.pip, viewW / 2 - 8, 60f)
        gfx.shadowText("THANK YOU, ROCCO!", viewW / 2, 94f, 16f, 0xFFFFD93D.toInt(), 1)
        gfx.shadowText("But Princess Rosalie isn't here...", viewW / 2, 112f, 10f, 0xFFFFFFFF.toInt(), 1)
        val where = if (level.def.world == 1) "Krag's minions took her to KRAG'S VOLCANO!"
        else "Krag fled with her to his LAST STAND!"
        gfx.shadowText(where, viewW / 2, 128f, 10f, 0xFFFFB8DC.toInt(), 1)
        if (stateTime > 2f) {
            gfx.shadowText("Tap to continue to WORLD ${level.def.world + 1}", viewW / 2, 148f, 9f, 0xFFFFFFFF.toInt(), 1)
        }
    }

    private fun renderDonut(gfx: Gfx) {
        val t = stateTime
        val cx = viewW / 2
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF2A1438.toInt())
        gfx.rect(0f, 170f, viewW, 70f, 0xFF4A2A58.toInt())
        // Rocco, big and happy
        val s = when (hero.power) {
            Power.SMALL, Power.MINI -> Sprites.smallStand
            else -> Sprites.bigStand
        }
        gfx.sprite(s, cx - 24, 170f - s.h * 2f, w = s.w * 2f, h = s.h * 2f)
        // The donut floats up to his mouth and gets eaten, one bite at a time.
        val bites = when {
            t < 0.8f -> 0
            t < 1.4f -> 1
            t < 2.0f -> 2
            else -> 3
        }
        if (bites < 3) {
            val dy = if (t < 0.6f) (0.6f - t) * 80f else 0f
            val dx = cx + 10
            val dyy = 170f - s.h * 2f + 14 + dy
            gfx.oval(dx, dyy, 26f, 20f, 0xFFD89A4A.toInt())
            gfx.oval(dx + 2, dyy + 1, 22f, 15f, 0xFFFF7FC8.toInt())
            gfx.oval(dx + 9, dyy + 6, 8f, 6f, 0xFF2A1438.toInt())
            for (k in 0 until 6) {
                gfx.rect(dx + 4 + k * 3.3f, dyy + 3 + (k % 2) * 7f, 2f, 1f, rainbow(k / 6f) or 0xFF000000.toInt())
            }
            for (b in 0 until bites) gfx.oval(dx - 6 + b * 4f, dyy - 2 + b * 4f, 12f, 12f, 0xFF2A1438.toInt())
        }
        // Crumbs
        if (t in 0.8f..2.6f) for (k in 0 until 5) {
            gfx.rect(cx + 8 + k * 3f, 170f - s.h * 2f + 30 + ((t * 60 + k * 7) % 40), 2f, 2f, 0xFFD89A4A.toInt())
        }
        if (t > 2.4f) {
            val bx = cx + 30
            val by = 70f
            gfx.rect(bx - 2, by - 22, 124f, 26f, 0xFF101010.toInt())
            gfx.rect(bx, by - 20, 120f, 22f, 0xFFFFFFFF.toInt())
            gfx.poly(floatArrayOf(bx + 4, bx + 16, bx - 10), floatArrayOf(by + 2, by + 2, by + 14), 0xFFFFFFFF.toInt())
            gfx.text("That's-a great!", bx + 60, by - 5, 11f, 0xFFE52521.toInt(), 1)
        }
        gfx.shadowText("Snack break!", cx, 30f, 12f, 0xFFFFB8DC.toInt(), 1)
        if (t > 3f) gfx.shadowText("Tap to continue", cx, 228f, 8f, 0xFFFFFFFF.toInt(), 1)
    }

    private fun renderAllClear(gfx: Gfx) {
        gfx.rect(0f, 54f, viewW, 104f, 0xAA000000.toInt())
        if (duo) {
            gfx.shadowText("ALL 100 LEVELS CLEARED!", viewW / 2, 80f, 18f, argb(255, rainbow(time)), 1)
            gfx.shadowText("Nova & Bolt did it together!", viewW / 2, 98f, 10f, 0xFFFFFFFF.toInt(), 1)
            Duo.draw(gfx, Duo.NOVA, viewW / 2 - 20, 104f, 1, time, false, (time * 2).toInt() % 2 == 0, false, true)
            Duo.draw(gfx, Duo.BOLT, viewW / 2 + 4, 104f, -1, time, false, (time * 2).toInt() % 2 == 1, true, false)
            gfx.shadowText("Final score: $score   Best: $bestScore", viewW / 2, 142f, 10f, 0xFFFFD21F.toInt(), 1)
            if (stateTime > 3f) gfx.shadowText("Tap to return to the title", viewW / 2, 154f, 8f, 0xFFFFFFFF.toInt(), 1)
            return
        }
        gfx.shadowText("WONDER WORLD CLEARED!", viewW / 2, 86f, 18f, argb(255, rainbow(time)), 1)
        gfx.shadowText("Rocco is a true superstar!", viewW / 2, 106f, 11f, 0xFFFFFFFF.toInt(), 1)
        gfx.shadowText("Final score: $score   Best: $bestScore", viewW / 2, 126f, 10f, 0xFFFFD21F.toInt(), 1)
        if (stateTime > 3f) gfx.shadowText("Tap to return to the title", viewW / 2, 146f, 9f, 0xFFFFFFFF.toInt(), 1)
    }

    private fun renderVictory(gfx: Gfx) {
        gfx.rect(0f, 54f, viewW, 100f, 0xAA000000.toInt())
        for (i in 0 until 12) {
            val t = time * 0.6f + i * 0.37f
            val x = (i * 97f + sin(t * 3) * 10f) % viewW
            val y = VIEW_H - ((t * 40f + i * 23f) % VIEW_H)
            gfx.text("♥", x, y, 12f, argb(180, 0xFF6FB5), 1)
        }
        gfx.shadowText("THANK YOU, ROCCO!", viewW / 2, 84f, 18f, 0xFFFF6FB5.toInt(), 1)
        gfx.shadowText("You saved Princess Rosalie!", viewW / 2, 104f, 11f, 0xFFFFFFFF.toInt(), 1)
        gfx.shadowText("Final score: $score", viewW / 2, 124f, 11f, 0xFFFFD21F.toInt(), 1)
        if (stateTime > 3f) {
            gfx.shadowText("WONDER WORLD unlocked! Tap for the bonus levels", viewW / 2, 144f, 9f, argb(255, rainbow(time)), 1)
        }
    }
}
