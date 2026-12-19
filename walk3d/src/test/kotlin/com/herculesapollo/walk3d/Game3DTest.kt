package com.herculesapollo.walk3d

import com.herculesapollo.walk.Kind
import com.herculesapollo.walk.PauseMenu
import com.roccoquest.game.Storage
import java.awt.image.BufferedImage
import java.io.File
import javax.imageio.ImageIO
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

class Game3DTest {
    private val dt = 1f / 60f

    private fun run(g: Game3D, seconds: Float) = repeat((seconds * 60).toInt()) { g.update(dt) }

    private fun start(herc: Boolean, level: Int = 0, storage: Storage = Storage.Memory(), buddy: Boolean = false): Game3D {
        val g = Game3D(Input3D(), storage = storage)
        g.viewW = 427f
        run(g, 0.5f)
        g.input.tapX = if (herc) 50f else 400f
        g.input.tapY = Controls3D.CARD_TOP + 10f
        g.input.tap = true
        g.update(dt)
        assertEquals(herc, g.dog.herc)
        // Most tests check one dog on its own; the buddy has its own tests.
        g.buddyAlong = buddy
        if (level != 0) g.startLevel(level)
        run(g, 2.1f)
        assertEquals(Game3D.State.PLAYING, g.state)
        return g
    }

    /** Puts the dog at ([x], [z]) facing [yaw], with the camera behind. */
    private fun place(g: Game3D, x: Float, z: Float, yaw: Float = 0f) {
        with(g.dog) { this.x = x; this.z = z; y = 0f; vx = 0f; vz = 0f; vy = 0f; this.yaw = yaw }
        g.camYaw = yaw
        g.camX = x - sin(yaw) * Game3D.CAM_DIST
        g.camZ = z - cos(yaw) * Game3D.CAM_DIST
        g.update(dt)
    }

    private fun clearCritters(g: Game3D) = g.critters.forEach { it.state = State3.GONE }

    /** Pushes the stick toward world point ([x], [z]). */
    private fun steer(g: Game3D, x: Float, z: Float) {
        val dx = x - g.dog.x
        val dz = z - g.dog.z
        val l = hypot(dx, dz).coerceAtLeast(0.001f)
        val a = g.camYaw
        g.input.stickY = (dx * sin(a) + dz * cos(a)) / l
        g.input.stickX = (-dx * cos(a) + dz * sin(a)) / l
    }

    private fun stop(g: Game3D) { g.input.stickX = 0f; g.input.stickY = 0f }

    private fun jumpPeak(g: Game3D, hold: Float): Float {
        g.input.jump = true
        var t = 0f
        var peak = 0f
        do {
            if (t >= hold) g.input.jump = false
            g.update(dt)
            t += dt
            peak = maxOf(peak, g.dog.y)
        } while (!g.dog.onGround || t < 0.1f)
        g.input.jump = false
        g.update(dt)
        return peak
    }

    @Test fun matricesProjectWhatTheCameraSees() {
        val f = Frame()
        f.setCamera(0f, 2f, -5f, 0f, 1f, 0f, 16f / 9f)
        val pt = FloatArray(2)
        assertTrue(f.project(0f, 1f, 0f, 400f, 240f, pt))
        assertTrue(abs(pt[0] - 200f) < 0.5f && abs(pt[1] - 120f) < 0.5f, "looked-at point is centered: ${pt.toList()}")
        // Looking along +z, +x world is on the left of the screen.
        f.project(1f, 1f, 0f, 400f, 240f, pt)
        assertTrue(pt[0] < 200f)
        assertTrue(!f.project(0f, 1f, -10f, 400f, 240f, pt), "behind the camera")

        val m = Mat4.identity()
        Mat4.translate(m, 1f, 2f, 3f)
        Mat4.rotateY(m, (Math.PI / 2).toFloat())
        val out = FloatArray(4)
        Mat4.transform(m, 0f, 0f, 1f, out)
        assertTrue(abs(out[0] - 2f) < 1e-5f && abs(out[2] - 3f) < 1e-5f, "+z turns to +x: ${out.toList()}")
    }

    @Test fun meshesFaceOutward() {
        for (mesh in Meshes.all) {
            val d = mesh.data
            var i = 0
            val st = Mesh.STRIDE
            while (i < d.size) {
                val ux = d[i + st] - d[i]; val uy = d[i + st + 1] - d[i + 1]; val uz = d[i + st + 2] - d[i + 2]
                val vx = d[i + 2 * st] - d[i]; val vy = d[i + 2 * st + 1] - d[i + 1]; val vz = d[i + 2 * st + 2] - d[i + 2]
                val nx = uy * vz - uz * vy; val ny = uz * vx - ux * vz; val nz = ux * vy - uy * vx
                // The winding agrees with the stored normal (so back-face culling keeps the outside).
                assertTrue(nx * d[i + 3] + ny * d[i + 4] + nz * d[i + 5] > -1e-6f, "winding at $i")
                i += 3 * st
            }
        }
    }

    @Test fun levelsLoad() {
        assertEquals(7, Levels.all.size)
        for (def in Levels.all) {
            val l = Level(def)
            assertTrue(l.total >= 8, "${def.title}: ${l.total} critters")
            for (s in l.spawns) assertTrue(abs(s.x) < l.half && abs(s.z) < l.half, "${def.title}: ${s.kind} in bounds")
            fun inside(x: Float, z: Float) = l.solids.any { it.top > 30f && x in it.x0..it.x1 && z in it.z0..it.z1 }
            assertTrue(!inside(l.startX, l.startZ), "${def.title}: start is clear")
            assertTrue(!inside(l.homeX, l.homeZ), "${def.title}: front door is clear")
            assertTrue(abs(l.homeZ) < l.half, "${def.title}: door is in bounds")
        }
    }

