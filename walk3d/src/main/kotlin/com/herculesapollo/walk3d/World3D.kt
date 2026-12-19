package com.herculesapollo.walk3d

import com.herculesapollo.walk.Kind
import com.herculesapollo.walk.WalkTune

/** Colors and lighting for a level. */
enum class Look(
    val skyTop: Int, val fog: Int, val ground: Int, val path: Int,
    val ambient: Float, val sun: Float, val night: Boolean, val tune: WalkTune,
) {
    PARK(0xFF5FA8F5.toInt(), 0xFFCDE9FF.toInt(), 0xFF5DBB4A.toInt(), 0xFFD8C8A8.toInt(), 0.62f, 0.5f, false, WalkTune.DAY),
    STREET(0xFF7FC0FF.toInt(), 0xFFE4F4FF.toInt(), 0xFF66C152.toInt(), 0xFF8A8A92.toInt(), 0.62f, 0.5f, false, WalkTune.DAY),
    BEACH(0xFF4FC0FF.toInt(), 0xFFD2F4FF.toInt(), 0xFFF2D49B.toInt(), 0xFFB98A5A.toInt(), 0.66f, 0.45f, false, WalkTune.DAY),
    NIGHT(0xFF0A1530.toInt(), 0xFF1B2850.toInt(), 0xFF2A5A38.toInt(), 0xFF5A5664.toInt(), 0.5f, 0.3f, true, WalkTune.NIGHT),
    BACKYARD(0xFF7EC3F2.toInt(), 0xFFE3F1F8.toInt(), 0xFF6DB33F.toInt(), 0xFFC9C6C0.toInt(), 0.64f, 0.48f, false, WalkTune.DAY),
    /** Golden afternoon light in the woods, with the leaves turning. */
    /** Fresh snow under a pale winter sky. */
    SNOW(0xFF9CC4EA.toInt(), 0xFFEFF5FA.toInt(), 0xFFF1F5F9.toInt(), 0xFFB9C4CE.toInt(), 0.72f, 0.36f, false, WalkTune.DAY),
    AUTUMN(0xFF7FB2E8.toInt(), 0xFFFFE8C8.toInt(), 0xFF9DAA48.toInt(), 0xFF9A7448.toInt(), 0.64f, 0.5f, false, WalkTune.DAY),
}

enum class PropType {
    TREE, BUSH, BENCH, FENCE, BIN, HOUSE, HOME, LAMP, UMBRELLA, SANDCASTLE, HYDRANT, FLOWERS, ROCK, HOLE, HEDGE, WATER, PATH,
    /** The backyard: the pool behind its mesh fence, the dog cot, the wicker loveseat, the toy car, palms, sprinklers and the white vinyl fence. */
    POOL, COT, COUCH, TOYCAR, PALM, SPRINKLER, VINYL,
    LOG,
    /** A frozen pond: slippery! */
    ICE,
}

/**
 * A piece of scenery at ([x], [z]). [w] and [d] are its size along x and z where that
 * matters (fences, hedges, paths, houses); [color] varies houses.
 */
class Prop(val type: PropType, val x: Float, val z: Float, val w: Float = 0f, val d: Float = 0f, val color: Int = 0)

/** A solid, axis-aligned box from the ground up to [top]: it blocks you and you can stand on it. */
class Solid(val x0: Float, val x1: Float, val z0: Float, val z1: Float, val top: Float, val bouncy: Boolean = false)

/** Where a critter starts, and its hiding place or perch. */
class Spawn(val kind: Kind, val x: Float, val z: Float, val hx: Float = x, val hz: Float = z, val perch: Float = 0f)

