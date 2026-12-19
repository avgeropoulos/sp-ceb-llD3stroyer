package com.herculesapollo.walk3d

import com.herculesapollo.walk.Kind
import com.herculesapollo.walk.PauseMenu
import com.herculesapollo.walk.SaveSlots
import com.herculesapollo.walk.WalkAudio
import com.herculesapollo.walk.WalkSound
import com.herculesapollo.walk.WalkTune
import com.roccoquest.game.Storage
import kotlin.concurrent.Volatile
import kotlin.math.abs
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.exp
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.math.sqrt

const val VIEW_H = 240f

/** Controls written by the platform layer, read by the game loop. */
class Input3D {
    /** The virtual stick: x is right, y is forward (away from the camera), each -1..1. */
    @Volatile var stickX = 0f
    @Volatile var stickY = 0f
    /** Sideways drag (virtual pixels) across the look area since the game last read it. */
    @Volatile var lookDelta = 0f
    /** A finger is on the look area. */
    @Volatile var looking = false
    /** A quick tap on the look area: swing the camera round behind the dog. */
    @Volatile var recenter = false
    @Volatile var keyLeft = false
    @Volatile var keyRight = false
    @Volatile var keyUp = false
    @Volatile var keyDown = false
    @Volatile var jump = false
    /** Hercules dashes, Apollo barks. */
    @Volatile var action = false
    @Volatile var pause = false
    @Volatile var musicToggle = false
    /** Set on any new touch / key press; consumed by menus. */
    @Volatile var tap = false
    /** Where the last tap was (virtual pixels), for menu buttons; -1 for a key press. */
    @Volatile var tapX = -1f
    @Volatile var tapY = -1f
    /** The phone's Back button: pauses (or resumes) the game, or leaves for the title screen. */
    @Volatile var back = false
}

/** The dog you play. ([x], [y], [z]) is its feet; [yaw] is the way it faces (0 = +z). */
class Dog3(val herc: Boolean) {
    var x = 0f
    var y = 0f
    var z = 0f
    var vx = 0f
    var vy = 0f
    var vz = 0f
    var yaw = 0f
    var onGround = true
    var coyote = 0f
    var jumpBuffer = 0f
    var jumpHeld = false
    var stinkT = 0f
    /** Seconds left soaked from a sprinkler: a wet dog is a slower dog. */
    var wetT = 0f
    var hurtT = 0f
    var dashT = 0f
    var barkT = 0f
    var cooldown = 0f
    /** Distance run, for the leg animation. */
    var stride = 0f
    /** Seconds of zoomies left: after grabbing a tennis ball, the dog tears around at top speed. */
    var zoomT = 0f

    /** Both doodles are about the same size. */
    val radius = 0.38f
    val height = 0.85f
    /** Hercules is fast; Apollo jumps high (up into the trees). */
    val maxSpeed = if (herc) 8f else 5.5f
    val jumpV = if (herc) 6.4f else 8.5f
    val name = if (herc) "Hercules" else "Apollo"
    val actionLabel = if (herc) "DASH" else "BARK"
    val speed get() = hypot(vx, vz)
}

class Bike3(var s: Float) {
    var x = 0f
    var z = 0f
    var yaw = 0f
    var bellT = 0f
    var t = 0f
}

class Treat3(val x: Float, val y: Float, val z: Float) {
    var taken = false
}

/** A dirt mound with a bone buried under it. [t] counts up from when it's dug, for the flying dirt. */
class Dig3(val x: Float, val z: Float) {
    var dug = false
    var t = 0f
}

/** A snowman. Run into it and it falls apart; [t] counts up from then, for the flying snow. */
class Snowman3(val x: Float, val z: Float) {
    var down = false
    var t = 0f
}

/** A tennis ball lying about. Once grabbed it's gone for a while, then another turns up. */
class Ball3(val x: Float, val z: Float) {
    var awayT = 0f
    val here get() = awayT <= 0f
}

class Popup3(val text: String, val x: Float, val y: Float, val z: Float, val color: Int, val size: Float) {
    var t = 0f
}

/**
 * Hercules & Apollo 3D: run around seven open 3D levels as one of the dogs, chasing
 * critters, then head home. The camera follows from behind; the controls are snappy.
 */