    @Test fun controlsAreTight() {
        val g = start(herc = false)
        clearCritters(g)
        place(g, 0f, 0f)
        g.input.stickY = 1f
        run(g, 0.15f)
        assertTrue(abs(g.dog.speed - g.dog.maxSpeed) < 0.01f, "full speed in 0.15s: ${g.dog.speed}")
        assertTrue(g.dog.vz > 0f, "forward is away from the camera")
        stop(g)
        run(g, 0.12f)
        assertEquals(0f, g.dog.speed, "stops almost at once")
        g.input.stickY = 1f
        run(g, 0.2f)
        g.input.stickY = -1f
        g.update(dt)
        assertTrue(g.dog.vz < 0f, "turns around on the spot")
        stop(g)
    }

    @Test fun holdJumpToJumpHigher() {
        val g = start(herc = false)
        clearCritters(g)
        place(g, 0f, 0f)
        val high = jumpPeak(g, 2f)
        assertTrue(abs(high - 2.58f) < 0.1f, "Apollo jumps $high")
        val low = jumpPeak(g, 0.04f)
        assertTrue(low < high * 0.45f, "a tap is a hop: $low")
        val h = start(herc = true)
        clearCritters(h)
        place(h, 0f, 0f)
        val herc = jumpPeak(h, 2f)
        assertTrue(abs(herc - 1.46f) < 0.1f, "Hercules jumps $herc")
        assertTrue(h.dog.maxSpeed > g.dog.maxSpeed, "Hercules is the fast one")
    }

    /** Where the dog runs, in world terms, for a stick push of ([sx], [sy]) on the current camera. */
    private fun screenDir(g: Game3D, sx: Float, sy: Float): Pair<Float, Float> {
        val a = g.camYaw
        return (sin(a) * sy - cos(a) * sx) to (cos(a) * sy + sin(a) * sx)
    }

    /**
     * Push the stick any way and the dog runs that way on the screen, the whole time you
     * hold it: steering sideways or back doesn't swing the camera round.
     */
    @Test fun theDogGoesWhereTheStickPoints() {
        for ((sx, sy) in listOf(1f to 0f, -1f to 0f, 0f to -1f, 0.7f to -0.7f)) {
            val g = start(herc = true)
            clearCritters(g)
            g.bikes.clear()
            g.level.solids.clear() // nothing to bump into
            place(g, 0f, -2f, 0.6f)
            val yaw0 = g.camYaw
            g.input.stickX = sx
            g.input.stickY = sy
            repeat(90) {
                g.update(dt)
                val (wx, wz) = screenDir(g, sx, sy)
                val l = hypot(wx, wz)
                if (it > 10 && g.dog.speed > 0.5f) {
                    // Moving along the direction the stick points on screen right now.
                    val dot = (g.dog.vx * wx + g.dog.vz * wz) / (g.dog.speed * l)
                    assertTrue(dot > 0.98f, "stick ($sx, $sy): dog heads off-screen-direction ($dot)")
                }
            }
            assertTrue(abs(wrapAngle(g.camYaw - yaw0)) < 0.01f, "camera stayed put for ($sx, $sy)")
        }
    }

    @Test fun runningStraightAheadBringsTheCameraRoundBehind() {
        val g = start(herc = false)
        clearCritters(g)
        g.bikes.clear()
        place(g, 0f, -2f, 0f)
        g.camYaw = 0.6f
        g.input.stickY = 1f
        run(g, 3f)
        g.input.stickY = 0f
        assertTrue(abs(wrapAngle(g.camYaw - g.dog.yaw)) < 0.15f, "camera behind the dog")
    }

    @Test fun dragTheRightSideToLookAround() {
        val g = start(herc = true)
        clearCritters(g)
        val ids = intArrayOf(7)
        // Up high or down low, anywhere on the right away from the buttons.
        for (y in listOf(80f, 210f)) {
            val yaw0 = g.camYaw
            val xs = floatArrayOf(240f)
            val ys = floatArrayOf(y)
            Controls3D.apply(g.input, ids, xs, ys, 1, g.viewW)
            xs[0] = 270f
            Controls3D.apply(g.input, ids, xs, ys, 1, g.viewW)
            assertTrue(!g.input.jump && !g.input.action, "the look area isn't a button")
            assertTrue(g.input.looking)
            g.update(dt)
            assertTrue(abs(wrapAngle(g.camYaw - (yaw0 - 30f * Game3D.LOOK_SPEED))) < 0.01f, "dragged right, looked right")
            Controls3D.apply(g.input, ids, xs, ys, 0, g.viewW)
            assertTrue(!g.input.recenter, "a drag isn't a tap")
        }
        // The buttons still work, with room to spare round them.
        Controls3D.apply(g.input, ids, floatArrayOf(g.viewW - 30f), floatArrayOf(170f), 1, g.viewW)
        assertTrue(g.input.jump && !g.input.looking)
        Controls3D.apply(g.input, ids, floatArrayOf(g.viewW - 120f), floatArrayOf(225f), 1, g.viewW)
        assertTrue(g.input.action && !g.input.looking)
        Controls3D.apply(g.input, ids, floatArrayOf(), floatArrayOf(), 0, g.viewW)
    }