/** One 3D level, built fresh each time it starts. [half] is how far the play area reaches from the middle. */
class Level(val def: LevelDef) {
    val props = ArrayList<Prop>()
    val solids = ArrayList<Solid>()
    val spawns = ArrayList<Spawn>()
    val treats = ArrayList<FloatArray>()
    /** Dirt mounds (x, z) with a bone buried under each: run over one to dig it up. */
    val digs = ArrayList<FloatArray>()
    /** Tennis balls (x, z): grab one for the zoomies. */
    val balls = ArrayList<FloatArray>()
    /** Snowmen (x, z) to knock over. */
    val snowmen = ArrayList<FloatArray>()
    /** Frozen ponds, each (x0, x1, z0, z1): the dogs skid about on them. */
    val ice = ArrayList<FloatArray>()
    /** Lawn sprinklers (x, z). */
    val sprinklers = ArrayList<FloatArray>()
    /** The loop the bikes ride around. */
    val bikeLoop = ArrayList<FloatArray>()
    var bikes = 0
    var homeX = 0f
    var homeZ = 0f
    /** Where this level's squeaky toy is hidden ([toyY] is how high up), or NaN for none. */
    var toyX = Float.NaN
    var toyY = 0f
    var toyZ = 0f

    fun toy(x: Float, z: Float, y: Float = 0f) { toyX = x; toyY = y; toyZ = z }

    /** Where you start, and which way you face. */
    var startX = 0f
    var startZ = 0f
    var startYaw = 0f
    val half get() = def.half

    fun tree(x: Float, z: Float, squirrel: Boolean = true) {
        props += Prop(PropType.TREE, x, z)
        solids += Solid(x - 0.32f, x + 0.32f, z - 0.32f, z + 0.32f, 40f)
        if (squirrel) spawns += Spawn(Kind.SQUIRREL, x + 1.6f, z + 0.8f, x, z)
    }

    fun bush(x: Float, z: Float) { props += Prop(PropType.BUSH, x, z) }

    fun bench(x: Float, z: Float) {
        props += Prop(PropType.BENCH, x, z)
        solids += Solid(x - 0.9f, x + 0.9f, z - 0.3f, z + 0.3f, 0.5f)
    }

    /** A fence [len] long, running along x (or along z if [alongZ]), with a cat on top if [cat]. */
    fun fence(x: Float, z: Float, len: Float, alongZ: Boolean = false, cat: Boolean = false) {
        val w = if (alongZ) 0.2f else len
        val d = if (alongZ) len else 0.2f
        props += Prop(PropType.FENCE, x, z, w, d)
        solids += Solid(x - w / 2, x + w / 2, z - d / 2, z + d / 2, FENCE_TOP)
        if (cat) spawns += Spawn(Kind.CAT, x, z, perch = FENCE_TOP)
    }

    fun bin(x: Float, z: Float, raccoon: Boolean = true) {
        props += Prop(PropType.BIN, x, z)
        solids += Solid(x - 0.45f, x + 0.45f, z - 0.45f, z + 0.45f, BIN_TOP)
        if (raccoon) spawns += Spawn(Kind.RACCOON, x, z, perch = BIN_TOP)
    }

    fun house(x: Float, z: Float, w: Float, d: Float, color: Int) {
        props += Prop(PropType.HOUSE, x, z, w, d, color)
        solids += Solid(x - w / 2, x + w / 2, z - d / 2, z + d / 2, 40f)
    }

    /** Your house: the door faces +z. Go here once enough critters are chased. */
    fun home(x: Float, z: Float) {
        props += Prop(PropType.HOME, x, z, 6f, 5f)
        solids += Solid(x - 3f, x + 3f, z - 2.5f, z + 2.5f, 40f)
        homeX = x
        homeZ = z + 2.5f + 0.8f
    }

    fun lamp(x: Float, z: Float) {
        props += Prop(PropType.LAMP, x, z)
        solids += Solid(x - 0.12f, x + 0.12f, z - 0.12f, z + 0.12f, 40f)
    }

    fun umbrella(x: Float, z: Float, color: Int) {
        props += Prop(PropType.UMBRELLA, x, z, color = color)
        solids += Solid(x - 1.1f, x + 1.1f, z - 1.1f, z + 1.1f, UMBRELLA_TOP, bouncy = true)
    }

    fun sandcastle(x: Float, z: Float) {
        props += Prop(PropType.SANDCASTLE, x, z)
        solids += Solid(x - 0.8f, x + 0.8f, z - 0.8f, z + 0.8f, 0.7f)
    }