class Game3D(
    val input: Input3D,
    private val audio: WalkAudio = WalkAudio {},
    private val storage: Storage = Storage.Memory(),
) {
    enum class State { TITLE, INTRO, PLAYING, HOME, RESULTS, OUCH, ALL_DONE }

    var state = State.TITLE
        private set
    var stateTime = 0f
        private set
    var viewW = 427f

    var dog = Dog3(true)
        private set
    /** The other dog, who comes along, trots beside you and helps chase. */
    var buddy = Dog3(false)
        private set
    var buddyTarget: Critter3? = null
        private set
    /** Whether the buddy comes along (tests leave it at home to check one dog on its own). */
    var buddyAlong = true
    private var buddyChaseT = 0f
    private var buddyThinkT = 0f
    private var buddyStuckT = 0f
    private var buddyBarkT = 0f
    private var lastPlayerCatch = -10f
    private var lastBuddyCatch = -10f
    var teamChases = 0
        private set

    /** The squeaky toy hidden on each level: bring it home for a bonus. */
    var toyX = 0f
        private set
    var toyY = 0f
        private set
    var toyZ = 0f
        private set
    var toyCarried = false
        private set
    /** Brought home on this level (for the results screen). */
    var toyHome = false
        private set
    var levelIndex = 0
        private set
    var level = Level(Levels.all[0])
        private set
    val critters = ArrayList<Critter3>()
    val bikes = ArrayList<Bike3>()
    val treats = ArrayList<Treat3>()
    val popups = ArrayList<Popup3>()
    val digs = ArrayList<Dig3>()
    val balls = ArrayList<Ball3>()
    val snowmen = ArrayList<Snowman3>()
    /** Bones dug up on this level. */
    var dugUp = 0
        private set

    var camYaw = 0f
    /** How fast the camera is swinging round (radians a second); it eases in and out. */
    var camYawVel = 0f
        private set
    /** After you look around yourself, the camera waits a moment before following again. */
    private var lookHold = 0f
    /** Counts down while the camera swings round behind the dog after a tap. */
    private var recenterT = 0f
    /** How far behind the dog the camera sits right now (closer when a house is in the way). */
    private var camDist = CAM_DIST
    /** The stick as last read: x is right, y is forward (away from the camera). */
    private var stickNowX = 0f
    private var stickNowY = 0f
    /** The ground height the camera follows: it ignores jumps, so it doesn't bob up and down. */
    private var camFloor = 0f
    /** The height the camera looks at, just above the dog. */
    var lookY = 0.8f
        private set
    var camX = 0f
    var camY = 3f
    var camZ = 0f
    /**
     * The point the camera looks at: it trails the dog a little, so the camera glides after
     * it instead of being bolted on. The camera always looks along [camYaw] at this point,
     * so the stick and the screen agree even while it moves.
     */
    var lookX = 0f
        private set
    var lookZ = 0f
        private set

    var score = 0
    private var levelStartScore = 0
    var hearts = 3
    var chased = 0
        private set
    var treatsGot = 0
        private set
    var bonus = 0
        private set
    var best = storage.load("best3d")
        private set
    /** Seconds spent on this level so far. */
    var levelTime = 0f
        private set
    /** Seconds since the game started, for animations. */
    var clock = 0f
        private set
    var paused = false
        private set
    var musicOn = storage.load("musicOff3d") == 0
        private set
    var tip: String? = null
        private set
    private var tipT = 0f
    private val tipsShown = HashSet<String>()
    private var combo = 0
    private var lastCatch = -10f
    private var nagT = 0f

    private var prevJump = false
    private var prevAction = false
    private var prevPause = false
    private var prevMusic = false

    val frame = Frame()
    /** This level's ground and its baked scenery. */
    var terrain = Mesh(FloatArray(0), ground = true)
        private set
    var decals = Mesh(FloatArray(0), decal = true)
        private set
    var scenery = Mesh(FloatArray(0))
        private set
    private var builtFor = -1

    /** Three save slots, each remembering both dogs' levels and scores. */
    val slots = SaveSlots(storage, prefix = "3d")

    init {
        // Progress saved before there were slots goes into slot 1.
        slots.migrate("level3dHerc", "herc")
        slots.migrate("level3dApollo", "apollo")
        loadLevel(0)
        applyMusic()
    }

    private fun mode(herc: Boolean) = if (herc) "herc" else "apollo"

    fun savedLevel(herc: Boolean) = slots.walk(mode(herc)).coerceIn(0, Levels.all.lastIndex)

    /** The furthest level opened up in this save slot: every level up to it can be picked on the title screen. */
    val unlocked get() = maxOf(slots.top(), savedLevel(true), savedLevel(false)).coerceIn(0, Levels.all.lastIndex)

    /** The level picked on the title screen to play next, or -1 to carry on where each dog left off. */
    var pickLevel = -1
        private set

    private fun setState(s: State) {
        state = s
        stateTime = 0f
    }

    /** Each dog has its own daytime stroll tune; the night level keeps the night tune. */
    private fun applyMusic() = audio.music(
        when {
            !musicOn -> WalkTune.NONE
            state == State.TITLE -> WalkTune.DAY
            level.def.look.tune == WalkTune.DAY -> if (dog.herc) WalkTune.HERC else WalkTune.APOLLO
            else -> level.def.look.tune
        },
    )

    private fun loadLevel(i: Int) {
        levelIndex = i
        level = Level(Levels.all[i])
        if (builtFor != i) {
            builtFor = i
            terrain = Terrain.build(level)
            decals = Terrain.buildDecals(level)
            scenery = Models.buildScenery(level)
        }
        critters.clear()
        level.spawns.mapTo(critters) { Critter3(it) }
        treats.clear()
        level.treats.mapTo(treats) { Treat3(it[0], it[1], it[2]) }
        digs.clear()
        level.digs.mapTo(digs) { Dig3(it[0], it[1]) }
        balls.clear()
        level.balls.mapTo(balls) { Ball3(it[0], it[1]) }
        dugUp = 0
        snowmen.clear()
        level.snowmen.mapTo(snowmen) { Snowman3(it[0], it[1]) }
        bikes.clear()
        val loopLen = loopLength()
        for (b in 0 until level.bikes) bikes += Bike3(loopLen * b / level.bikes).also { placeBike(it) }
        with(dog) {
            x = level.startX; z = level.startZ; y = 0f; yaw = level.startYaw
            vx = 0f; vy = 0f; vz = 0f; onGround = true
            stinkT = 0f; hurtT = 0f; dashT = 0f; barkT = 0f; cooldown = 0f; jumpBuffer = 0f; zoomT = 0f; wetT = 0f
        }
        with(buddy) {
            // Starts beside you.
            x = level.startX + cos(level.startYaw) * 1.4f; z = level.startZ - sin(level.startYaw) * 1.4f
            y = 0f; yaw = level.startYaw; vx = 0f; vy = 0f; vz = 0f; onGround = true
            stinkT = 0f; hurtT = 0f; dashT = 0f; barkT = 0f
        }
        buddyTarget = null
        buddyThinkT = 1f
        lastPlayerCatch = -10f
        lastBuddyCatch = -10f
        toyX = level.toyX; toyY = level.toyY; toyZ = level.toyZ
        toyCarried = false
        toyHome = false
        camYaw = dog.yaw
        camYawVel = 0f
        lookHold = 0f
        recenterT = 0f
        camDist = CAM_DIST
        lookX = dog.x
        lookZ = dog.z
        camX = dog.x - sin(camYaw) * CAM_DIST
        camZ = dog.z - cos(camYaw) * CAM_DIST
        camY = CAM_HEIGHT
        camFloor = 0f
        lookY = 0.8f
        stickNowX = 0f
        stickNowY = 0f
        popups.clear()
        tip = null
    }

    fun startLevel(i: Int) {
        loadLevel(i)
        hearts = 3
        chased = 0
        treatsGot = 0
        bonus = 0
        combo = 0
        teamChases = 0
        levelTime = 0f
        levelStartScore = score
        slots.save(mode(dog.herc), i, score)
        slots.unlock(i)
        applyMusic()
        setState(State.INTRO)
    }

    fun choose(herc: Boolean) {
        dog = Dog3(herc)
        buddy = Dog3(!herc)
        // Carry on where this dog left off, or start afresh on a level picked from the title screen.
        val saved = savedLevel(herc)
        val start = if (pickLevel in 0..unlocked) pickLevel else saved
        score = if (start == saved) slots.score(mode(herc)) else 0
        pickLevel = -1
        audio.say(if (herc) "Go, Hercules!" else "Go, Apollo!")
        startLevel(start)
    }

    fun update(dt: Float) {
        val tap = input.tap
        input.tap = false
        val backP = input.back
        input.back = false
        // Read the look drag every frame, so drags on menus or while paused don't pile up.
        val look = input.lookDelta
        input.lookDelta = 0f
        val recenterP = input.recenter
        input.recenter = false
        val jumpP = input.jump && !prevJump
        val actionP = input.action && !prevAction
        val pauseP = input.pause && !prevPause
        val musicP = input.musicToggle && !prevMusic
        prevJump = input.jump; prevAction = input.action; prevPause = input.pause; prevMusic = input.musicToggle

        if (musicP) {
            musicOn = !musicOn
            storage.save("musicOff3d", if (musicOn) 0 else 1)
            applyMusic()
        }
        if (backP) { back(); return }
        if (state == State.PLAYING && pauseP) { paused = !paused; return }
        if (paused) {
            if (tap && !input.pause && !input.musicToggle) {
                paused = false
                when (PauseMenu.hit(input.tapX, input.tapY, viewW, canSwitch = true)) {
                    PauseMenu.Action.QUIT -> saveAndQuit()
                    PauseMenu.Action.SWITCH -> switchDog()
                    else -> {}
                }
            }
            return
        }
        val menuTap = tap && !input.pause && !input.musicToggle
        stateTime += dt
        clock += dt
        when (state) {
            State.TITLE -> {
                camYaw += dt * 0.25f
                if (menuTap && stateTime > 0.4f) titleTap(input.tapX, input.tapY)
            }
            State.INTRO -> {
                followCamera(dt)
                if (stateTime > 2f) {
                    setState(State.PLAYING)
                    if (levelIndex == 0) showTip("Drag on the left to run. Hold JUMP to jump higher!")
                    if (level.def.look == Look.BEACH) showTip("Beach umbrellas are bouncy!")
                    if (level.def.look == Look.SNOW) showTip("The pond is frozen: it's slippery! Knock over the snowmen.")
                }
            }
            State.PLAYING -> play(dt, jumpP, actionP, look, recenterP)
            State.HOME -> {
                dog.vx = 0f; dog.vz = 0f
                dog.yaw = turnToward(dog.yaw, 0f, dt * 6f)
                // The buddy comes and sits beside you.
                val k = min(1f, dt * 3f)
                buddy.x += (dog.x + 1.3f - buddy.x) * k
                buddy.z += (dog.z - buddy.z) * k
                buddy.y += (dog.y - buddy.y) * k
                buddy.vx = 0f; buddy.vz = 0f
                buddy.yaw = turnToward(buddy.yaw, 0f, dt * 6f)
                camYaw = turnToward(camYaw, Math.PI.toFloat(), dt * 2f)
                followCamera(dt)
                updatePopups(dt)
                if (stateTime > 2.5f) finishLevel()
            }
            State.RESULTS -> if (menuTap && stateTime > 1.5f) {
                if (levelIndex == Levels.all.lastIndex) {
                    slots.clear(mode(dog.herc))
                    audio.music(WalkTune.NONE)
                    setState(State.ALL_DONE)
                    audio.say("All done! Good dog, ${dog.name}!")
                } else {
                    startLevel(levelIndex + 1)
                }
            }
            State.OUCH -> if (menuTap && stateTime > 1.5f) {
                score = levelStartScore
                startLevel(levelIndex)
            }
            State.ALL_DONE -> if (menuTap && stateTime > 3f) {
                loadLevel(0)
                applyMusic()
                setState(State.TITLE)
            }
        }
    }

    /** The title screen: save-slot tabs, then a button for each dog. A key press picks Hercules. */
    private fun titleTap(x: Float, y: Float) {
        if (x >= 0f && y >= Controls3D.SLOT_TOP && y <= Controls3D.SLOT_TOP + Controls3D.SLOT_H) {
            Controls3D.slotAt(x, viewW)?.let { slots.current = it }
            pickLevel = -1
            loadLevel(0)
            return
        }
        // The row of levels: tap one you've opened up to play it (tap it again to un-pick it).
        if (x >= 0f && y >= Controls3D.LEVEL_TOP - 3f && y <= Controls3D.LEVEL_TOP + Controls3D.LEVEL_H + 6f) {
            val i = Controls3D.levelAt(x, viewW) ?: return
            if (i > unlocked) return
            pickLevel = if (pickLevel == i) -1 else i
            // Show the picked level behind the title.
            loadLevel(if (pickLevel >= 0) pickLevel else 0)
            return
        }
        if (x < 0f) choose(herc = true) else if (y >= Controls3D.CARD_TOP - 8f) choose(herc = x < viewW / 2)
    }

    /** True on the title screen, where the phone's Back button leaves the app. */
    val atTitle get() = state == State.TITLE

    /** The phone's Back button: pause or resume during play; anywhere else, back to the title. */
    private fun back() {
        when {
            paused -> paused = false
            state == State.PLAYING -> paused = true
            // Finished levels are already saved (as the next level), so don't save over them.
            state == State.RESULTS || state == State.ALL_DONE -> toTitle()
            state != State.TITLE -> saveAndQuit()
        }
    }

    /** SAVE & QUIT from the pause screen: keep this level (as it was when it started) and go back to the title. */
    private fun saveAndQuit() {
        save()
        toTitle()
    }

    /** SWITCH DOG from the pause screen: save this dog's game and carry on as the other dog. */
    private fun switchDog() {
        save()
        choose(herc = !dog.herc)
    }

    private fun save() {
        slots.save(mode(dog.herc), levelIndex, levelStartScore)
        best = max(best, score).also { storage.save("best3d", it) }
    }

    private fun toTitle() {
        pickLevel = -1
        loadLevel(0)
        setState(State.TITLE)
        applyMusic()
    }

    // ------------------------------------------------------------------ Playing

    private fun play(dt: Float, jumpP: Boolean, actionP: Boolean, look: Float, recenterP: Boolean) {
        levelTime += dt
        if (tipT > 0f) { tipT -= dt; if (tipT <= 0f) tip = null }
        if (levelIndex == 0 && stateTime > 4.5f) {
            showTip(if (dog.herc) "Tap DASH to pounce!" else "Tap BARK to freeze critters in their tracks!")
        }
        if (levelIndex == 0 && stateTime > 10f) showTip(LOOK_TIP)
        if (levelIndex == 0 && stateTime > 16f) showTip("${buddy.name} came along too, and helps you chase!")
        // Dragging on the right of the screen turns the camera, and it holds still for a
        // moment afterwards rather than fight your thumb. A tap there swings it round
        // behind the dog.
        if (look != 0f) {
            camYaw = wrapAngle(camYaw - look * LOOK_SPEED)
            camYawVel = 0f
            recenterT = 0f
        }
        if (input.looking || look != 0f) lookHold = LOOK_HOLD else lookHold -= dt
        if (recenterP) recenterT = RECENTER_TIME
        moveDog(dt, jumpP, actionP)
        if (buddyAlong) updateBuddy(dt) else { buddy.x = 999f; buddy.z = 999f }
        followCamera(dt)
        for (c in critters) {
            // Critters run from whichever dog is nearer.
            val near = if (hypot(buddy.x - c.x, buddy.z - c.z) < hypot(dog.x - c.x, dog.z - c.z)) buddy else dog
            CritterBrain.update(c, dt, near.x, near.z, level, audio)
            maybeTip(c)
        }
        checkCatches()
        checkToy()
        checkDigs(dt)
        checkBalls(dt)
        checkSnowmen(dt)
        checkSprinklers()
        updateBikes(dt)
        if (state != State.PLAYING) return
        collectTreats()
        updatePopups(dt)
        checkHome(dt)
    }

    /** Moves the dog from the stick. */
    private fun moveDog(dt: Float, jumpP: Boolean, actionP: Boolean) {
        val d = dog
        if (d.cooldown > 0f) d.cooldown -= dt
        if (d.stinkT > 0f) d.stinkT -= dt
        if (d.wetT > 0f) d.wetT -= dt
        if (d.zoomT > 0f) d.zoomT -= dt
        if (d.hurtT > 0f) d.hurtT -= dt
        if (d.barkT > 0f) d.barkT -= dt
        if (actionP && d.cooldown <= 0f) if (d.herc) dash() else bark()

        var sx = input.stickX + (if (input.keyRight) 1f else 0f) - (if (input.keyLeft) 1f else 0f)
        var sy = input.stickY + (if (input.keyUp) 1f else 0f) - (if (input.keyDown) 1f else 0f)
        val sl = hypot(sx, sy)
        if (sl > 1f) { sx /= sl; sy /= sl }
        stickNowX = sx
        stickNowY = sy
        // Stick to world, against the camera as it is right now: the dog goes where your
        // thumb points on the screen.
        val fx = sin(camYaw); val fz = cos(camYaw)
        val wx = fx * sy - fz * sx
        val wz = fz * sy + fx * sx
        val top = d.maxSpeed * (if (d.stinkT > 0f) 0.6f else 1f) * (if (d.wetT > 0f) 0.75f else 1f) *
            (if (d.zoomT > 0f) ZOOM_SPEED else 1f)

        if (d.dashT > 0f) {
            d.dashT -= dt
            d.vx = sin(d.yaw) * DASH_SPEED
            d.vz = cos(d.yaw) * DASH_SPEED
            d.vy = max(d.vy, 0f)
        } else {
            val tx = wx * top
            val tz = wz * top
            val pushing = hypot(wx, wz) > 0.05f
            // On a frozen pond there's hardly any grip: slow to get going, slow to turn or stop.
            val icy = d.onGround && d.y < 0.05f && level.onIce(d.x, d.z)
            // Reversing on the ground is instant.
            if (d.onGround && !icy && pushing && d.vx * tx + d.vz * tz < 0f) { d.vx = 0f; d.vz = 0f }
            val accel = when {
                icy -> if (pushing) ICE_ACCEL else ICE_FRICTION
                pushing -> if (d.onGround) GROUND_ACCEL else AIR_ACCEL
                else -> if (d.onGround) GROUND_FRICTION else AIR_FRICTION
            }
            val dvx = tx - d.vx; val dvz = tz - d.vz
            val dl = hypot(dvx, dvz)
            val step = accel * dt
            if (dl <= step) { d.vx = tx; d.vz = tz } else { d.vx += dvx / dl * step; d.vz += dvz / dl * step }
        }
        if (d.speed > 0.4f) d.yaw = turnToward(d.yaw, atan2(d.vx, d.vz), TURN_RATE * dt)

        d.coyote = if (d.onGround) COYOTE else d.coyote - dt
        d.jumpBuffer = if (jumpP) JUMP_BUFFER else d.jumpBuffer - dt
        if (d.jumpBuffer > 0f && d.coyote > 0f) {
            d.vy = d.jumpV
            d.jumpBuffer = 0f
            d.coyote = 0f
            d.onGround = false
            audio.play(WalkSound.JUMP)
        }
        // Letting go of JUMP on the way up cuts the jump short, for quick little hops.
        if (d.jumpHeld && !input.jump && d.vy > 0f) d.vy *= 0.5f
        d.jumpHeld = input.jump
        if (d.dashT <= 0f) {
            val g = if (d.vy > 0f && d.jumpHeld) HOLD_GRAVITY else GRAVITY
            d.vy = max(d.vy - g * dt, -MAX_FALL)
        }

        if (stepPhysics(d, dt)) {
            audio.play(WalkSound.JUMP)
            popup("BOING!", d.x, d.y + 1.2f, d.z, WHITE, 8f)
        }
    }

    /**
     * Moves [d] by its velocity: blocked by solid things, kept inside the level, landing on
     * things it falls onto. Returns true if it bounced off a beach umbrella.
     */
    private fun stepPhysics(d: Dog3, dt: Float): Boolean {
        d.x += d.vx * dt
        d.z += d.vz * dt
        pushOut(d)
        val lim = level.half - d.radius
        d.x = d.x.coerceIn(-lim, lim)
        d.z = d.z.coerceIn(-lim, lim)

        val prevY = d.y
        d.y += d.vy * dt
        d.onGround = false
        var bounced = false
        if (d.vy <= 0f) {
            for (s in level.solids) {
                if (s.top > 30f) continue
                val r = d.radius * 0.5f
                if (d.x < s.x0 - r || d.x > s.x1 + r || d.z < s.z0 - r || d.z > s.z1 + r) continue
                if (prevY >= s.top - 0.02f && d.y <= s.top) {
                    d.y = s.top
                    if (s.bouncy) {
                        d.vy = BOUNCE_V
                        bounced = true
                    } else {
                        d.vy = 0f
                        d.onGround = true
                    }
                    break
                }
            }
        }
        if (d.y <= 0f) { d.y = 0f; d.vy = 0f; d.onGround = true }
        d.stride += d.speed * dt
        return bounced
    }

    /** Pushes the dog out of any solid it's walked into (unless it's up on top). */
    private fun pushOut(d: Dog3) {
        for (s in level.solids) {
            if (d.y >= s.top - 0.05f) continue
            val x0 = s.x0 - d.radius; val x1 = s.x1 + d.radius
            val z0 = s.z0 - d.radius; val z1 = s.z1 + d.radius
            if (d.x <= x0 || d.x >= x1 || d.z <= z0 || d.z >= z1) continue
            val pl = d.x - x0; val pr = x1 - d.x; val pb = d.z - z0; val pf = z1 - d.z
            val m = min(min(pl, pr), min(pb, pf))
            when (m) {
                pl -> { d.x = x0; d.vx = min(d.vx, 0f) }
                pr -> { d.x = x1; d.vx = max(d.vx, 0f) }
                pb -> { d.z = z0; d.vz = min(d.vz, 0f) }
                else -> { d.z = z1; d.vz = max(d.vz, 0f) }
            }
        }
    }

    private fun bark() {
        val d = dog
        // Longer than the freeze, so critters can't be kept frozen forever.
        d.cooldown = 2f
        d.barkT = 0.45f
        audio.play(WalkSound.ARP_ARP)
        popup("ARP ARP!", d.x, d.y + 1.3f, d.z, WHITE, 10f)
        for (c in critters) {
            if ((c.state == State3.IDLE || c.state == State3.FLEE) && hypot(c.x - d.x, c.z - d.z) < 7f) c.frozenT = 1.6f
        }
    }

    private fun dash() {
        dog.cooldown = 0.7f
        dog.dashT = 0.22f
        audio.play(WalkSound.GAV)
        popup("GAV!", dog.x, dog.y + 1.2f, dog.z, WHITE, 9f)
    }

    // ------------------------------------------------------------------ The buddy

    /**
     * The other dog: trots along beside you, and when a critter it can reach comes near,
     * barks and chases it. It never goes after skunks, and it never strays far from you.
     */
    private fun updateBuddy(dt: Float) {
        val b = buddy
        val d = dog
        if (buddyThinkT > 0f) buddyThinkT -= dt
        if (buddyBarkT > 0f) buddyBarkT -= dt
        val t = buddyTarget
        if (t != null && (!t.catchable || t.hidden || buddyChaseT > 4f || hypot(t.x - d.x, t.z - d.z) > 14f)) {
            buddyTarget = null
            buddyThinkT = 0.8f
        }
        if (buddyTarget == null && buddyThinkT <= 0f) {
            buddyThinkT = 0.4f
            val reach = b.jumpV * b.jumpV / (2f * HOLD_GRAVITY) + b.height - 0.2f
            buddyTarget = critters.filter {
                it.kind != Kind.SKUNK && it.catchable && !it.hidden && it.y < reach &&
                    hypot(it.x - b.x, it.z - b.z) < 7f && hypot(it.x - d.x, it.z - d.z) < 12f
            }.minByOrNull { hypot(it.x - b.x, it.z - b.z) }
            if (buddyTarget != null) {
                buddyChaseT = 0f
                if (buddyBarkT <= 0f) {
                    buddyBarkT = 3f
                    audio.play(if (b.herc) WalkSound.GAV else WalkSound.ARP)
                    popup(if (b.herc) "GAV!" else "ARP!", b.x, b.y + 1.2f, b.z, WHITE, 8f)
                }
            }
        }
        val tg = buddyTarget
        val gx: Float
        val gz: Float
        val speed: Float
        if (tg != null) {
            buddyChaseT += dt
            gx = tg.x; gz = tg.z
            speed = b.maxSpeed
        } else {
            // Trot along beside you, a little behind.
            gx = d.x - sin(d.yaw) * 1.4f + cos(d.yaw) * 1.3f
            gz = d.z - cos(d.yaw) * 1.4f - sin(d.yaw) * 1.3f
            speed = min(b.maxSpeed, max(d.speed + 1f, hypot(gx - b.x, gz - b.z) * 2.5f))
        }
        val dx = gx - b.x
        val dz = gz - b.z
        val dist = hypot(dx, dz)
        if (dist > 20f || (tg == null && hypot(d.x - b.x, d.z - b.z) > 20f)) {
            // Got left behind somewhere: catch up.
            b.x = d.x - sin(d.yaw) * 1.5f; b.z = d.z - cos(d.yaw) * 1.5f; b.y = d.y
            b.vx = 0f; b.vz = 0f; b.vy = 0f
            return
        }
        val want = if (tg == null && dist < 0.6f) 0f else speed
        val tx = if (dist > 0.01f) dx / dist * want else 0f
        val tz = if (dist > 0.01f) dz / dist * want else 0f
        val dvx = tx - b.vx; val dvz = tz - b.vz
        val dl = hypot(dvx, dvz)
        val step = (if (b.onGround) GROUND_ACCEL else AIR_ACCEL) * dt
        if (dl <= step) { b.vx = tx; b.vz = tz } else { b.vx += dvx / dl * step; b.vz += dvz / dl * step }
        if (b.speed > 0.4f) b.yaw = turnToward(b.yaw, atan2(b.vx, b.vz), TURN_RATE * dt)
        // Jump up at a critter on a perch, or hop over whatever's in the way.
        if (b.onGround && tg != null && tg.y > 0.3f && dist < 2.2f) b.vy = b.jumpV
        buddyStuckT = if (want > 1f && b.speed < 0.6f) buddyStuckT + dt else 0f
        if (b.onGround && buddyStuckT > 0.35f) { b.vy = b.jumpV * 0.8f; buddyStuckT = 0f }
        b.vy = max(b.vy - (if (b.vy > 0f) HOLD_GRAVITY else GRAVITY) * dt, -MAX_FALL)
        stepPhysics(b, dt)
    }

    // ------------------------------------------------------------------ Sprinklers

    /** Which way lawn sprinkler [i] is spraying right now. */
    fun sprinklerAngle(i: Int) = clock * SPRINKLER_SPIN + i * 2.1f

    private fun checkSprinklers() {
        val d = dog
        level.sprinklers.forEachIndexed { i, sp ->
            val dx = d.x - sp[0]
            val dz = d.z - sp[1]
            val dist = hypot(dx, dz)
            if (dist > SPRINKLER_REACH || dist < 0.3f || d.y > 1.2f || d.wetT > 0.5f) return@forEachIndexed
            if (abs(wrapAngle(atan2(dx, dz) - sprinklerAngle(i))) < 0.3f) {
                d.wetT = 2.5f
                audio.play(WalkSound.SPLASH)
                popup("SPLASH!", d.x, d.y + 1.3f, d.z, 0xFF8FD8FF.toInt(), 10f)
                showTip("Soaked! A wet dog runs slower for a bit. Dodge the sprinklers!")
            }
        }
    }

    // ------------------------------------------------------------------ The squeaky toy

    val hasToy get() = !toyX.isNaN()

    /** Run over a dirt mound and the dog digs up the bone buried there, and a few treats with it. */
    private fun checkDigs(dt: Float) {
        val d = dog
        for (g in digs) {
            if (g.dug) { g.t += dt; continue }
            val dist = hypot(g.x - d.x, g.z - d.z)
            if (dist < 7f) showTip(DIG_TIP)
            if (dist > d.radius + 0.55f || d.y > 0.5f) continue
            g.dug = true
            dugUp++
            score += DIG_BONUS
            audio.play(WalkSound.DIG)
            popup("DUG UP A BONE! +$DIG_BONUS", g.x, 1.6f, g.z, YELLOW, 10f)
            // Treats fly out and land in a ring around the hole.
            for (i in 0 until 3) {
                val a = clock * 3f + i * 2.094f
                val lim = level.half - 1f
                treats += Treat3((g.x + sin(a) * 1.7f).coerceIn(-lim, lim), 0.6f, (g.z + cos(a) * 1.7f).coerceIn(-lim, lim))
            }
        }
    }

    /** Run into a snowman and it falls apart in a puff of snow, leaving a treat (its carrot nose, maybe). */
    private fun checkSnowmen(dt: Float) {
        val d = dog
        for (s in snowmen) {
            if (s.down) { s.t += dt; continue }
            for (who in listOf(d, buddy)) {
                if (hypot(s.x - who.x, s.z - who.z) > who.radius + 0.55f || who.y > 1.4f) continue
                s.down = true
                score += SNOWMAN_BONUS
                audio.play(WalkSound.POOF)
                popup("POOF! +$SNOWMAN_BONUS", s.x, 1.9f, s.z, WHITE, 10f)
                treats += Treat3(s.x, 0.6f, s.z)
                break
            }
        }
    }

    /** Grab a tennis ball and get the zoomies: a burst of top speed, fast enough for Apollo to catch a bunny. */
    private fun checkBalls(dt: Float) {
        val d = dog
        for (b in balls) {
            if (!b.here) { b.awayT -= dt; continue }
            val dist = hypot(b.x - d.x, b.z - d.z)
            if (dist < 7f) showTip(BALL_TIP)
            if (dist > d.radius + 0.5f || d.y > 0.9f) continue
            b.awayT = BALL_AWAY
            d.zoomT = ZOOM_TIME
            score += 50
            audio.play(WalkSound.ZOOM)
            popup("ZOOMIES!", d.x, d.y + 1.6f, d.z, CYAN, 12f)
        }
    }

    private fun checkToy() {
        if (!hasToy || toyCarried) return
        val d = dog
        val dy = toyY + 0.15f - (d.y + d.height / 2)
        if (hypot(toyX - d.x, toyZ - d.z) < d.radius + 0.45f && abs(dy) < 0.9f) {
            toyCarried = true
            audio.play(WalkSound.SQUEAK)
            popup("SQUEAK!", d.x, d.y + 1.4f, d.z, YELLOW, 10f)
            tip = "You found the squeaky toy! Bring it home for a bonus."
            tipT = 3.5f
        }
    }

    /**
     * Swings the camera round behind the dog as it runs, gently: the further the dog heads
     * off to one side, the faster the camera follows, easing in and out rather than jerking.
     * It only follows while you push more or less forward, so running sideways or back toward
     * the camera leaves it where it is and the stick keeps matching the screen.
     */
    private fun followCamera(dt: Float) {
        val d = dog
        if (state == State.PLAYING && recenterT > 0f) {
            recenterT -= dt
            // A tap on the look area: come round behind the dog, quickly but smoothly, and
            // settle there without overshooting (a critically damped spring).
            val off = wrapAngle(d.yaw - camYaw)
            camYawVel += (RECENTER_K * RECENTER_K * off - 2f * RECENTER_K * camYawVel) * dt
            if (abs(off) < 0.01f && abs(camYawVel) < 0.05f) recenterT = 0f
        } else {
            var rate = 0f
            if (state == State.PLAYING && lookHold <= 0f && d.speed > 0.5f) {
                val sl = hypot(stickNowX, stickNowY)
                val forward = if (sl > 0.05f) stickNowY / sl else 0f
                val w = smooth01((forward - 0.5f) / 0.45f) * smooth01(sl / 0.5f)
                val off = wrapAngle(atan2(d.vx, d.vz) - camYaw)
                rate = off * CAM_FOLLOW * w * min(1f, d.speed / d.maxSpeed)
            }
            camYawVel += (rate - camYawVel) * (1f - exp(-dt * CAM_EASE))
        }
        camYaw = wrapAngle(camYaw + camYawVel * dt)

        // Glide after the dog (but jump straight there if it was moved far, like a new level).
        if (hypot(d.x - lookX, d.z - lookZ) > 4f) { lookX = d.x; lookZ = d.z }
        val kl = 1f - exp(-dt * 10f)
        lookX += (d.x - lookX) * kl
        lookZ += (d.z - lookZ) * kl
        // Follow the ground the dog stands on, not every jump.
        if (d.onGround) camFloor += (d.y - camFloor) * min(1f, dt * 5f)
        // Pull in quickly when a house gets in the way (gently for a tree trunk), and drift
        // back out slowly.
        val room = cameraRoom(lookX, lookZ, camYaw)
        val rate = when {
            room >= camDist -> 2.5f
            roomThin -> 5f
            else -> 12f
        }
        camDist += (room - camDist) * (1f - exp(-dt * rate))
        camX = lookX - sin(camYaw) * camDist
        camZ = lookZ - cos(camYaw) * camDist
        val k = 1f - exp(-dt * 7f)
        camY += (camFloor + CAM_HEIGHT + (d.y - camFloor) * 0.12f - camY) * k
        lookY += (camFloor + 0.8f + (d.y - camFloor) * 0.35f - lookY) * k
    }

    /** Whether the last [cameraRoom] was cut short by something thin, like a tree trunk. */
    private var roomThin = false

    private fun smooth01(t: Float) = t.coerceIn(0f, 1f).let { it * it * (3 - 2 * it) }

    /**
     * How far back the camera can sit behind ([x], [z]) looking along [yaw] before it would
     * end up inside a house: it pulls in closer rather than show the inside of a wall. Thin
     * things like tree trunks and lamp posts only count right where the camera is, so running
     * past a tree doesn't zoom the camera in and out.
     */
    private fun cameraRoom(x: Float, z: Float, yaw: Float): Float {
        roomThin = false
        val sx = -sin(yaw)
        val sz = -cos(yaw)
        var d = 0.8f
        while (d <= CAM_DIST) {
            val px = x + sx * d
            val pz = z + sz * d
            for (s in level.solids) {
                if (s.top < 2.5f) continue
                val thin = s.x1 - s.x0 < 1.2f && s.z1 - s.z0 < 1.2f
                if (thin && d < CAM_DIST - 0.9f) continue
                if (px > s.x0 - 0.35f && px < s.x1 + 0.35f && pz > s.z0 - 0.35f && pz < s.z1 + 0.35f) {
                    roomThin = thin
                    return (d - 0.4f).coerceAtLeast(1.2f)
                }
            }
            d += 0.25f
        }
        return CAM_DIST
    }

    private fun showTip(text: String) {
        if (!tipsShown.add(text)) return
        tip = text
        tipT = 4f
    }

    private fun popup(text: String, x: Float, y: Float, z: Float, color: Int, size: Float = 8f) {
        popups += Popup3(text, x, y, z, color, size)
    }

    private fun updatePopups(dt: Float) {
        for (p in popups) p.t += dt
        popups.removeAll { it.t > 1.3f }
    }

    private fun maybeTip(c: Critter3) {
        if (c.state == State3.GONE || c.state == State3.CHASED) return
        if (hypot(c.x - dog.x, c.z - dog.z) > 9f) return
        val h = dog.herc
        when (c.kind) {
            Kind.CAT -> showTip("Jump up on the fence to get the cat!")
            Kind.RABBIT -> showTip(if (h) "Bunnies are fast! DASH to catch them." else "Bunnies are fast! BARK to freeze them.")
            Kind.RACCOON -> showTip("Quick! Raccoons hide in the bins.")
            Kind.SKUNK -> showTip("A skunk! Stay away from it!")
            Kind.CRAB -> showTip("Catch the crabs before they hide!")
            Kind.LIZARD -> if (c.state == State3.SAFE) {
                showTip(if (h) "Lizard up the wall! Too high for Hercules." else "Lizard up the wall? Jump and grab it!")
            } else {
                showTip(if (h) "Lizards dart up the walls. Catch them first!" else "Lizards dart up the walls, but you can jump that high!")
            }
            Kind.FROG -> showTip("Frogs hop away. Catch them mid-hop!")
            Kind.SQUIRREL -> if (c.state == State3.SAFE) {
                showTip(if (h) "Too high for Hercules! Catch them before they climb." else "Up the tree? Jump and grab it!")
            }
            else -> {}
        }
    }

    // ------------------------------------------------------------------ Catching

    private fun touching(d: Dog3, c: Critter3): Boolean =
        hypot(c.x - d.x, c.z - d.z) < d.radius + c.radius + 0.1f && d.y < c.y + c.height && c.y < d.y + d.height

    private fun checkCatches() {
        val d = dog
        for (c in critters) {
            if (c.kind == Kind.SKUNK) {
                if (c.state == State3.IDLE && d.stinkT <= 0f && touching(d, c)) sprayed(c)
                continue
            }
            if (c.catchable && touching(d, c)) caught(c, d)
            else if (c.catchable && touching(buddy, c)) caught(c, buddy)
        }
    }

    private fun sprayed(c: Critter3) {
        val d = dog
        d.stinkT = 4f
        val l = hypot(d.x - c.x, d.z - c.z).coerceAtLeast(0.1f)
        d.vx = (d.x - c.x) / l * 6f
        d.vz = (d.z - c.z) / l * 6f
        d.vy = 5f
        d.dashT = 0f
        score = max(0, score - 100)
        popup("PEE-YEW!", d.x, d.y + 1.4f, d.z, STINK, 11f)
        audio.play(WalkSound.SKUNK)
    }

    private fun caught(c: Critter3, d: Dog3) {
        val byBuddy = d === buddy
        c.state = State3.CHASED
        c.t = 0f
        c.climbing = false
        c.hidden = false
        c.frozenT = 0f
        val l = hypot(c.x - d.x, c.z - d.z).coerceAtLeast(0.1f)
        c.vx = (c.x - d.x) / l * 8f
        c.vz = (c.z - d.z) / l * 8f
        c.vy = if (c.kind == Kind.PIGEON || c.kind == Kind.GULL) 4f else if (c.y > 0.1f) 3f else 0f
        c.yaw = atan2(c.vx, c.vz)
        chased++
        score += c.kind.points
        popup("+${c.kind.points}", c.x, c.y + 1f, c.z, if (byBuddy) 0xFFB8F2FF.toInt() else YELLOW, 9f)
        audio.play(WalkSound.CATCH)
        // Both dogs catching something within two seconds of each other is a TEAM CHASE.
        val other = if (byBuddy) lastPlayerCatch else lastBuddyCatch
        if (clock - other < 2f) {
            score += TEAM_BONUS
            teamChases++
            popup("TEAM CHASE! +$TEAM_BONUS", (dog.x + buddy.x) / 2, max(dog.y, buddy.y) + 2.1f, (dog.z + buddy.z) / 2, CYAN, 10f)
            audio.play(WalkSound.TEAM)
            lastPlayerCatch = -10f
            lastBuddyCatch = -10f
        } else if (byBuddy) {
            lastBuddyCatch = clock
        } else {
            lastPlayerCatch = clock
        }
        if (byBuddy) {
            buddyTarget = null
            buddyThinkT = 0.6f
        }
        if (!byBuddy) combo = if (clock - lastCatch < 2.5f) combo + 1 else 1
        if (!byBuddy) lastCatch = clock
        if (!byBuddy && combo >= 2) {
            val extra = 50 * combo
            score += extra
            popup("COMBO x$combo +$extra", d.x, d.y + 1.8f, d.z, CYAN, 9f)
            audio.play(WalkSound.TEAM)
        }
        if (chased == level.target) {
            tipsShown.remove(HOME_TIP)
            showTip(HOME_TIP)
            audio.play(WalkSound.TEAM)
        }
    }

    // ------------------------------------------------------------------ Bikes and treats

    private fun loopLength(): Float {
        val pts = level.bikeLoop
        var len = 0f
        for (i in pts.indices) {
            val a = pts[i]; val b = pts[(i + 1) % pts.size]
            len += hypot(b[0] - a[0], b[1] - a[1])
        }
        return len
    }

    private fun placeBike(b: Bike3) {
        val pts = level.bikeLoop
        if (pts.size < 2) return
        val total = loopLength()
        var s = ((b.s % total) + total) % total
        for (i in pts.indices) {
            val a = pts[i]; val c = pts[(i + 1) % pts.size]
            val seg = hypot(c[0] - a[0], c[1] - a[1])
            if (s <= seg) {
                val t = if (seg == 0f) 0f else s / seg
                b.x = lerp(a[0], c[0], t)
                b.z = lerp(a[1], c[1], t)
                b.yaw = atan2(c[0] - a[0], c[1] - a[1])
                return
            }
            s -= seg
        }
    }

    private fun updateBikes(dt: Float) {
        val d = dog
        for (b in bikes) {
            b.s += BIKE_SPEED * dt
            b.t += dt
            placeBike(b)
            val dist = hypot(b.x - d.x, b.z - d.z)
            if (b.bellT > 0f) b.bellT -= dt
            if (dist < 10f && b.bellT <= 0f) {
                b.bellT = 6f
                audio.play(WalkSound.BELL)
                showTip("Ring ring! Watch out for the bikes!")
            }
            if (dist < 0.85f && d.y < 0.9f && d.hurtT <= 0f) {
                hearts--
                d.hurtT = 1.5f
                val l = dist.coerceAtLeast(0.1f)
                d.vx = (d.x - b.x) / l * 7f
                d.vz = (d.z - b.z) / l * 7f
                d.vy = 6f
                d.dashT = 0f
                audio.play(WalkSound.OUCH)
                popup("YELP!", d.x, d.y + 1.4f, d.z, 0xFFFF6B6B.toInt(), 11f)
                if (hearts <= 0) {
                    best = max(best, score).also { storage.save("best3d", it) }
                    setState(State.OUCH)
                    return
                }
            }
        }
    }

    private fun collectTreats() {
        val d = dog
        for (t in treats) {
            if (t.taken) continue
            val dy = t.y - (d.y + d.height / 2)
            if (sqrt((t.x - d.x) * (t.x - d.x) + dy * dy + (t.z - d.z) * (t.z - d.z)) < d.radius + 0.45f) {
                t.taken = true
                treatsGot++
                score += 25
                audio.play(WalkSound.TREAT)
                popup("+25", t.x, t.y + 0.6f, t.z, WHITE, 7f)
            }
        }
    }

    // ------------------------------------------------------------------ Home

    val goalReached get() = chased >= level.target

    private fun checkHome(dt: Float) {
        if (nagT > 0f) nagT -= dt
        val dist = hypot(dog.x - level.homeX, dog.z - level.homeZ)
        if (dist > 1.8f) return
        if (goalReached) {
            setState(State.HOME)
            tip = null
            audio.music(WalkTune.NONE)
            audio.play(WalkSound.HOME)
        } else if (nagT <= 0f) {
            nagT = 4f
            tip = "Chase ${level.target - chased} more first!"
            tipT = 2.5f
        }
    }

    private fun finishLevel() {
        val timeBonus = max(0, ((level.def.par - levelTime) * 10f).toInt())
        toyHome = toyCarried
        bonus = hearts * 100 + timeBonus + (if (chased == level.total) 1000 else 0) + (if (toyHome) TOY_BONUS else 0)
        score += bonus
        best = max(best, score).also { storage.save("best3d", it) }
        if (levelIndex < Levels.all.lastIndex) slots.save(mode(dog.herc), levelIndex + 1, score)
        slots.unlock(min(levelIndex + 1, Levels.all.lastIndex))
        slots.setStars(levelIndex, stars)
        setState(State.RESULTS)
        audio.say(if (chased == level.total) "Wow! Super good dog!" else "Good dog, ${dog.name}!")
    }

    /** 1 to 3 stars, for how quickly you got home. */
    val stars get() = when {
        levelTime <= level.def.par -> 3
        levelTime <= level.def.par * 1.6f -> 2
        else -> 1
    }

    /** Where the compass arrow points: the nearest critter still out, or home once you've chased enough. */
    fun compassTarget(): FloatArray? {
        if (goalReached) return floatArrayOf(level.homeX, level.homeZ)
        val c = critters.filter { it.catchable && !it.hidden }.minByOrNull { hypot(it.x - dog.x, it.z - dog.z) } ?: return null
        return floatArrayOf(c.x, c.z)
    }

    /** Builds this frame's 3D scene for a screen of the given aspect ratio. */
    fun buildFrame(aspect: Float): Frame {
        Models.build(this, frame, aspect)
        return frame
    }

    companion object {
        const val GROUND_ACCEL = 60f
        const val AIR_ACCEL = 45f
        const val GROUND_FRICTION = 70f
        const val AIR_FRICTION = 30f
        const val TURN_RATE = 20f
        const val GRAVITY = 38f
        const val HOLD_GRAVITY = 14f
        const val MAX_FALL = 18f
        const val COYOTE = 0.08f
        const val JUMP_BUFFER = 0.12f
        const val DASH_SPEED = 15f
        const val BOUNCE_V = 13f
        const val BIKE_SPEED = 6f
        const val CAM_DIST = 6f
        const val CAM_HEIGHT = 3f
        /** How quickly the camera swings round behind the dog: radians a second per radian off. */
        const val CAM_FOLLOW = 1.8f
        /** How quickly the camera's swing eases in and out. */
        const val CAM_EASE = 5f
        /** How stiffly the camera springs round behind the dog when you tap the look area. */
        const val RECENTER_K = 7f
        const val RECENTER_TIME = 1.2f
        /** Seconds the camera holds still after you look around yourself. */
        const val LOOK_HOLD = 0.7f
        /** Radians the camera turns per pixel of drag. */
        const val LOOK_SPEED = 0.012f
        const val LOOK_TIP = "Drag on the right of the screen to look around. Tap there to look straight ahead."
        const val SPRINKLER_REACH = 4.5f
        const val SPRINKLER_SPIN = 1.4f
        const val TEAM_BONUS = 150
        const val TOY_BONUS = 500
        const val DIG_BONUS = 150
        const val SNOWMAN_BONUS = 75
        const val ICE_ACCEL = 9f
        const val ICE_FRICTION = 2.5f
        /** Seconds the zoomies last, and how much faster the dog runs with them. */
        const val ZOOM_TIME = 6f
        const val ZOOM_SPEED = 1.5f
        /** Seconds before another tennis ball turns up where one was grabbed. */
        const val BALL_AWAY = 25f
        const val DIG_TIP = "See that dirt mound? Run over it to dig up a bone!"
        const val BALL_TIP = "Grab the tennis ball for the ZOOMIES!"
        const val HOME_TIP = "That's plenty! Follow the arrow HOME!"
        private const val WHITE = 0xFFFFFFFF.toInt()
        private const val YELLOW = 0xFFFFE14D.toInt()
        private const val CYAN = 0xFF7DF9FF.toInt()
        private const val STINK = 0xFF9BE15D.toInt()
    }
}