    @Test fun tapTheRightSideToLookStraightAhead() {
        val g = start(herc = false)
        clearCritters(g)
        g.bikes.clear()
        place(g, 0f, 0f, 0.4f)
        g.camYaw = 2f
        val ids = intArrayOf(3)
        Controls3D.apply(g.input, ids, floatArrayOf(300f), floatArrayOf(100f), 1, g.viewW)
        g.update(dt)
        Controls3D.apply(g.input, ids, floatArrayOf(302f), floatArrayOf(101f), 0, g.viewW)
        var biggestStep = 0f
        repeat(60) {
            val before = g.camYaw
            g.update(dt)
            biggestStep = maxOf(biggestStep, abs(wrapAngle(g.camYaw - before)))
        }
        assertTrue(abs(wrapAngle(g.camYaw - 0.4f)) < 0.05f, "camera came round behind: ${g.camYaw}")
        assertTrue(biggestStep < 0.15f, "it swung round, it didn't snap ($biggestStep)")
    }

    /**
     * The camera swings round smoothly as you run: it eases in and out instead of turning at
     * one fixed speed, a slight push to one side makes a gentle curve and a bigger one a
     * tighter curve, and it doesn't stop dead when you let go.
     */
    @Test fun theCameraSwingsRoundSmoothly() {
        fun turnRate(angle: Float): Float {
            val g = start(herc = true)
            clearCritters(g)
            g.bikes.clear()
            g.level.solids.clear()
            place(g, 0f, -10f, 0f)
            g.input.stickX = sin(angle)
            g.input.stickY = cos(angle)
            var lastVel = 0f
            var biggestJerk = 0f
            repeat(90) {
                g.update(dt)
                biggestJerk = maxOf(biggestJerk, abs(g.camYawVel - lastVel))
                lastVel = g.camYawVel
            }
            assertTrue(biggestJerk < 0.08f, "camera speed changes smoothly ($biggestJerk a frame)")
            val rate = abs(g.camYawVel)
            stop(g)
            g.update(dt)
            assertTrue(abs(g.camYawVel) > rate * 0.5f, "eases to a stop rather than stopping dead")
            repeat(60) { g.update(dt) }
            assertTrue(abs(g.camYawVel) < 0.05f, "and then does stop")
            return rate
        }
        val gentle = turnRate(0.1f)
        val tight = turnRate(0.45f)
        assertTrue(gentle in 0.05f..0.4f, "a slight push curves gently: $gentle")
        assertTrue(tight > gentle * 2f, "a bigger push curves more: $tight vs $gentle")
    }

    @Test fun theStickFollowsYourThumb() {
        val g = start(herc = true)
        val ids = intArrayOf(1)
        Controls3D.apply(g.input, ids, floatArrayOf(60f), floatArrayOf(180f), 1, g.viewW)
        assertEquals(0f, g.input.stickX)
        Controls3D.apply(g.input, ids, floatArrayOf(160f), floatArrayOf(180f), 1, g.viewW)
        assertTrue(g.input.stickX > 0.99f, "full right")
        // Slid way past the edge; coming back a little way already steers left.
        Controls3D.apply(g.input, ids, floatArrayOf(160f - Controls3D.STICK_R * 1.3f), floatArrayOf(180f), 1, g.viewW)
        assertTrue(g.input.stickX < 0f, "turned back without a long reach: ${g.input.stickX}")
        // A small push is a slow walk, not a sudden jolt.
        Controls3D.apply(g.input, ids, floatArrayOf(), floatArrayOf(), 0, g.viewW)
        Controls3D.apply(g.input, ids, floatArrayOf(60f), floatArrayOf(180f), 1, g.viewW)
        Controls3D.apply(g.input, ids, floatArrayOf(60f), floatArrayOf(180f - Controls3D.STICK_R * 0.15f), 1, g.viewW)
        assertTrue(g.input.stickY in 0.01f..0.1f, "a small push: ${g.input.stickY}")
        Controls3D.apply(g.input, ids, floatArrayOf(), floatArrayOf(), 0, g.viewW)
    }

    /** Running past a tree or a lamp post doesn't make the camera zoom in and out. */
    @Test fun theCameraDoesNotZoomPastTrees() {
        val g = start(herc = true)
        clearCritters(g)
        g.bikes.clear()
        g.level.solids.clear()
        g.level.solids += Solid(-0.32f, 0.32f, -0.32f, 0.32f, 40f)
        place(g, 0f, 1f, 0f)
        run(g, 0.5f)
        g.input.stickY = 1f
        var nearest = 99f
        var last = Game3D.CAM_DIST
        var biggestStep = 0f
        repeat(60) {
            g.update(dt)
            val dist = hypot(g.camX - g.lookX, g.camZ - g.lookZ)
            nearest = minOf(nearest, dist)
            biggestStep = maxOf(biggestStep, abs(dist - last))
            last = dist
        }
        stop(g)
        // It only eases in a little, so it never ends up inside the trunk.
        assertTrue(nearest > Game3D.CAM_DIST - 1.2f, "camera stayed back: $nearest")
        assertTrue(biggestStep < 0.1f, "and moved smoothly: $biggestStep a frame")
    }

    @Test fun theCameraDoesNotBobWhenYouJump() {
        val g = start(herc = false)
        clearCritters(g)
        place(g, 0f, 0f)
        run(g, 1f)
        val y0 = g.camY
        g.input.jump = true
        var highest = y0
        repeat(60) { g.update(dt); highest = maxOf(highest, g.camY) }
        g.input.jump = false
        run(g, 1f)
        assertTrue(highest - y0 < 0.4f, "camera rose ${highest - y0} for a ${2.58f} jump")
    }