    fun hydrant(x: Float, z: Float) {
        props += Prop(PropType.HYDRANT, x, z)
        solids += Solid(x - 0.2f, x + 0.2f, z - 0.2f, z + 0.2f, 0.7f)
    }

    fun rock(x: Float, z: Float) {
        props += Prop(PropType.ROCK, x, z)
        solids += Solid(x - 0.7f, x + 0.7f, z - 0.7f, z + 0.7f, 0.6f)
    }

    fun flowers(x: Float, z: Float) { props += Prop(PropType.FLOWERS, x, z) }

    fun dig(x: Float, z: Float) { digs += floatArrayOf(x, z) }

    fun snowman(x: Float, z: Float) { snowmen += floatArrayOf(x, z) }

    /** A frozen pond [w] x [d]. */
    fun ice(x: Float, z: Float, w: Float, d: Float) {
        props += Prop(PropType.ICE, x, z, w, d)
        ice += floatArrayOf(x - w / 2, x + w / 2, z - d / 2, z + d / 2)
    }

    fun onIce(x: Float, z: Float) = ice.any { x > it[0] && x < it[1] && z > it[2] && z < it[3] }

    fun ball(x: Float, z: Float) { balls += floatArrayOf(x, z) }

    /** A fallen log to hop over or stand on. */
    fun log(x: Float, z: Float) {
        props += Prop(PropType.LOG, x, z)
        solids += Solid(x - 1.3f, x + 1.3f, z - 0.3f, z + 0.3f, 0.55f)
    }

    /** A pool [w] x [d] behind a mesh safety fence that goes all the way round. */
    fun pool(x: Float, z: Float, w: Float, d: Float) {
        props += Prop(PropType.POOL, x, z, w, d)
        val t = 0.15f
        solids += Solid(x - w / 2, x + w / 2, z - d / 2 - t, z - d / 2 + t, 40f)
        solids += Solid(x - w / 2, x + w / 2, z + d / 2 - t, z + d / 2 + t, 40f)
        solids += Solid(x - w / 2 - t, x - w / 2 + t, z - d / 2, z + d / 2, 40f)
        solids += Solid(x + w / 2 - t, x + w / 2 + t, z - d / 2, z + d / 2, 40f)
    }

    /** The raised dog cot: its mesh is springy. */
    fun cot(x: Float, z: Float) {
        props += Prop(PropType.COT, x, z)
        solids += Solid(x - 0.9f, x + 0.9f, z - 0.6f, z + 0.6f, COT_TOP, bouncy = true)
    }

    /** The wicker loveseat on the patio. */
    fun couch(x: Float, z: Float) {
        props += Prop(PropType.COUCH, x, z)
        solids += Solid(x - 1.2f, x + 1.2f, z - 0.45f, z + 0.45f, 0.55f)
    }

    /** A little purple ride-on car. */
    fun toyCar(x: Float, z: Float) {
        props += Prop(PropType.TOYCAR, x, z)
        solids += Solid(x - 0.5f, x + 0.5f, z - 0.8f, z + 0.8f, 1.1f)
    }

    fun palm(x: Float, z: Float) {
        props += Prop(PropType.PALM, x, z)
        solids += Solid(x - 0.25f, x + 0.25f, z - 0.25f, z + 0.25f, 40f)
    }

    /** A spinning lawn sprinkler: get caught in its spray and you're soaked for a bit. */
    fun sprinkler(x: Float, z: Float) {
        props += Prop(PropType.SPRINKLER, x, z)
        sprinklers += floatArrayOf(x, z)
    }

    /** A lizard basking at ([x], [z]) that runs to ([wx], [wz]) on a wall or fence and climbs it. */
    fun lizard(x: Float, z: Float, wx: Float, wz: Float) { spawns += Spawn(Kind.LIZARD, x, z, wx, wz) }

    /** A frog, with a bush to hide under. */
    fun frog(x: Float, z: Float) {
        spawns += Spawn(Kind.FROG, x, z)
        bush(x + 3f, z + 2f)
    }