    @Test fun walkingIntoThingsStopsYouAndYouCanJumpOnTop() {
        val g = start(herc = false)
        clearCritters(g)
        val bench = g.level.solids.first { it.top == 0.5f }
        val cx = (bench.x0 + bench.x1) / 2
        place(g, cx, bench.z1 + 1.5f, Math.PI.toFloat())
        g.input.stickY = 1f
        run(g, 1f)
        assertTrue(g.dog.z >= bench.z1 + g.dog.radius - 0.01f, "blocked by the bench")
        // Jump, then steer to land in the middle of the seat.
        g.input.jump = true
        val mid = (bench.z0 + bench.z1) / 2
        repeat(60) {
            if (abs(g.dog.z - mid) > 0.1f) steer(g, cx, mid) else stop(g)
            if (it == 20) g.input.jump = false
            g.update(dt)
        }
        stop(g)
        run(g, 0.3f)
        assertEquals(0.5f, g.dog.y, "standing on the bench")
    }

    @Test fun onlyApolloReachesSquirrelsUpTrees() {
        for (herc in listOf(true, false)) {
            val g = start(herc)
            val sq = g.critters.first { it.kind == Kind.SQUIRREL }
            place(g, sq.x + 4f, sq.z)
            run(g, 3f)
            assertEquals(State3.SAFE, sq.state)
            val tx = sq.spawn.hx
            val tz = sq.spawn.hz
            // Stand next to the trunk on the squirrel's side and jump.
            val ax = sq.x - tx; val az = sq.z - tz
            val al = hypot(ax, az)
            place(g, tx + ax / al * 0.8f, tz + az / al * 0.8f)
            steer(g, tx, tz)
            g.input.jump = true
            run(g, 0.9f)
            g.input.jump = false
            stop(g)
            run(g, 0.5f)
            if (!herc) assertEquals(1, g.chased, "Apollo got it") else assertEquals(0, g.chased, "too high for Hercules")
        }
    }

    @Test fun bunniesOutrunApolloUnlessHeBarks() {
        fun chase(herc: Boolean, bark: Boolean): Int {
            val g = start(herc)
            val bunny = g.critters.first { it.kind == Kind.RABBIT }
            g.critters.filter { it !== bunny }.forEach { it.state = State3.GONE }
            place(g, bunny.x + 5f, bunny.z)
            if (bark) { g.input.action = true; g.update(dt); g.input.action = false }
            var t = 0f
            while (t < 4f && g.chased == 0) {
                steer(g, bunny.x, bunny.z)
                g.update(dt)
                t += dt
            }
            return g.chased
        }
        assertEquals(1, chase(herc = true, bark = false), "Hercules is fast enough")
        assertEquals(0, chase(herc = false, bark = false), "too fast for Apollo")
        assertEquals(1, chase(herc = false, bark = true), "frozen by the bark")
    }

    @Test fun catsOnFences() {
        val g = start(herc = true, level = 1)
        val cat = g.critters.first { it.kind == Kind.CAT }
        place(g, cat.x, cat.z + 2.5f, Math.PI.toFloat())
        steer(g, cat.x, cat.z)
        g.input.jump = true
        run(g, 0.7f)
        g.input.jump = false
        run(g, 0.5f)
        stop(g)
        assertEquals(1, g.chased)
    }

    @Test fun skunksSpray() {
        val g = start(herc = true)
        g.score = 300
        val skunk = g.critters.first { it.kind == Kind.SKUNK }
        place(g, skunk.x, skunk.z + 3f)
        var t = 0f
        while (t < 2f && g.dog.stinkT <= 0f) { steer(g, skunk.x, skunk.z); g.update(dt); t += dt }
        stop(g)
        assertTrue(g.dog.stinkT > 0f)
        assertEquals(200, g.score)
        assertEquals(0, g.chased)
    }

    @Test fun bikesHurt() {
        val g = start(herc = true)
        clearCritters(g)
        val b = g.bikes.first()
        place(g, b.x + sin(b.yaw) * 3f, b.z + cos(b.yaw) * 3f)
        run(g, 1f)
        assertEquals(2, g.hearts)
    }

    @Test fun chaseEnoughThenGoHome() {
        val store = Storage.Memory()
        val g = start(herc = true, storage = store)
        // Pretend we've chased all but the last one needed.
        val needed = g.level.target
        place(g, g.level.homeX, g.level.homeZ + 1f)
        assertEquals(Game3D.State.PLAYING, g.state, "not enough critters yet")
        assertTrue(g.tip?.contains("more") == true, "tip: ${g.tip}")
        val keep = g.critters.filter { it.kind != Kind.SKUNK }.take(needed)
        for (c in keep) {
            c.state = State3.IDLE
            c.frozenT = 1f
            c.x = g.dog.x; c.z = g.dog.z; c.y = 0f
            g.update(dt)
        }
        assertTrue(g.goalReached)
        run(g, 0.2f)
        assertEquals(Game3D.State.HOME, g.state)
        run(g, 3f)
        assertEquals(Game3D.State.RESULTS, g.state)
        assertEquals(1, g.slots.walk("herc"))
        assertEquals(g.score, g.slots.score("herc"))
        assertTrue(store.load("best3d") > 0)
        run(g, 2f)
        g.input.tap = true
        g.update(dt)
        assertEquals(1, g.levelIndex)
    }

    @Test fun saveSlotsAndSaveAndQuit() {
        val store = Storage.Memory()
        store.save("level3dApollo", 2)
        val g = start(herc = false, storage = store)
        assertEquals(2, g.levelIndex, "old progress moved into slot 1")
        g.score = 700
        g.startLevel(3)
        run(g, 2.1f)
        g.input.pause = true
        g.update(dt)
        g.input.pause = false
        g.update(dt)
        assertTrue(g.paused)
        g.input.tapX = PauseMenu.x(PauseMenu.Action.QUIT, g.viewW, canSwitch = true) + 10f
        g.input.tapY = PauseMenu.Y + 10f
        g.input.tap = true
        g.update(dt)
        assertEquals(Game3D.State.TITLE, g.state)
        assertEquals(3, g.slots.walk("apollo"))
        assertEquals(700, g.slots.score("apollo"))
        // Slot 2 is a fresh start.
        run(g, 0.5f)
        g.input.tapX = Controls3D.slotX(1, g.viewW) + 10f
        g.input.tapY = Controls3D.SLOT_TOP + 5f
        g.input.tap = true
        g.update(dt)
        assertEquals(2, g.slots.current)
        g.input.tapX = 400f
        g.input.tapY = Controls3D.CARD_TOP + 10f
        g.input.tap = true
        g.update(dt)
        assertEquals(0, g.levelIndex)
        assertEquals(0, g.score)
    }

    @Test fun switchDogAndBackButton() {
        val store = Storage.Memory()
        val g = start(herc = true, level = 2, storage = store)
        g.score = 800
        g.startLevel(2)
        run(g, 2.1f)
        g.input.back = true
        g.update(dt)
        assertTrue(g.paused, "Back pauses")
        g.input.tapX = PauseMenu.x(PauseMenu.Action.SWITCH, g.viewW, canSwitch = true) + 10f
        g.input.tapY = PauseMenu.Y + 10f
        g.input.tap = true
        g.update(dt)
        assertTrue(!g.dog.herc, "now Apollo")
        assertEquals(0, g.levelIndex, "Apollo's own (new) game")
        assertEquals(2, g.slots.walk("herc"))
        assertEquals(800, g.slots.score("herc"))
        run(g, 2.1f)
        g.input.back = true
        g.update(dt)
        g.input.back = true
        g.update(dt)
        assertTrue(!g.paused)
        assertTrue(!g.atTitle)
    }

    @Test fun lizardsClimbOutOfHerculesReach() {
        val backyard = Levels.all.indexOfFirst { it.look == Look.BACKYARD }
        for (herc in listOf(true, false)) {
            val g = start(herc, level = backyard)
            g.level.sprinklers.clear()
            val liz = g.critters.first { it.kind == Kind.LIZARD }
            g.critters.filter { it !== liz }.forEach { it.state = State3.GONE }
            place(g, liz.x + 3.5f, liz.z)
            run(g, 1.5f)
            assertEquals(State3.SAFE, liz.state, "up the wall")
            assertEquals(CritterBrain.LIZARD_PERCH, liz.y)
            // Stand at the foot of the wall under it and jump.
            place(g, liz.x + (if (liz.x < 0f) 0.45f else -0.45f), liz.z)
            g.input.jump = true
            run(g, 1.2f)
            g.input.jump = false
            run(g, 0.4f)
            if (herc) assertEquals(0, g.chased, "too high for Hercules") else assertEquals(1, g.chased, "Apollo got it")
        }
    }

    @Test fun sprinklersSoakYou() {
        val backyard = Levels.all.indexOfFirst { it.look == Look.BACKYARD }
        val g = start(herc = true, level = backyard)
        clearCritters(g)
        val sp = g.level.sprinklers[0]
        // Stand where the spray will sweep past.
        place(g, sp[0] + 2.5f, sp[1])
        var t = 0f
        while (t < 6f && g.dog.wetT <= 0f) { g.update(dt); t += dt }
        assertTrue(g.dog.wetT > 0f, "soaked")
        g.input.stickY = 1f
        run(g, 0.3f)
        assertTrue(g.dog.speed < g.dog.maxSpeed * 0.8f, "a wet dog is slower")
        g.input.stickY = 0f
    }

    @Test fun theBuddyComesAlong() {
        val g = start(herc = true, buddy = true)
        clearCritters(g)
        g.bikes.clear()
        assertTrue(!g.buddy.herc, "Apollo comes along with Hercules")
        g.input.stickY = 1f
        run(g, 3f)
        g.input.stickY = 0f
        run(g, 1.5f)
        val d = hypot(g.buddy.x - g.dog.x, g.buddy.z - g.dog.z)
        assertTrue(d < 3.5f, "the buddy kept up: $d away")
    }

    @Test fun theBuddyCatchesCrittersAndTeamChases() {
        val g = start(herc = false, buddy = true)
        g.bikes.clear()
        // Two critters out in the open: one near the buddy, one right at your nose.
        val near = g.critters.filter { it.kind == Kind.PIGEON }.take(2)
        g.critters.filter { it !in near }.forEach { it.state = State3.GONE }
        place(g, 0f, 0f, 0f)
        g.buddy.x = 3f; g.buddy.z = 0f
        near[0].x = 4.2f; near[0].z = 0.3f; near[0].frozenT = 5f
        near[1].x = 0f; near[1].z = 3f; near[1].frozenT = 5f
        var t = 0f
        while (t < 3f && near[0].state != State3.CHASED && near[0].state != State3.GONE) { g.update(dt); t += dt }
        assertEquals(1, g.chased, "the buddy caught one")
        // Now you catch the other straight away: a team chase.
        g.input.stickY = 1f
        t = 0f
        while (t < 1.5f && g.chased < 2) { g.update(dt); t += dt }
        g.input.stickY = 0f
        assertEquals(2, g.chased)
        assertEquals(1, g.teamChases)
    }