    fun path(x: Float, z: Float, w: Float, d: Float) { props += Prop(PropType.PATH, x, z, w, d) }

    fun birds(x: Float, z: Float, n: Int, kind: Kind = Kind.PIGEON) {
        for (i in 0 until n) spawns += Spawn(kind, x + (i % 2) * 0.9f - 0.4f, z + (i / 2) * 0.8f)
    }

    /** A bunny, and the burrow it runs for. */
    fun rabbit(x: Float, z: Float) {
        spawns += Spawn(Kind.RABBIT, x, z, x + 6f, z - 4f)
        bush(x + 6f, z - 4f)
    }

    fun crab(x: Float, z: Float) {
        props += Prop(PropType.HOLE, x + 1.5f, z)
        spawns += Spawn(Kind.CRAB, x, z, x + 1.5f, z)
    }

    fun skunk(x: Float, z: Float) { spawns += Spawn(Kind.SKUNK, x, z) }

    fun treats(x0: Float, z0: Float, x1: Float, z1: Float, n: Int) {
        for (i in 0 until n) {
            val t = if (n == 1) 0.5f else i / (n - 1f)
            treats += floatArrayOf(lerp(x0, x1, t), 0.6f, lerp(z0, z1, t))
        }
    }

    fun bikeLoop(vararg pts: Float, count: Int) {
        for (i in pts.indices step 2) bikeLoop += floatArrayOf(pts[i], pts[i + 1])
        bikes = count
    }

    /** A hedge (or a wall of houses, at the beach the sea) all round the edge of the play area. */
    private fun border() {
        val h = half
        if (def.look == Look.BEACH) {
            props += Prop(PropType.WATER, 0f, h + 30f, 200f, 60f)
        }
        for ((x, z, w, d) in listOf(
            listOf(0f, -h - 0.5f, 2 * h + 2f, 1f), listOf(0f, h + 0.5f, 2 * h + 2f, 1f),
            listOf(-h - 0.5f, 0f, 1f, 2 * h + 2f), listOf(h + 0.5f, 0f, 1f, 2 * h + 2f),
        )) {
            if (def.look == Look.BEACH && z > 0f) continue
            props += Prop(if (def.look == Look.BACKYARD) PropType.VINYL else PropType.HEDGE, x, z, w, d)
        }
    }

    init {
        def.build(this)
        border()
    }

    val total get() = spawns.count { it.kind != Kind.SKUNK }
    /** Critters to chase before heading home: all but a couple. */
    val target get() = (total - 2).coerceAtLeast(1)

    companion object {
        const val FENCE_TOP = 1.2f
        const val BIN_TOP = 1.05f
        const val UMBRELLA_TOP = 2.1f
        const val COT_TOP = 0.45f
    }
}

class LevelDef(val title: String, val look: Look, val half: Float, val par: Float, val build: Level.() -> Unit)