    @Test fun bringTheSqueakyToyHome() {
        val g = start(herc = false)
        assertTrue(g.hasToy)
        clearCritters(g)
        g.bikes.clear()
        place(g, g.toyX, g.toyZ)
        run(g, 0.2f)
        assertTrue(g.toyCarried, "picked it up")
        // Chase enough (pretend), then go home.
        repeat(g.level.target) {
            val c = g.critters[it]
            c.state = State3.IDLE; c.frozenT = 2f; c.x = g.dog.x; c.z = g.dog.z; c.y = 0f
            g.update(dt)
        }
        place(g, g.level.homeX, g.level.homeZ + 1f)
        run(g, 3.5f)
        assertEquals(Game3D.State.RESULTS, g.state)
        assertTrue(g.toyHome)
        assertTrue(g.bonus >= Game3D.TOY_BONUS)
    }

    @Test fun digUpBuriedBones() {
        val g = start(herc = true)
        clearCritters(g)
        g.bikes.clear()
        val spot = g.digs.first()
        val score0 = g.score
        val treats0 = g.treats.size
        place(g, spot.x, spot.z)
        assertTrue(spot.dug, "ran over the mound and dug it up")
        assertEquals(1, g.dugUp)
        assertEquals(score0 + Game3D.DIG_BONUS, g.score)
        assertEquals(treats0 + 3, g.treats.size, "treats flew out")
        // It's only there once.
        run(g, 0.5f)
        assertEquals(1, g.dugUp)
        // The treats that flew out can be picked up.
        val t = g.treats.last()
        place(g, t.x, t.z)
        assertTrue(t.taken)
    }

    @Test fun tennisBallsGiveTheZoomies() {
        val g = start(herc = false)
        clearCritters(g)
        g.bikes.clear()
        g.level.solids.clear()
        val ball = g.balls.first()
        place(g, ball.x, ball.z)
        assertTrue(!ball.here && g.dog.zoomT > 0f, "grabbed it")
        g.input.stickY = 1f
        run(g, 0.5f)
        assertTrue(abs(g.dog.speed - g.dog.maxSpeed * Game3D.ZOOM_SPEED) < 0.01f, "zooming: ${g.dog.speed}")
        // Fast enough now for Apollo to keep up with a bunny (which runs at 7).
        assertTrue(g.dog.speed > 7f)
        stop(g)
        run(g, Game3D.ZOOM_TIME)
        g.input.stickY = 1f
        run(g, 0.5f)
        assertTrue(abs(g.dog.speed - g.dog.maxSpeed) < 0.01f, "and then it wears off")
        stop(g)
        run(g, Game3D.BALL_AWAY)
        assertTrue(ball.here, "another ball turns up later")
    }

    /** Mounds and tennis balls are out in the open on every level, not inside something. */
    @Test fun thingsToFindAreReachable() {
        for (def in Levels.all) {
            val l = Level(def)
            assertTrue(l.digs.size >= 3 && l.balls.isNotEmpty(), "${def.title} has mounds and a ball")
            for ((what, pts) in listOf("mound" to l.digs, "ball" to l.balls, "snowman" to l.snowmen)) for (pt in pts) {
                val x = pt[0]; val z = pt[1]
                assertTrue(abs(x) < l.half - 1f && abs(z) < l.half - 1f, "${def.title}: $what at ($x, $z) is in bounds")
                val hit = l.solids.any { x > it.x0 - 0.5f && x < it.x1 + 0.5f && z > it.z0 - 0.5f && z < it.z1 + 0.5f }
                assertTrue(!hit, "${def.title}: $what at ($x, $z) is clear of everything solid")
            }
        }
    }

    private fun snowLevel() = Levels.all.indexOfFirst { it.look == Look.SNOW }

    @Test fun theFrozenPondIsSlippery() {
        val g = start(herc = true, level = snowLevel())
        clearCritters(g)
        g.bikes.clear()
        g.snowmen.clear()
        val pond = g.level.ice.first()
        val cx = (pond[0] + pond[1]) / 2; val cz = (pond[2] + pond[3]) / 2
        // Off the ice the dog is at full speed in a blink; on it, it takes a while to get going...
        place(g, pond[0] + 2f, cz, (Math.PI / 2).toFloat())
        g.input.stickY = 1f
        run(g, 0.15f)
        assertTrue(g.dog.speed < g.dog.maxSpeed * 0.4f, "slow to get going on ice: ${g.dog.speed}")
        run(g, 1.2f)
        assertTrue(g.dog.speed > g.dog.maxSpeed * 0.9f, "but it gets there: ${g.dog.speed}")
        // ...and it slides on when you let go.
        place(g, cx - 3f, cz, (Math.PI / 2).toFloat())
        g.dog.vx = 6f
        stop(g)
        run(g, 0.5f)
        assertTrue(g.dog.speed > 3f, "still sliding: ${g.dog.speed}")
        // Jumping still works, and on the snow beside the pond the controls are as tight as ever.
        place(g, pond[0] - 3f, cz, 0f)
        g.input.stickY = 1f
        run(g, 0.15f)
        assertTrue(abs(g.dog.speed - g.dog.maxSpeed) < 0.01f)
        stop(g)
    }

    @Test fun knockOverSnowmen() {
        val g = start(herc = false, level = snowLevel())
        clearCritters(g)
        g.bikes.clear()
        val s = g.snowmen.first()
        val score0 = g.score
        place(g, s.x, s.z)
        assertTrue(s.down, "poof")
        run(g, 0.3f)
        assertTrue(g.treats.last().taken, "and it left a treat, which the dog snaps up")
        assertEquals(score0 + Game3D.SNOWMAN_BONUS + 25, g.score)
    }

    /** Levels you've reached can be picked from the title screen, and remember your best stars. */
    @Test fun pickALevelToPlayAgain() {
        val storage = Storage.Memory()
        val g = start(herc = true, storage = storage)
        assertEquals(0, g.unlocked)
        // Finish level 1 (pretend the critters are chased).
        clearCritters(g)
        g.bikes.clear()
        repeat(g.level.target) {
            val c = g.critters[it]
            c.state = State3.IDLE; c.frozenT = 2f; c.x = g.dog.x; c.z = g.dog.z; c.y = 0f
            g.update(dt)
        }
        place(g, g.level.homeX, g.level.homeZ + 1f)
        run(g, 3.5f)
        assertEquals(Game3D.State.RESULTS, g.state)
        assertEquals(1, g.unlocked)
        assertEquals(3, g.slots.stars(0))

        // A fresh start of the app: level 2 is open, level 3 isn't.
        val h = Game3D(Input3D(), storage = storage)
        h.viewW = 427f
        run(h, 0.5f)
        fun tap(x: Float, y: Float) { h.input.tapX = x; h.input.tapY = y; h.input.tap = true; h.update(dt) }
        tap(Controls3D.levelX(2, h.viewW) + 10f, Controls3D.LEVEL_TOP + 8f)
        assertEquals(-1, h.pickLevel, "level 3 is still locked")
        tap(Controls3D.levelX(0, h.viewW) + 10f, Controls3D.LEVEL_TOP + 8f)
        assertEquals(0, h.pickLevel)
        assertEquals(Game3D.State.TITLE, h.state)
        // Apollo hasn't played, but can start on any open level; Hercules' own progress is kept.
        tap(400f, Controls3D.CARD_TOP + 10f)
        assertTrue(!h.dog.herc)
        assertEquals(0, h.levelIndex)
        assertEquals(0, h.score)
        assertEquals(1, h.savedLevel(true))
        assertEquals(-1, h.pickLevel)
    }

    /** A simple bot plays each level as each dog, to check they can all be finished. */
    @Test fun everyLevelCanBeFinished() {
        for (herc in listOf(true, false)) for (i in Levels.all.indices) {
            val g = start(herc, level = i)
            var t = 0f
            var stuckT = 0f
            var lastX = g.dog.x
            var lastZ = g.dog.z
            var side = 1f
            while (g.state == Game3D.State.PLAYING && t < 300f) {
                val target = g.compassTarget()
                val near = g.critters.filter { it.catchable && !it.hidden }.minByOrNull { hypot(it.x - g.dog.x, it.z - g.dog.z) }
                if (target != null) {
                    var tx = target[0]
                    var tz = target[1]
                    // Avoid skunks.
                    val skunk = g.critters.firstOrNull { it.kind == Kind.SKUNK && hypot(it.x - g.dog.x, it.z - g.dog.z) < 2f }
                    if (skunk != null) { tx = g.dog.x + (g.dog.x - skunk.x) * 3f; tz = g.dog.z + (g.dog.z - skunk.z) * 3f }
                    if (stuckT > 0.6f) {
                        // Sidestep around whatever's in the way.
                        val dx = tx - g.dog.x; val dz = tz - g.dog.z
                        tx = g.dog.x - dz * side; tz = g.dog.z + dx * side
                        if (stuckT > 1.6f) { stuckT = 0f; side = -side }
                    }
                    steer(g, tx, tz)
                }
                val dist = if (near != null) hypot(near.x - g.dog.x, near.z - g.dog.z) else 99f
                val wantJump = (near != null && dist < 2.5f && near.y > 0.3f) || stuckT > 0.3f || g.bikes.any { hypot(it.x - g.dog.x, it.z - g.dog.z) < 2f }
                // Tap-and-hold: press for a bit, then let go so the next jump registers.
                g.input.jump = wantJump && (t % 0.9f) < 0.6f
                g.input.action = near != null && dist < 5f && (t % 0.8f) < 0.05f
                g.update(dt)
                t += dt
                val moved = hypot(g.dog.x - lastX, g.dog.z - lastZ)
                stuckT = if (moved < g.dog.maxSpeed * dt * 0.3f) stuckT + dt else maxOf(0f, stuckT - dt)
                lastX = g.dog.x; lastZ = g.dog.z
            }
            println("${g.dog.name} on ${g.level.def.title}: state ${g.state} after ${"%.0f".format(t)}s, chased ${g.chased}/${g.level.total}, hearts ${g.hearts}")
            assertEquals(Game3D.State.HOME, g.state, "${g.dog.name} finished ${g.level.def.title}")
        }
    }