object Levels {
    val all = listOf(
        LevelDef("The Park", Look.PARK, 22f, 75f) {
            startX = 0f; startZ = 14f; startYaw = Math.PI.toFloat()
            home(0f, -19f)
            path(0f, 0f, 3f, 40f); path(0f, 0f, 40f, 3f)
            tree(-8f, -8f); tree(9f, -10f); tree(-12f, 7f); tree(11f, 9f); tree(-4f, -15f); tree(15f, -2f)
            tree(-17f, -3f, squirrel = false); tree(6f, 16f, squirrel = false); tree(-15f, 15f, squirrel = false)
            birds(-5f, 4f, 4); birds(6f, -3f, 4)
            rabbit(-14f, -12f); rabbit(13f, 14f)
            skunk(4f, 6f)
            bench(-3f, 9f); bench(4f, -8f); bench(-9f, 1.8f)
            lamp(2f, 5f); lamp(-2f, -5f); lamp(2f, -14f)
            flowers(-6f, 12f); flowers(8f, 3f); flowers(-11f, -6f); flowers(14f, -14f)
            rock(16f, 6f); rock(-18f, -16f)
            treats(0f, 12f, 0f, 3f, 5); treats(-14f, 0f, -4f, 0f, 5); treats(4f, -1f, 16f, -1f, 5)
            bikeLoop(-18f, -14f, 18f, -14f, 18f, 18f, -18f, 18f, count = 2)
            toy(-18.5f, 18.5f)
            dig(-16f, 10f); dig(7f, -16f); dig(12f, -6f)
            ball(8f, 12f)
        },
        LevelDef("Maple Street", Look.STREET, 22f, 60f) {
            startX = -16f; startZ = 0f; startYaw = (Math.PI / 2).toFloat()
            home(14f, -15f)
            path(0f, 0f, 44f, 5f)
            path(0f, -3.4f, 44f, 1.6f); path(0f, 3.4f, 44f, 1.6f)
            val colors = intArrayOf(0xFF8ECAE6.toInt(), 0xFFF4A261.toInt(), 0xFFE5989B.toInt(), 0xFFB5E48C.toInt(), 0xFFE9C46A.toInt())
            for (i in 0 until 3) house(-15f + i * 9f, -17f, 6f, 5f, colors[i % colors.size])
            for (i in 0 until 5) house(-17f + i * 8.5f, 17f, 6f, 5f, colors[(i + 2) % colors.size])
            fence(-12f, -9f, 6f, cat = true); fence(3f, -9f, 6f, cat = true)
            fence(-6f, 10f, 6f, cat = true); fence(10f, 10f, 6f, cat = true)
            fence(-19f, 10f, 5f, alongZ = true)
            bin(-3f, -6.5f); bin(8f, 6.5f); bin(18f, 6.5f)
            tree(-8f, 7.5f); tree(14f, -7.5f); tree(-17f, -7.5f)
            hydrant(-1f, 5f); hydrant(12f, -5f)
            skunk(5f, -12f); skunk(-12f, 13f)
            birds(0f, 0.5f, 3)
            treats(-14f, 0f, 14f, 0f, 9)
            bikeLoop(-20f, -1.2f, 20f, -1.2f, 20f, 1.2f, -20f, 1.2f, count = 3)
            // Up on a fence: jump for it.
            toy(-8.3f, 10f, Level.FENCE_TOP)
            dig(-8f, -12f); dig(0f, 12f); dig(17f, -8f)
            ball(-18f, -5f)
        },
        LevelDef("Sunny Beach", Look.BEACH, 22f, 80f) {
            startX = 0f; startZ = -16f; startYaw = 0f
            home(-14f, -19f)
            path(0f, -8f, 44f, 2.5f)
            birds(-8f, 4f, 4, Kind.GULL); birds(9f, 8f, 4, Kind.GULL); birds(2f, 14f, 3, Kind.GULL)
            crab(-14f, 10f); crab(-3f, 16f); crab(6f, 2f); crab(15f, 14f); crab(13f, -3f)
            rabbit(-16f, -2f); rabbit(10f, -14f)
            umbrella(-6f, 9f, 0xFFFF5D5D.toInt()); umbrella(4f, 6f, 0xFF4DA3FF.toInt()); umbrella(14f, 4f, 0xFFFFD166.toInt())
            umbrella(-12f, 16f, 0xFF06D6A0.toInt())
            sandcastle(-2f, 3f); sandcastle(10f, 15f)
            rock(-18f, 6f); rock(18f, -10f)
            treats(-16f, -8f, 16f, -8f, 9); treats(-6f, 11f, 4f, 8f, 4)
            bikeLoop(-20f, -8.6f, 20f, -8.6f, 20f, -7.4f, -20f, -7.4f, count = 2)
            // On top of an umbrella: bounce up to it.
            toy(14f, 4f, Level.UMBRELLA_TOP)
            dig(-10f, -3f); dig(7f, 12f); dig(17f, 8f)
            ball(-17f, 13f); ball(5f, -13f)
        },
        LevelDef("Moonlight Walk", Look.NIGHT, 22f, 60f) {
            startX = 0f; startZ = 16f; startYaw = Math.PI.toFloat()
            home(0f, -19f)
            path(0f, 0f, 3f, 40f); path(0f, 4f, 40f, 3f)
            val colors = intArrayOf(0xFF6D8BA8.toInt(), 0xFFA88B6D.toInt(), 0xFF8BA86D.toInt())
            house(-15f, -16f, 6f, 5f, colors[0]); house(14f, -16f, 6f, 5f, colors[1]); house(-15f, 17f, 6f, 5f, colors[2])
            bin(-6f, -6f); bin(7f, -4f); bin(-10f, 10f); bin(12f, 12f)
            fence(-12f, 0f, 6f, cat = true); fence(11f, 1f, 6f, cat = true); fence(6f, 14f, 6f, alongZ = true, cat = true)
            skunk(-5f, 4f); skunk(6f, 7f); skunk(-3f, -12f)
            tree(-16f, 4f); tree(16f, -6f)
            for ((x, z) in listOf(3f to 10f, -3f to 1f, 3f to -8f, -3f to -15f, 12f to 5f, -12f to 6f)) lamp(x, z)
            treats(0f, 14f, 0f, -12f, 9); treats(-16f, 4f, 16f, 4f, 7)
            bikeLoop(-19f, 4f, 19f, 4f, count = 1)
            // Tucked behind a house.
            toy(-20f, -16f)
            dig(-9f, -12f); dig(15f, 8f); dig(-17f, 12f)
            ball(8f, -12f)
        },
        LevelDef("Our Backyard", Look.BACKYARD, 20f, 70f) {
            startX = 0f; startZ = 14f; startYaw = Math.PI.toFloat()
            home(0f, -17f)
            // The patio in front of the house, and the pool deck.
            path(0f, -11.5f, 18f, 5f)
            path(5f, 6f, 15f, 10f)
            pool(5f, 6f, 12f, 7f)
            couch(-6.5f, -11.8f)
            cot(-8f, 2f)
            toyCar(11f, -8f)
            palm(-16.5f, 9f); palm(16.5f, -11f); palm(-15f, -15.5f)
            tree(-12f, 14f); tree(14f, 15f)
            sprinkler(-8f, 10f); sprinkler(11f, -2f)
            // Lizards bask by the walls and fences, and climb them when a dog comes.
            lizard(-17f, 4f, -19.92f, 4f); lizard(17f, -3f, 19.92f, -3f)
            lizard(-3f, -12.5f, -2.2f, -14.42f); lizard(4f, -12.6f, 2.2f, -14.42f)
            lizard(-9f, 17.5f, -9f, 19.92f); lizard(6f, 17f, 6f, 19.92f)
            frog(-2f, 1f); frog(13f, 3f); frog(6f, 12f)
            birds(-3f, 15f, 3)
            flowers(-12f, -6f); flowers(13f, 9f); flowers(-3f, 9f); flowers(8f, -13f)
            treats(-10f, 7f, -2f, 7f, 5); treats(14f, -6f, 14f, 10f, 5); treats(-4f, -9f, 4f, -9f, 4)
            // Behind the loveseat on the patio.
            toy(-9.2f, -12.6f)
            dig(-14f, -3f); dig(16.5f, 11f); dig(-6f, 13f)
            ball(-13f, -10f)
            // The neighbours' houses, over the fence.
            house(-12f, -27f, 10f, 7f, 0xFFEFEAE0.toInt()); house(4f, -28f, 12f, 7f, 0xFFDCD8D0.toInt())
            house(18f, -27f, 9f, 7f, 0xFFE8E2D4.toInt()); house(-6f, 28f, 12f, 7f, 0xFFE5E0D6.toInt())
            house(12f, 28f, 10f, 7f, 0xFFEFEAE0.toInt())
        },
        LevelDef("Autumn Woods", Look.AUTUMN, 24f, 95f) {
            startX = 0f; startZ = 18f; startYaw = Math.PI.toFloat()
            home(0f, -21f)
            path(0f, 0f, 3f, 44f); path(0f, 0f, 44f, 3f)
            tree(-9f, -10f); tree(10f, -14f); tree(-14f, 6f); tree(12f, 8f); tree(17f, -4f); tree(-19f, -13f)
            tree(5f, 14f); tree(-6f, -17f)
            tree(-20f, 17f, squirrel = false); tree(20f, 18f, squirrel = false); tree(21f, -19f, squirrel = false)
            tree(-21f, 2.5f, squirrel = false); tree(8f, -4f, squirrel = false); tree(-5f, 10f, squirrel = false)
            rabbit(-16f, -2.5f); rabbit(12f, 19f); rabbit(5f, -7f)
            // A picnic spot the raccoons have found.
            bin(-6f, 3.5f); bin(7f, 3f)
            bench(-9f, 4f); bench(4f, 5.5f)
            frog(15f, -9f); frog(-13f, 13f)
            birds(3f, 9f, 4); birds(-7f, -4f, 3)
            skunk(-3f, -9f); skunk(9f, 13f)
            log(-12f, -6f); log(14f, 3f); log(-3f, 16f); log(16f, 13f)
            rock(-17f, 9f); rock(3.5f, -12f); rock(19f, -12f)
            flowers(-11f, 17f); flowers(18f, 6f); flowers(-17f, -18f)
            treats(0f, 16f, 0f, 4f, 5); treats(-18f, 0f, -4f, 0f, 6); treats(4f, 0f, 18f, 0f, 6); treats(-12f, -5f, -12f, -5f, 1)
            bikeLoop(-22f, -1f, 22f, -1f, 22f, 1f, -22f, 1f, count = 1)
            // Up on a rock at the far side.
            toy(19f, -12f, 0.6f)
            dig(-18f, 13f); dig(13f, -18f); dig(-8f, -14f); dig(19f, 9f)
            ball(-15f, -16f); ball(10f, 16f)
        },
        LevelDef("Snow Day", Look.SNOW, 23f, 95f) {
            startX = -15f; startZ = 16f; startYaw = (Math.PI * 0.75).toFloat()
            home(13f, -20f)
            path(13f, -9f, 3f, 16f); path(0f, -2.5f, 29f, 3f)
            // The frozen pond in the middle, with pigeons standing about on it.
            ice(-2f, 7f, 16f, 11f)
            birds(-4f, 6f, 4); birds(2f, 9f, 3)
            treats(-8f, 7f, 4f, 7f, 7)
            house(-15f, -18f, 6f, 5f, 0xFFB5543C.toInt()); house(-4f, -19f, 6f, 5f, 0xFF4F7CAC.toInt())
            fence(-10f, -11f, 6f, cat = true); fence(3f, -12f, 6f, cat = true); fence(20f, 4f, 6f, alongZ = true, cat = true)
            bin(-18f, -11f); bin(7f, -15f)
            tree(-19f, 3f); tree(12f, 12f); tree(18f, -6f); tree(-10f, 18f); tree(8f, -6f)
            tree(20f, 19f, squirrel = false); tree(-20f, -5f, squirrel = false); tree(4f, 19f, squirrel = false)
            rabbit(-14f, -4f); rabbit(10f, 4f); rabbit(14f, 20f)
            skunk(17f, 12f)
            snowman(-12f, 2f); snowman(9f, 14f); snowman(-6f, -7f); snowman(17f, 2.5f); snowman(-18f, 11f)
            rock(-12f, 12f); rock(18f, -14f)
            log(6f, -9.5f); log(-16f, -8f)
            lamp(11f, -0.5f); lamp(-8f, -0.5f); lamp(15f, -14f)
            treats(13f, -4f, 13f, -15f, 5); treats(-13f, -2.5f, 9f, -2.5f, 8)
            bikeLoop(-13f, -3.2f, 13f, -3.2f, 13f, -1.8f, -13f, -1.8f, count = 1)
            // Out in the middle of the ice.
            toy(-2f, 10.5f)
            dig(-20f, 19f); dig(20f, -19f); dig(0f, 15.5f); dig(-9f, -15f)
            ball(-20f, -14f); ball(16f, 8f)
        },
    )
}