    @Test fun screenshots() {
        val dir = File("build/screens").apply { mkdirs() }
        fun shot(g: Game3D, name: String) {
            val scale = 3f
            val w = (g.viewW * scale).toInt()
            val h = (VIEW_H * scale).toInt()
            val img = BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB)
            SoftRenderer.render(g.buildFrame(w.toFloat() / h), img)
            Hud3D.render(g, AwtGfx(img, scale))
            ImageIO.write(img, "png", File(dir, "$name.png"))
        }
        val title = Game3D(Input3D()).apply { viewW = 427f }
        run(title, 1f)
        shot(title, "0-title")
        // A slot with a few levels opened up, and one picked.
        val played = Storage.Memory()
        com.herculesapollo.walk.SaveSlots(played, "3d").apply {
            save("herc", 4, 5200); unlock(4); setStars(0, 3); setStars(1, 2); setStars(2, 3); setStars(3, 1)
        }
        val picker = Game3D(Input3D(), storage = played).apply { viewW = 427f }
        run(picker, 0.6f)
        picker.input.tapX = Controls3D.levelX(2, 427f) + 10f; picker.input.tapY = Controls3D.LEVEL_TOP + 8f; picker.input.tap = true
        run(picker, 1.2f)
        shot(picker, "0-title-levels")
        // A close-up of the two dogs, from the front and from the side.
        for ((name, angle) in listOf("0-dogs-front" to 0f, "0-dogs-side" to 1.3f)) {
            val w = (title.viewW * 3).toInt()
            val h = (VIEW_H * 3).toInt()
            val img = BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB)
            val f = title.buildFrame(w.toFloat() / h)
            val cx = title.level.startX
            val cz = title.level.startZ - 2f
            f.setCamera(cx + sin(angle) * 2.6f, 1.1f, cz + cos(angle) * 2.6f, cx, 0.55f, cz, w.toFloat() / h)
            SoftRenderer.render(f, img)
            ImageIO.write(img, "png", File(dir, "$name.png"))
        }

        for (i in Levels.all.indices) {
            val g = start(herc = i % 2 == 0, level = i)
            run(g, 0.3f)
            shot(g, "${i + 1}-start")
        }

        val g = start(herc = false)
        val sq = g.critters.first { it.kind == Kind.SQUIRREL }
        place(g, sq.x + 6f, sq.z + 2f, -1.9f)
        steer(g, sq.x, sq.z)
        run(g, 0.5f)
        shot(g, "5-apollo-squirrel")
        g.input.action = true
        g.update(dt)
        g.input.action = false
        run(g, 0.12f)
        shot(g, "5-apollo-bark")

        val a = start(herc = true, level = 1)
        val cat = a.critters.first { it.kind == Kind.CAT }
        place(a, cat.x + 1f, cat.z + 3f, Math.PI.toFloat() - 0.3f)
        steer(a, cat.x, cat.z)
        a.input.jump = true
        run(a, 0.35f)
        shot(a, "6-herc-cat")
        a.input.jump = false
        stop(a)

        val bud = start(herc = true, buddy = true)
        bud.input.stickY = 1f
        run(bud, 1.2f)
        bud.input.stickY = 0f
        run(bud, 0.6f)
        bud.camYaw = bud.dog.yaw + 0.9f
        run(bud, 0.6f)
        shot(bud, "9-buddy")
        val toy = start(herc = false, level = 1)
        place(toy, toy.toyX + 0.5f, toy.toyZ - 3.5f, -0.15f)
        run(toy, 0.2f)
        shot(toy, "9-toy")
        run(bud, 0.1f)
        for ((name, gg, tx, ty, tz) in listOf(
            listOf("9-toy-close", toy, toy.toyX, toy.toyY, toy.toyZ),
            listOf("9-buddy-close", bud, bud.buddy.x, bud.buddy.y + 0.4f, bud.buddy.z),
        ).map { Quint(it[0] as String, it[1] as Game3D, it[2] as Float, it[3] as Float, it[4] as Float) }) {
            val w = (gg.viewW * 3).toInt()
            val h = (VIEW_H * 3).toInt()
            val img = BufferedImage(w, h, BufferedImage.TYPE_INT_ARGB)
            val f = gg.buildFrame(w.toFloat() / h)
            f.setCamera(tx + 1.6f, ty + 1.2f, tz - 2.2f, tx, ty, tz, w.toFloat() / h)
            SoftRenderer.render(f, img)
            ImageIO.write(img, "png", File(dir, "$name.png"))
        }

        val backyard = Levels.all.indexOfFirst { it.look == Look.BACKYARD }
        val yard = start(herc = true, level = backyard, buddy = true)
        run(yard, 0.3f)
        shot(yard, "10-backyard-start")
        place(yard, -3f, 12f, 2.6f)
        run(yard, 0.5f)
        shot(yard, "10-backyard-pool")
        place(yard, -4f, -6f, -2.3f)
        run(yard, 0.5f)
        shot(yard, "10-backyard-patio")

        val woods = start(herc = false, level = Levels.all.indexOfFirst { it.look == Look.AUTUMN }, buddy = true)
        run(woods, 0.3f)
        shot(woods, "11-woods-start")
        place(woods, -15f, 10f, 0.9f)
        run(woods, 0.4f)
        shot(woods, "11-woods-mound")
        val wb = woods.balls.first()
        place(woods, wb.x + 4f, wb.z + 3f, -2.2f)
        run(woods, 0.4f)
        shot(woods, "11-woods-ball")
        place(woods, wb.x, wb.z, 1.2f)
        woods.input.stickY = 1f
        run(woods, 0.6f)
        woods.input.stickY = 0f
        shot(woods, "11-woods-zoomies")

        val snow = start(herc = true, level = snowLevel(), buddy = true)
        run(snow, 0.3f)
        shot(snow, "12-snow-start")
        place(snow, -9f, 3.5f, 1.2f)
        run(snow, 0.4f)
        shot(snow, "12-snow-pond")
        place(snow, -6f, -3.5f, 3.3f)
        run(snow, 0.4f)
        shot(snow, "12-snow-snowman")

        val b = start(herc = false, level = 2)
        place(b, 2f, 0f, 0.4f)
        run(b, 0.2f)
        shot(b, "7-beach")

        val n = start(herc = true, level = 3)
        val raccoon = n.critters.first { it.kind == Kind.RACCOON }
        place(n, raccoon.x - 3f, raccoon.z + 4f, 2.5f)
        run(n, 0.2f)
        shot(n, "8-night")
    }
}

private data class Quint(val a: String, val b: Game3D, val c: Float, val d: Float, val e: Float)
