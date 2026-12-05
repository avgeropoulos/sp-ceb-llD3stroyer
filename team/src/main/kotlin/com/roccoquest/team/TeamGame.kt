package com.roccoquest.team

import com.roccoquest.game.Body
import com.roccoquest.game.Gfx
import com.roccoquest.game.Music
import com.roccoquest.game.Sound
import com.roccoquest.game.SoundSink
import com.roccoquest.game.Sprites
import com.roccoquest.game.Storage
import com.roccoquest.game.Voice
import com.roccoquest.game.TILE
import com.roccoquest.game.VIEW_H
import com.roccoquest.game.argb
import com.roccoquest.game.gradientStops
import com.roccoquest.game.mixColor
import com.roccoquest.game.shadowText
import com.roccoquest.game.tileOf
import kotlin.math.abs
import kotlin.math.hypot
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sin
import kotlin.random.Random

/**
 * Rocco & Blocky: Team Up!
 *
 * Rocco the plumber, Blocky the miner and a Pokemon partner team up to stop King Krag.
 * You control one of them and the others follow; SWAP switches. Blocky mines ore, the
 * crafting table turns ore into flower powers, pickaxes, supplies, a house and a bed,
 * and sleeping in the bed saves the game into one of three save slots.
 */
class TeamGame(private val input: TeamInput, private val sound: SoundSink, private val storage: Storage = Storage.Memory()) {
    enum class State { TITLE, SLOTS, PICK, INTRO, PLAY, CRAFT, TRADE, SLEEP, OUCH, CLEAR, STICKER, BOOK, VICTORY, HOME, MAP, CONTROLS, PARK, SCENE, GAMES, PLAYERS }

    companion object {
        const val MAX_HEARTS = 5
        /** Width of the title screen's UPDATE button. */
        const val UPDATE_W = 70f
        /** What one coin is worth. */
        const val COIN_VALUE = 2
        /** The states where you're in a level (playing, paused in a menu, or just hurt). */
        private val IN_LEVEL = setOf(State.INTRO, State.PLAY, State.CRAFT, State.TRADE, State.SLEEP, State.OUCH, State.CLEAR)
        /** How fast a BlastCannon shoots you out. */
        const val CANNON_SPEED = 520f
        /** Speeding up on the ground, and stopping or turning around on it (a firmer grip, so it's snappy). */
        const val GROUND_ACCEL = 800f
        const val GROUND_BRAKE = 1300f
        /** Skid dust only above this much of the walking speed (sprinting is 1.5 times it). */
        const val SKID_SPEED = 1.2f
        const val MAX_ARMOR = 5
        const val COST = 5
        /** How many blocks each pickaxe can mine before it breaks (the wooden one never breaks). */
        fun pickDurability(tier: Int) = when (tier) { 2 -> 80; 3 -> 60; 4 -> 150; 5 -> 200; else -> 0 }
        const val SLOTS = 3
        /** Seconds for the Pokemon's SUPER move to recharge. */
        const val SUPER_TIME = 25f
        /** Pokemon can grow up to this level (a little stronger each time, never too strong). */
        const val MON_MAX_LEVEL = 10
        val STICKER_KEYS = (Stickers.all.size + 29) / 30
        val PLUSH_KEYS = (Plushies.all.size + 24) / 25
        val PLUSH_PAGES = (Plushies.all.size + 24) / 25
        const val STICKERS_PER_PAGE = 40
        const val STICKER_PACK_COST = 30
        const val PAINT_COST = 25
        const val STAR_TIME = 10f
        /** Metal Rocco is heavy: his jumps only go this high (compared with a normal jump). */
        const val METAL_JUMP = 0.92f
        /** How long the Blue Cap lasts. */
        const val GHOST_TIME = 15f
        /** Width of the BACK button in the top left corner of the menus. */
        const val BACK_W = 56f
        /** Push into a wall this long with the Blue Cap and you slip through. */
        const val GHOST_PUSH = 0.25f
        /** The thickest wall the Blue Cap can slip through, in tiles. */
        const val GHOST_WALL = 8
        /** Seconds of air underwater before the team starts losing hearts. */
        const val AIR_MAX = 30f
        const val POSEIDON_COST = 50
        const val WAVE_TIME = 2.4f
        const val BONUS_TIME = 30f
        /** How long LEVEL CLEAR! shows, and OH NO! (the circle wipe closes in their last moment). */
        const val CLEAR_TIME = 3.4f
        /** Long jumps in a row (each within `BLJ_CHAIN_GAP` s of the last) that make the BLJ ready. */
        const val BLJ_CHAIN = 3
        const val BLJ_CHAIN_GAP = 1.4f
        const val BLJ_START = 320f
        /** Speed each LONG JUMP press adds while zooming backwards, and the top speed (px/s). */
        const val BLJ_PUSH = 95f
        const val BLJ_MAX = 900f
        const val BLJ_MAX_TIME = 10f
        val FIREWORK_COLORS = intArrayOf(0xFFFF4A4A.toInt(), 0xFF4AD0FF.toInt(), 0xFFFFE14D.toInt(), 0xFF7CF05A.toInt(), 0xFFE060FF.toInt(), 0xFFFF9A3A.toInt())
        const val OUCH_TIME = 2.2f
        /** A ? block that's hit hops up this high (less than half a block: Team Up! 3D finds blocks by their spot). */
        const val HOP_HEIGHT = 5f
        const val HOP_TIME = 0.2f
        const val QUAKE_WARN = 2.2f
        const val CLAW_COST = 30
        const val POSEIDON_LINE = "Είμαι ο Ποσειδώνας! Είμαι ο πιο δυνατός της θάλασσας!"
        const val SCORE_MULT = 3
        const val MAX_PARTICLES = 240
        /** Level start: the smallest gap between two bad guys (World 1, then later), and at most [CROWD_MAX] per [CROWD_WINDOW]. */
        const val CROWD_GAP_W1 = 48f
        const val CROWD_GAP = 64f
        const val CROWD_WINDOW = 320f
        const val CROWD_MAX = 3
        const val MAX_FLOAT_TEXTS = 12
        /** Levels to beat before Cappy can be made. */
        const val CAPPY_LEVELS = 15
        /** After getting hurt, nothing can hurt you again for this long (a bit longer than before). */
        const val HURT_SAFE_TIME = 2.1f
        /** Houses, beds and furniture are bought in the SHOP at home now, not crafted. */
        val TABS = listOf("FLOWERS", "SUPPLIES", "WEAPONS", "BOWS", "ARMOR", "SHIELDS", "WONDER")
        /** How close bad guys have to be for the Black Flower to get them. */
        const val BLACK_RANGE = 170f
        /** Seconds player 2 holds SELECT to send LUGO home. */
        const val LEAVE_HOLD = 1.5f
        /** Where the pause screen's 2 PLAYERS: ON/OFF button is (at the top, above PAUSED). */
        private const val PAUSE_LEAVE_Y = 50f
        /** Global save key: the last 1 PLAYER (1) / 2 PLAYERS (2) choice (that card is picked first next time). */
        const val PLAYERS_KEY = "players"
        /** Where "PLAYER 2: PRESS A BUTTON" waits (under the HUD's top rows). */
        private const val P2_WAIT_Y = 62f
        /** The two players can be this much less than a screen apart before the one behind is pulled along. */
        const val SPREAD_MARGIN = 40f
        /** LUGO holding JUMP falls no faster than this (he's floatier than Rocco). */
        const val LUGO_FLUTTER_FALL = 300f
        /** What can't be made at the crafting table at home (they're used right there in a level). */
        private val NOT_AT_HOME = setOf(Kind.TRAP, Kind.STAR, Kind.MINI, Kind.HOUSE, Kind.BED, Kind.HEART)
    }

    var viewW = 427f
    var state = State.TITLE
        private set
    var time = 0f
        private set
    private var stateT = 0f

    var slot = 0
        private set
    var levelIndex = 0
        private set
    var level = Level(Levels.all[0])
        private set

    val rocco = Hero(Who.ROCCO, 0f, 0f)
    val blocky = Hero(Who.BLOCKY, 0f, 0f)
    val partner = Hero(Who.MON, 0f, 0f)
    /** Everybody, in and out of the world. */
    val allHeroes = listOf(rocco, blocky, partner)
    /** Only one of Rocco or Blocky is out at a time, together with the Pokemon. */
    var heroOut = Who.ROCCO
        private set
    /** The team that's actually out in the world: Rocco OR Blocky, plus the Pokemon (and LUGO, when player 2 plays). */
    val team get() = if (lugoIn) listOf(if (heroOut == Who.BLOCKY) blocky else rocco, partner, lugo)
        else listOf(if (heroOut == Who.BLOCKY) blocky else rocco, partner)
    var mon: Mon
        get() = partner.mon
        private set(value) { partner.mon = value }
    var leaderWho = Who.ROCCO
        private set
    val leader get() = allHeroes.first { it.who == leaderWho }
    val followers get() = team.filter { it.who != leaderWho && it !== lugo }

    // ---------------------------------------------------------------- Player 2 (see Coop.kt)

    /** Player 2's controller (the Android app fills it in; touch is always player 1). */
    val input2 = TeamInput()
    /** Which controller is which player. */
    val padSlots = PadSlots()
    private val p2 = PlayerPad(input2)
    /** LUGO, player 2's hero: Rocco's taller brother. He's not one of [allHeroes] (those are player 1's team). */
    val lugo = Hero(Who.LUGO, 0f, 0f)
    /**
     * 2 PLAYERS was picked (on the 1 PLAYER / 2 PLAYERS screen or the pause screen). Off, it's exactly the
     * one-player game: every controller is player 1 and LUGO never comes.
     */
    val twoPlayers get() = padSlots.twoPlayers
    /** Player 2 is playing (2 PLAYERS is on and the second controller pressed a button). Not saved. */
    var p2Joined = false
        private set
    /** LUGO's own safe time after a hit (the hearts are shared). */
    var lugoInvuln = 0f
        private set
    /** LUGO is riding along with player 1 (in a minecart or a cannon): not out in the level for now. */
    private var lugoHidden = false
    /** How long player 1 has been out of the cart or cannon while LUGO still waits to hop out. */
    private var lugoHideT = 0f
    /** Set while a bad guy touches LUGO, so [hurt] knows it's him that got hit. */
    private var hurtBy: Hero? = null
    /**
     * Who a bad guy's [Foe.touch] is touching: LUGO while he's the one, else the leader (so a shell is kicked
     * away from LUGO, and LUGO standing on a Crusher isn't hurt because of where player 1 is).
     */
    val toucher: Hero get() = hurtBy ?: leader
    /** "PLAYER 2: LUGO JOINED!" and friends, shown on every screen. */
    private var p2Note = ""
    private var p2NoteT = 0f
    /** LUGO is out in the level with the team. */
    val lugoIn get() = p2Joined && !lugoHidden
    /** LUGO at home: where he stands in the room, which way he faces, his walk. */
    private var lugoHomeX = 0f
    private var lugoHomeFacing = 1
    private var lugoHomeAnim = 0f
    /** The crafting table at home is open. */
    var homeCraft = false
        private set

    val foes = ArrayList<Foe>()
    private val things = ArrayList<Thing>()
    private val pending = ArrayList<Thing>()
    private val particles = ArrayList<Particle>()
    private val frogSpots = ArrayList<Int>()

    // Team stats
    var hearts = MAX_HEARTS
        private set
    var armor = 0
        private set
    var invuln = 0f
        private set
    var starT = 0f
    /**
     * BLJ (backwards long jump): three long jumps in a row (`bljChain`) make it ready (`bljReady`); the next long jump
     * zooms Rocco BACKWARDS (`bljOn`), and every LONG JUMP press makes him faster (`bljSpeed`). He bounces off walls,
     * knocks bad guys flying and can only kind of be steered.
     */
    var bljOn = false
        private set
    var bljReady = false
        private set
    var bljSpeed = 0f
        private set
    var bljChain = 0
        private set
    private var bljLastLong = -9f
    private var bljDir = -1
    private var bljT = 0f
    private var bljIdle = 0f
    private var bljTrailT = 0f
        private set
    var coins = 0
    /** A Long, so even huge scores never wrap around to negative numbers. */
    var score = 0L
        private set
    val inventory = IntArray(Ore.entries.size)
    var pickTier = 1
        private set
    /** Blocky's equipped sword, and which swords he's made (one bit each). */
    var sword = Sword.NONE
        private set
    private var swordsOwned = 0
    /** The kind of house the team builds, the furniture inside, and the plushies collected (one bit each). */
    var houseType = HouseType.COTTAGE
    /** Every house you've bought (move back into any of them for free). */
    var housesOwned = 1L
    /** The planet your house is on, and the planets you've bought. */
    var homePlanet = HomePlanet.EARTH
    var planetsOwned = 1
        private set
    var furnitureBits = 0L
        private set
    /** Which of the 100 plushies you have. */
    val plushOwned = BooleanArray(Plushies.all.size)
    /** Beds you own (one bit each) and the one in your room. */
    var bedsOwned = 0
        private set
    var bedStyle = BedStyle.RED
        private set
    fun hasBed() = bedsOwned != 0
    fun ownsBed(b: BedStyle) = bedsOwned and (1 shl b.ordinal) != 0
    fun hasFurniture(f: Furniture) = furnitureBits and (1L shl f.ordinal) != 0L
    fun hasPlushie(p: Plushie) = plushOwned[p.id]
    val plushieCount get() = plushOwned.count { it }
    /** Inside the house: is the shop open, and which tab? */
    var homeShop = false
        private set
    /** The Pokemon menu at home: PET, PLAY BALL, TRAIN and SWITCH POKEMON. */
    var monMenu = false
    /** Showing the list of Pokemon to switch to. */
    var monSwitch = false
    /** Choosing which mini game to play (the MINI GAME button). */
    private var gamePick = false
    val monGames = MonGames(this)
    val padConnectedForGames get() = padConnected

    /** A mini game's prize: XP for the Pokemon and some coins. */
    fun rewardMonGame(xp: Int, prize: Int) {
        coins += prize
        gainXp(xp)
        save()
    }

    fun startMonGame(which: MonGame) {
        gamePick = false
        if (which == MonGame.BERRY) { startPark(); return }
        monMenu = false
        val energy = monEnergy > 0
        if (energy) monEnergy--
        monGames.start(which, energy)
        setState(State.GAMES)
        sfx(Sound.POWERUP)
        sound.sayAs("${which.label}!", Voice.MON)
    }
    private var monCursor = 0
    /** How many more times the Pokemon wants to play before it needs a rest (it's refilled by playing a level). */
    var monEnergy = 5
    /** What the Pokemon is doing at home right now ("PET", "BALL", "TRAIN"), and for how long. */
    private var monPlay = ""
    private var monPlayT = 0f
    /** Each Pokemon's experience points (levels 1 to 10). */
    val monXp = IntArray(Mon.entries.size)
    /** The color the house is painted (an index into [Homes.PAINTS]; 0 is its normal look). */
    var houseColor = 0
    /** How many floors the house has (1 to [Homes.MAX_FLOORS]), and which one you're on. */
    var houseFloors = 1
    var homeFloor = 0
        private set
    /** Bouncing on the trampoline. */
    private var homeHopT = 0f
    val housePaint get() = Homes.PAINTS.getOrElse(houseColor) { 0 }
    var shopTab = 0
        private set
    private var shopPage = 0
    /** Inside the house: the plushie collection book, and where you're standing. */
    var plushBook = false
        private set
    private var bookPage = 0
    private var stickerPage = 0
    var homeX = 120f
        private set
    private var homeFacing = 1
    private var homeAnim = 0f
    /** The garden behind the house (the GARDEN button at home). */
    val garden = Garden(this)
    var inGarden = false
        private set
    /** Up on the ROOF (the ladder at the end of the top floor), looking out over the city. */
    var onRoof = false
        private set
    private var fireworksT = 0f
    /** Jack-o'-lanterns carved at the CARVING table, standing in the backyard. */
    val lanterns = ArrayList<Lantern>()
    /** The pumpkin being carved (the carving screen is open). */
    var carver: Carver? = null
        private set
    private var removeArmT = 0f
    private var removeArm: Lantern? = null
    /** The BABY MACHINE turned everyone into babies (toggle it back at the machine). */
    var babyMode = false
    /** The house has an elevator (it goes to every floor and the backyard). */
    var hasElevator = false
    private var elevatorMenu = false
    private var babyZapT = 0f

    /** World map: levels unlocked so far, levels beaten, which world page and which spot is picked. */
    var unlocked = 1
        private set
    private val cleared = BooleanArray(Levels.all.size)
    /** Levels where all 100 coins were grabbed (the 100-COIN STAR). */
    private val coinStars = BooleanArray(Levels.all.size)
    fun hasCoinStar(i: Int) = coinStars.getOrElse(i) { false }
    /** The level coins grabbed so far this time through the level (kept when you go back to a checkpoint). */
    private val coinsTaken = HashSet<Int>()
    /** Fireworks already shot up this level clear (`fireworksFor`). */
    private var fireworksShot = 0
    val levelCoins get() = coinsTaken.size
    /** The 100-COIN STAR was grabbed on this try of the level. */
    private var coinStarTaken = false
    fun isCleared(i: Int) = cleared[i]
    var mapWorld = 0
        private set
    /** The selected spot on the map: a level index, or -1 for home. */
    var mapSel = 0
        private set

    /** The shield Rocco or Blocky carries, and how many more hits it can block. */
    var shieldType = Shield.NONE
        private set
    var shieldHp = 0
        private set
    fun hasSword(s: Sword) = swordsOwned and (1 shl s.ordinal) != 0
    /** Swings left before the sword breaks, and blocks left before the pickaxe breaks. */
    var swordHp = 0
        private set
    var pickHp = 0
        private set
    var power = Power.NONE
        private set
    val flowerLevel = IntArray(Power.entries.size)
    /** The flower Rocco had before a Wonder power-up: a hit knocks the power-up off and he goes back to it. */
    private var powerBefore = Power.NONE
    /**
     * Wonder power-ups a hit knocked off (POOF!): they cost ore to make again (or come back from a power block).
     * A free EQUIP would be a shield that never runs out. Saved as `poofed_<NAME>`.
     */
    private val poofed = BooleanArray(Power.entries.size)
    /** Drill Rocco squatting on a breakable block: counts up to [PowerUps.DRILL_DOWN_TIME], then he drills down. */
    private var drillDownT = 0f

    // Pokemon SUPER move
    var superCharge = 0f
        private set
    var superFlash = 0f
        private set
    private var followZap = 3f

    // House and bed, for the current level only
    private var house: House? = null
    private var bed: Bed? = null

    // Camera, bosses and Wonder
    var camX = 0f
        private set
    /** The smooth level camera ([camX] is where it is this frame). */
    internal val camera = LevelCamera()
    private var camLock: Float? = null
    var shake = 0f
    var boss: Foe? = null
        private set
    private var bossDone = false
    private var bossDoneT = 0f
    var wonder = false
        private set
    /** WONDER TIME from a Wonder Flower (World 13): seconds left, and the flower's surprise. */
    var wonderT = 0f
        private set
    var wonderEffect: WonderEffect? = null
        private set
    private var coinRainT = 0f
    /** When a Talking Flower last spoke out loud (so two never talk over each other). */
    private var lastFlowerVoice = -99f
    private var bannerT = 0f
    private var bannerTitle = ""
    private var bannerSub = ""
    private var frog: Frog? = null
    private var clearNote = ""

    private var respawnX = 0f
    private var respawnY = 0f
    private var safeX = 0f
    private var safeY = 0f
    private var goal: Goal? = null

    /** While the team is in a sunset bonus room, this remembers the level they came from. */
    private class Away(
        val level: Level, val foes: List<Foe>, val things: List<Thing>, val frogSpots: List<Int>, val goal: Goal?,
        val house: House?, val bed: Bed?, val respawnX: Float, val respawnY: Float, val backX: Float, val backY: Float,
    )
    private var away: Away? = null
    val inBonus get() = away != null
    /** Seconds left in the bonus room before the sun goes down. */
    var bonusT = 0f
        private set
    private var portalHit: Portal? = null
    /** A portal the team walked into: the circle closes first (you can still move), then the room changes. */
    private var portalPending: Portal? = null
    private var portalCloseT = 0f

    /** Dash the dino, while Rocco is riding him. */
    var dino: Dino? = null
        private set
    private var flutterT = 0f

    /** Earthquake levels: every so often the ground cracks, then boulders smash it into pits. */
    var quakeLevel = false
        private set
    private var quakeT = 0f
    /** Seconds until the cracked ground caves in, or -1 when there's no quake going on. */
    var quakeWarn = -1f
        private set
    val quakeCols = ArrayList<Int>()
    /** For tests: lets the bot run levels without earthquakes. */
    internal var quakesOn = true

    /** Poseidon's giant wave: where its front is on the screen, and which way it rolls. */
    private var waveS = 0f
    private var waveDir = 1
    private val waveHit = HashSet<Foe>()

    var digDown = false
    /** A butt slam just landed with DOWN still held: the next one starts by itself. */
    private var poundAgain = false
        private set
    private var toast = ""
    private var toastT = 0f
    private var musicOn = true
    var paused = false
        private set
    private var craftTab = 0
    private var eraseArmed = -1
    private var recoverArmed = -1
    private var eraseT = 0f
    private var pickChoice = Mon.SPARKY
    private val prev = BooleanArray(16)

    /** Menu moves from a controller (or keyboard) this frame. */
    private class Nav {
        var left = false; var right = false; var up = false; var down = false; var a = false; var b = false; var lb = false; var rb = false
        /** Player 1's own A (in the house, player 2's A uses whatever LUGO stands at instead). */
        var a1 = false
    }
    private val nav = Nav()

    /** The phone's own BACK button was pressed (set from the app's thread, used on the next update). */
    @Volatile private var backPending = false
    /** BACK this frame: menus go back a screen, a level opens or closes the pause screen. */
    private var backNow = false

    /**
     * The phone's BACK button. Returns false on the title screen, so Android does its usual thing there
     * (the game goes into the background); everywhere else the game handles it.
     */
    fun onBack(): Boolean {
        if (state == State.TITLE) return false
        backPending = true
        return true
    }
    private var slotCursor = 0
    private var stickerCursor = 0
    private var craftCursor = 0
    private var tradeCursor = 0
    private var pauseCursor = 0
    private var shopCursor = 0

    /** Controller setup: the buttons for JUMP, THROW, SWITCH and SUPER (names come from the phone). */
    val padActions = listOf("JUMP", "THROW", "SWITCH", "SUPER")
    val padNames = arrayOf("A", "B", "X", "Y")
    /** Which action the setup screen is waiting for, or -1 when it's showing the summary. */
    var padStep = -1
        private set
    /** Set by the phone when a controller button or stick is used. */
    @Volatile var padConnected = false
    /** For the controller tester: the last button the phone saw, where the stick is, and frames per second. */
    @Volatile var padLastButton = ""
    @Volatile var padLastTime = -10f
    @Volatile var stickX = 0f
    @Volatile var stickY = 0f
    @Volatile var fps = 0
    /** The phone reports a button press for the tester. */
    fun padSaw(name: String) { padLastButton = name; padLastTime = time }
    /** The phone puts the standard buttons back when this is called. */
    var onPadReset: (() -> Unit)? = null

    /** The phone tells us which button was pressed for the action the setup screen asked for. */
    fun padPressed(name: String) {
        if (padStep !in padActions.indices) return
        padNames[padStep] = name
        sfx(Sound.COIN)
        padStep++
        if (padStep >= padActions.size) { padStep = -1; sfx(Sound.ONEUP); toast("Controller ready!") }
    }

    fun openControllerSetup() { padStep = -1; setState(State.CONTROLS) }

    private fun updateControls(tapped: Boolean) {
        if (padStep >= 0) {
            // Waiting for a button: tapping the screen cancels.
            if (tapped && input.tapX >= 0f && stateT > 0.3f) padStep = -1
            return
        }
        if (stateT < 0.3f) return
        if (nav.a || nav.b) { setState(State.TITLE); return }
        if (!tapped || input.tapX < 0f) return
        val y = input.tapY
        when {
            y in 168f..192f && input.tapX < viewW / 2 -> { padStep = 0; sfx(Sound.KICK) }
            y in 168f..192f -> { onPadReset?.invoke(); sfx(Sound.KICK); toast("Standard buttons: A jump, B throw, X switch, Y super") }
            y in 200f..226f -> setState(State.TITLE)
        }
    }

    private fun renderControls(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF1A1A2E.toInt())
        gfx.shadowText("CONTROLLER", viewW / 2, 26f, 16f, 0xFFFFD21F.toInt(), 1)
        gfx.shadowText(if (padConnected) "Controller found!" else "Connect a controller (like a Switch Pro Controller) with Bluetooth", viewW / 2, 42f, 7f, if (padConnected) 0xFF7FE07F.toInt() else 0xFFDDDDDD.toInt(), 1)
        if (padStep >= 0) {
            gfx.shadowText("Press the button you want for", viewW / 2, 96f, 10f, white, 1)
            gfx.shadowText(padActions[padStep], viewW / 2, 126f, 22f, solidRainbow(time * 0.5f), 1)
            gfx.shadowText("(tap the screen to stop)", viewW / 2, 150f, 7f, 0xFFAAAAAA.toInt(), 1)
            return
        }
        val rows = padActions.indices.map { "${padActions[it]}" to padNames[it] } + listOf(
            "MOVE" to "D-PAD or STICK", "DUCK / SLAM" to "DOWN", "SPRINT" to "DOUBLE-TAP SIDEWAYS",
            "PAUSE / CRAFT" to "+ / -", "TNT / LONG JUMP" to "L / R", "BLACK FLOWER / POSEIDON" to "ZL / ZR",
        )
        rows.forEachIndexed { i, (a, b) ->
            val y = 52f + i * 10.5f
            gfx.text(a, viewW / 2 - 8, y + 8, 7f, 0xFFDDEEFF.toInt(), 2)
            gfx.text(b, viewW / 2 + 8, y + 8, 7f, 0xFFFFD21F.toInt(), 0)
        }
        gfx.rect(viewW / 2 - 150, 168f, 140f, 24f, 0xFF2E6BE6.toInt())
        gfx.text("SET MY BUTTONS", viewW / 2 - 80, 184f, 8f, white, 1)
        gfx.rect(viewW / 2 + 10, 168f, 140f, 24f, 0xFF6A6A7A.toInt())
        gfx.text("STANDARD BUTTONS", viewW / 2 + 80, 184f, 8f, white, 1)
        gfx.rect(viewW / 2 - 60, 200f, 120f, 24f, 0xFF2EB84A.toInt())
        gfx.text("DONE", viewW / 2, 216f, 9f, white, 1)
        if (toastT > 0) gfx.shadowText(toast, viewW / 2, 160f, 7f, 0xFF7FE07F.toInt(), 1)
        renderPadTester(gfx)
    }

    /** A little live tester: press a button or move the stick and see what the game gets. */
    private fun renderPadTester(gfx: Gfx) {
        val w = 92f
        val x = viewW - w - 8f
        val y = 50f
        gfx.rect(x, y, w, 108f, 0xFF262640.toInt())
        gfx.text("TEST IT", x + w / 2, y + 10, 7f, 0xFFFFD21F.toInt(), 1)
        // The stick: the dot follows it.
        val cx = x + w / 2
        val cy = y + 34
        gfx.oval(cx - 18, cy - 18, 36f, 36f, 0xFF3C3C5C.toInt())
        val held = input.left || input.right || input.up || input.down
        gfx.oval(cx + stickX.coerceIn(-1f, 1f) * 14 - 5, cy + stickY.coerceIn(-1f, 1f) * 14 - 5, 10f, 10f,
            if (held) 0xFF7FE07F.toInt() else 0xFFDDDDDD.toInt())
        val dir = buildString {
            if (input.left) append("LEFT ")
            if (input.right) append("RIGHT ")
            if (input.up) append("UP ")
            if (input.down) append("DOWN")
        }.trim()
        gfx.text(dir.ifEmpty { "move the stick" }, cx, y + 64, 6f, 0xFFDDDDDD.toInt(), 1)
        val fresh = time - padLastTime < 1.5f
        val action = padNames.indexOf(padLastButton).let { if (it >= 0) padActions[it] else "" }
        gfx.text(if (padLastButton.isEmpty()) "press a button" else padLastButton, cx, y + 80, 9f,
            if (fresh) 0xFF7FE07F.toInt() else 0xFFDDDDDD.toInt(), 1)
        if (action.isNotEmpty()) gfx.text("= $action", cx, y + 90, 6f, 0xFFFFD21F.toInt(), 1)
        if (fps > 0) gfx.text("$fps frames/sec", cx, y + 103, 6f, if (fps in 1..45) 0xFFE53A1E.toInt() else 0xFFAAAAAA.toInt(), 1)
    }

    /** The armor the team is wearing, and how many more hits it can take. */
    var armorType = Armor.NONE
        private set
    var armorHp = 0
        private set
    /** Black Flowers in the bag. */
    var blackFlowers = 0
    private var downE = false
    private var longE = false
    // Double-tap a direction to sprint.
    private var prevDir = 0
    private var lastTapDir = 0
    private var lastTapTime = -1f
    val sprinting get() = leader.sprinting

    // TNT, Poseidon, swimming, minecarts, villagers and Dennis
    var tnt = 0
    var air = AIR_MAX
        private set
    var riding: Minecart? = null
        private set
    /** Sitting in a BlastCannon, waiting to fire. */
    var inCannon: BlastCannon? = null
        private set
    /** Flying out of a cannon (no steering until you land). */
    var cannonFlyT = 0f
        private set
    /** Holding King Krag by the tail (the TAIL SPIN boss). */
    /** The bad guy whose tail the leader is holding (TailKrag, or King Krag in an arena with spike bombs). */
    var grabbing: Foe? = null
    /** ACTION was pressed this frame (for things like grabbing a tail). */
    var actionTap = false
        private set
    var floodT = 0f
        private set
    private var trader: Villager? = null
    private var dogT = 10f
    private val ventT = HashMap<Int, Float>()
    private var spikeT = 0f

    // Stickers: one bit per sticker you own, the three on offer, and what comes next.
    private val stickerOwned = BooleanArray(Stickers.all.size)
    var stickerChoices: List<Int> = emptyList()
        private set
    var stickerPicked = -1
        private set
    private var afterSticker = 0
    fun hasSticker(i: Int) = stickerOwned.getOrElse(i) { false }
    val stickerCount get() = Stickers.all.indices.count { hasSticker(it) }
    /** Seconds left of Tanooki Rocco and of the Wing Cap. */
    var tanookiT = 0f
        private set
    /** Metal Rocco: can't be hurt, and he's so heavy he walks on the sea floor. */
    var metalT = 0f
    /** A bad guy Cappy captured: Rocco is that bad guy (with his cap on) for a while. */
    var capture: Foe? = null
        private set
    var captureKind: CaptureKind? = null
        private set
    private var captureT = 0f
    /** Shellback capture: dashing in a spinning shell. */
    private var captureDashT = 0f
    /** Mega Mushroom: giant Rocco. */
    var megaT = 0f
    /** Propeller Mushroom, and whether the spin-up was used in this jump. */
    var propT = 0f
    private var propUsed = false

    /** Rocco can't be hurt while spinning in the blue shell (and just after). */
    private var shellSafeT = 0f
    /** Blocky's bow (made at the crafting table, BOWS tab). */
    var bow = Bow.NONE
    private var bowCooldown = 0f
    /** Crazy mushrooms (in boss fights): giant fireballs or ice balls for a while. */
    var crazyFireT = 0f
    var crazyIceT = 0f
        private set
    val metal get() = metalT > 0f
    /** Blue Cap: Rocco is almost invisible, can't be hurt, and slips through walls. */
    var ghostT = 0f
    val ghost get() = ghostT > 0f
    /** How long ghost Rocco has been pushing into a wall (he slips through after [GHOST_PUSH] s). */
    private var ghostPushT = 0f
    var wingT = 0f
        private set
    /** Seconds left of Mini Rocco. */
    var miniT = 0f
        private set

    fun sfx(s: Sound) = sound.play(s)
    fun spawn(t: Thing) { pending += t }
    fun puff(x: Float, y: Float) { particles += Puff(x, y) }
    /** Dust at the feet, bubbles and coin twinkles (a fixed pool: see [Puffs]). */
    internal val puffs = Puffs()

    // ---------------------------------------------------------------- circle wipes ([Iris])
    private val iris = Iris()
    /** The circle opening on a new picture: seconds so far (-1 = none) and the screen it opens on. */
    private var irisOpenT = -1f
    private var irisOpenIn = State.PLAY
    private var irisFocus = IrisFocus.HERO
    /** PLAY was just tapped on the map: the title card's first moment still shows the map, closing. */
    private var irisFromMap = false
    /** Who was standing on the map then (starting the level always puts Rocco out). */
    private var mapBlocky = false
    /**
     * How long the level's title card has been showing. After PLAY on the map the card only appears once the
     * map's circle has closed, so a tap can't skip it at once and the rocket trip starts from the beginning.
     */
    private val cardT get() = if (irisFromMap) stateT - Iris.CLOSE else stateT
    private enum class IrisFocus { HERO, MAP, CENTER }

    /**
     * Team Up! 3D sets this: it moves a point of the 2D level picture (screen pixels) to where the 3D
     * picture shows it, so the circle wipe closes right on the hero there too.
     */
    var levelToScreen: ((FloatArray) -> Unit)? = null
    private val irisPt = FloatArray(2)

    /** Starts the circle opening on the screen that's showing now. */
    private fun irisOpen(focus: IrisFocus) {
        irisOpenT = 0f
        irisOpenIn = state
        irisFocus = focus
    }

    /** ? blocks that were just hit hop up for a moment: where (x, y) and how long ago. */
    private val hopX = IntArray(4) { -1 }
    private val hopY = IntArray(4)
    private val hopT = FloatArray(4)
    private var hops = 0
    /** Meteor showers and volcano eruptions. */
    val hazards = Hazards()
    /** "Eruption! Jump!" is said right away (not queued behind other talk): a late warning is no warning. */
    internal fun sayWarning(s: String) = sound.sayNow(s, Voice.FROG)
    fun addParticle(p: Particle) { particles += p }
    fun say(x: Float, y: Float, text: String, dur: Float = 1.8f) { particles += Speech(x, y, text, dur) }
    /** Every point is worth [SCORE_MULT] times as much: lots of points! */
    fun addScore(n: Int, x: Float, y: Float) {
        score += n * SCORE_MULT
        particles += FloatText(x, y, (n * SCORE_MULT).toString(), 0xFFFFE14D.toInt())
    }
    private fun points(n: Int) { score += n * SCORE_MULT }

    /**
     * False for spike balls, fire, bombs and the like: bosses and Puffclouds make them over and over, so if
     * knocking them out (or popping them in a bubble) dropped coins, it would be an endless coin farm.
     */
    private fun dropsCoins(f: Foe) = !(f is SpikeBall || f is Flame || f is SonicBoom || f is DragonBall || f is BombBomb)

    /** A bad guy was knocked out: it drops coins (tough ones drop more). */
    fun onFoeDefeated(f: Foe) {
        if (!dropsCoins(f)) return
        val n = when {
            f.maxHp >= 10 -> 5
            f.maxHp >= 4 -> 3
            else -> 1
        }
        repeat(n) { i -> spawn(Coin(f.cx - 8 + (i - (n - 1) / 2f) * 7f, f.y - 4, popping = true)) }
        gainXp(if (f.maxHp >= 10) 3 else 1)
    }

    /** Stomping bad guys one after another without landing scores more and more. */
    private fun stompCombo(h: Hero, f: Foe) {
        h.combo++
        // Doubles each stomp up to 8000 (shifting further would overflow and go negative).
        val bonus = if (h.combo >= 8) 8000 else min(8000, 100 shl (h.combo - 1))
        addScore(bonus, f.cx, f.y - 8)
        if (h.combo >= 2) particles += FloatText(f.cx, f.y - 18, "COMBO x${h.combo}!", solidRainbow(time))
        if (h.combo == 5) {
            healHeart()
            toast("5 STOMPS IN A ROW! +1 HEART")
        }
    }
    private fun toast(s: String) { toast = s; toastT = 2.4f }

    fun iceBurst(x: Float, y: Float) {
        repeat(8) {
            val a = it * 0.785f
            particles += Sparkle(x, y, kotlin.math.cos(a) * 70f, sin(a) * 70f, 0xFFBFF4FF.toInt())
        }
    }

    private fun debris(tx: Int, ty: Int, color: Int, n: Int = 4) {
        val x = tx * TILE + 8f
        val y = ty * TILE + 8f
        repeat(n) { particles += Bit(x, y, Random.nextFloat() * 160 - 80, -Random.nextFloat() * 220 - 60, color) }
    }

    // ======================================================================== Save slots

    private fun key(name: String, s: Int = slot) = "slot${s}_$name"

    /** The level a save slot is on, or -1 if it's empty. */
    fun slotLevel(s: Int) = storage.load(key("level", s)) - 1
    fun slotMon(s: Int): Mon = Mon.entries.getOrElse(storage.load(key("mon", s)) - 1) { Mon.SPARKY }
    fun slotSlept(s: Int) = storage.load(key("bedLevel", s)) > 0

    /** Kept for older callers: the level of the most recently played slot. */
    val savedLevel get() = slotLevel(slot)

    /**
     * The app is going into the background (or Android is closing it to install an update): save the file being
     * played, so nothing is lost if the game doesn't come back. Nothing to save on the title or file screens.
     */
    fun saveOnPause() {
        if (state in setOf(State.TITLE, State.SLOTS, State.PICK, State.PLAYERS, State.CONTROLS, State.SCENE)) return
        save()
    }

    private fun save() {
        storage.save(key("level"), levelIndex + 1)
        storage.save(key("mon"), mon.ordinal + 1)
        Ore.entries.forEach { storage.save(key("ore_${it.name}"), inventory[it.ordinal]) }
        Power.entries.forEach { storage.save(key("flower_${it.name}"), flowerLevel[it.ordinal]) }
        PowerUps.ALL.forEach { storage.save(key("poofed_${it.name}"), if (poofed[it.ordinal]) 1 else 0) }
        storage.save(key("pick"), pickTier)
        storage.save(key("power"), power.ordinal)
        storage.save(key("coins"), coins)
        storage.save(key("armor"), armor)
        storage.save(key("tnt"), tnt)
        // 30 stickers per number: "stk0", "stk1"... (older saves used "stickersLo"/"stickersHi")
        for (k in 0 until STICKER_KEYS) storage.save(key("stk$k"), (0 until 30).sumOf { b -> if (hasSticker(k * 30 + b)) 1 shl b else 0 })
        storage.save(key("stickersLo"), 0)
        storage.save(key("stickersHi"), 0)
        for (m in Mon.entries) storage.save(key("monXp${m.ordinal}"), monXp[m.ordinal])
        storage.save(key("houseColor"), houseColor)
        storage.save(key("floors"), houseFloors)
        storage.save(key("baby"), if (babyMode) 1 else 0)
        storage.save(key("elevator"), if (hasElevator) 1 else 0)
        for (f in 0 until Homes.MAX_FLOORS) {
            storage.save(key("bld${f}n"), blocks[f].size)
            blocks[f].entries.forEachIndexed { i, (c, b) -> storage.save(key("bld${f}_$i"), 1 + c + b.ordinal * 100_000) }
        }
        storage.save(key("outfits"), outfitsOwned)
        storage.save(key("skins"), skinsOwned)
        storage.save(key("costumes"), costumesOwned)
        storage.save(key("outfit"), Style.rocco.ordinal)
        storage.save(key("skin"), Style.blocky.ordinal)
        storage.save(key("costume"), (Style.monCostume?.ordinal ?: -1) + 1)
        saveScenesSeen()
        storage.save(key("decorN"), decor.size)
        decor.forEachIndexed { i, d -> storage.save(key("decor_$i"), Decor.pack(d)) }
        storage.save(key("decorV"), 3)
        storage.save(key("jolN"), lanterns.size)
        lanterns.forEachIndexed { i, l ->
            storage.save(key("jol${i}x"), l.x.toInt())
            for (r in 0 until Pumpkins.GH) storage.save(key("jol${i}_$r"), l.rows[r])
        }
        garden.save()
        storage.save(key("bow"), bow.ordinal)
        for (f in Furniture.entries) storage.save(key("fpos${f.ordinal}"), furnPos[f.ordinal])
        storage.save(key("swords"), swordsOwned)
        storage.save(key("swordHp"), swordHp)
        storage.save(key("pickHp"), pickHp)
        storage.save(key("armorType"), armorType.ordinal)
        storage.save(key("armorHp"), armorHp)
        storage.save(key("blackFlowers"), blackFlowers)
        storage.save(key("sword"), sword.ordinal)
        storage.save(key("shieldType"), shieldType.ordinal)
        storage.save(key("houseType"), houseType.ordinal)
        storage.save(key("houses"), housesOwned.toInt())
        storage.save(key("houses2"), (housesOwned ushr 32).toInt())
        storage.save(key("planet"), homePlanet.ordinal)
        storage.save(key("planets"), planetsOwned)
        storage.save(key("furniture"), (furnitureBits and 0xFFFFFFFFL).toInt())
        storage.save(key("furniture2"), (furnitureBits ushr 32).toInt())
        for (k in 0 until PLUSH_KEYS) storage.save(key("plush$k"), (0 until 25).sumOf { b -> val i = k * 25 + b; if (i < plushOwned.size && plushOwned[i]) 1 shl b else 0 })
        storage.save(key("beds"), bedsOwned)
        storage.save(key("bedStyle"), bedStyle.ordinal)
        storage.save(key("unlocked"), unlocked)
        // One number per world (21 levels each): "clearedLo", "clearedHi", then "cleared2", "cleared3"...
        for (w in 0 until worldCount()) {
            val bits = (0 until WORLD_SIZE).sumOf { k -> val i = w * WORLD_SIZE + k; if (i < cleared.size && cleared[i]) 1 shl k else 0 }
            storage.save(key(clearedKey(w)), bits)
            val starBits = (0 until WORLD_SIZE).sumOf { k -> val i = w * WORLD_SIZE + k; if (i < coinStars.size && coinStars[i]) 1 shl k else 0 }
            storage.save(key("coinStars$w"), starBits)
        }
        storage.save(key("shieldHp"), shieldHp)
        // The house (and bed) belong to the level they were built in.
        val h = house
        storage.save(key("houseLevel"), if (h != null) levelIndex + 1 else 0)
        storage.save(key("houseX"), h?.x?.toInt() ?: 0)
        storage.save(key("houseY"), h?.bottom?.toInt() ?: 0)
        storage.save(key("bed"), if (bed != null) 1 else 0)
    }

    /** Sleeping in the bed remembers exactly where you were. */
    private fun saveAtBed() {
        save()
        storage.save(key("bedLevel"), levelIndex + 1)
        storage.save(key("spotLevel"), 0)
    }

    /** Shows "SAVED!" on the pause screen for a moment. */
    private var savedFlash = 0f

    /** The SAVE GAME button on the pause screen: saves everything, right where the team is standing. */
    fun saveHere() {
        if (away != null) { toast("Finish the bonus room first!"); return }
        save()
        storage.save(key("bedLevel"), 0)
        storage.save(key("spotLevel"), levelIndex + 1)
        storage.save(key("spotX"), safeX.toInt())
        storage.save(key("spotY"), safeY.toInt())
        respawnX = safeX
        respawnY = safeY
        savedFlash = 2f
        sfx(Sound.ONEUP)
    }

    /** True when the file was saved with SAVE GAME (not in a bed). */
    fun slotSpotSaved(s: Int) = storage.load(key("spotLevel", s)) > 0

    private fun loadSlot() {
        Ore.entries.forEach { inventory[it.ordinal] = storage.load(key("ore_${it.name}")) }
        Power.entries.forEach { flowerLevel[it.ordinal] = storage.load(key("flower_${it.name}")) }
        PowerUps.ALL.forEach { poofed[it.ordinal] = storage.load(key("poofed_${it.name}")) > 0 }
        pickTier = storage.load(key("pick")).coerceIn(1, 5)
        power = Power.entries.getOrElse(storage.load(key("power"))) { Power.NONE }
        if (flowerLevel[power.ordinal] == 0) power = Power.NONE
        powerBefore = Power.NONE
        coins = storage.load(key("coins"))
        armor = storage.load(key("armor"))
        tnt = storage.load(key("tnt"))
        val oldBits = (storage.load(key("stickersLo")).toLong() and 0xFFFFFFFFL) or (storage.load(key("stickersHi")).toLong() shl 32)
        stickerOwned.fill(false)
        for (i in 0 until 64) if (oldBits and (1L shl i) != 0L && i < stickerOwned.size) stickerOwned[i] = true
        for (k in 0 until STICKER_KEYS) {
            val bits = storage.load(key("stk$k"))
            for (b in 0 until 30) if (bits and (1 shl b) != 0 && k * 30 + b < stickerOwned.size) stickerOwned[k * 30 + b] = true
        }
        for (m in Mon.entries) monXp[m.ordinal] = storage.load(key("monXp${m.ordinal}"))
        // Each evolution line shares one level (kept on its first form). Older saves kept it per Pokemon.
        for (line in MON_LINES) monXp[line[0].ordinal] = line.maxOf { monXp[it.ordinal] }
        houseColor = storage.load(key("houseColor")).coerceIn(0, Homes.PAINTS.lastIndex)
        houseFloors = storage.load(key("floors")).coerceIn(1, Homes.MAX_FLOORS)
        bow = Bow.entries.getOrElse(storage.load(key("bow"))) { Bow.NONE }
        for (f in Furniture.entries) furnPos[f.ordinal] = storage.load(key("fpos${f.ordinal}"))
        monEnergy = 5
        swordsOwned = storage.load(key("swords"))
        armorType = Armor.entries.getOrElse(storage.load(key("armorType"))) { Armor.NONE }
        armorHp = storage.load(key("armorHp"))
        if (armorHp <= 0) armorType = Armor.NONE
        blackFlowers = storage.load(key("blackFlowers"))
        sword = Sword.entries.getOrElse(storage.load(key("sword"))) { Sword.NONE }
        if (!hasSword(sword)) sword = Sword.NONE
        // Older saves didn't track wear: their tools start out brand new.
        swordHp = storage.load(key("swordHp")).let { if (it <= 0) sword.durability else it }
        pickHp = storage.load(key("pickHp")).let { if (it <= 0) pickDurability(pickTier) else it }
        shieldType = Shield.entries.getOrElse(storage.load(key("shieldType"))) { Shield.NONE }
        houseType = HouseType.entries.getOrElse(storage.load(key("houseType"))) { HouseType.COTTAGE }
        housesOwned = (storage.load(key("houses")).toLong() and 0xFFFFFFFFL) or (storage.load(key("houses2")).toLong() shl 32) or 1L or (1L shl houseType.ordinal)
        homePlanet = HomePlanet.entries.getOrElse(storage.load(key("planet"))) { HomePlanet.EARTH }
        planetsOwned = storage.load(key("planets")) or 1 or (1 shl homePlanet.ordinal)
        furnitureBits = (storage.load(key("furniture")).toLong() and 0xFFFFFFFFL) or (storage.load(key("furniture2")).toLong() shl 32)
        plushOwned.fill(false)
        for (k in 0 until PLUSH_KEYS) {
            // Older saves kept their first 20 plushies in "plushies": the same ones come first now.
            val bits = storage.load(key("plush$k")) or (if (k == 0) storage.load(key("plushies")) else 0)
            for (b in 0 until 25) if (bits and (1 shl b) != 0 && k * 25 + b < plushOwned.size) plushOwned[k * 25 + b] = true
        }
        bedsOwned = storage.load(key("beds"))
        bedStyle = BedStyle.entries.getOrElse(storage.load(key("bedStyle"))) { BedStyle.RED }
        for (w in 0 until worldCount()) {
            val bits = storage.load(key(clearedKey(w)))
            for (k in 0 until WORLD_SIZE) { val i = w * WORLD_SIZE + k; if (i < cleared.size) cleared[i] = bits and (1 shl k) != 0 }
            val starBits = storage.load(key("coinStars$w"))
            for (k in 0 until WORLD_SIZE) { val i = w * WORLD_SIZE + k; if (i < coinStars.size) coinStars[i] = starBits and (1 shl k) != 0 }
        }
        // Older saves: everything up to the saved level is open (and the ones before it beaten).
        val lv = storage.load(key("level"))
        unlocked = maxOf(storage.load(key("unlocked")), lv, 1).coerceAtMost(Levels.all.size)
        for (i in 0 until lv - 1) cleared[i] = true
        // A beaten level always opens the next one. (Games that beat the old last level, before World 13
        // was added, saved "unlocked" at the old end of the game: this opens World 13 for them.)
        val lastBeaten = cleared.lastIndexOf(true)
        if (lastBeaten >= 0) unlocked = maxOf(unlocked, minOf(Levels.all.size, lastBeaten + 2))
        shieldHp = storage.load(key("shieldHp"))
        if (shieldHp <= 0) shieldType = Shield.NONE
        mon = slotMon(slot)
        garden.load()
        babyMode = storage.load(key("baby")) == 1
        hasElevator = storage.load(key("elevator")) == 1
        // Scenes 32 and up are in a second key (older saves don't have it: those scenes are new to them).
        scenesSeen = (storage.load(key("scenesSeen")).toLong() and 0xFFFFFFFFL) or (storage.load(key("scenesSeen2")).toLong() shl 32)
        // Older saves: every scene played so far (they came in order) counts as seen.
        if (scenesSeen == 0L) for (k in 0 until minOf(20, storage.load(key("scenes")))) scenesSeen = scenesSeen or (1L shl k)
        outfitsOwned = storage.load(key("outfits")) or 1
        skinsOwned = storage.load(key("skins")) or 1
        costumesOwned = storage.load(key("costumes"))
        Style.rocco = RoccoOutfit.entries.getOrElse(storage.load(key("outfit"))) { RoccoOutfit.CLASSIC }
        Style.blocky = BlockySkin.entries.getOrElse(storage.load(key("skin"))) { BlockySkin.CLASSIC }
        Style.monCostume = MonCostume.entries.getOrNull(storage.load(key("costume")) - 1)
        for (f in 0 until Homes.MAX_FLOORS) {
            blocks[f].clear()
            for (i in 0 until storage.load(key("bld${f}n")).coerceIn(0, Build.MAX)) {
                val v = storage.load(key("bld${f}_$i")) - 1
                val b = BuildBlock.entries.getOrNull(v / 100_000) ?: continue
                if (v >= 0 && v % 100_000 < Build.COLS * Build.ROWS) blocks[f][v % 100_000] = b
            }
        }
        decor.clear()
        lanterns.clear()
        for (i in 0 until storage.load(key("jolN")).coerceIn(0, Pumpkins.MAX))
            lanterns += Lantern(IntArray(Pumpkins.GH) { storage.load(key("jol${i}_$it")) }, storage.load(key("jol${i}x")).toFloat())
        val decorVersion = storage.load(key("decorV"))
        for (i in 0 until storage.load(key("decorN")).coerceIn(0, Decor.MAX)) Decor.unpack(storage.load(key("decor_$i")), decorVersion)?.let { decor += it }
    }

    // ---------------------------------------------------------------- Safety copies: erased saves can be recovered

    /** True if file [s] has a safety copy from before it was erased (or started over). */
    fun hasBackup(s: Int) = storage.load("trash${s}_level") > 0

    /** Copies everything in file [s] to its safety copy (replacing an older one). */
    private fun backupSlot(s: Int) {
        val from = "slot${s}_"
        val to = "trash${s}_"
        val keys = storage.keys()
        for (k in keys) if (k.startsWith(to)) storage.save(k, 0)
        for (k in keys) if (k.startsWith(from)) storage.save(to + k.removePrefix(from), storage.load(k))
    }

    /** Erases file [s], but keeps a safety copy first (if there was a game in it). */
    fun eraseWithBackup(s: Int) {
        if (slotLevel(s) >= 0) backupSlot(s)
        eraseSlot(s)
    }

    /** Brings back the safety copy of file [s]. Whatever is in the file now becomes the safety copy (so this can be undone too). */
    fun recoverSlot(s: Int): Boolean {
        if (!hasBackup(s)) return false
        val slotP = "slot${s}_"
        val trashP = "trash${s}_"
        val keys = storage.keys()
        val names = keys.filter { it.startsWith(slotP) }.map { it.removePrefix(slotP) }.toSet() +
            keys.filter { it.startsWith(trashP) }.map { it.removePrefix(trashP) }.toSet()
        for (n in names) {
            val a = storage.load(slotP + n)
            val b = storage.load(trashP + n)
            storage.save(slotP + n, b)
            storage.save(trashP + n, a)
        }
        return true
    }

    fun eraseSlot(s: Int) {
        for (name in listOf("level", "mon", "pick", "power", "coins", "armor", "tnt", "swords", "sword", "armorType", "armorHp", "blackFlowers", "shieldType", "shieldHp", "swordHp", "pickHp", "houseType", "furniture", "furniture2", "plushies", "plush0", "plush1", "plush2", "plush3", "beds", "bedStyle", "unlocked", "clearedLo", "clearedHi", "cleared2", "cleared3", "cleared4", "cleared5", "cleared6", "stickersLo", "stickersHi", "houseColor", "floors", "scenes", "bow", "houseLevel", "houseX", "houseY", "bed", "bedLevel", "spotLevel", "spotX", "spotY", "baby", "seed", "elevator", "decorN", "outfits", "skins", "costumes", "outfit", "skin", "costume", "scenesSeen", "houses", "houses2", "planet", "planets")) {
            storage.save(key(name, s), 0)
        }
        Ore.entries.forEach { storage.save(key("ore_${it.name}", s), 0) }
        Power.entries.forEach { storage.save(key("flower_${it.name}", s), 0) }
        for (k in 0 until STICKER_KEYS) storage.save(key("stk$k", s), 0)
        for (k in 0 until PLUSH_KEYS) storage.save(key("plush$k", s), 0)
        storage.save(key("scenesSeen2", s), 0)
        for (m in Mon.entries) storage.save(key("monXp${m.ordinal}", s), 0)
        for (f in Furniture.entries) storage.save(key("fpos${f.ordinal}", s), 0)
        // Old block entries are ignored once the per-floor count is cleared.
        for (floor in 0 until Homes.MAX_FLOORS) storage.save(key("b3d${floor}n", s), 0)
        storage.save(key("b3dyardn", s), 0); storage.save(key("b3droofn", s), 0)
        // Every world's beaten levels (the list above only knew the first ones).
        for (w in 0 until worldCount()) storage.save(key(clearedKey(w), s), 0)
        for (f in 0 until Homes.MAX_FLOORS) storage.save(key("bld${f}n", s), 0)
        for (i in 0 until Garden.PLOTS) { storage.save(key("plot$i", s), 0); storage.save(key("grow$i", s), 0) }
        for (c in Crop.entries) storage.save(key("food${c.ordinal}", s), 0)
    }

    fun newGame(slot: Int = 0, mon: Mon = Mon.SPARKY) {
        this.slot = slot
        eraseWithBackup(slot)
        this.mon = mon
        inventory.fill(0)
        flowerLevel.fill(0)
        poofed.fill(false)
        pickTier = 1
        power = Power.NONE
        powerBefore = Power.NONE
        coins = 0
        score = 0
        armor = 0
        tnt = 0
        stickerOwned.fill(false)
        monXp.fill(0)
        houseColor = 0
        houseFloors = 1
        bow = Bow.NONE
        furnPos.fill(0)
        monEnergy = 5
        swordsOwned = 0
        swordHp = 0
        pickHp = 0
        armorType = Armor.NONE
        armorHp = 0
        blackFlowers = 0
        sword = Sword.NONE
        shieldType = Shield.NONE
        shieldHp = 0
        houseType = HouseType.COTTAGE
        housesOwned = 1L
        homePlanet = HomePlanet.EARTH
        planetsOwned = 1
        housePicker = false
        furnitureBits = 0L
        garden.load()
        babyMode = false
        hasElevator = false
        decor.clear()
        lanterns.clear()
        carver = null
        carryingDecor = null
        blocks.forEach { it.clear() }
        building = false
        outfitsOwned = 1; skinsOwned = 1; costumesOwned = 0
        scenesSeen = 0L
        theater = false
        Style.rocco = RoccoOutfit.CLASSIC; Style.blocky = BlockySkin.CLASSIC; Style.monCostume = null
        inGarden = false
        onRoof = false
        plushOwned.fill(false)
        bedsOwned = 0
        bedStyle = BedStyle.RED
        unlocked = 1
        cleared.fill(false)
        mapWorld = 0
        mapSel = 0
        levelIndex = 0
        welcomeBackGift()
        startLevel(levelIndex)
    }

    /** The start of World 7 (Winter World): where File 1's game was when it got erased by accident. */
    val giftLevel get() = WORLD_SIZE * 6

    /**
     * One time only (global key `gift2`): File 1's game was lost by accident, so it picks up again at the start of
     * World 7 with 1000 coins and supplies. (The first version, `gift1`, gave 5000 coins at Frosty Peaks: if that was
     * already given, the extra 4000 coins are taken back, but never below 1000.) Returns true if it was given now.
     */
    /**
     * A one-time head start for File 1: start at [level] (an index) with coins, ore, gear and TNT.
     * [key] is the save key that remembers it was given; a new key gives a new head start.
     */
    class HeadStart(
        val level: Int, val coins: Int, val ore: Int, val pickTier: Int, val tnt: Int, val message: String,
        val sword: Sword = Sword.NONE, val armor: Armor = Armor.NONE, val shield: Shield = Shield.NONE,
        val key: String = "start3d",
    )

    /**
     * Set by Team Up! 3D: instead of the World 7 present, File 1 gets this head start once (global key
     * [HeadStart.key]), so the 3D game picks up about where the 2D one was.
     */
    var headStart: HeadStart? = null

    private fun giveHeadStart(h: HeadStart): Boolean {
        if (slot != 0 || storage.load(h.key) != 0) return false
        storage.save(h.key, 1)
        // The 2D game's World 7 present never comes on top of this.
        storage.save("gift1", 1)
        storage.save("gift2", 1)
        unlocked = maxOf(unlocked, h.level + 1)
        for (i in 0 until h.level) cleared[i] = true
        levelIndex = h.level
        coins = maxOf(coins, h.coins)
        Ore.entries.forEach { inventory[it.ordinal] = maxOf(inventory[it.ordinal], h.ore) }
        if (h.pickTier > pickTier) {
            pickTier = h.pickTier
            pickHp = pickDurability(pickTier)
        }
        // Gear only ever gets better, never swapped for something weaker.
        if (h.sword.damage > sword.damage) { sword = h.sword; swordHp = h.sword.durability }
        if (h.armor.durability > armorType.durability) { armorType = h.armor; armorHp = h.armor.durability }
        if (h.shield.durability > shieldType.durability) { shieldType = h.shield; shieldHp = h.shield.durability }
        tnt = maxOf(tnt, h.tnt)
        hearts = MAX_HEARTS
        save()
        sound.sayAs("Let's-a go!", Voice.HERO)
        toast(h.message)
        return true
    }

    private fun welcomeBackGift(): Boolean {
        headStart?.let { return giveHeadStart(it) }
        if (slot != 0 || storage.load("gift2") != 0) return false
        val hadFirst = storage.load("gift1") != 0
        storage.save("gift1", 1)
        storage.save("gift2", 1)
        if (unlocked < giftLevel + 1) {
            unlocked = giftLevel + 1
            for (i in 0 until giftLevel) cleared[i] = true
        }
        levelIndex = maxOf(levelIndex, giftLevel)
        if (hadFirst) coins = maxOf(1000, coins - 4000)
        else {
            coins += 1000
            Ore.entries.forEach { inventory[it.ordinal] += 50 }
            pickTier = maxOf(pickTier, 3)
            tnt += 10
        }
        hearts = MAX_HEARTS
        save()
        sound.sayAs("Welcome back! Off to Winter World!", Voice.HERO)
        toast(if (hadFirst) "WELCOME BACK to WORLD 7: WINTER WORLD!" else "WELCOME BACK to WORLD 7! 1000 coins, 50 of every ore, an iron pickaxe and 10 TNT!")
        return true
    }

    fun continueGame(slot: Int = this.slot) {
        this.slot = slot
        loadSlot()
        score = 0
        val lv = slotLevel(slot).coerceIn(0, Levels.all.lastIndex)
        levelIndex = lv
        if (welcomeBackGift()) { val msg = toast; goToMap(levelIndex); toast(msg); return }
        // Back to the world map, standing on the level you were playing.
        goToMap(lv)
    }

    // ======================================================================== Levels

    /** How many fireworks a level clear gets: 1, +1 per 25 coins grabbed, and 5 after beating a boss. */
    fun fireworksFor(): Int = if (bossDone) 5 else 1 + minOf(4, coinsTaken.size / 25)

    private fun setState(s: State) {
        // Coming back to the title picks the next title song, so it changes every now and then.
        if (s == State.TITLE && state != State.TITLE) nextTitleSong()
        // Leaving the house switches the 3D view (and its touch buttons) off.
        if (s != State.HOME && home3d) { home3d = false; TeamControls.mode3d = false }
        state = s
        stateT = 0f
        fireworksShot = 0
        irisFromMap = false
    }

    /** The title songs take turns (remembered between games). */
    private val TITLE_SONGS = listOf(Music.OVERWORLD, Music.FANFARE, Music.DREAMY, Music.ADVENTURE, Music.HEROIC, Music.PARADE)
    var titleSong = TITLE_SONGS[(storage.load("titleSong") % TITLE_SONGS.size + TITLE_SONGS.size) % TITLE_SONGS.size]
        private set
    /** Team Up! 3D sets this to always open with the (sung) TEAM UP! theme song. */
    var titleMusic: Music? = null

    private fun nextTitleSong() {
        val n = storage.load("titleSong") + 1
        storage.save("titleSong", n)
        titleSong = TITLE_SONGS[n % TITLE_SONGS.size]
    }

    fun startLevel(index: Int, fromCheckpoint: Boolean = false, restoreHome: Boolean = false) {
        // Knocked out in a bonus room? Go back to the real level's checkpoint.
        away?.let { respawnX = it.respawnX; respawnY = it.respawnY }
        away = null
        bonusT = 0f
        portalHit = null
        portalPending = null
        puffs.clear()
        hopX.fill(-1); hops = 0
        for (h in allHeroes) { h.resetStretch(); h.againstWall = false }
        jumpBufT = 0f; coyoteT = 0f; actionBufT = 0f; jumpHoldT = 0f; poundAgain = false
        lugoHidden = false; lugoInvuln = 0f
        val keepX = respawnX
        val keepY = respawnY
        val keepHouse = if (index == levelIndex) house else null
        val keepBed = if (index == levelIndex) bed else null
        if (!fromCheckpoint || index != levelIndex) { coinsTaken.clear(); coinStarTaken = false }
        levelIndex = index
        level = Level(Levels.all[index])
        foes.clear(); things.clear(); pending.clear(); particles.clear(); frogSpots.clear()
        boss = null; bossDone = false; wonder = false; camLock = null; frog = null; goal = null
        wonderT = 0f; wonderEffect = null; coinRainT = 0f
        house = null; bed = null
        if (dino != null) dismount()
        riding = null; inCannon = null; cannonFlyT = 0f; grabbing = null; trader = null; floodT = 0f; air = AIR_MAX; dogT = 10f; ventT.clear(); planSpotty(index)
        if (rocco.mini) setMini(false)
        miniT = 0f
        tanookiT = 0f
        metalT = 0f
        ghostT = 0f; ghostPushT = 0f
        wingT = 0f
        megaT = 0f
        propT = 0f
        capture = null; captureKind = null; captureDashT = 0f; wonderForm = false
        drillDownT = 0f; rocco.drillSpin = 0f
        hearts = MAX_HEARTS
        if (power == Power.GRASS) armor = max(armor, 2)
        invuln = 0f
        starT = 0f
        bljOn = false; bljReady = false; bljChain = 0
        leaderWho = Who.ROCCO
        heroOut = Who.ROCCO
        for (ty in 0 until ROWS) for (tx in 0 until level.w) {
            val px = tx * TILE.toFloat()
            val bottom = (ty + 1) * TILE.toFloat()
            when (val c = level.def.rows[ty][tx]) {
                '@' -> { respawnX = px; respawnY = bottom }
                'g' -> foes += Grumbler(px, bottom, false)
                'w' -> foes += Grumbler(px, bottom, true)
                'k' -> foes += Shellback(px, bottom)
                'b' -> foes += Bonehead(px, bottom)
                'v' -> foes += Flapper(px, bottom)
                'J' -> foes += KragJr(px, bottom)
                KRAG_JR_AMBUSH -> foes += KragJr(px, bottom, ambush = true)
                'W' -> foes += KragJr(px, bottom, wonderStyle = true)
                'K' -> foes += KingKrag(px, bottom)
                'Q' -> foes += KingKrag(px, bottom, wonderStyle = true)
                'Y' -> foes += KingKrag(px, bottom, dry = true)
                'G' -> foes += Warden(px, bottom)
                '5' -> foes += Warden(px, bottom, hp = 55)
                '3' -> foes += KingBooHoo(px, bottom)
                '4' -> foes += WitchBoss(px, bottom)
                '2' -> foes += Witch(px, bottom)
                '6' -> foes += Snowman(px, bottom)
                '7' -> foes += Penguin(px, bottom)
                '8' -> foes += HammerHank(px, bottom)
                '9' -> foes += Chompy(px, bottom)
                '0' -> foes += ZoomerLauncher(px, bottom)
                '1' -> foes += Gummy(px, bottom)
                '!' -> foes += RockStarKrag(px, bottom)
                '&' -> foes += TailKrag(px, bottom)
                '{' -> foes += MechaKrag(px, bottom)
                '(' -> foes += Raptor(px, bottom)
                ')' -> foes += Triceratops(px, bottom)
                '[' -> foes += Pterodactyl(px, bottom)
                ']' -> foes += Stegosaurus(px, bottom)
                '_' -> foes += Ankylosaurus(px, bottom)
                '`' -> foes += BabyRex(px, bottom)
                '"' -> things += CappyPickup(px, bottom)
                '-' -> things += WonderFlower(px, bottom, WonderEffect.at(tx, index))
                '\\' -> things += TalkingFlower(px, bottom, tx + index)
                '\'' -> foes += RexKrag(px, bottom)
                '}' -> foes += GalaxyKrag(px, bottom)
                '¥' -> foes += Taxi(px, bottom)
                'ø' -> foes += Meatball(px, bottom)
                'ç' -> foes += Chili(px, bottom)
                '§' -> foes += ChefKrag(px, bottom)
                '+' -> things += SpikeBomb(px, bottom)
                '>' -> things += BlastCannon(px, bottom)
                'Z' -> foes += EnderDragon(px, ty * TILE.toFloat())
                'n' -> foes += Enderman(px, bottom)
                'f' -> foes += Fish(px, bottom)
                'p' -> foes += BombBomb(px, bottom)
                'C' -> foes += EndCrystal(px, bottom)
                'V' -> things += Villager(px, bottom, tx + index * 7)
                'M' -> things += Minecart(px, bottom)
                'c' -> { val k = ty * level.w + tx; if (k !in coinsTaken) things += Coin(px, ty * TILE.toFloat(), key = k) }
                STAR_CHAR -> things += FloatingStar(px, ty * TILE.toFloat())
                BLUE_CAP_CHAR -> things += BlueCapItem(px, ty * TILE.toFloat(), popOut = false)
                '|' -> things += Checkpoint(px, bottom)
                'F' -> things += Goal(px, bottom).also { goal = it }
                'r' -> frogSpots += tx
                'P' -> things += Portal(px, bottom)
                '$' -> things += MetalItem(px, ty * TILE.toFloat(), popOut = false)
                'y' -> things += Dino(px, bottom)
                else -> spawnMonster(c, px, bottom)?.let { foes += it }
            }
        }
        quakeLevel = isQuakeLevel(index)
        hazards.start(index, level.def)
        quakeT = 14f
        quakeWarn = -1f
        quakeCols.clear()
        // Bad guys are tough, and later worlds a little tougher, but never too much
        // (it used to keep climbing and got too hard).
        val tough = minOf(1.4f + 0.1f * (index / WORLD_SIZE), 1.7f)
        for (f in foes) if (!f.boss) f.toughen(tough)
        thinCrowds()
        if (fromCheckpoint) {
            respawnX = keepX
            respawnY = keepY
            things.filterIsInstance<Checkpoint>().forEach { if (it.x <= keepX + 1) it.reached = true }
            keepHouse?.let { house = House(it.x, it.bottom, it.type); things += house!! }
            keepBed?.let { bed = Bed(it.x, it.bottom); things += bed!! }
        }
        // Pick up right where SAVE GAME was pressed.
        val spotSaved = restoreHome && storage.load(key("spotLevel")) == index + 1
        if (spotSaved) {
            respawnX = storage.load(key("spotX")).toFloat()
            respawnY = storage.load(key("spotY")).toFloat()
            things.filterIsInstance<Checkpoint>().forEach { if (it.x <= respawnX) it.reached = true }
        }
        // In a boss rush, a boss behind the checkpoint was already beaten: don't bring it back.
        foes.removeAll { it.boss && it.x + it.w < respawnX }
        placeTeam(respawnX, respawnY)
        // Lost the 100-COIN STAR before grabbing it? It comes back after the checkpoint.
        if (coinsTaken.size >= Levels.COINS_PER_LEVEL && !coinStarTaken) spawnCoinStar()
        snapCamera()
        if (!fromCheckpoint) {
            storage.save(key("spotLevel"), if (spotSaved) index + 1 else 0)
            storage.save(key("bedLevel"), if (restoreHome && storage.load(key("bedLevel")) == index + 1) index + 1 else 0)
            save()
            sound.sayAs(GO_LINES.random(), Voice.HERO)
        }
        setState(State.INTRO)
    }

    private fun placeTeam(x: Float, bottom: Float) {
        for ((i, h) in team.withIndex()) {
            // (LUGO starts right on player 1's spot: that one is always safe to stand on.)
            h.x = (if (h === lugo) x + 2 else x + 2 - i * 18f).coerceAtLeast(2f)
            h.y = bottom - h.h
            h.vx = 0f; h.vy = 0f; h.facing = 1; h.stuck = 0f
            h.resetStretch(); h.againstWall = false
        }
        safeX = x; safeY = bottom
        if (lugoIn) { lugo.crouching = false; lugo.slamming = false; lugo.longJumping = false; p2.reset() }
        // Puffs from where the team was don't follow them somewhere new.
        puffs.clear()
    }

    // ======================================================================== Update

    /** A button that went down since the last frame (even a tap too quick to still be held). */
    private fun edge(i: Int, now: Boolean): Boolean {
        val e = input.wasPressed(i) || (now && !prev[i])
        prev[i] = now
        return e
    }

    /** JUMP pressed a moment before landing still jumps, and so does JUMP just after running off a ledge. */
    private var jumpBufT = 0f
    private var coyoteT = 0f
    /** THROW / MINE pressed while still cooling down happens as soon as it's ready. */
    private var actionBufT = 0f
    /** Every jump goes at least a little way up, even from a very quick tap of the button. */
    private var jumpHoldT = 0f

    fun update(dt: Float) {
        time += dt
        stateT += dt
        if (irisOpenT >= 0f) { irisOpenT += dt; if (irisOpenT >= Iris.OPEN || state != irisOpenIn) irisOpenT = -1f }
        // Spacesuits on during a space walk (and only then).
        Style.spaceSuit = level.def.place == Place.ORBIT && state in IN_LEVEL
        garden.grow(dt)
        if (babyZapT > 0f) babyZapT -= dt
        // Player 2: joining, leaving, and LUGO's buttons for this frame.
        updatePlayer2(dt)
        val jumpE = edge(0, input.jump)
        val swapE = edge(1, input.swap)
        val craftE = edge(2, input.craft)
        backNow = backPending
        backPending = false
        val pauseE = edge(3, input.pause) || (p2Joined && p2.pauseE) || (backNow && state == State.PLAY)
        if (edge(4, input.musicToggle)) musicOn = !musicOn
        val superE = edge(5, input.superMove)
        val actionE = edge(6, input.action)
        // (No grabbing King Krag's tail while a portal is closing: he'd come along into the bonus room.)
        actionTap = actionE && portalPending == null
        val tntE = edge(7, input.tnt)
        val poseidonE = edge(8, input.poseidon)
        val blackE = edge(11, input.blackFlower)
        downE = edge(9, input.down)
        longE = edge(10, input.longJump)
        // Player 2's buttons count as taps at no particular spot in menus too (like player 1's controller).
        val p2Tap = input2.tap && p2Joined
        input2.tap = false
        if (p2Tap && !input.tap) { input.tapX = -1f; input.tapY = -1f }
        val tapped = input.tap || p2Tap
        input.tap = false
        val num = input.numberKey
        input.numberKey = 0
        // Controller / keyboard menu moves. A finger on the screen never counts, because every
        // touch also lands on one of the (invisible in menus) game buttons.
        val pad = !input.touching && !(tapped && input.tapX >= 0f)
        nav.left = edge(12, input.left) && pad
        nav.right = edge(13, input.right) && pad
        nav.up = edge(14, input.up) && pad
        nav.down = downE && pad
        nav.a = jumpE && pad
        nav.b = actionE && pad
        nav.lb = tntE && pad
        nav.rb = longE && pad
        nav.a1 = nav.a
        // Player 2 can move around every menu and pick things too (never with a finger, so no [pad] check).
        if (p2Joined) {
            nav.left = nav.left || p2.leftE
            nav.right = nav.right || p2.rightE
            nav.up = nav.up || p2.upE
            nav.down = nav.down || p2.downE
            nav.a = nav.a || p2.jumpE
            nav.b = nav.b || p2.actionE
            nav.lb = nav.lb || p2.tntE
            nav.rb = nav.rb || p2.longE
        }
        // The phone's BACK works like a controller's B in every menu (in a level it pauses instead, above).
        if (backNow && state != State.PLAY && state != State.MAP) nav.b = true
        // The BACK button in the top left corner of the 1 PLAYER / 2 PLAYERS, file and Pokemon screens.
        if (tapped && input.tapX >= 0f && stateT > 0.3f && (state == State.PLAYERS || state == State.SLOTS || state == State.PICK) &&
            input.tapX < BACK_W + 8f && input.tapY < 28f) {
            sfx(Sound.KICK)
            when (state) {
                State.PLAYERS -> setState(State.TITLE)
                State.SLOTS -> openPlayersMenu()
                else -> setState(State.SLOTS)
            }
            return
        }
        if (toastT > 0) toastT -= dt
        if (eraseT > 0) eraseT -= dt else { eraseArmed = -1; recoverArmed = -1 }

        when (state) {
            State.TITLE -> when {
                stateT < 0.4f -> {}
                craftE || (tapped && input.tapX > viewW - 112f && input.tapY < 28f) -> openControllerSetup()
                tapped && onUpdate != null && input.tapX in 0f..UPDATE_W + 12f && input.tapY in 0f..28f -> onUpdate?.invoke()
                tapped || num > 0 -> openPlayersMenu()
            }
            State.PLAYERS -> updatePlayersMenu(tapped, num)
            State.CONTROLS -> updateControls(tapped)
            State.SLOTS -> updateSlots(tapped, num)
            State.PICK -> updatePick(tapped, num)
            State.INTRO -> if (stateT > 3f || (tapped && cardT > 0.6f)) { setState(State.PLAY); irisOpen(IrisFocus.HERO) }
            State.PLAY -> {
                if (pauseE) { paused = !paused; pauseCursor = 0 }
                // Controller on the pause screen: up/down picks a button, A presses it, B resumes.
                if (paused) {
                    // (A 4th button at the top turns 2 PLAYERS on or off.)
                    val items = 4
                    if (nav.up) pauseCursor = (pauseCursor + items - 1) % items
                    if (nav.down) pauseCursor = (pauseCursor + 1) % items
                    if (nav.b) paused = false
                    if (nav.a) when (pauseCursor) {
                        0 -> { setState(State.BOOK); return }
                        1 -> saveHere()
                        3 -> setPlayers(!twoPlayers, byPad = true)
                        else -> if (away == null) { saveAndExitToMap(); return } else toast("Finish the bonus room first!")
                    }
                    if (tapped && input.tapX >= 0f && input.tapY in PAUSE_LEAVE_Y..(PAUSE_LEAVE_Y + 24f) && abs(input.tapX - viewW / 2) < 80f) {
                        setPlayers(!twoPlayers, byPad = false)
                    }
                }
                // The STICKER BOOK button on the pause screen...
                if (paused && tapped && input.tapY in 136f..162f && abs(input.tapX - viewW / 2) < 80f) { setState(State.BOOK); return }
                // ...SAVE GAME under it...
                if (paused && tapped && input.tapY in 168f..194f && abs(input.tapX - viewW / 2) < 80f) saveHere()
                // ...and SAVE & EXIT TO MAP at the bottom.
                if (paused && tapped && input.tapY in 200f..226f && abs(input.tapX - viewW / 2) < 80f) {
                    if (away == null) { saveAndExitToMap(); return } else toast("Finish the bonus room first!")
                }
                if (savedFlash > 0) savedFlash -= dt
                if (!paused) {
                    if (craftE) { setState(State.CRAFT); sfx(Sound.BUMP) } else {
                        if (tntE) throwTnt()
                        if (poseidonE) callPoseidon()
                        if (blackE) useBlackFlower()
                        play(dt, jumpE, swapE, superE, actionE)
                    }
                }
            }
            State.CRAFT -> {
                padCraft()
                updateCraft(tapped, craftE || pauseE || nav.b, num)
            }
            State.TRADE -> {
                trader?.let { v ->
                    val n = tradesOf(v).size
                    if (nav.up) tradeCursor = (tradeCursor + n - 1) % maxOf(1, n)
                    if (nav.down) tradeCursor = (tradeCursor + 1) % maxOf(1, n)
                    if (nav.a && stateT > 0.2f && tradeCursor < n) doTrade(tradesOf(v)[tradeCursor])
                }
                updateTrade(tapped, pauseE || craftE || nav.b, num)
            }
            State.HOME -> { updateParticles(dt); jumpE3d = jumpE; updateHome(dt, tapped, pauseE || craftE, actionE) }
            State.PARK -> { updateParticles(dt); updatePark(dt, tapped, jumpE || actionE, pauseE || craftE) }
            State.GAMES -> if (monGames.update(dt, viewW, tapped && input.tapX >= 0f, input.tapX, input.tapY, nav.left, nav.right, nav.up, nav.down, nav.a, pauseE || craftE || nav.b)) { setState(State.HOME); sfx(Sound.KICK) }
            State.SCENE -> updateScene(tapped, pauseE || nav.a || nav.b)
            State.MAP -> updateMap(tapped, pauseE, num)
            State.SLEEP -> {
                updateParticles(dt)
                if (stateT > 2.6f) {
                    hearts = MAX_HEARTS
                    bed?.let { respawnX = it.x - 4; respawnY = it.bottom }
                    saveAtBed()
                    toast("Good morning! Game saved in SLOT ${slot + 1}.")
                    sfx(Sound.ONEUP)
                    setState(State.PLAY)
                }
            }
            State.OUCH -> {
                updateParticles(dt)
                if (stateT > OUCH_TIME) startLevel(levelIndex, fromCheckpoint = true)
            }
            State.CLEAR -> {
                updateParticles(dt)
                goal?.let { it.flagY = min(it.h - 30f, it.flagY + 120f * dt) }
                // Fireworks! One for finishing, one more for every 25 coins, and five after a boss.
                if (fireworksShot < fireworksFor() && stateT > 0.35f + fireworksShot * 0.45f) {
                    val fx = camX + viewW * (0.2f + ((fireworksShot * 37) % 7) / 10f)
                    particles += Firework(fx, VIEW_H - 40f, 60f + (fireworksShot * 23) % 50, FIREWORK_COLORS[(levelIndex + fireworksShot) % FIREWORK_COLORS.size])
                    fireworksShot++
                    sfx(if (fireworksShot % 2 == 0) Sound.ZAP else Sound.FIRE)
                }
                if (stateT > CLEAR_TIME) {
                    clearNote = ""
                    offerStickers(if (levelIndex + 1 < Levels.all.size) levelIndex + 1 else -1)
                }
            }
            State.STICKER -> updateStickers(tapped, num)
            State.BOOK -> {
                val pages = (Stickers.all.size + STICKERS_PER_PAGE - 1) / STICKERS_PER_PAGE
                when {
                    nav.left -> stickerPage = (stickerPage + pages - 1) % pages
                    nav.right -> stickerPage = (stickerPage + 1) % pages
                    tapped && input.tapX >= 0f && input.tapY > VIEW_H - 24f && stateT > 0.2f ->
                        stickerPage = if (input.tapX < viewW / 2) (stickerPage + pages - 1) % pages else (stickerPage + 1) % pages
                    (tapped || pauseE || num > 0) && stateT > 0.3f -> setState(State.PLAY)
                }
            }
            State.VICTORY -> {
                updateParticles(dt)
                if (Random.nextFloat() < dt * 12) {
                    particles += Sparkle(Random.nextFloat() * viewW + camX, -4f, 0f, 60f + Random.nextFloat() * 60, solidRainbow(time, Random.nextFloat()))
                }
                if (tapped && stateT > 3f) setState(State.TITLE)
            }
        }
        updateMusic()
    }

    // ---------------------------------------------------------------- Stickers

    /** After a level: offer three stickers to pick from. [next] is the next level, or -1 for the ending. */
    private fun offerStickers(next: Int) {
        afterSticker = next
        if (away == null) {
            val before = clearedCount()
            // A coin bonus for every level beaten (a big one the first time).
            val bonus = if (cleared[levelIndex]) 15 else 40 + (levelIndex / WORLD_SIZE) * 5
            coins += bonus
            toast("LEVEL BONUS: +$bonus coins!")
            cleared[levelIndex] = true
            // A new Pokemon joins every few levels beaten.
            NEW_MONS.firstOrNull { newMonNeeds(it) in (before + 1)..clearedCount() }?.let {
                toast("A wild ${it.label} joined your team! Switch at home.")
                sound.sayAs("A wild ${it.label} joined your team!", Voice.HERO)
            }
            unlocked = maxOf(unlocked, minOf(Levels.all.size, levelIndex + 2))
        }
        stickerPicked = -1
        // Normal stickers come up most; silver, gold, rainbow and midnight ones get rarer and rarer.
        val missing = Stickers.all.indices.filter { !hasSticker(it) }.map { it to Stickers.all[it].style + Random.nextFloat() * 2.5f }.sortedBy { it.second }.map { it.first }
        val pool = if (missing.size >= 3) missing else (missing + Stickers.all.indices.shuffled()).distinct()
        // Beating a boss always offers that boss's shiny sticker.
        val bossChar = level.def.rows.firstNotNullOfOrNull { r -> r.firstOrNull { it in BOSS_CHARS } }
        val bossSticker = bossChar?.let { Stickers.forBoss(it) }?.takeIf { it >= 0 && !hasSticker(it) }
        stickerChoices = (listOfNotNull(bossSticker) + pool).distinct().take(3).shuffled()
        // The Pokemon learns from every level (and lots from a boss), then it's rested and ready to play.
        if (away == null) gainXp(if (bossChar != null) 12 else 4)
        monEnergy = 5
        setState(State.STICKER)
        irisOpen(IrisFocus.CENTER)
        sfx(Sound.ONEUP)
    }

    fun pickSticker(n: Int) {
        if (stickerPicked >= 0 || n !in stickerChoices.indices) return
        val i = stickerChoices[n]
        stickerPicked = i
        stickerOwned[i] = true
        stateT = 0f
        sfx(Sound.POWERUP)
        sound.sayAs("You got the ${Stickers.all[i].name.lowercase()} sticker!", Voice.HERO)
        save()
    }

    private fun stickerCardW() = min(110f, (viewW - 60f) / 3)
    private fun stickerCardX(n: Int) = viewW / 2 - 3 * (stickerCardW() + 14f) / 2 + n * (stickerCardW() + 14f) + 7f

    private fun updateStickers(tapped: Boolean, num: Int) {
        if (stickerPicked < 0) {
            if (num in 1..3) pickSticker(num - 1)
            if (nav.left) { stickerCursor = (stickerCursor + 2) % 3; sfx(Sound.KICK) }
            if (nav.right) { stickerCursor = (stickerCursor + 1) % 3; sfx(Sound.KICK) }
            if (nav.a && stateT > 0.5f) pickSticker(stickerCursor.coerceAtMost(stickerChoices.lastIndex))
            if (tapped && stateT > 0.5f) {
                for (n in stickerChoices.indices) {
                    val x = stickerCardX(n)
                    if (input.tapX in x..(x + stickerCardW()) && input.tapY in 56f..196f) pickSticker(n)
                }
            }
            return
        }
        if (stateT > 2.5f || ((tapped || num > 0) && stateT > 0.8f)) {
            if (afterSticker >= 0) {
                save()
                // Every couple of levels: a short funny scene before the map.
                if (levelIndex % 2 == 1 && funnyScenes) startScene(afterSticker) else goToMap(afterSticker)
            } else {
                setState(State.VICTORY)
                sound.say("Ring ding ding ding! You did it! Ding ding!")
            }
        }
    }

    private fun renderStickers(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xEE1A1438.toInt())
        for (i in 0 until 30) {
            val sx = (i * 61f + time * 20f) % viewW
            gfx.oval(sx, (i * 37f) % VIEW_H, 2f, 2f, 0x66FFFFFF)
        }
        val title = if (stickerPicked < 0) "PICK A STICKER!" else "NEW STICKER!"
        gfx.shadowText(title, viewW / 2, 32f, 16f, solidRainbow(time * 0.4f), 1)
        gfx.shadowText("Sticker book: $stickerCount / ${Stickers.all.size}", viewW / 2, 47f, 8f, 0xFFDDDDDD.toInt(), 1)
        val w = stickerCardW()
        stickerChoices.forEachIndexed { n, i ->
            val picked = stickerPicked == i
            if (stickerPicked >= 0 && !picked) {
                // The ones you didn't pick fade away.
                val x = stickerCardX(n)
                gfx.rect(x, 62f, w, 130f, 0x33FFFFFF)
                return@forEachIndexed
            }
            val bob = if (stickerPicked < 0) sin(time * 3 + n) * 3f else 0f
            val grow = if (picked) min(1f, stateT * 3) * 10f else 0f
            val x = stickerCardX(n) - grow / 2
            Stickers.drawCard(this, gfx, i, x, 62f + bob - grow / 2, w + grow, 130f + grow)
            val st = Stickers.all[i]
            gfx.shadowText(st.rarity.label, x + (w + grow) / 2, 206f + bob, 7f, argb(255, st.rarity.color), 1)
            if (stickerPicked < 0) gfx.text("${n + 1}", x + 6, 74f + bob, 7f, 0xAAFFFFFF.toInt())
        }
        if (padConnected && stickerPicked < 0) padFrame(gfx, stickerCardX(stickerCursor) - 4, 56f, w + 8, 142f)
        val hint = if (stickerPicked < 0) "Tap the one you want!" else "Added to your sticker book! Tap to keep going."
        gfx.shadowText(hint, viewW / 2, 228f, 9f, white, 1)
    }

    private fun renderBook(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF2A1A10.toInt())
        gfx.rect(6f, 6f, viewW - 12f, VIEW_H - 12f, 0xFFE8D8B0.toInt())
        gfx.shadowText("STICKER BOOK  $stickerCount / ${Stickers.all.size}", viewW / 2, 22f, 11f, 0xFFFFD21F.toInt(), 1)
        val cols = 8
        val cw = min(46f, (viewW - 24f) / cols)
        val gx = viewW / 2 - cols * cw / 2
        val pages = (Stickers.all.size + STICKERS_PER_PAGE - 1) / STICKERS_PER_PAGE
        for (k in 0 until STICKERS_PER_PAGE) {
            val i = stickerPage * STICKERS_PER_PAGE + k
            if (i >= Stickers.all.size) break
            Stickers.drawCard(this, gfx, i, gx + (k % cols) * cw + 2, 27f + (k / cols) * 40f, cw - 4, 37f, hasSticker(i))
        }
        gfx.shadowText("< PREV      PAGE ${stickerPage + 1}/$pages      NEXT >", viewW / 2, VIEW_H - 9f, 8f, 0xFFFFD21F.toInt(), 1)
        gfx.text("Tap to close", viewW - 12f, 22f, 6f, 0xFF4A3018.toInt(), 2)
    }

    // ---------------------------------------------------------------- Title menus

    private fun slotCardW() = min(130f, (viewW - 40f) / SLOTS)
    private fun slotCardX(i: Int) = viewW / 2 - SLOTS * (slotCardW() + 8f) / 2 + i * (slotCardW() + 8f) + 4f

    private fun updateSlots(tapped: Boolean, num: Int) {
        if (num in 1..SLOTS) { chooseSlot(num - 1); return }
        if (nav.left) { slotCursor = (slotCursor + SLOTS - 1) % SLOTS; sfx(Sound.KICK) }
        if (nav.right) { slotCursor = (slotCursor + 1) % SLOTS; sfx(Sound.KICK) }
        if (nav.a && stateT > 0.3f) { chooseSlot(slotCursor); return }
        if (nav.b && stateT > 0.3f) { openPlayersMenu(); return }
        if (!tapped || stateT < 0.3f) return
        val x = input.tapX
        val y = input.tapY
        for (i in 0 until SLOTS) {
            val cx = slotCardX(i)
            if (x < cx || x > cx + slotCardW()) continue
            // The ERASE strip at the bottom of a used card.
            // (File 1 can't be erased: it's the kid's main game.)
            if (slotLevel(i) >= 0 && i != 0 && y > 176f && y < 200f) {
                if (eraseArmed == i) {
                    eraseWithBackup(i)
                    eraseArmed = -1
                    sfx(Sound.BREAK)
                } else {
                    eraseArmed = i
                    eraseT = 3f
                    sfx(Sound.BUMP)
                }
                return
            }
            // RECOVER: on an empty card (the strip at the bottom), or under a used card (an older save).
            val recoverHere = hasBackup(i) && ((slotLevel(i) < 0 && y > 176f && y < 200f) || (slotLevel(i) >= 0 && y in 202f..222f))
            if (recoverHere) {
                if (recoverArmed == i) {
                    recoverSlot(i)
                    recoverArmed = -1
                    sfx(Sound.ONEUP)
                    sound.sayAs("Your save is back! Wahoo!", Voice.HERO)
                } else {
                    recoverArmed = i
                    eraseT = 3f
                    sfx(Sound.BUMP)
                }
                return
            }
            if (y in 60f..176f) chooseSlot(i)
        }
    }

    // ---------------------------------------------------------------- 1 PLAYER / 2 PLAYERS

    /** 0: the 1 PLAYER card, 1: 2 PLAYERS. */
    private var playersCursor = 0

    /** After the title: 1 PLAYER or 2 PLAYERS (the last choice is picked to start with). */
    private fun openPlayersMenu() {
        playersCursor = if (storage.load(PLAYERS_KEY) == 2) 1 else 0
        setState(State.PLAYERS)
    }

    private fun playersCardW() = min(150f, (viewW - 36f) / 2f)
    internal fun playersCardX(i: Int) = viewW / 2 - playersCardW() - 6f + i * (playersCardW() + 12f)
    private val playersCardY = 54f
    private val playersCardH = 150f

    private fun updatePlayersMenu(tapped: Boolean, num: Int) {
        if (num == 1 || num == 2) { pickPlayers(num == 2, byPad = true); return }
        if (nav.left || nav.right) { playersCursor = 1 - playersCursor; sfx(Sound.KICK) }
        if (nav.a && stateT > 0.3f) { pickPlayers(playersCursor == 1, byPad = true); return }
        if (nav.b && stateT > 0.3f) { setState(State.TITLE); return }
        // (A controller's button is a tap at no particular spot: only a real finger picks a card here.)
        if (!tapped || stateT < 0.3f || input.tapX < 0f) return
        for (i in 0..1) {
            val x = playersCardX(i)
            if (input.tapX in x..(x + playersCardW()) && input.tapY in playersCardY..(playersCardY + playersCardH)) {
                pickPlayers(i == 1, byPad = false)
                return
            }
        }
    }

    private fun pickPlayers(two: Boolean, byPad: Boolean) {
        playersCursor = if (two) 1 else 0
        setPlayers(two, byPad)
        // (No "2 PLAYERS!" banner over the save files: the map says what player 2 has to do.)
        p2NoteT = 0f
        sfx(Sound.COIN)
        setState(State.SLOTS)
    }

    /** The BACK button in the top left corner of the menus before the map. */
    private fun renderBackButton(gfx: Gfx) {
        gfx.rect(4f, 4f, BACK_W, 20f, 0xCC000000.toInt())
        gfx.rect(5f, 5f, BACK_W - 2f, 18f, 0xFF3A4A6A.toInt())
        gfx.shadowText("\u2190 BACK", 4f + BACK_W / 2, 17.5f, 7f, 0xFFFFFFFF.toInt(), 1)
    }

    private fun renderPlayersMenu(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF1A2A4A.toInt())
        gfx.shadowText("HOW MANY PLAYERS?", viewW / 2, 38f, 14f, 0xFFFFD21F.toInt(), 1)
        val w = playersCardW()
        val y = playersCardY
        val h = playersCardH
        for (i in 0..1) {
            val x = playersCardX(i)
            val sel = i == playersCursor
            gfx.rect(x - 3, y - 3, w + 6, h + 6, if (sel) 0xFFFFD21F.toInt() else 0xFF0A1428.toInt())
            gfx.rect(x, y, w, h, if (i == 0) 0xFF2E6BE6.toInt() else 0xFF1E9A3A.toInt())
            gfx.rect(x + 4, y + 4, w - 8, 84f, 0x33FFFFFF)
            val bob = abs(sin(time * 4 + i)) * 3f
            val feet = y + 80f
            if (i == 0) {
                PowerArt.box(gfx, TeamArt.rocco(Power.NONE, 0), x + w / 2 - 16f, feet - 48f - bob, 32f, 48f)
            } else {
                PowerArt.box(gfx, TeamArt.rocco(Power.NONE, 0), x + w / 2 - 36f, feet - 48f - bob, 32f, 48f)
                PowerArt.box(gfx, LugoArt.lugo(Power.NONE, 0), x + w / 2 + 4f, feet - 48f - abs(sin(time * 4 + 2.2f)) * 3f, 32f, 48f, flipX = true)
            }
            gfx.shadowText(if (i == 0) "1 PLAYER" else "2 PLAYERS", x + w / 2, y + 112f, 15f, white, 1)
            gfx.shadowText(if (i == 0) "ROCCO & BLOCKY" else "+ LUGO ON CONTROLLER 2", x + w / 2, y + 132f, if (i == 0) 7f else 6f, 0xFFDDEEFF.toInt(), 1)
        }
        gfx.shadowText(if (padConnected) "PICK ONE AND PRESS A" else "TAP ONE TO PLAY", viewW / 2, 226f, 9f, 0xFFDDDDDD.toInt(), 1)
        renderBackButton(gfx)
    }

    private fun chooseSlot(i: Int) {
        slot = i
        sfx(Sound.COIN)
        if (slotLevel(i) >= 0) continueGame(i) else { pickChoice = Mon.SPARKY; setState(State.PICK) }
    }

    private val pickRows = listOf(0..4, 5..9)
    /** Lugia is a legendary: it joins after the 3rd level is beaten (switch to it at home). */
    fun monUnlocked(m: Mon) = when {
        m == Mon.LUGIA -> isCleared(2)
        m.root in NEW_MONS && clearedCount() < newMonNeeds(m.root) -> false
        // Evolutions: the line has to reach the right level first.
        else -> monLevel(m.root) >= m.evolveLevel
    }

    /** Levels to beat before one of the 20 newer Pokemon joins. */
    fun newMonNeeds(m: Mon): Int {
        val i = NEW_MONS.indexOf(m)
        return if (i < 18) NEW_MON_EVERY * (i + 1) else 18 * NEW_MON_EVERY + 2 * (i - 17)
    }

    /** The Pokemon you can pick when starting a new game (evolutions come later, by levelling up). */
    private val STARTERS = Mon.entries.take(10)
    private fun pickCardW() = min(78f, (viewW - 30f) / 5 - 6f)
    private val pickCardH = 74f
    private fun pickCardX(i: Int): Float {
        val row = if (i < 5) 0 else 1
        val n = pickRows[row].count()
        val k = i - pickRows[row].first
        return viewW / 2 - n * (pickCardW() + 6f) / 2 + k * (pickCardW() + 6f) + 3f
    }
    private fun pickCardY(i: Int) = if (i < 5) 46f else 46f + pickCardH + 6f
    private fun goButtonX() = viewW - 70f

    private fun updatePick(tapped: Boolean, num: Int) {
        if (num in 1..STARTERS.size) { choose(STARTERS[num - 1]); return }
        val n = STARTERS.size
        var i = pickChoice.ordinal
        if (nav.left) i = (i + n - 1) % n
        if (nav.right) i = (i + 1) % n
        if (nav.down && i < 5) i = minOf(i + 5, n - 1)
        if (nav.up && i >= 5) i -= 5
        if (i != pickChoice.ordinal) { pickChoice = STARTERS[i]; sound.sayAs(pickChoice.label, Voice.MON); sfx(Sound.KICK) }
        if (nav.a && stateT > 0.4f) { choose(pickChoice); return }
        if (nav.b && stateT > 0.3f) { setState(State.SLOTS); return }
        if (!tapped || stateT < 0.3f) return
        val x = input.tapX
        val y = input.tapY
        if (x > goButtonX() - 30 && y > 206f) { choose(pickChoice); return }
        for (i in STARTERS.indices) {
            val cx = pickCardX(i)
            val cy = pickCardY(i)
            if (x in cx..(cx + pickCardW()) && y in cy..(cy + pickCardH)) {
                val m = STARTERS[i]
                // Tap once to look, tap the same one again (or GO) to pick it.
                if (pickChoice == m && stateT > 0.6f) { choose(m); return }
                pickChoice = m
                sound.sayAs(m.label, Voice.MON)
                sfx(Sound.KICK)
                return
            }
        }
    }

    private fun choose(m: Mon) {
        if (!monUnlocked(m)) {
            sfx(Sound.BUMP)
            toast("LUGIA is a legendary! Beat level 3, then switch to it at home.")
            return
        }
        sound.sayAs("${m.label}! I choose you!", Voice.HERO)
        newGame(slot, m)
    }

    // ---------------------------------------------------------------- Playing

    private fun play(dt: Float, jumpE: Boolean, swapE: Boolean, superE: Boolean, actionE: Boolean) {
        // Early presses are remembered for a moment (counted down every frame, even in a minecart).
        if (jumpE) jumpBufT = 0.13f else if (jumpBufT > 0f) jumpBufT -= dt
        if (actionE) actionBufT = 0.2f else if (actionBufT > 0f) actionBufT -= dt
        if (jumpHoldT > 0f) jumpHoldT -= dt
        if (invuln > 0) invuln -= dt
        if (bannerT > 0) bannerT -= dt
        if (shake > 0) shake -= dt
        if (superFlash > 0) superFlash -= dt
        if (starT > 0) {
            starT -= dt
            invuln = max(invuln, 0.1f)
        }
        superCharge = min(1f, superCharge + dt / superTime())
        if (swapE) { if (capture != null) releaseCapture() else swap() }
        if (superE) useSuper()

        if (floodT > 0) { floodT -= dt; updateWave(dt) }
        if (quakeLevel && quakesOn && away == null && camLock == null && boss == null) updateQuake(dt)
        if (away != null) {
            val before = bonusT
            bonusT -= dt
            if (before > 5f && bonusT <= 5f) toast("The sun is going down! 5 seconds!")
            if (bonusT <= 0f) { exitBonus(); return }
        }
        if (tanookiT > 0) tanookiT -= dt
        if (metalT > 0) { metalT -= dt; if (metalT <= 0f) toast("Metal Rocco wore off!") }
        if (ghostT > 0) { ghostT -= dt; if (ghostT <= 0f) toast("The Blue Cap wore off!") }
        if (crazyFireT > 0) crazyFireT -= dt
        if (megaT > 0) { megaT -= dt; if (megaT <= 0f) { toast("Back to normal size."); sfx(Sound.KICK) } }
        if (wonderT > 0) updateWonderTime(dt)
        if (propT > 0) { propT -= dt; if (propT <= 0f) toast("The propeller wore off!") }
        if (captureDashT > 0) captureDashT -= dt
        if (capture != null) { captureT -= dt; if (captureT <= 0f) releaseCapture() }
        if (crazyIceT > 0) crazyIceT -= dt
        if (bowCooldown > 0) bowCooldown -= dt
        if (wingT > 0) {
            wingT -= dt
            if (wingT in 0f..3f && (wingT * 4).toInt() != ((wingT + dt) * 4).toInt()) sfx(Sound.BUMP)
        }
        if (miniT > 0) {
            miniT -= dt
            // Grow back once there's room above Rocco.
            if (miniT <= 0 && !level.solidAt(rocco.cx, rocco.bottom - 24f)) endMini() else if (miniT <= 0) miniT = 0.1f
        }
        // On the Moon everyone floats: way higher jumps.
        val placeGrav = if (level.def.place == Place.MOON) 0.6f else if (level.def.place == Place.ORBIT) 0.48f else PlanetArt.gravity(level.def.place)
        val grav = when {
            // Wonder Time is floaty too (and never heavier than the place already is).
            wonderT > 0f -> minOf(placeGrav, if (wonderEffect == WonderEffect.FLOATY) 0.5f else 0.75f)
            wonder -> 0.75f
            else -> placeGrav
        }
        val cart = riding
        val cn = inCannon
        val tail = grabbing
        if (tail != null && ((tail as? TailHold)?.held != true || tail.dying)) grabbing = null
        // Busy in a cannon or holding a tail: the usual buttons do something else.
        val busy = cn != null || grabbing != null
        if (cn != null) {
            // Inside a cannon: wait for the barrel to point where you want, then JUMP to blast off.
            val l = leader
            l.x = cn.cx - l.w / 2; l.y = cn.y - l.h + 8
            l.vx = 0f; l.vy = 0f; l.onGround = true
            if ((jumpE || actionE) && cn.loadT > 0.3f) fireCannon(cn)
        } else if (grabbing != null) {
            // Swinging King Krag round and round: stay put (he does the moving).
            val l = leader
            l.vx = 0f
            l.vy = minOf(l.vy + GRAVITY * grav * dt, MAX_FALL)
            moveHero(l, dt)
        } else if (cart != null) {
            // Riding a minecart: the leader sits in the cart, JUMP hops out.
            val l = leader
            l.x = cart.cx - l.w / 2
            l.y = cart.y - l.h + 6
            l.vx = cart.vx; l.vy = 0f; l.onGround = true
            if (jumpE) { leaveCart(cart, false); l.vy = l.jumpV; sfx(Sound.JUMP) }
        } else updateLeader(leader, dt, jumpE, grav)
        for ((i, f) in followers.withIndex()) updateFollower(f, dt, grav, i)
        if (p2Joined) updateLugo(dt, grav)
        val l = leader
        // While a portal closes on the team, ACTION doesn't climb into anything (or open a menu): the room
        // is about to change, and a cart or cannon taken along would leave the hero stuck in the bonus room.
        val portalClosing = portalPending != null
        if (actionE && riding == null && cannonFlyT <= 0f && !busy && !portalClosing) {
            val v = things.firstOrNull { it is Villager && abs(it.cx - l.cx) < 22f && abs(it.bottom - l.bottom) < 20f } as Villager?
            val bc = things.firstOrNull { it is BlastCannon && abs(it.cx - l.cx) < 22f && abs(it.bottom - l.bottom) < 20f } as BlastCannon?
            val mc = things.firstOrNull { it is Minecart && it.rider == null && abs(it.cx - l.cx) < 24f && abs(it.bottom - l.bottom) < 20f } as Minecart?
            when {
                bed?.overlaps(l) == true && l.onGround -> { sleep(); return }
                house?.atDoor(l) == true && l.onGround -> { enterHome(); return }
                v != null -> { startTrade(v); return }
                mc != null -> { rideCart(mc); return }
                bc != null && l.onGround -> { enterCannon(bc); return }
            }
        }
        // Hop onto Dash: land on his back, or press ACTION next to him.
        if (l === rocco && dino == null && riding == null && !rocco.mini && !busy && !portalClosing) {
            val d = things.firstOrNull { it is Dino && it.rider == null && it.mountCooldown <= 0f && it.scaredT <= 0f } as Dino?
            if (d != null) {
                val landed = l.vy > 0f && l.overlaps(d) && l.bottom < d.cy
                val asked = actionE && abs(d.cx - l.cx) < 22f && abs(d.bottom - l.bottom) < 16f
                if (landed || asked) { mount(d); return }
            }
        }
        dino?.let { d -> d.x = rocco.cx - d.w / 2; d.y = rocco.bottom - d.h }
        if ((input.action || actionBufT > 0f) && l.cooldown <= 0f && riding == null && !busy && inCannon == null && foes.none { it is TailKrag && it.mode == 2 }) {
            actionBufT = 0f
            action(l)
        }
        // Blocky's bow uses the button Rocco uses for his long jump.
        if (longE && l.who == Who.BLOCKY && bow != Bow.NONE && bowCooldown <= 0f && riding == null && !busy) shootBow(l)
        updateWater(dt)
        updateSpikes(dt)
        updateDog(dt)
        updateSpotty(dt)
        if (away == null) hazards.update(this, dt)
        for (h in team) {
            if (h.onGround) h.combo = 0
            h.anim += dt
            if (h.swing > 0) h.swing -= dt
            h.updateStretch(dt, inWater(h))
            if (h.cooldown > 0) h.cooldown -= dt
            if (h.drillSpin > 0) h.drillSpin -= dt
            if (h.jumpCooldown > 0) h.jumpCooldown -= dt
        }

        things += pending.filter { it !is Foe }
        foes += pending.filterIsInstance<Foe>()
        pending.clear()
        for (f in foes) {
            if (!f.active && f.x < camX + viewW + 48 && f.x + f.w > camX - 48) f.active = true
            if (f.frozenT > 0f) { f.frozenT -= dt; continue }
            // Wonder DANCE PARTY: dancing bad guys don't walk (or hurt anybody) until the music stops.
            if (f.danceT > 0f && !f.dying) { f.danceT -= dt; if (f.flash > 0f) f.flash -= dt; continue }
            if (f.active) f.update(this, dt)
        }
        unpileFoes()
        for (t in things) if (t.active || (t.x < camX + viewW + 32)) { t.active = true; t.update(this, dt) }
        foes.removeAll { it.removed }
        things.removeAll { it.removed }
        updateParticles(dt)

        interact()
        portalHit?.let { p ->
            portalHit = null
            // The circle closes on the team first (they can still move), then the room changes.
            if (portalPending == null) { portalPending = p; portalCloseT = 0f }
        }
        portalPending?.let { p ->
            portalCloseT += dt
            if (portalCloseT >= Iris.PORTAL_CLOSE) {
                portalPending = null
                // Only if nothing else happened meanwhile: LEVEL CLEAR! (or OH NO!) on this very frame keeps the
                // level (so it still counts as beaten), and nobody goes through while sitting in something.
                if (state == State.PLAY && riding == null && inCannon == null && grabbing == null) {
                    if (p.exit) exitBonus() else enterPortal(p)
                    return
                }
                // Called off: the circle opens again instead of the picture popping back.
                if (state == State.PLAY || state == State.CLEAR || state == State.OUCH) irisOpen(IrisFocus.HERO)
            }
        }
        updatePartnerZap(dt)
        updateFrog()
        updateBoss(dt)
        if (lugoIn && state == State.PLAY) keepLugoNear()
        updateCamera(dt)
        if (state == State.PLAY) checkFalls()
        if (lugoIn && state == State.PLAY) checkLugoFalls()
    }

    private fun swap() = switchTo(nextWho())

    /** Puts [who] in charge. Rocco and Blocky trade places, since only one of them is out at a time. */
    internal fun switchTo(who: Who) {
        if (who == leaderWho) return
        if (dino != null) dismount()
        val old = leader
        old.crouching = false; old.slamming = false; old.longJumping = false; old.sprinting = false
        bljOn = false; bljReady = false; bljChain = 0
        leaderWho = who
        val h = leader
        if (h.who != Who.MON && h.who != heroOut) {
            // The new one pops out right where the other one was.
            val was = if (heroOut == Who.BLOCKY) blocky else rocco
            heroOut = h.who
            if (was === rocco && rocco.mini) { miniT = 0f; setMini(false) }
            teleport(h, was)
            h.facing = was.facing
            h.vy = was.vy
        } else if (hypot(h.cx - old.cx, h.cy - old.cy) > 140f || h.y > level.h * TILE) teleport(h, old)
        h.vx = 0f
        sfx(Sound.KICK)
        particles += FloatText(h.cx, h.y - 6, h.label + "!", h.color)
    }

    /** Rocco hops on Dash's back: he gets taller (Rocco sits on top). */
    private fun mount(d: Dino) {
        val r = rocco
        if (r.mini || dino != null) return
        dino = d
        d.rider = r
        val b = r.bottom
        r.x = d.cx - 7f
        r.w = 14f
        r.h = 34f
        r.y = b - r.h
        r.vy = min(r.vy, 0f)
        sfx(Sound.POWERUP)
        say(r.cx, r.y - 8, "YAHOO!", 1.2f)
        toast("Riding DASH! TONGUE eats bad guys. JUMP in the air = hop off.")
    }

    /** Rocco gets off Dash. [jumpOff]: a big leap up; [scared]: Dash got hit and runs away. */
    fun dismount(jumpOff: Boolean = false, scared: Boolean = false) {
        val d = dino ?: return
        val r = rocco
        dino = null
        d.rider = null
        d.x = r.cx - d.w / 2
        d.y = r.bottom - d.h
        d.vx = 0f
        d.vy = if (jumpOff) 120f else 0f
        d.mountCooldown = 1f
        d.facing = r.facing
        val b = r.bottom
        r.w = 12f
        r.h = 23f
        r.y = (if (jumpOff) b - 12f else b) - r.h
        r.x = r.cx - 6f
        if (jumpOff) { r.vy = r.jumpV * 1.05f; r.doubleJumped = true; sfx(Sound.JUMP) }
        if (scared) { d.scaredT = 2.5f; d.mountCooldown = 2.5f; say(d.cx, d.y - 8, "Eek!", 1f) }
    }

    /** Dash's long tongue gulps the closest bad guy in front of him. */
    private fun dinoTongue(h: Hero) {
        h.cooldown = 0.45f
        h.swing = 0.25f
        val reach = Body(if (h.facing > 0) h.cx else h.cx - 52f, h.bottom - 30f, 52f, 22f)
        val f = foes.filter { !it.dying && it.active && it.overlaps(reach) }.minByOrNull { abs(it.cx - h.cx) }
        particles += Tongue(h.cx + h.facing * 10f, h.bottom - 26f, h.facing, if (f != null) abs(f.cx - h.cx) else 44f)
        if (f != null) {
            f.hit(this, if (f.boss) 3 else 99)
            if (!f.boss) particles += FloatText(f.cx, f.y, "GULP!", 0xFF7FE07F.toInt())
            sfx(Sound.CHOMP)
        } else sfx(Sound.KICK)
    }

    /** Who SWAP goes to next: Rocco, then Blocky, then the Pokemon, then back to Rocco. */
    private fun nextWho() = when (leaderWho) { Who.ROCCO -> Who.BLOCKY; Who.BLOCKY -> Who.MON; Who.MON, Who.LUGO -> Who.ROCCO }

    private fun startBlj(h: Hero) {
        bljOn = true
        bljReady = false
        bljChain = 0
        bljT = 0f
        bljIdle = 0f
        bljDir = -h.facing
        bljSpeed = BLJ_START
        h.longJumping = false
        h.crouching = false
        h.vx = bljDir * bljSpeed
        h.vy = -220f
        sfx(Sound.ZAP)
        shake = 0.2f
        particles += FloatText(h.cx, h.y - 12, "BLJ!!!", 0xFF4AD0FF.toInt())
        say(h.cx, h.y - 14, "Wa-hoooo!", 1f)
    }

    /** Off a wall or a boss: turn round and keep zooming. */
    private fun bljBounce(h: Hero) {
        bljDir = -bljDir
        bljSpeed *= 0.8f
        h.vx = bljDir * bljSpeed
        if (h.vy > -120f) h.vy = -180f
        shake = 0.2f
        sfx(Sound.BUMP)
        particles += FloatText(h.cx, h.y - 8, "BOING!", 0xFFFFE14D.toInt())
    }

    /** Zooming backwards (see `bljOn`). */
    private fun updateBlj(h: Hero, dt: Float, dir: Int, grav: Float) {
        bljT += dt
        bljIdle += dt
        if (longE) {
            // Every press: faster, and a little hop (keep pressing and you skim over the pits).
            val was = bljSpeed
            bljSpeed = min(bljSpeed + BLJ_PUSH, BLJ_MAX)
            bljIdle = 0f
            // (Not too high up: he skims along, he doesn't fly away over the top of the screen.)
            if (h.vy > -80f && h.y > 90f) h.vy = -190f
            sfx(Sound.JUMP)
            if (bljSpeed >= BLJ_MAX && was < BLJ_MAX) particles += FloatText(h.cx, h.y - 10, "TOO FAST!", 0xFFFF4A4A.toInt())
        }
        // You can kind of steer: holding the way he's zooming speeds up a bit, holding the other way slows him
        // (and slow enough, he turns round).
        when (dir) {
            bljDir -> bljSpeed = min(bljSpeed + 80f * dt, BLJ_MAX)
            -bljDir -> {
                bljSpeed -= 260f * dt
                if (bljSpeed < 90f) { bljDir = -bljDir; bljSpeed = 140f }
            }
        }
        bljSpeed = max(bljSpeed - 70f * dt, 0f)
        h.facing = -bljDir
        h.vx = bljDir * bljSpeed
        h.vy = min(h.vy + GRAVITY * grav * 0.8f * dt, MAX_FALL)
        val x0 = h.x
        moveHero(h, dt)
        if (abs(h.x - x0) < abs(h.vx * dt) * 0.4f && bljSpeed > 60f) bljBounce(h)
        if (h.onGround) { safeX = h.x; safeY = h.bottom }
        // A rainbow streak behind him.
        bljTrailT -= dt
        if (bljTrailT <= 0f && bljSpeed > 200f) {
            bljTrailT = 0.03f
            particles += Sparkle(h.cx - bljDir * 6f, h.cy + (bljT * 40f % 10f) - 5f, -bljDir * 40f, 0f, solidRainbow(time, bljT % 1f))
        }
        if (bljT > BLJ_MAX_TIME || bljSpeed < 40f || (h.onGround && bljIdle > 0.8f)) {
            bljOn = false
            h.vx *= 0.3f
            particles += FloatText(h.cx, h.y - 8, "Phew!", 0xFFFFFFFF.toInt())
        }
    }

    private fun teleport(h: Hero, to: Hero) {
        puff(h.cx, h.cy)
        h.x = to.x - to.facing * 4
        h.y = to.bottom - h.h
        h.vx = 0f
        h.vy = 0f
        h.stuck = 0f
        h.resetStretch()
        puff(h.cx, h.cy)
    }

    /** Underwater levels: everything left of the shore is water. */
    fun inWater(h: Body) = level.def.shoreX >= 0 && h.cx < level.def.shoreX * TILE

    private fun updateLeader(h: Hero, dt: Float, jumpE: Boolean, grav: Float) {
        if (cannonFlyT > 0f && h === leader) { cannonFlight(h, dt, grav); return }
        val dir = (if (input.right) 1 else 0) - (if (input.left) 1 else 0)
        if (dir != 0) h.facing = dir
        if (h.onGround) coyoteT = 0.1f else if (coyoteT > 0f) coyoteT -= dt
        if (inWater(h) && !(metal && h === rocco)) {
            // Swimming: slow sinking, and every tap of JUMP is a swim stroke.
            // (Metal Rocco is too heavy to swim: he walks along the bottom instead.)
            h.vx = approach(h.vx, dir * h.speed * 0.85f, 500f * dt)
            if (jumpE) { h.vy = -170f; jumpBufT = 0f; sfx(Sound.SPLASH); bubbles(h) }
            if (input.down) h.vy = approach(h.vy, 120f, 400f * dt)
            h.vy = min(h.vy + GRAVITY * 0.3f * dt, 80f)
            moveHero(h, dt)
            if (h.y < 34f) { h.y = 34f; h.vy = max(h.vy, 0f) }
            if (h.onGround) { safeX = h.x; safeY = h.bottom }
            return
        }
        val wasSprinting = h.sprinting
        // Double-tap a direction (and keep holding it) to sprint.
        if (dir != 0 && dir != prevDir) {
            h.sprinting = dir == lastTapDir && time - lastTapTime < 0.35f
            lastTapDir = dir
            lastTapTime = time
        }
        if (dir == 0) h.sprinting = false
        prevDir = dir
        val sprint = (h.sprinting || input.run) && dir != 0
        h.sprinting = sprint
        // Bursting into a sprint: a puff of dust behind him.
        if (sprint && !wasSprinting && h.onGround && !inWater(h)) {
            for (i in 0 until 3) dust(h, h.cx - dir * (4f + i * 3f), h.bottom, -dir * (40f + i * 25f), -10f - i * 6f, 4f - i * 0.4f)
        }

        val rocco = h.who == Who.ROCCO
        val d = dino
        if (rocco && d != null) {
            // Riding Dash: faster, higher jumps, a flutter when you hold JUMP, and JUMP in mid-air leaps off.
            if (h.onGround) flutterT = 0.9f
            if (jumpE && !h.onGround) { dismount(jumpOff = true); return }
            val want = dir * h.speed * (if (sprint) 1.6f else 1.3f)
            h.vx = approach(h.vx, want, (if (h.onGround) 900f else 600f) * dt)
            if (jumpE && h.onGround) { h.vy = h.jumpV * 1.12f; jumpBufT = 0f; jumpHoldT = 0.12f; sfx(Sound.JUMP) }
            if (input.jump && !h.onGround && h.vy > 0f && flutterT > 0f) {
                flutterT -= dt
                h.vy = approach(h.vy, -40f, 1800f * dt)
            }
            if (!input.jump && jumpHoldT <= 0f && h.vy < -150f) h.vy = -150f
            h.vy = min(h.vy + GRAVITY * grav * dt, MAX_FALL)
            moveHero(h, dt)
            d.facing = h.facing
            if (h.onGround) { safeX = h.x; safeY = h.bottom }
            return
        }
        // Rocco's moves: squat, butt slam and long jump.
        if (rocco) {
            if (h.onGround) h.doubleJumped = false
            if (h.flipT > 0) h.flipT -= dt
            if (bljOn) { updateBlj(h, dt, dir, grav); return }
            if (h.onGround) propUsed = false
            // Propeller: JUMP in mid-air spins Rocco way up high.
            if (propT > 0f && jumpE && !h.onGround && coyoteT <= 0f && !propUsed && !h.slamming) {
                jumpBufT = 0f
                propUsed = true
                h.doubleJumped = true
                h.vy = -520f
                h.flipT = 0.6f
                sfx(Sound.JUMP)
                for (i in 0 until 8) particles += Sparkle(h.cx, h.y, (i - 3.5f) * 30f, 60f, 0xFFFFD21F.toInt())
                moveHero(h, dt)
                return
            }
            // Double jump: press JUMP again in mid-air.
            if (jumpE && !h.onGround && coyoteT <= 0f && !h.doubleJumped && !h.slamming) {
                jumpBufT = 0f
                h.doubleJumped = true
                h.longJumping = false
                h.vy = h.jumpV * (if (h.mini) 0.75f else 0.9f)
                h.flipT = 0.35f
                jumpHoldT = 0.1f
                sfx(Sound.JUMP)
                for (i in 0 until 6) particles += Sparkle(h.cx, h.bottom, (i - 2.5f) * 30f, 40f, 0xFFFFFFFF.toInt())
                moveHero(h, dt)
                return
            }
            h.crouching = input.down && h.onGround && !h.slamming
            // Drill Rocco: squat on a breakable block to drill down through it (never in a boss arena).
            if (h.crouching && powerShows(h, Power.DRILL) && camLock == null && boss == null) {
                drillDownT += dt
                if (drillDownT >= PowerUps.DRILL_DOWN_TIME) { drillDownT = 0f; drillDown(h) }
            } else drillDownT = 0f
            // Holding DOWN after a butt slam keeps pounding: hop, slam, hop, slam... (digging down through blocks).
            if (!input.down) poundAgain = false
            if ((downE || (poundAgain && h.vy > -60f)) && !h.onGround && !h.slamming) {
                poundAgain = false
                h.slamming = true
                h.slamPause = 0.18f
                h.longJumping = false
                h.vx = 0f
                h.vy = 0f
                sfx(Sound.KICK)
            }
            val longJump = h.onGround && !h.slamming && (longE || (jumpE && h.crouching && abs(h.vx) > 40f))
            if (longJump && longE && bljReady) {
                jumpBufT = 0f
                startBlj(h)
                moveHero(h, dt)
                return
            }
            if (longJump) {
                jumpBufT = 0f
                // Long jumps one after another build up to a BLJ.
                bljChain = if (time - bljLastLong < BLJ_CHAIN_GAP) bljChain + 1 else 1
                bljLastLong = time
                if (bljChain >= BLJ_CHAIN && !bljReady) {
                    bljReady = true
                    sfx(Sound.POWERUP)
                    particles += FloatText(h.cx, h.y - 16, "BLJ READY!", 0xFF4AD0FF.toInt())
                    toast("BLJ READY! Press LONG JUMP again to zoom BACKWARDS, and keep pressing it!")
                }
                h.longJumping = true
                h.crouching = false
                h.vx = h.facing * 270f
                h.vy = -250f
                sfx(Sound.JUMP)
                particles += FloatText(h.cx, h.y - 4, "LONG JUMP!", 0xFFFFD21F.toInt())
                moveHero(h, dt)
                return
            }
        } else {
            h.crouching = false
            h.slamming = false
            h.longJumping = false
        }
        if (h.slamming) {
            if (h.slamPause > 0) {
                h.slamPause -= dt
                h.vx = 0f
                h.vy = 0f
            } else h.vy = 560f
            moveHero(h, dt)
            if (h.onGround) slamImpact(h)
            return
        }
        if (h.longJumping) {
            // Keep flying forward until we land.
            h.vy = min(h.vy + GRAVITY * grav * 0.85f * dt, MAX_FALL)
            moveHero(h, dt)
            if (h.onGround) h.longJumping = false
            return
        }
        // How fast he walks (a capture or Mega Rocco changes that; sprinting and a capture dash go faster still).
        val roccoSpeed = if (rocco) (captureKind?.speed ?: 1f) * (if (megaT > 0f) 1.2f else 1f) else 1f
        val walk = h.speed * roccoSpeed
        val top = h.speed * (if (sprint) 1.5f else 1f) * roccoSpeed * (if (rocco && captureDashT > 0f) 2.2f else 1f)
        val want = if (h.crouching) 0f else dir * top
        // Stopping and turning around on the ground grip harder than speeding up, so the hero stops
        // where you let go instead of sliding. (Not while squatting: that slide is the crouch long jump.
        // In the air nothing changes, so every jump still goes just as far.)
        val braking = h.onGround && !h.crouching && (want == 0f || want * h.vx < 0f)
        // Skidding to a stop or turning around at speed: dust flies up in front of his feet. Only when going
        // faster than walking (letting go while just walking is no skid), and every new skid puffs right away
        // (the running trail's countdown may still be going).
        val skid = braking && abs(h.vx) > walk * SKID_SPEED && !inWater(h)
        if (skid && !h.skidding) h.dustT = 0f
        h.skidding = skid
        if (skid) {
            h.dustT -= dt
            if (h.dustT <= 0f) {
                h.dustT = 0.05f
                val ahead = if (h.vx > 0f) 1f else -1f
                dust(h, h.cx + ahead * 4f, h.bottom, ahead * 30f, -18f, 3.3f)
            }
        }
        h.vx = approach(h.vx, want, (if (braking) GROUND_BRAKE else if (h.onGround) GROUND_ACCEL else 520f) * dt)
        // Blue Shell: sprinting on the ground turns Rocco into a spinning shell.
        h.shellSpin = rocco && power == Power.SHELL && sprint && h.onGround && !h.mini && abs(h.vx) > 120f
        // Still safe for a moment after a spin (jumping out of it, bumping into a wall).
        if (h.shellSpin) shellSafeT = 0.5f else if (rocco && shellSafeT > 0f) shellSafeT -= dt
        if (jumpBufT > 0f && (h.onGround || (coyoteT > 0f && h.vy >= 0f))) {
            jumpBufT = 0f
            coyoteT = 0f
            jumpHoldT = 0.12f
            h.vy = h.jumpV * (if (sprint) 1.06f else 1f) * (if (metal && h === this.rocco) (if (inWater(h)) 0.7f else METAL_JUMP) else 1f) *
                (if (rocco) captureKind?.jump ?: 1f else 1f)
            sfx(Sound.JUMP)
        }
        // A floppy fish can't stop flopping: little hops all the time.
        if (rocco && captureKind == CaptureKind.FLOPPY && h.onGround && h.vy >= 0f) {
            h.vy = -150f - Random.nextFloat() * 60f
            jumpHoldT = 0.05f
        }
        if (!input.jump && jumpHoldT <= 0f && h.vy < -130f) h.vy = -130f
        // Mini Rocco is light as a feather: he floats way up high.
        val g2 = if (h.mini) grav * 0.5f else grav
        h.vy = min(h.vy + GRAVITY * g2 * dt, if (h.mini) 160f else MAX_FALL)
        if (h.shellSpin) {
            // Smash through bricks in front.
            val tx = tileOf(if (h.facing > 0) h.x + h.w + 2 else h.x - 2)
            for (ty in tileOf(h.y + 2)..tileOf(h.bottom - 2)) if (level[tx, ty] == Tile.BRICK) bump(tx, ty)
        }
        if (rocco && !h.mini) {
            // Wing Cap (or a captured Flapper): hold JUMP to fly up into the sky.
            if ((wingT > 0 || captureKind == CaptureKind.FLAPPER || captureKind == CaptureKind.PTERO) && input.jump && !jumpE) h.vy = approach(h.vy, -170f, 1400f * dt)
            // Propeller (or a captured ghost): hold JUMP to float down.
            else if ((propT > 0 || captureKind == CaptureKind.GHOST) && input.jump && h.vy > 50f) h.vy = 50f
            // Tanooki: hold JUMP to float down slowly, wagging the tail.
            else if (tanookiT > 0 && input.jump && h.vy > 45f) h.vy = 45f
            if (h.y < 34f) { h.y = 34f; h.vy = max(h.vy, 0f) }
        }
        // Floaty Pokemon (Blaze, Mystic, Spooky) glide when you hold JUMP on the way down.
        if (h.who == Who.MON && mon.floaty && input.jump && h.vy > 55f) h.vy = 55f
        moveHero(h, dt)
        if (h.onGround && level.solidAt(h.x + 1, h.bottom + 1) && level.solidAt(h.x + h.w - 1, h.bottom + 1)) {
            safeX = h.x
            safeY = h.bottom
        }
    }

    /** Rocco lands a butt slam: breaks the blocks under him and knocks out bad guys nearby. */
    private fun slamImpact(h: Hero) {
        h.slamming = false
        if (h === leader && input.down && state == State.PLAY) {
            // Still holding DOWN: bounce up a little, ready to pound again.
            h.vy = -250f
            h.onGround = false
            poundAgain = true
        } else if (h === lugo && input2.down && state == State.PLAY) {
            // (LUGO keeps pounding too, with his own controller.)
            h.vy = -250f
            h.onGround = false
            p2.poundAgain = true
        }
        shake = 0.25f
        sfx(Sound.STOMP)
        val ty = tileOf(h.bottom + 2)
        for (tx in tileOf(h.x + 1)..tileOf(h.x + h.w - 1)) {
            when (level[tx, ty]) {
                Tile.BRICK, Tile.QCOIN, Tile.QHEART, Tile.QSTAR, Tile.QMYSTERY, Tile.QPOWER -> bump(tx, ty)
                // A butt slam mines the block under Rocco (but not plain ground).
                Tile.GROUND, Tile.DIRT -> {}
                else -> if (level.toughness(tx, ty) > 0) mine(tx, ty, pickTier, rocco = true)
            }
        }
        // A shockwave along the ground.
        val zone = Body(h.cx - 40f, h.bottom - 20f, 80f, 22f)
        for (f in foes) if (f.active && !f.dying && f.overlaps(zone)) f.hit(this, if (f.boss) 2 else 3)
        for (i in 0 until 6) {
            particles += Puff(h.cx + (i - 2.5f) * 10f, h.bottom - 2)
        }
    }

    /** The heroes you're not controlling follow along, hopping over walls and gaps. */
    private fun updateFollower(f: Hero, dt: Float, grav: Float, place: Int) {
        val l = leader
        val targetX = l.cx - l.facing * (22f + place * 20f)
        if (inWater(f)) {
            // Followers just swim after the leader.
            val ty = l.y - place * 6f
            f.vx = approach(f.vx, (targetX - f.cx).coerceIn(-110f, 110f), 400f * dt)
            f.vy = approach(f.vy, (ty - f.y).coerceIn(-90f, 90f), 400f * dt)
            f.facing = if (l.cx > f.cx) 1 else -1
            moveHero(f, dt)
            if (hypot(l.cx - f.cx, l.cy - f.cy) > 200f) teleport(f, l)
            return
        }
        val dx = targetX - f.cx
        val cap = max(f.speed * 1.15f, abs(l.vx) * 1.05f)
        val want = if (abs(dx) > 12f) (if (dx > 0) 1f else -1f) * min(cap, abs(dx) * 4f) else 0f
        f.facing = when {
            want > 0f -> 1
            want < 0f -> -1
            abs(l.cx - f.cx) > 4 -> if (l.cx > f.cx) 1 else -1
            else -> f.facing
        }
        f.vx = approach(f.vx, want, 900f * dt)
        if (f.onGround && f.jumpCooldown <= 0f) {
            val ahead = f.cx + f.facing * 12f
            val blocked = want != 0f && (level.solidAt(ahead, f.bottom - 4) || level.solidAt(ahead, f.y + 4))
            val gap = want != 0f && !level.solidAt(ahead, f.bottom + 4) && level[tileOf(ahead), tileOf(f.bottom + 4)] != Tile.CLOUD
            val leaderAbove = l.bottom < f.bottom - 20f && abs(l.cx - f.cx) < 70f && l.onGround
            if (blocked || gap || leaderAbove) {
                f.vy = -345f
                f.jumpCooldown = 0.35f
            }
        }
        f.vy = min(f.vy + GRAVITY * grav * dt, MAX_FALL)
        val oldX = f.x
        moveHero(f, dt)
        f.stuck = if (want != 0f && abs(f.x - oldX) < 0.2f) f.stuck + dt else 0f
        val far = hypot(l.cx - f.cx, l.cy - f.cy) > 230f
        if (far || f.stuck > 1.2f || f.y > level.h * TILE || level.inLava(f)) teleport(f, l)
    }

    private fun moveHero(h: Hero, dt: Float) {
        val wall = level.moveX(h, h.vx * dt)
        if (ghost && h === rocco) ghostThroughWall(h, wall, dt)
        camLock?.let { lock -> h.x = h.x.coerceIn(lock, lock + viewW - h.w) }
        h.x = h.x.coerceIn(0f, level.w * TILE - h.w)
        val wasGround = h.onGround
        val fall = h.vy
        if (level.moveY(h, h.vy * dt) == -1) {
            val bx = level.bumpX
            val by = level.bumpY
            bump(bx, by, h)
            // Drill Rocco keeps going up through the block he just drilled.
            if (powerShows(h, Power.DRILL) && level[bx, by] == Tile.EMPTY) h.vy = fall * 0.85f
        }
        val swimming = inWater(h)
        // Running smack into a wall: a little puff where he bumped it (just once, not all the time he pushes on it).
        if (wall && !h.againstWall && abs(h.vx) > 90f && !swimming) {
            val wx = if (h.vx > 0f) h.x + h.w else h.x
            val back = if (h.vx > 0f) -1f else 1f
            dust(h, wx, h.cy + 2f, back * 30f, -10f, 3f)
            dust(h, wx, h.bottom - 1f, back * 45f, -6f, 3.6f)
        }
        h.againstWall = wall
        // Landing from a real fall: a quick squash, and dust puffing out to both sides (more for a big fall).
        // (Underwater only heavy Metal Rocco falls that fast: he stirs up bubbles instead.)
        if (!wasGround && h.onGround && fall > 180f) {
            h.land(fall)
            val hard = fall > 380f
            if (swimming) {
                puffs.bubble(h.cx - 5f, h.bottom - 3f, 2f)
                puffs.bubble(h.cx + 5f, h.bottom - 4f, 1.6f)
            } else for (side in intArrayOf(-1, 1)) {
                dust(h, h.cx + side * 5f, h.bottom, side * 55f, -12f, if (hard) 4.6f else 3.9f)
                if (hard) dust(h, h.cx + side * 9f, h.bottom, side * 100f, -24f, 3.2f)
            }
        }
        // Running fast kicks up a little trail of dust.
        if (h.onGround && abs(h.vx) > 150f && !swimming) {
            h.dustT -= dt
            if (h.dustT <= 0f) {
                h.dustT = 0.1f
                val back = if (h.vx > 0) -1f else 1f
                dust(h, h.cx + back * 5f, h.bottom, back * 35f, -14f, 3.3f)
            }
        }
    }

    /** A dust puff at [h]'s feet, in the ground's color. None in space: there's nothing there to kick up. */
    private fun dust(h: Hero, x: Float, y: Float, vx: Float, vy: Float, r: Float) {
        if (level.def.place == Place.ORBIT) return
        val size = if (h.mini) 0.6f else if (h === rocco && megaT > 0f) 1.8f else 1f
        puffs.dust(x, y, vx * size, vy, r * size, dustColor)
    }

    /** Dust looks like the ground it comes from: snow, sand, ash, candy... */
    private val dustColor get() = when (level.def.place) {
        Place.SNOW, Place.BLIZZARD, Place.AURORA, Place.ICE_PLANET, Place.SKY -> 0xFFFFFF
        Place.DESERT, Place.WATER, Place.SHIP -> 0xEAD29A
        Place.MARS -> 0xE8A070
        Place.CASTLE, Place.VOLCANO, Place.LAVA_PLANET, Place.CAVE, Place.DEEP -> 0xC0B4AC
        Place.CANDY, Place.CANDY_PLANET -> 0xFFD6EC
        Place.MOON, Place.STATION -> 0xDCDCE6
        else -> 0xF4ECDC
    }

    /** A swim stroke lets out a couple of air bubbles. */
    private fun bubbles(h: Hero) {
        puffs.bubble(h.cx + h.facing * 3f, h.y + 3f, 2.2f)
        puffs.bubble(h.cx - h.facing * 2f, h.y + 7f, 1.5f)
    }

    private fun bump(tx: Int, ty: Int, by: Hero? = null) {
        val px = tx * TILE.toFloat()
        val above = ty * TILE - 14f
        val q = level[tx, ty]
        if (q == Tile.QCOIN || q == Tile.QHEART || q == Tile.QSTAR || q == Tile.QMYSTERY) hop(tx, ty)
        when (level[tx, ty]) {
            Tile.QCOIN -> {
                level[tx, ty] = Tile.USED
                spawn(Coin(px, ty * TILE - 16f, popping = true))
                sfx(Sound.COIN)
                points(100)
            }
            Tile.QHEART -> {
                level[tx, ty] = Tile.USED
                spawn(HeartItem(px, above))
                sfx(Sound.POWERUP)
            }
            Tile.QSTAR -> {
                level[tx, ty] = Tile.USED
                spawn(StarItem(px, above))
                sfx(Sound.POWERUP)
            }
            // A power block: Elephant, Drill or Bubble Rocco (always the same one for this block).
            Tile.QPOWER -> {
                level[tx, ty] = Tile.USED
                spawn(PowerItem(px, above, PowerUps.at(tx, levelIndex)))
                sfx(Sound.POWERUP)
            }
            Tile.QMYSTERY -> {
                level[tx, ty] = Tile.USED
                sfx(Sound.POWERUP)
                // A surprise every time!
                // Most of the time it's just a couple of coins: the good stuff is rare.
                when (Random.nextInt(16)) {
                    14 -> spawn(MegaItem(px, above))
                    15 -> spawn(PropellerItem(px, above))
                    8 -> spawn(if (Plushies.all.any { !hasPlushie(it) && !it.boss }) PlushieItem(px, above) else GiftBox(px, above))
                    in 9..13 -> repeat(2) { i -> spawn(Coin(px + (i - 1) * 6f, ty * TILE - 16f, popping = true)) }
                    0 -> spawn(StarItem(px, above))
                    5 -> spawn(MiniItem(px, above))
                    6 -> spawn(LeafItem(px, above))
                    7 -> spawn(WingCapItem(px, above))
                    1 -> spawn(HeartItem(px, above))
                    2 -> repeat(5) { i -> spawn(Coin(px + (i - 2) * 6f, ty * TILE - 16f, popping = true)) }
                    4 -> spawn(MetalItem(px, above))
                    else -> spawn(GiftBox(px, above))
                }
                particles += FloatText(px + 8, above, "SURPRISE!", solidRainbow(time))
            }
            Tile.BRICK -> {
                level[tx, ty] = Tile.EMPTY
                debris(tx, ty, 0xFFB4501C.toInt())
                sfx(Sound.BREAK)
                points(50)
            }
            // Drill Rocco drills straight through (plain ground and dirt stay put, so he can't dig out the top of a cave).
            else -> if (by != null && powerShows(by, Power.DRILL) && drillable(tx, ty)) drillBlock(tx, ty)
            // Rocco can bonk blocks from below to mine them.
            else if ((by?.who == Who.ROCCO || by?.who == Who.LUGO) && level.toughness(tx, ty) > 0) mine(tx, ty, pickTier, rocco = true) else sfx(Sound.BUMP)
        }
        for (f in foes) {
            if (!f.dying && !f.boss && abs(f.bottom - ty * TILE) < 2 && f.cx > tx * TILE - 4 && f.cx < tx * TILE + TILE + 4) f.hit(this, 99)
        }
    }

    /** Makes the block at ([tx], [ty]) hop up for a moment (it was just hit from below). */
    private fun hop(tx: Int, ty: Int) {
        val i = hops++ % hopX.size
        hopX[i] = tx; hopY[i] = ty; hopT[i] = 0f
    }

    /** How far up block ([tx], [ty]) is hopping right now (nearly always 0). */
    private fun hopLift(tx: Int, ty: Int): Float {
        for (i in hopX.indices) if (hopX[i] == tx && hopY[i] == ty) return -sin(hopT[i] / HOP_TIME * Math.PI.toFloat()) * HOP_HEIGHT
        return 0f
    }

    // ======================================================================== Mining, throwing and Pokemon moves

    private fun action(h: Hero) {
        if (h.who == Who.ROCCO && dino != null) { dinoTongue(h); return }
        if (h.who == Who.ROCCO && capture != null) { captureAction(h); return }
        when (h.who) {
            Who.BLOCKY -> swingPick(h)
            Who.ROCCO -> throwPower(h)
            Who.MON -> { monAttack(h); crownSpit(h) }
            Who.LUGO -> lugoThrow(h)
        }
    }

    private fun swingPick(h: Hero) {
        h.swing = 0.22f
        h.cooldown = 0.24f
        h.swordSwing = false
        digDown = input.down
        val sw = sword
        val r = sw.reach
        val reach = Body(if (h.facing > 0) h.x + h.w - 2 else h.x - r + 2, h.y - 4, r, h.h + 4)
        val inReach = foes.filter { !it.dying && it.active && it.overlaps(reach) }
        if (inReach.isNotEmpty()) {
            if (sw == Sword.NONE) {
                for (f in inReach) f.hit(this, pickTier)
            } else {
                // Sword swing: the strong swords hit everyone in reach, the others the closest one.
                h.swordSwing = true
                h.cooldown = sw.cooldown
                val targets = if (sw.sweeps) inReach else listOf(inReach.minBy { abs(it.cx - h.cx) })
                for (f in targets) f.hit(this, sw.damage)
                sfx(Sound.KICK)
                if (sw == Sword.AMETHYST) spawn(SwordBeam(if (h.facing > 0) h.x + h.w else h.x - 12, h.y + 2, h.facing))
                wearSword()
            }
            return
        }
        val target = pickTarget(h)
        if (target == null) {
            // Nothing to dig: swing the sword at the air (the amethyst one shoots a slash).
            if (sw != Sword.NONE) {
                h.swordSwing = true
                h.cooldown = sw.cooldown
                if (sw == Sword.AMETHYST) spawn(SwordBeam(if (h.facing > 0) h.x + h.w else h.x - 12, h.y + 2, h.facing))
            }
            sfx(Sound.FIRE)
            return
        }
        mine(target.first, target.second)
        wearPick()
    }

    /** Every sword hit wears the sword down a little. When it's used up, it breaks! */
    private fun wearSword() {
        if (sword == Sword.NONE) return
        swordHp--
        if (swordHp == 10) toast("Your ${sword.label} is wearing out!")
        if (swordHp <= 0) {
            toast("Your ${sword.label} BROKE! Craft a new one.")
            particles += FloatText(leader.cx, leader.y - 8, "SWORD BROKE!", 0xFFFF6060.toInt())
            sfx(Sound.BREAK)
            sword = Sword.NONE
            swordsOwned = 0
            swordHp = 0
        }
    }

    /** Every block mined wears the pickaxe. When it breaks you go back down one pickaxe. */
    private fun wearPick() {
        if (pickTier <= 1) return
        pickHp--
        if (pickHp == 15) toast("Your ${TeamArt.pickName(pickTier)} PICKAXE is wearing out!")
        if (pickHp <= 0) {
            val old = TeamArt.pickName(pickTier)
            pickTier--
            pickHp = pickDurability(pickTier)
            toast("Your $old PICKAXE BROKE! Back to the ${TeamArt.pickName(pickTier)} one.")
            particles += FloatText(leader.cx, leader.y - 8, "PICKAXE BROKE!", 0xFFFF6060.toInt())
            sfx(Sound.BREAK)
        }
    }

    private fun pickTarget(h: Hero): Pair<Int, Int>? {
        fun ok(tx: Int, ty: Int): Boolean {
            val t = level[tx, ty]
            return Tile.solid(t) && t != Tile.USED
        }
        if (digDown) {
            val ty = tileOf(h.bottom + 2)
            val tx = tileOf(h.cx)
            return if (ok(tx, ty)) tx to ty else null
        }
        val tx = tileOf(if (h.facing > 0) h.x + h.w + 3 else h.x - 3)
        val low = tileOf(h.bottom - 4)
        val high = tileOf(h.y + 4)
        return when {
            ok(tx, low) -> tx to low
            ok(tx, high) -> tx to high
            ok(tileOf(h.cx), tileOf(h.y - 4)) -> tileOf(h.cx) to tileOf(h.y - 4)
            else -> null
        }
    }

    /**
     * Hits block ([tx], [ty]) with [strength] pickaxe points. Rocco's head-bonks and butt slams
     * mine too ([rocco] = true) with the same strength as Blocky's pickaxe, so a block takes the
     * same number of hits from either of them. Rocco just can't break plain ground.
     */
    fun mine(tx: Int, ty: Int, strength: Int = pickTier, rocco: Boolean = false) {
        val t = level[tx, ty]
        if (rocco && (t == Tile.GROUND || t == Tile.DIRT)) { sfx(Sound.BUMP); return }
        if (t == Tile.QCOIN || t == Tile.QHEART || t == Tile.QSTAR || t == Tile.QMYSTERY || t == Tile.QPOWER) { bump(tx, ty); return }
        val tough = level.toughness(tx, ty)
        if (tough == 0) {
            sfx(Sound.BUMP)
            if (Tile.solid(t)) particles += FloatText(tx * TILE + 8f, ty * TILE.toFloat(), "CLANK!")
            return
        }
        if (t == Tile.DIAMOND && pickTier < 2) {
            sfx(Sound.BUMP)
            toast("Diamond is too hard! Craft an IRON PICKAXE.")
            return
        }
        val key = ty * level.w + tx
        val dmg = (level.cracks[key] ?: 0) + strength
        val ore = Tile.ore(t)
        val color = ore?.dark ?: 0xFF8A5A2A.toInt()
        if (dmg >= tough) {
            level[tx, ty] = Tile.EMPTY
            debris(tx, ty, color, 6)
            sfx(Sound.BREAK)
            points(20)
            if (ore != null) {
                inventory[ore.ordinal]++
                particles += FloatText(tx * TILE + 8f, ty * TILE.toFloat(), "+1 ${ore.label}", ore.color)
                if (ore != Ore.STONE) sfx(Sound.COIN)
            }
        } else {
            level.cracks[key] = dmg
            debris(tx, ty, color, 2)
            sfx(Sound.BUMP)
        }
    }

    private fun shootBow(h: Hero) {
        bowCooldown = bow.cooldown
        h.swing = 0.15f
        val sx = if (h.facing > 0) h.x + h.w else h.x - 12
        val sy = h.y + 9
        if (bow == Bow.ENCHANTED) for (k in -1..1) spawn(HeroArrow(sx, sy, h.facing, bow, k * 70f))
        else spawn(HeroArrow(sx, sy, h.facing, bow))
        sfx(Sound.KICK)
    }

    // ---------------------------------------------------------------- Cappy, Mega and Propeller

    /** Cappy caught a bad guy: Rocco turns into it for 12 seconds. */
    fun capture(f: Foe) {
        val kind = CaptureKind.of(f) ?: return
        becomeFoe(f, kind, 12f)
        sound.sayAs("Capture! I'm a ${kind.label.lowercase()}!", Voice.HERO)
        toast("CAPTURED a ${kind.label}! ${kind.how}  (SWAP lets go)")
    }

    /** True while the capture is Wonder King Krag's doing (not Cappy's). */
    var wonderForm = false
        private set

    /** Rocco turns into [f] (as a [kind]) for [seconds]. */
    private fun becomeFoe(f: Foe, kind: CaptureKind, seconds: Float) {
        if (capture != null) releaseCapture()
        if (riding == null && dino == null) switchTo(Who.ROCCO)
        foes.remove(f)
        capture = f
        captureKind = kind
        captureT = seconds
        f.vx = 0f
        sfx(Sound.PORTAL)
        for (i in 0 until 8) particles += Sparkle(rocco.cx, rocco.cy, (i - 3.5f) * 40f, -60f, 0xFFE52521.toInt())
    }

    /**
     * Wonder King Krag's magic: a rainbow blast turns the team into a random bad guy for 8
     * seconds (a floppy fish, a Grumbler, a Shellback...). Getting hit, or SWAP, turns you back.
     */
    fun wonderTransform(k: Body) {
        if (capture != null || riding != null || dino != null || state != State.PLAY) return
        val l = rocco
        val (f, kind) = when (Random.nextInt(6)) {
            0 -> Fish(l.x, l.bottom) to CaptureKind.FLOPPY
            1 -> Grumbler(l.x, l.bottom, false) to CaptureKind.GRUMBLER
            2 -> Shellback(l.x, l.bottom) to CaptureKind.SHELLBACK
            3 -> Hopper(l.x, l.bottom) to CaptureKind.HOPPER
            4 -> Bonehead(l.x, l.bottom) to CaptureKind.BONEHEAD
            else -> Peekaboo(l.x, l.bottom) to CaptureKind.GHOST
        }
        // A rainbow ring flies from King Krag to the team.
        for (i in 0 until 16) {
            val a = i * 0.3927f
            particles += Sparkle(k.cx, k.cy, kotlin.math.cos(a) * 160f, sin(a) * 160f, solidRainbow(i / 16f, 0f))
        }
        becomeFoe(f, kind, 8f)
        wonderForm = true
        for (i in 0 until 12) particles += Sparkle(rocco.cx, rocco.cy, kotlin.math.cos(i * 0.52f) * 110f, sin(i * 0.52f) * 110f, solidRainbow(i / 12f, 0f))
        shake = 0.3f
        say(k.cx, k.y - 12, "WONDER MAGIC!", 1.6f)
        sound.sayAs(if (kind == CaptureKind.FLOPPY) "Mamma mia! I'm a fish!" else "Mamma mia! I'm a ${kind.label.lowercase()}!", Voice.HERO)
        toast("WONDER! King Krag turned you into a ${kind.label}! ${kind.how}")
    }

    // ---------------------------------------------------------------- Wonder Time (World 13)

    /** True if a Wonder Flower still grows between [x0] and [x1] (Talking Flowers point it out). */
    internal fun wonderFlowerBetween(x0: Float, x1: Float) = things.any { it is WonderFlower && it.cx in x0..x1 }

    /** A Talking Flower says [text]: a speech bubble, and its little voice (unless another flower just spoke). */
    internal fun flowerTalk(x: Float, y: Float, text: String) {
        say(x, y, text.uppercase(), 1.8f)
        if (time - lastFlowerVoice > 3f) { lastFlowerVoice = time; sound.sayAs(text, Voice.TOAD) }
    }

    /** A Wonder boss (Wonder Krag Jr. or Wonder King Krag) is being fought: the sky stays Wonder. */
    private fun wonderBossFight(): Boolean {
        val b = boss ?: return false
        return !bossDone && ((b is KragJr && b.wonderStyle) || (b is KingKrag && b.wonderStyle))
    }

    /** A Wonder Flower was touched: WONDER TIME! The rainbow sky, wobbly ground, floaty jumps, and the flower's surprise. */
    private fun startWonderTime(f: WonderFlower) {
        // A second flower while Wonder Time is still on: finish the first one properly first, so its
        // Wonder Seed still pops out and its dancing bad guys stop (else they'd dance on by themselves).
        if (wonderT > 0f) {
            endWonderTime()
            toast("ANOTHER Wonder Flower! Grab the WONDER SEED!")
        }
        val e = f.effect
        wonderT = e.seconds
        wonderEffect = e
        wonder = true
        coinRainT = 0f
        shake = 0.3f
        sfx(Sound.PORTAL)
        for (i in 0 until 16) {
            val a = i * 0.3927f
            particles += Sparkle(f.cx, f.cy, kotlin.math.cos(a) * 150f, sin(a) * 150f, solidRainbow(i / 16f, 0f))
        }
        bannerTitle = "WONDER! ${e.label}"
        bannerSub = e.how
        bannerT = 2.5f
        if (e.line.isNotEmpty()) sound.sayAs(e.line, Voice.HERO)
        when (e) {
            WonderEffect.MEGA -> startMega()
            WonderEffect.STAR -> startStar()
            WonderEffect.DANCE -> for (foe in foes) if (!foe.boss && !foe.dying) foe.danceT = e.seconds
            WonderEffect.COIN_POP -> coinPop()
            WonderEffect.FLOATY, WonderEffect.COIN_RAIN -> {}
        }
    }

    /** POP POP POP: every bad guy on the screen turns into coins. */
    private fun coinPop() {
        for (f in foes) {
            if (f.boss || f.dying || f.removed || f.x + f.w < camX || f.x > camX + viewW) continue
            f.removed = true
            puff(f.cx, f.cy)
            repeat(2) { k -> spawn(Coin(f.cx - 8f + k * 8f, f.y, popping = true)) }
        }
        sfx(Sound.COIN)
    }

    private fun updateWonderTime(dt: Float) {
        wonderT -= dt
        if (wonderEffect == WonderEffect.COIN_RAIN) {
            coinRainT -= dt
            if (coinRainT <= 0f) {
                coinRainT = 0.18f
                spawn(RainCoin(camX + 16f + Random.nextFloat() * (viewW - 32f), 34f))
            }
        }
        if (wonderT <= 0f) endWonderTime()
    }

    /** Wonder Time is over: everything goes back to normal, and a Wonder Seed pops out. */
    private fun endWonderTime() {
        wonderT = 0f
        if (!wonderBossFight()) wonder = false
        if (wonderEffect == WonderEffect.DANCE) for (f in foes) f.danceT = 0f
        wonderEffect = null
        sfx(Sound.KICK)
        val l = leader
        spawn(WonderSeed(l.cx + l.facing * 36f, l.y - 18f))
        toast("Wonder Time is over! Grab the WONDER SEED!")
    }

    private fun collectWonderSeed(s: WonderSeed) {
        coins += 20
        healHeart()
        sfx(Sound.ONEUP)
        for (i in 0 until 12) particles += Sparkle(s.cx, s.cy, kotlin.math.cos(i * 0.52f) * 120f, sin(i * 0.52f) * 120f, solidRainbow(i / 12f, 0f))
        particles += FloatText(s.cx, s.y - 6, "WONDER SEED! +20", 0xFFFFE14D.toInt())
        toast("WONDER SEED! +20 coins")
        sound.sayAs("A Wonder Seed!", Voice.HERO)
    }

    /** A free Cappy hat (Dino World): Rocco puts it on, ready to capture dinosaurs. */
    internal fun giveCappy() {
        flowerLevel[Power.CAPPY.ordinal] = maxOf(1, flowerLevel[Power.CAPPY.ordinal])
        power = Power.CAPPY
        if (riding == null && dino == null) switchTo(Who.ROCCO)
        sfx(Sound.POWERUP)
        sound.sayAs("Cappy! Let's catch a dinosaur!", Voice.HERO)
        toast("CAPPY! Throw him (THROW) at a dinosaur to BECOME it!")
    }

    /** Rocco pops back out (the bad guy runs off in a puff of smoke). */
    fun releaseCapture() {
        if (capture == null) return
        capture = null
        captureKind = null
        captureDashT = 0f
        wonderForm = false
        puff(rocco.cx, rocco.cy)
        sfx(Sound.KICK)
    }

    private fun captureAction(h: Hero) {
        h.cooldown = 0.4f
        when (captureKind) {
            CaptureKind.SHELLBACK -> { captureDashT = 0.8f; sfx(Sound.KICK) }
            CaptureKind.TRICERA -> { captureDashT = 1f; sfx(Sound.STOMP); say(h.cx, h.y - 8, "CHARGE!", 0.8f) }
            CaptureKind.TAXI -> { captureDashT = 0.8f; sfx(Sound.BUMP); say(h.cx, h.y - 8, "HONK HONK!", 0.8f) }
            CaptureKind.MEATBALL -> { captureDashT = 0.9f; sfx(Sound.KICK); say(h.cx, h.y - 8, "ROLL!", 0.8f) }
            CaptureKind.CHILI -> {
                // Fire breath: a fireball, like a Fire Flower.
                spawn(Shot(if (h.facing > 0) h.x + h.w else h.x - 9, h.y + 8, h.facing, Power.FIRE, 3, h))
                sfx(Sound.FIRE)
            }
            CaptureKind.ANKYLO -> {
                // Tail club SMASH: everything close by.
                shake = 0.3f
                sfx(Sound.BREAK)
                for (f in foes) if (!f.dying && f.active && abs(f.cx - h.cx) < 40f && abs(f.cy - h.cy) < 30f) f.hit(this, if (f.boss) 3 else 5)
                puff(h.cx - h.facing * 14f, h.cy)
            }
            CaptureKind.REX -> {
                // ROAR: bad guys nearby get knocked silly.
                shake = 0.4f
                sfx(Sound.BOSS_FIRE)
                say(h.cx, h.y - 8, "RAWR!", 0.8f)
                for (f in foes) if (!f.dying && f.active && hypot(f.cx - h.cx, f.cy - h.cy) < 110f) f.hit(this, if (f.boss) 2 else 3)
            }
            CaptureKind.BOMB -> {
                // KA-BOOM: every bad guy nearby, then Rocco pops out.
                shake = 0.5f
                sfx(Sound.BREAK)
                for (i in 0 until 14) particles += Sparkle(h.cx, h.cy, kotlin.math.cos(i * 0.45f) * 150f, sin(i * 0.45f) * 150f, 0xFFFF8A2A.toInt())
                for (f in foes) if (!f.dying && f.active && hypot(f.cx - h.cx, f.cy - h.cy) < 90f) f.hit(this, if (f.boss) 6 else 99)
                releaseCapture()
            }
            CaptureKind.ENDERMAN -> {
                // Never out of a locked boss arena (or the level): moveHero keeps him inside them, but this
                // runs after it, so for a frame he'd be off the screen and yank the camera out of the arena.
                val lo = camLock ?: 0f
                val hi = max(lo, (camLock?.let { it + viewW } ?: (level.w * TILE).toFloat()) - h.w)
                val nx = (h.x + h.facing * 80f).coerceIn(lo, hi)
                if (abs(nx - h.x) >= 1f && !level.solidAt(nx + h.w / 2, h.cy)) { puff(h.cx, h.cy); h.x = nx; sfx(Sound.PORTAL) } else sfx(Sound.BUMP)
            }
            CaptureKind.WITCH -> {
                val tx = h.cx + h.facing * 90f
                spawn(HeroPotion(h.cx - 5, h.y - 2, tx))
                sfx(Sound.FIRE)
            }
            else -> throwPowerPlain(h)
        }
    }

    /** Captured bad guys without a special move still punch. */
    private fun throwPowerPlain(h: Hero) {
        val reach = Body(if (h.facing > 0) h.x + h.w - 2 else h.x - 10, h.y + 4, 12f, 12f)
        for (f in foes) if (!f.dying && f.active && f.overlaps(reach)) f.hit(this, 2)
        sfx(Sound.KICK)
    }

    /** Draws Rocco as the bad guy he captured, wearing his cap. */
    fun drawCapture(gfx: Gfx, h: Hero, ox: Float) {
        val f = capture ?: return
        f.x = h.cx - f.w / 2
        f.y = h.bottom - f.h
        f.vx = h.facing * 30f
        if (captureDashT > 0f) gfx.oval(f.x + ox - 4, f.y - 4, f.w + 8, f.h + 8, 0x66FFFFFF)
        // Wonder magic: a little rainbow twinkle around the changed hero.
        if (wonderForm) {
            gfx.oval(f.x + ox - 3, f.y - 3, f.w + 6, f.h + 6, argb(70, solidRainbow(time, 0f)))
        }
        f.draw(this, gfx, ox)
        CappyHat.drawCap(gfx, h.cx - 6 + ox, f.y - 6, 0f, false)
    }

    fun startMega() {
        if (dino != null) dismount()
        if (riding == null) switchTo(Who.ROCCO)
        if (rocco.mini) { miniT = 0f; setMini(false) }
        megaT = 12f
        sfx(Sound.POWERUP)
        sound.sayAs("Mega Rocco! Stomp stomp!", Voice.HERO)
        toast("MEGA MUSHROOM! Giant Rocco squashes everything!")
        shake = 0.6f
    }

    fun startPropeller() {
        if (riding == null) switchTo(Who.ROCCO)
        propT = 20f
        sfx(Sound.POWERUP)
        sound.sayAs("Propeller! Wheee!", Voice.HERO)
        toast("PROPELLER! Press JUMP in the air to spin up high, hold JUMP to float down.")
    }

    // ---------------------------------------------------------------- Wonder power-ups: Elephant, Drill and Bubble Rocco

    /** Rocco grabbed a Wonder power-up from a power block: he turns into Elephant, Drill or Bubble Rocco. */
    fun givePowerUp(p: Power) {
        if (!PowerUps.isWonder(power)) powerBefore = power
        // Once found, it's on the crafting table's WONDER tab too (like Cappy).
        flowerLevel[p.ordinal] = maxOf(1, flowerLevel[p.ordinal])
        power = p
        poofed[p.ordinal] = false
        if (riding == null && dino == null) switchTo(Who.ROCCO)
        val r = rocco
        for (i in 0 until 10) particles += Sparkle(r.cx, r.cy, kotlin.math.cos(i * 0.63f) * 90f, sin(i * 0.63f) * 90f, solidRainbow(i / 10f))
        sfx(Sound.POWERUP)
        sound.sayAs(PowerUps.cheer(p), Voice.HERO)
        toast(PowerUps.hint(p))
    }

    /** A hit knocks the Wonder power-up off (POOF!) and Rocco goes back to the flower he had before. */
    private fun losePowerUp() {
        val r = rocco
        val lost = power
        power = if (flowerLevel[powerBefore.ordinal] > 0 && !PowerUps.isWonder(powerBefore)) powerBefore else Power.NONE
        // Gone for real: putting it back on costs ore again (a free EQUIP would undo every hit).
        poofed[lost.ordinal] = true
        r.drillSpin = 0f
        drillDownT = 0f
        puff(r.cx, r.y + 4f); puff(r.cx - 6f, r.cy); puff(r.cx + 6f, r.cy)
        particles += FloatText(r.cx, r.y - 6f, "POOF!", 0xFFFFFFFF.toInt())
        toast("POOF! No more ${lost.label}. Make a new one at CRAFT > WONDER!")
    }

    /**
     * True when [h] is Rocco wearing the Wonder power-up [p] where it shows, so he can use its moves. Mini Rocco
     * and a captured bad guy (Cappy's, or Wonder King Krag's magic) have no trunk or drill to show, so nothing
     * invisible gets whacked or drilled: they do their usual moves instead.
     */
    private fun powerShows(h: Hero, p: Power) = h === rocco && power == p && !h.mini && capture == null

    /**
     * How big Rocco's Wonder moves are next to usual. His box never changes, but MEGA Rocco is drawn twice as
     * big and a baby smaller, so the trunk, the drill whirl and the bubbles grow and shrink with his picture
     * and hit just what they're drawn touching.
     */
    private val moveSize get() = if (megaT > 0f) 2f else if (babyMode) Baby.SCALE else 1f

    /** True for blocks a drill or a trunk breaks right through: bricks, stone and ore (never ground, hard blocks or bedrock). */
    private fun drillable(tx: Int, ty: Int): Boolean {
        val t = level[tx, ty]
        return t != Tile.GROUND && t != Tile.DIRT && level.toughness(tx, ty) > 0
    }

    /** Breaks a block in one go, ore and all, with a shower of sparks. */
    private fun drillBlock(tx: Int, ty: Int) {
        mine(tx, ty, 99, rocco = true)
        if (level[tx, ty] != Tile.EMPTY) return
        for (i in 0 until 4) particles += Sparkle(tx * TILE + 8f, ty * TILE + 8f, (i - 1.5f) * 50f, -60f, 0xFFF4F8FF.toInt())
    }

    /** Elephant Rocco swings his trunk: WHAM! It whacks bad guys in front and smashes the blocks it hits. */
    private fun trunkWhack(h: Hero) {
        h.swing = PowerUps.TRUNK_TIME
        h.cooldown = 0.4f
        val lvl = flowerLevel[Power.ELEPHANT.ordinal].coerceAtLeast(1)
        val dmg = Power.ELEPHANT.damage + lvl - 1
        // Where the trunk swings: out in front of his face, measured from his feet (it's as big as he's drawn).
        val k = moveSize
        val reach = Body(if (h.facing > 0) h.cx + 4f * k else h.cx - 30f * k, h.bottom - 21f * k, 26f * k, 21f * k)
        var whacked = false
        for (f in foes) if (!f.dying && f.active && f.overlaps(reach) && f.hit(this, dmg)) whacked = true
        if (whacked) particles += FloatText(h.cx + h.facing * 18f * k, h.bottom - 25f * k, "WHAM!", 0xFFFFE14D.toInt())
        // Bricks, prize blocks, stone and ore right in front get smashed (plain ground just goes BUMP). Blocks bump
        // into his box, which never shrinks, so a baby trunk still reaches every block he can walk into (kb is never
        // under 1). A giant trunk sweeps every column from the one in front out to its tip, but stops at a wall:
        // it never reaches through ground or hard blocks to smash (or bonk a ? block) on the other side.
        val kb = max(k, 1f)
        val top = tileOf(h.bottom - 20f * kb)
        val bottom = tileOf(h.bottom - 3f)
        val last = tileOf(h.cx + h.facing * 14f * kb)
        var tx = tileOf(h.cx + h.facing * 14f)
        while (true) {
            var wall = false
            for (ty in top..bottom) {
                when (level[tx, ty]) {
                    Tile.BRICK, Tile.QCOIN, Tile.QHEART, Tile.QSTAR, Tile.QMYSTERY, Tile.QPOWER -> { bump(tx, ty); shake = max(shake, 0.12f) }
                    else -> when {
                        drillable(tx, ty) -> { drillBlock(tx, ty); shake = max(shake, 0.12f) }
                        Tile.solid(level[tx, ty]) -> wall = true
                    }
                }
            }
            if (wall || tx == last) break
            tx += h.facing
        }
        sfx(if (whacked) Sound.BOSS_HIT else Sound.KICK)
    }

    /** Drill Rocco spins round on the spot: the drill hits every bad guy close around him (and slows a fall). */
    private fun drillSpin(h: Hero) {
        h.drillSpin = PowerUps.SPIN_TIME
        h.cooldown = 0.5f
        if (!h.onGround) h.vy = min(h.vy, 40f)
        val lvl = flowerLevel[Power.DRILL.ordinal].coerceAtLeast(1)
        val dmg = Power.DRILL.damage + lvl - 1
        // The whirl goes round his middle, as big as he's drawn.
        val k = moveSize
        val cy = h.bottom - (h.bottom - h.cy) * k
        var hit = false
        for (f in foes) {
            if (f.dying || !f.active) continue
            val reach = PowerUps.SPIN_REACH * k + minOf(f.w, f.h) / 2f
            if (hypot(f.cx - h.cx, f.cy - cy) < reach && f.hit(this, dmg)) hit = true
        }
        if (hit) particles += FloatText(h.cx, h.bottom - 31f * k, "WHIRR!", 0xFFE8F0FF.toInt())
        sfx(Sound.ZAP)
    }

    /** Drill Rocco drills down through the block under his feet (bricks, stone and ore: never ground or bedrock). */
    private fun drillDown(h: Hero) {
        val ty = tileOf(h.bottom + 2f)
        val tx = tileOf(h.cx)
        if (!drillable(tx, ty) || !floorBelow(tx, ty + 1)) return
        // Line him up over the hole, so he drops right in.
        h.x = tx * TILE + (TILE - h.w) / 2f
        drillBlock(tx, ty)
        h.drillSpin = 0.25f
        h.crouching = false
    }

    /**
     * True when the column under row [from] reaches a floor the drill can't go through (ground, hard blocks, bedrock)
     * before any lava or spikes. A ship's planks or a ledge over a pit have nothing under them: drilling there
     * would drop Rocco right out of the bottom of the level.
     */
    private fun floorBelow(tx: Int, from: Int): Boolean {
        for (y in from until level.h) {
            val t = level[tx, y]
            if (t == Tile.LAVA || t == Tile.SPIKES) return false
            if (Tile.solid(t) && !drillable(tx, y)) return true
        }
        return false
    }

    /** Bubble Rocco blows a bubble: two can be out at once (more as the Bubble Flower levels up). */
    private fun blowBubble(h: Hero) {
        h.swing = 0.18f
        h.cooldown = 0.35f
        val lvl = flowerLevel[Power.BUBBLE.ordinal].coerceAtLeast(1)
        if (things.count { it is HeroBubble } >= 2 + lvl / 2) return
        // It comes out at his lips (up high on MEGA Rocco, low on a baby).
        val k = moveSize
        spawn(HeroBubble(h.cx + h.facing * 11f * k - 7f, h.bottom - 13f * k - 7f, h.facing, Power.BUBBLE.damage + lvl - 1))
        sfx(Sound.ARROW)
    }

    /**
     * A bubble touched a bad guy: ordinary ones pop (and turn into coins, unless they're the kind that never drops
     * any, see [dropsCoins]), bosses and big ones just take a hit.
     */
    fun bubbleHit(b: HeroBubble, f: Foe, damage: Int) {
        val pops = !f.boss && f.maxHp <= PowerUps.POP_HP && f !is Projectile
        if (f.hit(this, if (pops) 99 else damage) && pops && f.dying) {
            if (dropsCoins(f)) spawn(Coin(f.cx - 4f, f.y - 6f, popping = true))
            particles += FloatText(f.cx, f.y - 4f, "POP!", 0xFFBFF4FF.toInt())
            sfx(Sound.SPLASH)
        } else if (f.boss) particles += Boom(b.cx, b.cy, 18f)
    }

    /** A crazy mushroom: giant fireballs (or ice balls) for 20 seconds. */
    fun startCrazy(fire: Boolean) {
        if (riding == null && dino == null) switchTo(Who.ROCCO)
        // A little weaker than it was: 12 seconds, two balls at a time.
        if (fire) { crazyFireT = 12f; crazyIceT = 0f } else { crazyIceT = 12f; crazyFireT = 0f }
        sfx(Sound.POWERUP)
        sound.sayAs(if (fire) "Crazy fire! Wahoo!" else "Crazy ice! Brrr!", Voice.HERO)
        toast(if (fire) "CRAZY FIRE MUSHROOM! Giant bouncing fireballs for 12 seconds!" else "CRAZY ICE MUSHROOM! Giant ice balls that freeze bad guys, for 12 seconds!")
    }

    private fun throwCrazy(h: Hero) {
        val fire = crazyFireT > 0f
        h.cooldown = 0.35f
        h.cooldown = 0.5f
        if (things.count { it is CrazyBall } >= 4) return
        val sx = if (h.facing > 0) h.x + h.w else h.x - 16
        for (k in 0 until 2) spawn(CrazyBall(sx, h.y + 4, h.facing, fire, -20f - k * 140f))
        sfx(if (fire) Sound.BOSS_FIRE else Sound.FIRE)
    }

    private fun throwPower(h: Hero) {
        h.cooldown = 0.3f
        h.swing = 0.15f
        if ((crazyFireT > 0f || crazyIceT > 0f) && !h.mini) { throwCrazy(h); return }
        if (power == Power.CAPPY) {
            if (things.none { it is CappyHat }) { spawn(CappyHat(if (h.facing > 0) h.x + h.w else h.x - 12, h.y + 4, h.facing, h)); sfx(Sound.KICK) }
            return
        }
        if (tanookiT > 0 && !h.mini) { tailSpin(h); return }
        if (PowerUps.isWonder(power)) {
            // Mini Rocco has no trunk or drill (and the Wonder power-ups have nothing to throw): he punches.
            if (!powerShows(h, power)) { punch(h); return }
            when (power) {
                Power.ELEPHANT -> trunkWhack(h)
                Power.DRILL -> drillSpin(h)
                else -> blowBubble(h)
            }
            return
        }
        if (power == Power.NONE) {
            punch(h)
            if (toastT <= 0) toast("Mine ore with Blocky, then tap CRAFT!")
            return
        }
        val lvl = flowerLevel[power.ordinal].coerceAtLeast(1)
        val mine = things.count { it is Shot && it.thrower !== lugo }
        if (mine >= 1 + lvl) return
        // Every level adds 1 damage. Lv3+ throws two, Lv5 throws three, Lv4+ go through bad guys.
        val dmg = power.damage + lvl - 1
        val pierce = if (lvl >= 4) 2 else 0
        val sx = if (h.facing > 0) h.x + h.w else h.x - 9
        if (power == Power.SHELL) {
            // Toned down: one shell at a time (two at Lv5), and a slower throw.
            if (things.count { it is HomingShell } >= (if (lvl >= 5) 2 else 1)) return
            h.cooldown = 0.7f
            spawn(HomingShell(sx, h.y + 2, h.facing, dmg))
            if (lvl >= 5) spawn(HomingShell(sx, h.y - 10, h.facing, dmg))
            sfx(Sound.FIRE)
            return
        }
        val spread = if (power == Power.CRYSTAL) 70f else 0f
        spawn(Shot(sx, h.y + 8, h.facing, power, dmg, h, pierce))
        if (power == Power.CRYSTAL) {
            // Crystal always fans out three shards.
            spawn(Shot(sx, h.y + 8, h.facing, power, dmg, h, pierce, -spread))
            spawn(Shot(sx, h.y + 8, h.facing, power, dmg, h, pierce, spread))
        } else {
            if (lvl >= 3) spawn(Shot(sx, h.y - 1, h.facing, power, dmg, h, pierce))
            if (lvl >= 5) spawn(Shot(sx, h.y + 16, h.facing, power, dmg, h, pierce))
        }
        sfx(if (power == Power.THUNDER) Sound.ZAP else Sound.FIRE)
    }

    /** Rocco's plain punch, right in front of him. */
    private fun punch(h: Hero) {
        val reach = Body(if (h.facing > 0) h.x + h.w - 2 else h.x - 10, h.y + 4, 12f, 12f)
        for (f in foes) if (!f.dying && f.active && f.overlaps(reach)) f.hit(this, 1)
        sfx(Sound.KICK)
    }

    private fun monAttack(h: Hero) {
        h.cooldown = 0.45f
        h.swing = 0.2f
        val sx = if (h.facing > 0) h.x + h.w else h.x - 8
        if (mon.base == Mon.PUNCHO) {
            // A strong punch right in front.
            val reach = Body(if (h.facing > 0) h.x + h.w else h.x - 22, h.y, 22f, h.h)
            for (f in foes) if (!f.dying && f.active && f.overlaps(reach)) f.hit(this, 3)
            particles += FloatText(h.cx + h.facing * 16, h.y, "POW", 0xFFFFD21F.toInt())
            sfx(Sound.KICK)
            return
        }
        if (mon.base == Mon.BLOOM) {
            // Vine whip: a short-range lash that hits harder.
            particles += Vine(h.cx, h.y + 8, h.facing)
            val reach = Body(if (h.facing > 0) h.x + h.w else h.x - 34, h.y - 2, 34f, h.h + 4)
            for (f in foes) if (!f.dying && f.active && f.overlaps(reach)) f.hit(this, 2)
            sfx(Sound.KICK)
            return
        }
        spawn(MonShot(sx, h.y + 4, h.facing, mon))
        sfx(if (mon.base == Mon.SPARKY) Sound.ZAP else Sound.FIRE)
    }

    /** A Mega Pokemon's crown spits too: flame (red), water (blue) or leaves (green), on top of its normal attack. */
    private fun crownSpit(h: Hero) {
        val kind = CrownKind.of(mon) ?: return
        spawn(CrownSpit(if (h.facing > 0) h.x + h.w - 2 else h.x - 8, h.y - 6, h.facing, kind, monAttack + 1))
        sfx(when (kind) { CrownKind.FIRE -> Sound.FIRE; CrownKind.WATER -> Sound.SPLASH; CrownKind.LEAF -> Sound.KICK })
    }

    /** The Pokemon's huge SUPER move. It takes [SUPER_TIME] seconds to charge again. */
    private fun useSuper() {
        if (superCharge < 1f) {
            sfx(Sound.BUMP)
            toast("${mon.superName} is still charging...")
            return
        }
        superCharge = 0f
        superFlash = 1f
        val m = partner
        // The Pokemon jumps in next to whoever you're playing to do its move.
        if (m !== leader) { teleport(m, leader); m.facing = leader.facing }
        val dir = m.facing
        val mx = m.cx
        val my = m.cy
        sound.sayAs("${mon.label}! ${mon.superName.lowercase()}!", Voice.MON)
        // Water Pokemon refill the team's air too.
        if (mon.swimmer) air = AIR_MAX
        bannerTitle = mon.superName + "!"
        bannerSub = ""
        bannerT = 1.2f
        shake = 0.4f
        fun onScreen(f: Foe) = f.active && !f.dying && f.x + f.w > camX && f.x < camX + viewW
        when (mon.base) {
            Mon.SPARKY -> {
                particles += SuperFx(mx, my, mon, dir, 0f)
                for (f in foes.filter(::onScreen)) {
                    particles += Bolt(f.cx, -10f, f.cx, f.cy, 0xFFFFF27A.toInt(), 3f)
                    f.hit(this, superDmg(6))
                }
                sfx(Sound.ZAP)
            }
            Mon.BLAZE -> {
                val w = 190f
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(if (dir > 0) mx else mx - w, my - 30f, w, 60f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) f.hit(this, superDmg(9))
                sfx(Sound.BOSS_FIRE)
            }
            Mon.HYDRO -> {
                val w = viewW * 0.6f
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(mx - w, my - 26f, w * 2, 52f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) {
                    f.hit(this, superDmg(8))
                    f.vx += if (f.cx > mx) 120f else -120f
                }
                sfx(Sound.BREAK)
            }
            Mon.BLOOM -> {
                val w = viewW
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(if (dir > 0) mx else mx - w, my - 20f, w, 40f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) f.hit(this, superDmg(10))
                sfx(Sound.BOSS_HIT)
            }
            Mon.EMBER -> {
                particles += SuperFx(mx, my, mon, dir, 0f)
                for (f in foes.filter { onScreen(it) && hypot(it.cx - mx, it.cy - my) < 140f }) f.hit(this, superDmg(9))
                sfx(Sound.BOSS_FIRE)
            }
            Mon.SPLASHY -> {
                val w = 230f
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(if (dir > 0) mx else mx - w, my - 30f, w, 60f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) f.hit(this, superDmg(8))
                sfx(Sound.SPLASH)
            }
            Mon.MYSTIC -> {
                particles += SuperFx(mx, my, mon, dir, 0f)
                for (f in foes.filter(::onScreen)) f.hit(this, superDmg(6))
                hearts = min(MAX_HEARTS, hearts + 2)
                particles += FloatText(mx, my - 20, "+2 HEARTS", 0xFFFF9AD0.toInt())
                sfx(Sound.ONEUP)
            }
            Mon.PUNCHO -> {
                val w = 110f
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(if (dir > 0) mx else mx - w, my - 30f, w, 60f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) f.hit(this, superDmg(16))
                sfx(Sound.BOSS_HIT)
            }
            Mon.SPOOKY -> {
                particles += SuperFx(mx, my, mon, dir, 0f)
                for (f in foes.filter(::onScreen)) f.hit(this, superDmg(6))
                sfx(Sound.ZAP)
            }
            Mon.LUGIA -> {
                val w = viewW
                particles += SuperFx(mx, my, mon, dir, w)
                val zone = Body(if (dir > 0) mx else mx - w, my - 50f, w, 100f)
                for (f in foes.filter { onScreen(it) && it.overlaps(zone) }) {
                    f.hit(this, superDmg(8))
                    f.vx += dir * 160f
                }
                if (mon.swimmer) air = AIR_MAX
                sfx(Sound.BOSS_FIRE)
            }
            else -> {}
        }
    }

    // ---------------------------------------------------------------- Pokemon levels

    /** Experience needed to go from level [lv] to the next one. */
    fun xpToNext(lv: Int) = 10 + 8 * lv

    /** A Pokemon's level (1 to [MON_MAX_LEVEL]) from its experience points. */
    fun monLevel(m: Mon = mon): Int {
        var xp = monXp[m.root.ordinal]
        var lv = 1
        while (lv < MON_MAX_LEVEL && xp >= xpToNext(lv)) { xp -= xpToNext(lv); lv++ }
        return lv
    }

    /** How far the Pokemon is to its next level, from 0 to 1. */
    fun monXpFraction(m: Mon = mon): Float {
        var xp = monXp[m.root.ordinal]
        var lv = 1
        while (lv < MON_MAX_LEVEL && xp >= xpToNext(lv)) { xp -= xpToNext(lv); lv++ }
        return if (lv >= MON_MAX_LEVEL) 1f else xp / xpToNext(lv).toFloat()
    }

    /** The Pokemon learns something: at a new level it gets a little stronger. */
    fun gainXp(n: Int, m: Mon = mon) {
        if (monLevel(m) >= MON_MAX_LEVEL) return
        val before = monLevel(m)
        monXp[m.root.ordinal] += n
        val after = monLevel(m)
        if (after > before) {
            sfx(Sound.ONEUP)
            val evo = m.line.firstOrNull { it.evolveLevel in (before + 1)..after && it != Mon.LUGIA && it.stage > 1 }
            if (evo != null) {
                toast("${m.label} can EVOLVE into ${evo.label}! Go to the Pokemon mat at home.")
                sound.sayAs("What? ${m.label} can evolve!", Voice.HERO)
            } else {
                toast("${m.label} grew to LEVEL $after!" + if (after == MON_MAX_LEVEL) " (That's the top level!)" else "")
                sound.sayAs("${m.label} grew to level $after!", Voice.MON)
            }
        }
    }

    /** SUPER moves charge a bit faster as the Pokemon grows: 25 seconds at level 1, about 20 at level 10. */
    fun superTime() = SUPER_TIME * (1f - 0.024f * (monLevel() - 1))

    /** SUPER moves hit 4% harder per level (at most about a third harder at level 10). */
    fun superDmg(n: Int) = n + (n * (monLevel() - 1) * 4 + 50) / 100 + (mon.stage - 1) * (n + 4) / 8

    /** The Pokemon's normal attack: one more damage from level 6. */
    val monAttack get() = if (monLevel() >= 6) 2 else 1

    // ======================================================================== Crafting

    enum class Kind { FLOWER, PICK, HEART, APPLE, TNT, TRAP, STAR, MINI, HOUSE, BED, SWORD, ARMOR, BLACK, SHIELD, BOW }

    class Recipe(
        val title: String, val note: String, val costs: List<Pair<Ore, Int>>, val coinCost: Int,
        val button: String, val enabled: Boolean, val icon: Power?, val kind: Kind, val sword: Sword = Sword.NONE,
        val armor: Armor = Armor.NONE, val shield: Shield = Shield.NONE, val house: HouseType = HouseType.COTTAGE,
        val bow: Bow = Bow.NONE,
    )

    private fun has(costs: List<Pair<Ore, Int>>, coinCost: Int) =
        costs.all { (o, n) -> inventory[o.ordinal] >= n } && coins >= coinCost

    /**
     * A flower (or Wonder power-up) on the crafting table: make it, level it up, or put it back on for free.
     * A Wonder power-up that a hit knocked off ([poofed]) isn't free: MAKE costs the ore again (and levels it up).
     */
    private fun flowerRecipe(p: Power): Recipe {
        val lvl = flowerLevel[p.ordinal]
        val ore = p.ore!!
        val note = when (p) {
            Power.BOOM -> "Iron: weakest. Comes back!"
            Power.FIRE -> "Gold: strong bouncing fire"
            Power.ICE -> "Diamond: the strongest!"
            Power.GRASS -> "Emerald: GREEN ARMOR + leaves"
            Power.THUNDER -> "Copper: zaps jump to more bad guys"
            Power.SHELL -> "Diamond: homing shells + sprint to spin!"
            Power.CAPPY -> if (clearedCount() < CAPPY_LEVELS) "LOCKED: beat $CAPPY_LEVELS levels (${clearedCount()} so far)" else "Throw Cappy: BECOME a bad guy and use its power!"
            Power.GOLD -> "Golden fireballs: every hit makes coins!"
            Power.ELEPHANT, Power.DRILL, Power.BUBBLE -> PowerUps.note(p)
            else -> "Amethyst: three crystal shards"
        }
        // Cappy is special: it costs a lot more, and only after beating 15 levels.
        val costs = if (p == Power.CAPPY) listOf(Ore.SAPPHIRE to 8, Ore.DIAMOND to 4, Ore.AMETHYST to 3) else listOf(ore to COST)
        val cappyLocked = p == Power.CAPPY && lvl == 0 && clearedCount() < CAPPY_LEVELS
        val (button, enabled) = when {
            cappyLocked -> "LOCKED" to false
            lvl == 0 || poofed[p.ordinal] -> "MAKE" to has(costs, 0)
            power != p -> "EQUIP" to true
            lvl >= MAX_FLOWER_LV -> "MAX" to false
            else -> "Lv${lvl + 1}" to has(costs, 0)
        }
        val title = if (lvl > 0) "${p.label} Lv$lvl" else p.label
        return Recipe(title, note, if (button == "EQUIP" || button == "MAX") emptyList() else costs, 0, button, enabled, p, Kind.FLOWER)
    }

    /** The recipes on one tab of the crafting table. */
    fun recipes(tab: Int = craftTab): List<Recipe> = when (TABS.getOrNull(tab)) {
        "FLOWERS" -> listOf(Power.BOOM, Power.FIRE, Power.ICE, Power.GRASS, Power.THUNDER, Power.CRYSTAL, Power.SHELL, Power.CAPPY, Power.GOLD).map { flowerRecipe(it) }
        // Elephant, Drill and Bubble Rocco (they also come out of power blocks in the levels).
        "WONDER" -> PowerUps.ALL.map { flowerRecipe(it) }
        "SUPPLIES" -> {
            val next = pickTier + 1
            val pickOre = when (next) { 2 -> Ore.IRON; 3 -> Ore.GOLD; 4 -> Ore.DIAMOND; else -> Ore.AMETHYST }
            val pick = if (pickTier >= 5) {
                val c = listOf(Ore.AMETHYST to COST)
                val worn = pickHp < pickDurability(5)
                Recipe("AMETHYST PICKAXE", "The best! ${pickHp}/${pickDurability(5)} left. Make again to fix it", c, 0, if (worn) "FIX" else "MAX", worn && has(c, 0), null, Kind.PICK)
            } else {
                val c = listOf(pickOre to COST)
                Recipe("${TeamArt.pickName(next)} PICKAXE", "Mines faster. Lasts ${pickDurability(next)} blocks", c, 0, "MAKE", has(c, 0), null, Kind.PICK)
            }
            val heart = listOf(Ore.STONE to 5)
            val apple = listOf(Ore.GOLD to 4)
            val tntCost = listOf(Ore.STONE to 8, Ore.IRON to 3)
            val trapCost = listOf(Ore.IRON to 4)
            val star = listOf(Ore.AMETHYST to 3, Ore.DIAMOND to 2)
            val miniCost = listOf(Ore.EMERALD to 2, Ore.STONE to 4)
            listOf(
                pick,
                Recipe("HEART", "Heals one heart", heart, 0, "MAKE", has(heart, 0) && hearts < MAX_HEARTS, null, Kind.HEART),
                Recipe("GOLDEN APPLE", "All hearts back + 1 armor", apple, 0, "MAKE", has(apple, 0), null, Kind.APPLE),
                Recipe("TNT x2", "Throw it! Blows up a 5x5 area. You have $tnt", tntCost, 0, "MAKE", has(tntCost, 0), null, Kind.TNT),
                Recipe("SPIKE TRAP", "Set it down: bad guys walk into it", trapCost, 0, "MAKE", has(trapCost, 0) && leader.onGround, null, Kind.TRAP),
                Recipe("SUPER STAR", "10 seconds of invincibility!", star, 0, "MAKE", has(star, 0), null, Kind.STAR),
                Recipe("MINI MUSHROOM", "Rocco goes tiny and floats up high", miniCost, 0, "MAKE", has(miniCost, 0), null, Kind.MINI),
            )
        }
        "WEAPONS" -> Sword.entries.filter { it != Sword.NONE }.map { sw ->
            val costs = listOf(sw.ore!! to sw.cost)
            val (button, enabled) = when {
                sword == sw -> (if (swordHp < sw.durability) "FIX" else "READY") to (swordHp < sw.durability && has(costs, 0))
                sword != Sword.NONE && sw.damage < sword.damage -> "BETTER" to false
                else -> "MAKE" to has(costs, 0)
            }
            val note = if (sword == sw) "Holding it: $swordHp/${sw.durability} swings left" else "${sw.note}. Lasts ${sw.durability} hits"
            Recipe(sw.label, note, costs, 0, button, enabled, null, Kind.SWORD, sw)
        } + run {
            // Rare and pricey: the one-time Black Flower.
            val c = listOf(Ore.DIAMOND to 3, Ore.AMETHYST to 3, Ore.EMERALD to 3)
            listOf(Recipe("BLACK FLOWER", "One use: gets EVERY bad guy near you! Have $blackFlowers", c, 20, "MAKE", has(c, 20), null, Kind.BLACK))
        }
        "BOWS" -> Bow.entries.filter { it != Bow.NONE }.map { b ->
            val (button, enabled) = when {
                bow == b -> "READY" to false
                bow != Bow.NONE && b.ordinal < bow.ordinal -> "BETTER" to false
                else -> "MAKE" to has(b.costs, b.coins)
            }
            val note = if (bow == b) "Blocky's SHOOT button fires it" else "${b.note}. Blocky only"
            Recipe(b.label, note, b.costs, b.coins, button, enabled, null, Kind.BOW, bow = b)
        }
        "ARMOR" -> Armor.entries.filter { it != Armor.NONE }.map { a ->
            val c = listOf(a.ore!! to a.cost)
            val wearing = armorType == a
            val note = if (wearing) "Wearing it: $armorHp/${a.durability} left. Make again to fix it" else "Takes ${a.durability} hits, then breaks"
            val weaker = armorType != Armor.NONE && a.ordinal < armorType.ordinal
            Recipe(a.label, note, c, 25, if (wearing) "FIX" else if (weaker) "BETTER" else "MAKE", !weaker && has(c, 25) && !(wearing && armorHp >= a.durability), null, Kind.ARMOR, armor = a)
        }
        "SHIELDS" -> Shield.entries.filter { it != Shield.NONE }.map { sh ->
            val holding = shieldType == sh
            val note = if (holding) "Holding it: $shieldHp/${sh.durability} left. Make again to fix it" else "Blocks ${sh.durability} hits from the front"
            val weaker = shieldType != Shield.NONE && sh.ordinal < shieldType.ordinal
            Recipe(sh.label, note, sh.costs, 10, if (holding) "FIX" else if (weaker) "BETTER" else "MAKE", !weaker && has(sh.costs, 10) && !(holding && shieldHp >= sh.durability), null, Kind.SHIELD, shield = sh)
        }
        else -> emptyList()
    }

    /** True when the crafting table has something new to make (the CRAFT button glows). */
    val canCraftSomething get() =
        recipes(0).any { it.enabled && it.button != "EQUIP" } || recipes(1).first().enabled

    fun craft(i: Int, tab: Int = craftTab) {
        val r = recipes(tab).getOrNull(i) ?: return
        if (!r.enabled) {
            sfx(Sound.BUMP)
            toast(
                when {
                    r.button == "MAX" -> "That's already the best!"
                    r.button == "LOCKED" -> "Cappy unlocks after beating $CAPPY_LEVELS levels."
                    r.button == "READY" -> "Blocky is already holding that sword!"
                    r.button == "BETTER" -> "You already have a better one! Making this would waste your stuff."
                    r.kind == Kind.HEART && hearts >= MAX_HEARTS -> "Hearts are full!"
                    r.kind == Kind.BED && house == null -> "Build a HOUSE first!"
                    r.kind == Kind.BED && bed != null -> "You already have a bed here."
                    r.kind == Kind.HOUSE && has(r.costs, 0) -> "Stand on flat ground (not in a boss fight)."
                    else -> "Need " + (r.costs.map { "${it.second} ${it.first.label}" } +
                        (if (r.coinCost > 0) listOf("${r.coinCost} COINS") else emptyList())).joinToString(" + ") + "!"
                },
            )
            return
        }
        // The crafting table at home: things that are used right away in a level are made there instead.
        if (homeCraft && r.kind in NOT_AT_HOME) {
            sfx(Sound.BUMP)
            toast("Make that one in a level!")
            return
        }
        for ((o, n) in r.costs) inventory[o.ordinal] -= n
        coins -= r.coinCost
        val p = r.icon
        var color = r.costs.firstOrNull()?.first?.color ?: 0xFFFFFFFF.toInt()
        when (r.kind) {
            Kind.FLOWER -> {
                // A hit knocks a Wonder power-up off, back to the flower Rocco had on before it.
                if (PowerUps.isWonder(p!!) && !PowerUps.isWonder(power)) powerBefore = power
                if (r.button == "EQUIP") {
                    power = p
                    toast(if (PowerUps.isWonder(p)) PowerUps.hint(p) else "${p.label} ready!")
                } else {
                    flowerLevel[p.ordinal] = min(MAX_FLOWER_LV, flowerLevel[p.ordinal] + 1)
                    power = p
                    poofed[p.ordinal] = false
                    if (p == Power.GRASS) armor = min(MAX_ARMOR, flowerLevel[p.ordinal] + 2)
                    toast(if (PowerUps.isWonder(p) && flowerLevel[p.ordinal] == 1) PowerUps.hint(p) else "${p.label} Lv${flowerLevel[p.ordinal]}!")
                }
            }
            Kind.PICK -> {
                if (pickTier < 5) pickTier++
                pickHp = pickDurability(pickTier)
                toast("${TeamArt.pickName(pickTier)} PICKAXE! It can mine $pickHp blocks.")
            }
            Kind.HEART -> { hearts++; toast("+1 HEART") }
            Kind.APPLE -> {
                hearts = MAX_HEARTS
                armor = min(MAX_ARMOR, armor + 1)
                toast("Crunch! All hearts back!")
            }
            Kind.TNT -> { tnt += 2; toast("You have $tnt TNT. Press the TNT button to throw!") }
            Kind.TRAP -> {
                val l = leader
                things += SpikeTrap(if (l.facing > 0) l.x + l.w + 4 else l.x - 20, l.bottom)
                toast("Spike trap set!")
            }
            Kind.STAR -> { startStar(); setState(State.PLAY); return }
            Kind.MINI -> { startMini(); setState(State.PLAY); return }
            Kind.ARMOR -> {
                armorType = r.armor
                armorHp = r.armor.durability
                toast("${r.armor.label}! It wears down a little every time you're hit.")
                color = r.armor.color
            }
            Kind.SHIELD -> {
                shieldType = r.shield
                shieldHp = r.shield.durability
                toast("${r.shield.label}! Face the bad guys and it blocks their hits.")
                color = r.shield.color
            }
            Kind.BLACK -> {
                blackFlowers++
                toast("A BLACK FLOWER! Tap its button to use it (just once).")
                color = 0xFFC060FF.toInt()
            }
            Kind.BOW -> {
                bow = r.bow
                toast("${r.bow.label}! Switch to Blocky and tap SHOOT.")
                color = r.bow.color
            }
            Kind.SWORD -> {
                swordsOwned = 1 shl r.sword.ordinal
                sword = r.sword
                swordHp = r.sword.durability
                toast(if (r.button == "FIX") "${r.sword.label} fixed!" else "${r.sword.label}! Blocky swings it at bad guys.")
                color = r.sword.blade
            }
            Kind.HOUSE -> {
                val moving = house != null && houseType == r.house
                val hadBed = bed != null
                house?.let { it.removed = true }
                bed?.let { it.removed = true }
                bed = null
                houseType = r.house
                val hx = leader.cx - 36
                house = House(hx, leader.bottom, houseType).also { things += it }
                if (moving && hadBed) bed = Bed(hx + 34, leader.bottom).also { things += it }
                toast(if (moving) "Your ${houseType.label} moved here!" else "Your new ${houseType.label}! Walk to the door and press ENTER.")
                color = 0xFFD8603A.toInt()
            }
            Kind.BED -> {
                val h = house!!
                bed = Bed(h.x + 34, h.bottom).also { things += it }
                toast("Stand on the bed and press the action button to sleep and SAVE.")
                color = 0xFFE52521.toInt()
            }
        }
        sfx(Sound.POWERUP)
        if (!homeCraft) for (h in team) repeat(6) {
            particles += Sparkle(h.cx, h.cy, Random.nextFloat() * 120 - 60, -Random.nextFloat() * 90, color)
        }
    }

    // ======================================================================== TNT, Poseidon, water, spikes, Dennis

    private fun throwTnt() {
        if (tnt <= 0 || riding != null) return
        tnt--
        val l = leader
        spawn(ThrownTnt(l.cx - 5, l.y, l.facing))
        sfx(Sound.KICK)
    }

    /** The TNT goes off: every block (except the very bottom) and every bad guy in the grid is hit. */
    fun tntBlast(tx: Int, ty: Int) {
        val r = ThrownTnt.RADIUS
        shake = 0.6f
        sfx(Sound.BOSS_FIRE)
        sfx(Sound.BREAK)
        for (dy in -r..r) for (dx in -r..r) {
            val x = tx + dx
            val y = ty + dy
            if (Random.nextInt(3) == 0) particles += Boom(x * TILE + 8f, y * TILE + 8f, 16f + Random.nextFloat() * 10f)
            if (level.toughness(x, y) > 0) {
                val ore = Tile.ore(level[x, y])
                level[x, y] = Tile.EMPTY
                debris(x, y, ore?.dark ?: 0xFF8A5A2A.toInt(), 2)
                if (ore != null) inventory[ore.ordinal]++
            }
        }
        val zone = Body((tx - r) * TILE.toFloat(), (ty - r) * TILE.toFloat(), (2 * r + 1) * TILE.toFloat(), (2 * r + 1) * TILE.toFloat())
        for (f in foes) if (!f.dying && f.active && f.overlaps(zone)) f.hit(this, 8)
    }

    /** A bomb-bomb goes off: bad guys nearby get hit, bricks and stone crumble, and the team gets hurt if they're too close. */
    fun bombBlast(x: Float, y: Float, hurtsTeam: Boolean) {
        particles += Boom(x, y, 34f)
        shake = 0.4f
        sfx(Sound.BOSS_FIRE)
        val tx0 = tileOf(x)
        val ty0 = tileOf(y)
        for (ty in ty0 - 1..ty0 + 1) for (tx in tx0 - 1..tx0 + 1) {
            val t = level[tx, ty]
            if (t == Tile.BRICK || (level.toughness(tx, ty) > 0 && t != Tile.GROUND)) {
                val ore = Tile.ore(t)
                level[tx, ty] = Tile.EMPTY
                debris(tx, ty, ore?.dark ?: 0xFFB4501C.toInt(), 3)
                if (ore != null) inventory[ore.ordinal]++
            }
        }
        for (f in foes) if (f.active && !f.dying && f !is BombBomb && hypot(f.cx - x, f.cy - y) < 44f) f.hit(this, 6)
        // Chain reaction!
        for (f in foes) if (f is BombBomb && !f.dying && !f.removed && hypot(f.cx - x, f.cy - y) < 44f) f.hit(this, 1)
        if (hurtsTeam && hypot(leader.cx - x, leader.cy - y) < 32f) hurt()
    }

    /** The Black Flower: pulls in every bad guy near the team and gets rid of them. One use! */
    private fun useBlackFlower() {
        if (blackFlowers <= 0) return
        blackFlowers--
        val l = leader
        shake = 0.6f
        sfx(Sound.BOSS_FIRE)
        sound.sayAs("Black flower!", Voice.HERO)
        bannerTitle = "BLACK FLOWER!"
        bannerSub = ""
        bannerT = 1.5f
        particles += BlackBloom(l.cx, l.cy)
        for (f in foes) {
            if (!f.active || f.dying || hypot(f.cx - l.cx, f.cy - l.cy) > BLACK_RANGE) continue
            particles += Bolt(f.cx, f.cy, l.cx, l.cy, 0xFFC060FF.toInt())
            if (f.boss) f.hit(this, 12) else f.hit(this, 999)
        }
    }

    private fun callPoseidon() {
        if (coins < POSEIDON_COST) {
            toast("Poseidon needs $POSEIDON_COST coins. You have $coins.")
            return
        }
        coins -= POSEIDON_COST
        // A giant wave rolls in from behind the team and crashes forward across the screen.
        floodT = WAVE_TIME
        waveDir = leader.facing
        waveS = if (waveDir > 0) -80f else viewW + 80f
        waveHit.clear()
        shake = 1f
        sfx(Sound.WAVE)
        // Poseidon speaks Greek: "I am Poseidon!"
        sound.sayAs(POSEIDON_LINE, Voice.GOD)
        bannerTitle = "POSEIDON!"
        bannerSub = "A GIANT WAVE crashes over the bad guys!"
        bannerT = 2.5f
    }

    /** The wave's front sweeps across the screen, hitting and washing away every bad guy it passes. */
    private fun updateWave(dt: Float) {
        waveS += waveDir * 380f * dt
        val waveX = camX + waveS
        if (floodT > 0.4f && Random.nextFloat() < dt * 30) {
            particles += Sparkle(waveX + waveDir * Random.nextFloat() * 20f, 60f + Random.nextFloat() * 120f, waveDir * (60f + Random.nextFloat() * 80f), -60f - Random.nextFloat() * 60f, 0xFFDDF4FF.toInt())
        }
        for (f in foes) {
            if (!f.active || f.dying || f in waveHit) continue
            if (f.x + f.w < camX - 40 || f.x > camX + viewW + 40) continue
            val passed = if (waveDir > 0) f.cx < waveX else f.cx > waveX
            if (!passed) continue
            waveHit += f
            f.hit(this, if (f.boss) 6 else 99)
            if (!f.boss) { f.vx = waveDir * 220f; f.vy = -240f }
            repeat(4) { particles += Sparkle(f.cx, f.cy, waveDir * (40f + it * 30f), -80f - it * 20f, 0xFFBFE8FF.toInt()) }
            shake = max(shake, 0.25f)
        }
    }

    private fun updateWater(dt: Float) {
        if (level.def.shoreX < 0) return
        val l = leader
        if (metal && l === rocco) { air = AIR_MAX }
        else if (inWater(l)) {
            air -= dt * (if (mon.swimmer) 0.5f else 1f)
            if (air <= 0f) {
                air = 10f
                if (starT <= 0) hearts--
                sfx(Sound.HURT)
                toast("Out of air! Find the BUBBLES!")
                if (hearts <= 0) { knockedOut(); return }
            }
        } else air = AIR_MAX
        // Bubble vents puff out a bubble every so often.
        val first = (camX / TILE).toInt() - 1
        val last = ((camX + viewW) / TILE).toInt() + 1
        for (k in level.vents) {
            val tx = k % level.w
            if (tx !in first..last) continue
            val ty = k / level.w
            val t = (ventT[k] ?: Random.nextFloat()) - dt
            if (t <= 0) {
                spawn(Bubble(tx * TILE + 3f, ty * TILE - 10f))
                ventT[k] = 1.6f
            } else ventT[k] = t
        }
    }

    private fun updateSpikes(dt: Float) {
        if (spikeT > 0) spikeT -= dt
        val l = leader
        val ty = tileOf(l.bottom - 2)
        if (level[tileOf(l.x + 2), ty] == Tile.SPIKES || level[tileOf(l.x + l.w - 2), ty] == Tile.SPIKES) {
            hurt()
            l.vy = -260f
        }
        if (lugoIn) {
            // (Spikes hurt LUGO too.)
            val h = lugo
            val hy = tileOf(h.bottom - 2)
            if (level[tileOf(h.x + 2), hy] == Tile.SPIKES || level[tileOf(h.x + h.w - 2), hy] == Tile.SPIKES) {
                hurtLugo(null)
                h.vy = -260f
            }
        }
        // Spike traps hurt bad guys too.
        if (spikeT <= 0) {
            spikeT = 0.5f
            for (f in foes) {
                if (f.dying || f.boss || !f.active) continue
                val fy = tileOf(f.bottom - 2)
                if (level[tileOf(f.cx), fy] == Tile.SPIKES) f.hit(this, 1)
            }
        }
    }

    // ---------------------------------------------------------------- Spotty and the funny scenes

    fun sayAs(text: String, voice: Voice) = sound.sayAs(text, voice)

    /** Counts down to Spotty showing up (negative: not in this level). */
    private var spottyT = -1f

    /** Spotty pops up in some levels (about 4 in 10), a little while after the start. */
    private fun planSpotty(index: Int) {
        spottyT = if (Random.nextFloat() < 0.4f && !Levels.all[index].isBossLevel) 8f + Random.nextFloat() * 20f else -1f
    }

    private fun updateSpotty(dt: Float) {
        if (spottyT < 0f || boss != null || level.def.shoreX >= 0) return
        spottyT -= dt
        if (spottyT > 0f) return
        val l = leader
        if (!l.onGround) { spottyT = 1f; return }
        spottyT = -1f
        spawn(Spotty(camX + viewW + 20f, l.bottom, Spotty.LINES.random()))
    }

    internal fun spottyForTest() { spottyT = 0.01f }

    /** The funny scenes can be turned off (for tests). */
    var funnyScenes = true
    var sceneKind = 0
        private set
    private var sceneNext = 0
    private var sceneCue = 0

    fun startScene(next: Int) {
        // They take turns, so each one is a surprise.
        val n = storage.load(key("scenes"))
        storage.save(key("scenes"), n + 1)
        playScene(nextSceneKind(n), next)
    }

    /**
     * The [n]th scene in turn. Ones you've never seen go first, so brand-new scenes (from an update) show up
     * right away instead of after a long wait for their turn.
     */
    internal fun nextSceneKind(n: Int): Int {
        val count = Scenes.titles.size
        val turn = n % count
        for (k in 0 until count) {
            val kind = (turn + k) % count
            if (!sceneSeen(kind)) return kind
        }
        return turn
    }

    /** Scenes you've seen (bits, saved in two keys: there are more than 32), so you can watch them again at the MOVIES. */
    var scenesSeen = 0L
        private set

    fun sceneSeen(kind: Int) = scenesSeen and (1L shl kind) != 0L

    private fun saveScenesSeen() {
        storage.save(key("scenesSeen"), scenesSeen.toInt())
        storage.save(key("scenesSeen2"), (scenesSeen ushr 32).toInt())
    }

    /** Plays scene [kind]; [next] is the level to go to after (or [BACK_HOME] for the movies). */
    fun playScene(kind: Int, next: Int) {
        sceneKind = kind
        sceneNext = next
        sceneCue = 0
        if (!sceneSeen(kind)) { scenesSeen = scenesSeen or (1L shl kind); saveScenesSeen() }
        setState(State.SCENE)
    }

    private val BACK_HOME = -2

    /** The MOVIES menu (the TV or the movie screen at home): watch every funny scene you've unlocked. */
    var theater = false
        private set
    private var theaterPage = 0
    private val THEATER_PER_PAGE = 10

    private fun theaterX(i: Int) = viewW / 2 - 156f + (i % 2) * 160f
    private fun theaterY(i: Int) = 46f + (i / 2) * 32f

    private fun updateTheater(tapped: Boolean) {
        val pages = (Scenes.titles.size + THEATER_PER_PAGE - 1) / THEATER_PER_PAGE
        if (nav.left || nav.right) { theaterPage = (theaterPage + (if (nav.right) 1 else pages - 1)) % pages; shopCursor = 0 }
        if (nav.up) shopCursor = maxOf(0, shopCursor - 1)
        if (nav.down) shopCursor = minOf(THEATER_PER_PAGE - 1, shopCursor + 1)
        if (nav.a) { watch(theaterPage * THEATER_PER_PAGE + shopCursor); return }
        if (nav.b) { theater = false; return }
        if (!tapped || input.tapX < 0f) return
        if (input.tapY > VIEW_H - 22f) { theaterPage = (theaterPage + (if (input.tapX > viewW / 2) 1 else pages - 1)) % pages; sfx(Sound.KICK); return }
        for (i in 0 until THEATER_PER_PAGE) {
            if (input.tapX in theaterX(i)..(theaterX(i) + 152f) && input.tapY in theaterY(i)..(theaterY(i) + 28f)) { watch(theaterPage * THEATER_PER_PAGE + i); return }
        }
        theater = false
    }

    internal fun watch(kind: Int) {
        if (kind !in Scenes.titles.indices) return
        if (!sceneSeen(kind)) { sfx(Sound.BUMP); toast("You haven't unlocked that one yet! Keep beating levels."); return }
        theater = false
        playScene(kind, BACK_HOME)
    }

    private fun renderTheater(gfx: Gfx) {
        gfx.rect(0f, 22f, viewW, VIEW_H - 22, 0xEE120A1A.toInt())
        gfx.shadowText("MOVIES: YOUR FUNNY SCENES (${scenesSeen.countOneBits()}/${Scenes.titles.size})", viewW / 2, 38f, 9f, 0xFFFFD21F.toInt(), 1)
        for (i in 0 until THEATER_PER_PAGE) {
            val k = theaterPage * THEATER_PER_PAGE + i
            if (k >= Scenes.titles.size) break
            val seen = sceneSeen(k)
            val x = theaterX(i); val y = theaterY(i)
            gfx.rect(x, y, 152f, 28f, if (seen) 0xFFE84A4A.toInt() else 0xFF3A2A44.toInt())
            gfx.rect(x + 2, y + 2, 24f, 24f, if (seen) 0xFFF4F4F4.toInt() else 0xFF2A1A34.toInt())
            gfx.text(if (seen) "▶" else "?", x + 14, y + 19, 12f, if (seen) 0xFFE84A4A.toInt() else 0xFF8A7A9A.toInt(), 1)
            gfx.text(if (seen) Scenes.titles[k] else "???", x + 32, y + 13, 7f, white)
            val note = when { k >= SillyScenes.FIRST -> "super silly!"; k >= LongScenes.FIRST -> "a long one!"; else -> "" }
            gfx.text(if (seen) note else "beat more levels", x + 32, y + 23, 5f, 0xFFE0D0E8.toInt())
            if (padConnected && shopCursor == i) padFrame(gfx, x - 2, y - 2, 156f, 32f)
        }
        val pages = (Scenes.titles.size + THEATER_PER_PAGE - 1) / THEATER_PER_PAGE
        gfx.shadowText("< PREV      PAGE ${theaterPage + 1}/$pages      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1)
    }

    private fun updateScene(tapped: Boolean, skip: Boolean) {
        val cues = Scenes.cues(sceneKind, mon.label)
        while (sceneCue < cues.size && stateT >= cues[sceneCue].at) {
            val c = cues[sceneCue++]
            // Each line goes with the picture at this moment, so it's said right now (cutting off the line
            // before if that one runs long), never queued up behind it where it would come late or get dropped.
            // (Sound-only cues say nothing: speaking "" would cut off whoever is talking.)
            if (c.text.isNotEmpty()) sound.sayNow(c.text, c.voice)
            c.sound?.let { sfx(it) }
        }
        val over = stateT > Scenes.length(sceneKind)
        if (over || ((tapped || skip) && stateT > 0.6f)) {
            // Skipped: the scene's talking stops too, so it doesn't go on over the map. At the natural end the
            // last line may finish (some punchlines run a moment past the end, and nothing is queued behind it).
            if (!over) sound.hush()
            if (sceneNext == BACK_HOME) { setState(State.HOME); theater = true } else goToMap(sceneNext)
        }
    }

    private fun updateDog(dt: Float) {
        if (boss != null || level.def.shoreX >= 0 || things.any { it is Dennis }) return
        dogT -= dt
        if (dogT > 0) return
        dogT = 40f + Random.nextFloat() * 15f
        val l = leader
        if (!l.onGround) { dogT = 2f; return }
        spawn(Dennis(camX - 30f, l.bottom))
    }

    private fun enterCannon(c: BlastCannon) {
        inCannon = c
        c.loaded = true
        actionBufT = 0f
        sfx(Sound.KICK)
        toast("In the cannon! JUMP to BLAST OFF when it points where you want!")
    }

    private fun fireCannon(c: BlastCannon) {
        inCannon = null
        c.fired()
        val l = leader
        val a = c.aim
        l.x = c.muzzleX() - l.w / 2
        l.y = c.muzzleY() - l.h / 2
        l.vx = kotlin.math.cos(a) * CANNON_SPEED
        l.vy = -kotlin.math.sin(a) * CANNON_SPEED
        l.onGround = false
        cannonFlyT = 3f
        jumpBufT = 0f
        shake = 0.25f
        sfx(Sound.BOSS_FIRE)
        say(l.cx, l.y - 12, "WAHOOOO!", 1.2f)
    }

    /** Flying out of a cannon: smash through bad guys, and land wherever you land. */
    private fun cannonFlight(h: Hero, dt: Float, grav: Float) {
        cannonFlyT -= dt
        h.vy = min(h.vy + GRAVITY * grav * 0.8f * dt, MAX_FALL)
        val before = h.x
        moveHero(h, dt)
        invuln = max(invuln, 0.2f)
        for (f in foes) if (f.active && !f.dying && f !is TailKrag && f.overlaps(h)) f.hit(this, if (f.boss) 3 else 99)
        if ((time * 30).toInt() % 2 == 0) particles += Sparkle(h.cx, h.cy, -h.vx * 0.1f, 20f, 0xFFFFE14D.toInt())
        // Bumped into a wall, or landed: back to normal.
        if (abs(h.x - before) < abs(h.vx * dt) * 0.3f) h.vx = 0f
        if ((h.onGround && h.vy >= 0f) || h.vx == 0f) { cannonFlyT = 0f; h.vx *= 0.3f }
    }

    /** Which way LEFT/RIGHT are held (-1, 0 or 1). */
    fun heldDir() = (if (input.right) 1 else 0) - (if (input.left) 1 else 0)
    internal fun thingsForBosses(): List<Thing> = things
    fun toastFromGame(s: String) = toast(s)

    private fun rideCart(c: Minecart) {
        c.rider = leader
        riding = c
        c.vx = 60f
        sfx(Sound.POWERUP)
        toast("Wheee! JUMP to hop out.")
    }

    fun leaveCart(c: Minecart, end: Boolean) {
        c.rider = null
        c.vx = 0f
        if (riding === c) {
            riding = null
            val l = leader
            l.y = c.y - l.h - 2
            l.vy = if (end) -220f else l.vy
        }
    }

    // ======================================================================== Villagers

    private class Trade(
        val title: String, val costs: List<Pair<Ore, Int>>, val coinCost: Int,
        val thanks: String, val give: TeamGame.() -> Unit,
    )

    private val allTrades: List<Trade> = listOf(
        Trade("2 IRON", emptyList(), 5, "Here is some iron. Thank you!") { inventory[Ore.IRON.ordinal] += 2 },
        Trade("1 DIAMOND", emptyList(), 8, "A shiny diamond, just for you!") { inventory[Ore.DIAMOND.ordinal] += 1 },
        Trade("1 EMERALD", listOf(Ore.STONE to 6), 0, "Thank you for the stone. Here is an emerald!") { inventory[Ore.EMERALD.ordinal] += 1 },
        Trade("2 TNT", listOf(Ore.EMERALD to 2), 0, "Two TNT! Be careful with those!") { tnt += 2 },
        Trade("2 GOLD", listOf(Ore.IRON to 3), 0, "Gold for iron. A good trade!") { inventory[Ore.GOLD.ordinal] += 2 },
        Trade("2 AMETHYST", emptyList(), 10, "Purple amethyst. So pretty!") { inventory[Ore.AMETHYST.ordinal] += 2 },
        Trade("GOLDEN APPLE", listOf(Ore.EMERALD to 1), 4, "A golden apple. Eat it to feel great!") {
            hearts = MAX_HEARTS; armor = min(MAX_ARMOR, armor + 1)
        },
        Trade("3 COPPER", listOf(Ore.STONE to 4), 0, "Copper for your thunder flower!") { inventory[Ore.COPPER.ordinal] += 3 },
        Trade("SUPER STAR", listOf(Ore.EMERALD to 2), 5, "A super star! Now go and win!") { startStar() },
    )

    private val greetings = listOf(
        "Hello, friend! Do you want to trade?",
        "Welcome to our village! Take a look at my trades.",
        "Hi there! I have some good stuff for you.",
        "Oh, hello! Are you here to stop King Krag?",
    )

    private fun tradesOf(v: Villager) = (0 until 4).map { allTrades[(v.seed + it * 3) % allTrades.size] }.distinctBy { it.title }

    private fun startTrade(v: Villager) {
        trader = v
        setState(State.TRADE)
        sound.sayAs(greetings[v.seed % greetings.size], Voice.VILLAGER)
        sfx(Sound.COIN)
    }

    private fun updateTrade(tapped: Boolean, close: Boolean, num: Int) {
        val v = trader ?: run { setState(State.PLAY); return }
        val trades = tradesOf(v)
        if (num in 1..trades.size) doTrade(trades[num - 1])
        if (close) { endTrade(); return }
        if (!tapped || stateT < 0.2f || input.tapX < 0f) return
        val px = panelX()
        val pw = panelW()
        val x = input.tapX
        val y = input.tapY
        if (hypot(x - (px + pw - 14), y - (panelTop + 10)) < 14f || x < px || x > px + pw || y < panelTop) { endTrade(); return }
        val i = ((y - rowsTop) / rowH).toInt()
        if (y >= rowsTop && i in trades.indices && confirmTap("trade:$i", "This trade", "make")) doTrade(trades[i])
    }

    /** For tests and keyboards: trade with whoever we're talking to. */
    internal fun tradeForTest(i: Int) = trader?.let { doTrade(tradesOf(it)[i]) }

    private fun doTrade(t: Trade) {
        if (!has(t.costs, t.coinCost)) {
            sfx(Sound.BUMP)
            sound.sayAs("Hmm. You don't have enough for that one.", Voice.VILLAGER)
            toast("Need " + (t.costs.map { "${it.second} ${it.first.label}" } +
                (if (t.coinCost > 0) listOf("${t.coinCost} COINS") else emptyList())).joinToString(" + ") + "!")
            return
        }
        for ((o, n) in t.costs) inventory[o.ordinal] -= n
        coins -= t.coinCost
        t.give(this)
        sfx(Sound.POWERUP)
        sound.sayAs(t.thanks, Voice.VILLAGER)
        toast("Got ${t.title}!")
    }

    private fun endTrade() {
        sound.sayAs("Goodbye! Come back any time!", Voice.VILLAGER)
        trader = null
        setState(State.PLAY)
    }

    /** Super Leaf: Tanooki Rocco for 25 seconds (tail spin + slow float). */
    fun startTanooki() {
        if (riding == null) switchTo(Who.ROCCO)
        tanookiT = 25f
        sfx(Sound.POWERUP)
        toast("TANOOKI ROCCO! ACTION = tail spin, hold JUMP to float.")
    }

    /** Wing Cap: Rocco can fly for 15 seconds. */
    fun startWingCap() {
        if (riding == null) switchTo(Who.ROCCO)
        wingT = 15f
        sfx(Sound.POWERUP)
        sound.sayAs("Wing cap!", Voice.HERO)
        toast("WING CAP! Hold JUMP to fly!")
    }

    /** Tanooki tail spin: whacks bad guys and breaks bricks on both sides. */
    private fun tailSpin(h: Hero) {
        h.swing = 0.25f
        h.cooldown = 0.3f
        sfx(Sound.KICK)
        val zone = Body(h.x - 20f, h.y + 6f, h.w + 40f, h.h - 4f)
        for (f in foes) if (f.active && !f.dying && f.overlaps(zone)) f.hit(this, 3)
        for (tx in intArrayOf(tileOf(h.x - 6), tileOf(h.x + h.w + 6))) {
            for (ty in tileOf(h.y + 8)..tileOf(h.bottom - 2)) if (level[tx, ty] == Tile.BRICK) bump(tx, ty)
        }
        for (i in 0 until 4) particles += Puff(h.cx + (i - 1.5f) * 9f, h.bottom - 6)
    }

    /** Mini Mushroom: Rocco shrinks for 25 seconds. */
    fun startMini() {
        if (dino != null) dismount()
        if (riding == null) switchTo(Who.ROCCO)
        if (!rocco.mini) setMini(true)
        miniT = 25f
        sfx(Sound.POWERUP)
        toast("MINI ROCCO! Tiny and floaty!")
    }

    private fun endMini() {
        miniT = 0f
        if (rocco.mini) setMini(false)
        sfx(Sound.POWERUP)
    }

    /** Resizes Rocco, keeping his feet and middle in the same place. */
    private fun setMini(on: Boolean) {
        val r = rocco
        val cx = r.cx
        val b = r.bottom
        r.mini = on
        r.w = if (on) 7f else 12f
        r.h = if (on) 8f else 23f
        r.x = cx - r.w / 2
        r.y = b - r.h
        puff(cx, b - 6)
    }

    /** The Metal Cap: 20 seconds of shiny, unstoppable, heavy Metal Rocco. */
    fun startMetal() {
        if (dino != null) dismount()
        if (riding == null) switchTo(Who.ROCCO)
        if (rocco.mini) { miniT = 0f; setMini(false) }
        metalT = 20f
        sfx(Sound.POWERUP)
        sound.sayAs("Metal Rocco!", Voice.HERO)
        toast("METAL ROCCO! Nothing can hurt you, but you're too heavy to jump high!")
    }

    /** One of the level's 100 coins was grabbed: the 100th brings out the 100-COIN STAR. */
    private fun takeLevelCoin(key: Int) {
        if (!coinsTaken.add(key)) return
        val n = coinsTaken.size
        if (n == Levels.COINS_PER_LEVEL && !coinStarTaken) spawnCoinStar()
        else if (n == Levels.COINS_PER_LEVEL - 10) toast("90 COINS! Just 10 more for the 100-COIN STAR!")
    }

    private fun spawnCoinStar() {
        if (things.any { it is CoinStar } || pending.any { it is CoinStar }) return
        spawn(CoinStar(leader.cx - 6f, leader.y - 70f))
        sfx(Sound.POWERUP)
        sound.sayAs("100 coins! Here comes a star!", Voice.HERO)
        toast("100 COINS! Grab the 100-COIN STAR!")
    }

    /** The 100-COIN STAR: saved for this level, with a big coin prize the first time. */
    fun collectCoinStar() {
        coinStarTaken = true
        val first = !coinStars[levelIndex]
        coinStars[levelIndex] = true
        if (first) coins += 50
        points(5000)
        particles += FloatText(leader.cx, leader.y, "100-COIN STAR!", 0xFFFFE14D.toInt())
        sfx(Sound.ONEUP)
        toast(if (first) "100-COIN STAR for ${levelLabel(levelIndex)}! +50 coins!" else "100-COIN STAR! You already had this one.")
    }

    /** The Blue Cap: [GHOST_TIME] seconds of almost invisible Rocco. */
    fun startGhost() {
        ghostT = GHOST_TIME
        ghostPushT = 0f
        sfx(Sound.POWERUP)
        sound.sayAs("Now you see me... now you don't!", Voice.HERO)
        toast("BLUE CAP! You're almost invisible! Push into a wall to slip through it!")
    }

    /**
     * Blue Cap Rocco pushing into a wall slips through to the other side, if there's room for him there within
     * [GHOST_WALL] tiles (he never ends up inside a wall, so he can't get stuck when the cap wears off).
     */
    private fun ghostThroughWall(h: Hero, wall: Boolean, dt: Float) {
        // Which way he's pushing: the held direction (his speed is zeroed against a wall, so it can't tell).
        val dir = if (h === leader) (if (input.right) 1 else if (input.left) -1 else 0) else if (h.vx > 0f) 1 else if (h.vx < 0f) -1 else 0
        val edge = if (dir > 0) h.x + h.w + 1f else h.x - 1f
        val blocked = wall || (dir != 0 && (tileOf(h.y + 1)..tileOf(h.bottom - 1)).any { ty -> Tile.solid(level[tileOf(edge), ty]) })
        if (!blocked || dir == 0) { ghostPushT = 0f; return }
        ghostPushT += dt
        if (ghostPushT < GHOST_PUSH) return
        ghostPushT = 0f
        val maxX = level.w * TILE - h.w
        for (k in 1..GHOST_WALL + 1) {
            // Start counting from the wall tile itself (his edge rests a hair short of it).
            val wallTile = tileOf(edge)
            val nx = if (dir > 0) (wallTile + k) * TILE + 0.5f else (wallTile - k + 1) * TILE - h.w - 0.5f
            if (nx < 0f || nx > maxX) return
            if (camLock?.let { nx < it || nx > it + viewW - h.w } == true) return
            if (!bodyFits(nx, h.y, h.w, h.h)) continue
            for (i in 0 until 6) particles += Sparkle(h.cx, h.cy, (i - 2.5f) * 30f, -40f, 0xFFB8DCFF.toInt())
            h.x = nx
            sfx(Sound.PORTAL)
            return
        }
    }

    private fun bodyFits(x: Float, y: Float, w: Float, h: Float): Boolean {
        for (tx in tileOf(x + 0.5f)..tileOf(x + w - 0.5f)) for (ty in tileOf(y + 0.5f)..tileOf(y + h - 0.5f)) {
            if (Tile.solid(level[tx, ty]) || level[tx, ty] == Tile.LAVA) return false
        }
        return true
    }

    fun startStar() {
        starT = STAR_TIME
        sfx(Sound.ONEUP)
        toast("SUPER STAR! You can't be hurt!")
    }

    fun healHeart() {
        if (hearts < MAX_HEARTS) hearts++ else points(1000)
        particles += FloatText(leader.cx, leader.y, "+1 HEART", 0xFFFF8080.toInt())
        sfx(Sound.ONEUP)
    }

    /** A gift box holds a handful of random ore. */
    fun openGift(x: Float, y: Float) {
        val pool = Ore.entries.filter { it != Ore.STONE }
        val o = pool.random()
        inventory[o.ordinal]++
        particles += FloatText(x, y, "+1 ${o.label}", o.color)
        inventory[Ore.STONE.ordinal] += 2
        sfx(Sound.POWERUP)
    }

    private fun panelX() = viewW / 2 - panelW() / 2
    private fun panelW() = min(viewW - 24f, 410f)
    private val panelTop = 32f
    private val tabTop = 52f
    private val rowsTop = 72f
    private val rowH = 27f
    /** Rows squeeze together a little when a tab has more than six recipes. */
    private fun craftRowH() = min(rowH, (VIEW_H - 4f - rowsTop) / recipes().size)

    /** The crafting table with a controller (either player): up/down picks, left/right or L/R change tabs, A makes. */
    private fun padCraft() {
        val rows = recipes().size
        if (nav.up) craftCursor = (craftCursor + rows - 1) % maxOf(1, rows)
        if (nav.down) craftCursor = (craftCursor + 1) % maxOf(1, rows)
        if (nav.left || nav.lb) { craftTab = (craftTab + TABS.size - 1) % TABS.size; craftCursor = 0 }
        if (nav.right || nav.rb) { craftTab = (craftTab + 1) % TABS.size; craftCursor = 0 }
        craftCursor = craftCursor.coerceIn(0, maxOf(0, recipes().size - 1))
        if (nav.a && stateT > 0.2f) craft(craftCursor)
    }

    /** Closes the crafting table: back to the level, or (the one at home) back to the room. */
    private fun closeCraft() {
        if (homeCraft) { homeCraft = false; sfx(Sound.KICK) } else setState(State.PLAY)
    }

    private fun updateCraft(tapped: Boolean, close: Boolean, num: Int) {
        when (num) {
            in 1..6 -> craft(num - 1)
            7 -> craftTab = (craftTab + TABS.size - 1) % TABS.size
            8, 9 -> craftTab = (craftTab + 1) % TABS.size
            10 -> craft(6)
        }
        if (close) { closeCraft(); return }
        if (!tapped || stateT < 0.15f || !(state == State.CRAFT || homeCraft) || input.tapX < 0f) return
        val x = input.tapX
        val y = input.tapY
        val px = panelX()
        val pw = panelW()
        val closeX = px + pw - 14
        if (hypot(x - closeX, y - (panelTop + 10)) < 14f || x < px || x > px + pw || y < panelTop) {
            closeCraft()
            return
        }
        if (y in tabTop..(tabTop + 18f)) {
            craftTab = ((x - px) / (pw / TABS.size)).toInt().coerceIn(0, TABS.lastIndex)
            sfx(Sound.KICK)
            return
        }
        val i = ((y - rowsTop) / craftRowH()).toInt()
        if (y >= rowsTop && i in recipes().indices && confirmTap("craft:$craftTab:$i", recipes()[i].title, "make")) craft(i)
    }

    /**
     * Menus don't buy on the first tap: the first tap picks something (it gets a yellow frame), and tapping
     * the same thing again buys or makes it. Returns true on that second tap.
     */
    private var pendingPick: String? = null

    private fun confirmTap(key: String, name: String, verb: String): Boolean {
        if (pendingPick == key) { pendingPick = null; return true }
        pendingPick = key
        sfx(Sound.KICK)
        toast("$name: tap it again to $verb it!")
        return false
    }

    private fun picked(key: String) = pendingPick == key

    // ======================================================================== Interactions

    private fun interact() {
        for (f in foes) {
            if (!f.active || f.dying || f.removed) continue
            for (h in team) {
                if (!f.overlaps(h)) continue
                // Almost invisible Rocco floats right through bad guys (and they through him).
                if (ghost && h === rocco) continue
                val falling = h.vy > 0 && h.bottom - f.y < 10f
                if (falling && f.stompable) {
                    f.stomp(this, h)
                    stompCombo(h, f)
                    // Hydro is heavy: his stomps hurt bosses more.
                    if (h.who == Who.MON && mon.base == Mon.HYDRO && f.boss) f.hit(this, 2)
                    // A butt slam lands extra hard.
                    if (h.slamming && f.boss) f.hit(this, 3)
                    h.vy = if (jumpHeld(h)) -340f else -240f
                    break
                }
                // Drill Rocco lands drill-first on spiky bad guys: it doesn't hurt him, it drills THEM. (Not
                // riding Dash: it's Dash's feet that land on them.)
                if (falling && powerShows(h, Power.DRILL) && megaT <= 0f && dino == null && !f.boss && f !is Projectile) {
                    f.hit(this, Power.DRILL.damage + flowerLevel[Power.DRILL.ordinal].coerceAtLeast(1))
                    h.vy = if (jumpHeld(h)) -340f else -240f
                    h.drillSpin = 0.25f
                    sfx(Sound.STOMP)
                    for (i in 0 until 4) particles += Sparkle(h.cx, h.bottom, (i - 1.5f) * 40f, -50f, 0xFFF4F8FF.toInt())
                    break
                }
                if (h === leader) {
                    when {
                        starT > 0 -> f.hit(this, 3)
                        // Nothing gets through a spinning drill (its hit already landed when the spin started).
                        h.drillSpin > 0f && powerShows(h, Power.DRILL) && !f.boss -> {}
                        h === rocco && megaT > 0f -> { f.hit(this, if (f.boss) 3 else 99); shake = 0.15f }
                        // Zooming backwards: bad guys go flying, and bosses just bounce him back.
                        h === rocco && bljOn -> if (f.boss) bljBounce(h) else if (f !is Projectile) f.hit(this, 3)
                        h === rocco && captureDashT > 0f -> f.hit(this, if (f.boss) 2 else 6)
                        h === rocco && (captureKind == CaptureKind.BONEHEAD || captureKind == CaptureKind.STEGO) && !f.boss -> {}
                        metal && h === rocco -> f.hit(this, 4)
                        h.shellSpin && !f.boss -> { f.hit(this, 1 + flowerLevel[Power.SHELL.ordinal] / 2); h.vx = -h.vx * 0.5f }
                        f.frozenT > 0f || f.danceT > 0f -> {}
                        else -> f.touch(this)
                    }
                } else if (h === lugo) {
                    // LUGO gets hurt by bad guys too (it costs one of the team's hearts).
                    when {
                        starT > 0 -> f.hit(this, 3)
                        f.frozenT > 0f || f.danceT > 0f -> {}
                        else -> {
                            hurtBy = h
                            try { f.touch(this) } finally { hurtBy = null }
                        }
                    }
                }
            }
        }
        for (t in things) {
            if (t.removed) continue
            val hit = team.any { t.overlaps(it) }
            when (t) {
                is Coin -> if (hit) {
                    t.removed = true
                    collectCoin(t.cx, t.cy)
                    if (t.key >= 0 && away == null) takeLevelCoin(t.key)
                }
                is RainCoin -> if (hit) {
                    t.removed = true
                    collectCoin(t.cx, t.cy)
                }
                // Rocco bounces off his own bubbles, once each (the bubble pops).
                is HeroBubble -> {
                    val r = rocco
                    if (heroOut == Who.ROCCO && r.vy > 0f && !r.onGround && r.overlaps(t) && r.bottom - t.y < 9f) {
                        t.pop(this)
                        r.vy = if (r === leader && input.jump) -360f else -300f
                        if (r === leader) jumpHoldT = 0.12f
                        r.doubleJumped = false
                        r.slamming = false
                        sfx(Sound.JUMP)
                        particles += FloatText(t.cx, t.y - 4f, "BOING!", 0xFFBFF4FF.toInt())
                    }
                }
                is WonderFlower -> if (hit && state == State.PLAY) {
                    t.removed = true
                    startWonderTime(t)
                }
                is WonderSeed -> if (hit) {
                    t.removed = true
                    collectWonderSeed(t)
                }
                is Bubble -> if (hit) {
                    t.removed = true
                    air = min(AIR_MAX, air + 10f)
                    particles += FloatText(t.cx, t.y, "+AIR", 0xFFBFE8FF.toInt())
                    sfx(Sound.COIN)
                }
                is Pickup -> if (hit) {
                    t.removed = true
                    t.collect(this)
                }
                is Portal -> if (!t.used && (t.overlaps(leader) || (lugoIn && t.overlaps(lugo))) && riding == null && inCannon == null && grabbing == null &&
                    portalHit == null && portalPending == null) portalHit = t
                is Chest -> if (hit && !t.open) openChest(t)
                is Checkpoint -> if (!t.reached && (t.overlaps(leader) || (lugoIn && t.overlaps(lugo)))) {
                    t.reached = true
                    respawnX = t.x
                    respawnY = t.bottom
                    toast("CHECKPOINT!")
                    sfx(Sound.POWERUP)
                }
                // Either player reaching the flag clears the level.
                is Goal -> if ((leader.x + leader.w >= t.x || (lugoIn && lugo.x + lugo.w >= t.x)) && state == State.PLAY) {
                    setState(State.CLEAR)
                    heartBonus()
                    points(2000)
                    sfx(Sound.CLEAR)
                }
            }
        }
    }

    private var lastBonus = 0

    /** Finishing a level: 1000 points (times the multiplier) for every heart left. */
    private fun heartBonus() {
        lastBonus = hearts * 1000 * SCORE_MULT
        score += lastBonus
    }

    private fun collectCoin(x: Float, y: Float) {
        // A little twinkle flies out of every coin.
        for (i in 0 until 3) {
            val a = i * 2.1f + time * 5f
            puffs.glint(x, y, kotlin.math.cos(a) * 55f, sin(a) * 55f - 20f)
        }
        val before = coins
        // Coins are worth 2 now (they were too slow to save up).
        coins += COIN_VALUE
        points(50)
        sfx(Sound.COIN)
        if (before < POSEIDON_COST && coins >= POSEIDON_COST) toast("50 COINS! Tap the trident to call POSEIDON!")
    }

    /**
     * Bad guys standing in a big bunch made some levels too wild: they get spread out, so no two
     * stand closer than a little gap (bosses always stay). From World 2 on, the gap is a bit bigger.
     */
    private fun thinCrowds() {
        // Bad guys too close together (a pile you can't jump over), and never more than a few on one screen,
        // so running through a level is a fun dodge-and-stomp instead of a big jumble.
        val gap = if (levelIndex < WORLD_SIZE) CROWD_GAP_W1 else CROWD_GAP
        val kept = ArrayList<Float>()
        val gone = HashSet<Foe>()
        for (f in foes.filter { !it.boss }.sortedBy { it.x }) {
            val last = kept.lastOrNull()
            val onScreen = kept.count { f.x - it < CROWD_WINDOW }
            if ((last != null && f.x - last < gap) || onScreen >= CROWD_MAX) gone += f else kept += f.x
        }
        foes.removeAll(gone)
    }

    /**
     * Bad guys walking along the ground bump off each other (like in the Mario games) instead of walking into one
     * another and piling up into a big bunch. Only ones on screen, not bosses or things they shoot. No allocation.
     */
    private fun unpileFoes() {
        val n = foes.size
        for (i in 0 until n) {
            val a = foes[i]
            if (!bumps(a)) continue
            for (j in i + 1 until n) {
                val b = foes[j]
                if (!bumps(b)) continue
                if (abs(a.bottom - b.bottom) > 6f) continue
                val overlap = minOf(a.x + a.w, b.x + b.w) - maxOf(a.x, b.x)
                if (overlap <= 0f) continue
                val (left, right) = if (a.cx <= b.cx) a to b else b to a
                // Walking into each other: both turn round. Following too close: the one behind turns round.
                if (left.vx > 0f && right.vx < 0f) { left.vx = -left.vx; right.vx = -right.vx }
                else if (left.vx > 0f && right.vx >= 0f) left.vx = -left.vx
                else if (right.vx < 0f && left.vx <= 0f) right.vx = -right.vx
                // ...and they're nudged apart, so even ones that chase you queue up instead of stacking.
                val push = minOf(overlap / 2f + 0.5f, 3f)
                level.moveX(left, -push)
                level.moveX(right, push)
            }
        }
    }

    private fun bumps(f: Foe) = f.active && !f.dying && !f.boss && f.onGround && f !is Projectile &&
        f.frozenT <= 0f && f.danceT <= 0f && f.x + f.w > camX - 16f && f.x < camX + viewW + 16f

    fun hurt(from: Body? = null) {
        if (hurtBy === lugo) { hurtLugo(from); return }
        if (invuln > 0 || starT > 0 || state != State.PLAY) return
        val l = leader
        if (bljOn && l === rocco) return
        if (metal && l === rocco) { invuln = 0.5f; sfx(Sound.BUMP); return }
        if (ghost && l === rocco) return
        // Giant Rocco can't be hurt; a captured bad guy just pops Rocco back out.
        if (l === rocco && megaT > 0f) return
        if (l === rocco && capture != null) { releaseCapture(); invuln = 1.5f; sfx(Sound.HURT); return }
        if (l === rocco && captureDashT > 0f) return
        // Spinning in the blue shell: nothing can hurt Rocco.
        if (l === rocco && (rocco.shellSpin || shellSafeT > 0f)) return
        if (dino != null && l === rocco) {
            dismount(scared = true)
            invuln = HURT_SAFE_TIME
            l.vy = -200f
            sfx(Sound.HURT)
            toast("Ouch! You fell off Dash. Catch him!")
            return
        }
        if (from != null && shieldType != Shield.NONE && shieldHp > 0 && (from.cx - l.cx) * l.facing > -2f) {
            // The shield takes it! Blocked hits only push you back a little.
            shieldHp--
            invuln = 0.7f
            sfx(Sound.BUMP)
            particles += FloatText(l.cx, l.y - 4, "BLOCKED!", shieldType.color)
            for (i in 0 until 5) particles += Sparkle(l.cx + l.facing * 10f, l.cy, l.facing * (20f + i * 15f), -40f + i * 15f, 0xFFFFF2C8.toInt())
            l.vx = -l.facing * 70f
            if (from is Projectile) (from as Thing).removed = true
            if (shieldHp <= 0) {
                toast("Your ${shieldType.label} broke! Craft a new one.")
                shieldType = Shield.NONE
                sfx(Sound.BREAK)
            }
            return
        }
        if (leader === rocco && rocco.mini) {
            // Mini Rocco just pops back to normal size instead of losing a heart.
            endMini()
            invuln = HURT_SAFE_TIME
            sfx(Sound.HURT)
            return
        }
        if (leader === rocco && PowerUps.isWonder(power)) {
            // Like in Wonder: a hit knocks the power-up off instead of costing a heart.
            losePowerUp()
            invuln = HURT_SAFE_TIME
            sfx(Sound.HURT)
            rocco.vy = -180f
            rocco.vx = -rocco.facing * 90f
            return
        }
        takeHit(leader)
        invuln = HURT_SAFE_TIME
        sfx(Sound.HURT)
        if (leader.who == Who.ROCCO && time - lastOuchSaid > 6f) { lastOuchSaid = time; sound.sayAs(OUCH_LINES.random(), Voice.HERO) }
        leader.vy = -180f
        leader.vx = -leader.facing * 90f
        if (hearts <= 0) knockedOut()
    }

    /** A hit on [h]: the armor takes it if there's any, else it costs a heart. */
    private fun takeHit(h: Hero) {
        when {
            armor > 0 -> {
                armor--
                particles += FloatText(h.cx, h.y - 4, "SHIELD!", 0xFF3CE070.toInt())
            }
            armorHp > 0 -> {
                // Armor takes the hit and wears down.
                armorHp--
                if (armorHp <= 0) {
                    particles += FloatText(h.cx, h.y - 4, "ARMOR BROKE!", 0xFFFF6060.toInt())
                    toast("Your ${armorType.label} broke! Craft a new one.")
                    armorType = Armor.NONE
                    sfx(Sound.BREAK)
                } else particles += FloatText(h.cx, h.y - 4, "ARMOR $armorHp", armorType.color)
            }
            else -> hearts--
        }
    }

    private var lastOuchSaid = -99f
    /** Rocco is Italian: what he says. */
    private val OUCH_LINES = listOf("Mamma mia!", "Oh no!", "Ow ow ow!", "Mamma mia, that hurt!")
    private val GO_LINES = listOf("Let's-a go!", "Here we go!", "It's-a me, Rocco!", "Andiamo! Let's go!", "Okey dokey!")

    /** Something went wrong: tidy up and go back to the title screen instead of closing the game. */
    fun recover() {
        paused = false
        away = null
        homeShop = false
        homeCraft = false
        plushBook = false
        riding = null
        particles.clear()
        pending.clear()
        input.tap = false
        setState(State.TITLE)
    }

    /** For tests: nothing can hurt the team for a while. */
    internal fun hurtProof() {
        invuln = 10f
        hearts = MAX_HEARTS
    }

    /** For tests: the SUPER move is ready right now. */
    internal fun chargeSuper() { superCharge = 1f }

    internal fun slotCardXForTest(i: Int) = slotCardX(i)
    internal fun slotsForTest() { setState(State.SLOTS); stateT = 1f }
    internal fun pickCardXForTest(i: Int) = pickCardX(i)
    internal fun pickCardYForTest(i: Int) = pickCardY(i)
    internal fun thingsForTest(): List<Thing> = things + pending
    internal fun particlesForTest(): List<Particle> = particles
    internal fun clearNoteForTest() = clearNote
    internal val particleCountForTest get() = particles.size
    internal fun hopForTest(tx: Int, ty: Int) = hopLift(tx, ty)
    internal fun playMapLevelForTest(i: Int) { mapSel = i; playSelected() }
    /** How long a portal has been closing on the team (-1 when none is). */
    internal val portalWaitForTest get() = if (portalPending != null) portalCloseT else -1f
    internal fun dogForTest() { dogT = 0f }
    internal fun spawnForTest(t: Thing) = spawn(t)
    internal fun pickStickerScreenForTest() = offerStickers(levelIndex + 1)
    internal fun giveStickerForTest(i: Int) { stickerOwned[i] = true }
    internal fun openBookForTest() = setState(State.BOOK)
    internal fun bedForTest() = bed
    internal fun houseForTest() = house
    internal fun unlockForTest(n: Int) { unlocked = n }
    internal fun clearForTest(i: Int) { cleared[i] = true }
    internal fun noInvulnForTest() { invuln = 0f }
    internal fun openCraftForTest(tab: Int) { craftTab = tab; setState(State.CRAFT) }
    internal fun closeCraftForTest() = setState(State.PLAY)
    internal fun shopTabForTest(t: Int) { shopTab = t; homeShop = true }
    internal fun monButtonForTest(i: Int) = monButton(i)
    internal fun monForTest(m: Mon) { mon = m }
    internal fun isQuakeLevelForTest(i: Int) = isQuakeLevel(i)
    internal fun quakeNowForTest() { quakeT = 0f }
    internal fun safeXForTest() = safeX
    internal fun safeYForTest() = safeY
    internal fun toastForTest() = toast

    private fun knockedOut() {
        hearts = 0
        setState(State.OUCH)
        sfx(Sound.DIE)
    }

    private fun sleep() {
        setState(State.SLEEP)
        sfx(Sound.CLEAR)
        sound.say("Good night!")
    }

    private fun checkFalls() {
        val h = leader
        if (h.y > level.h * TILE + 8 || level.inLava(h)) {
            // Rainbow Road is hard enough: falling off into space costs no heart, a rainbow just puts you back.
            val rainbowCatch = level.def.place == Place.RAINBOW && !level.inLava(h)
            if (starT <= 0 && !metal && !rainbowCatch) hearts--
            sfx(if (rainbowCatch) Sound.PORTAL else Sound.HURT)
            if (hearts <= 0) { knockedOut(); return }
            toast(when {
                rainbowCatch -> "Whoosh! A rainbow caught you!"
                !level.inLava(h) -> "Whoops! Mind the gap!"
                // (The Food Kingdom's "lava" is hot soup.)
                level.def.place == Place.FOOD -> "Hot hot hot! Watch out for the soup!"
                else -> "Hot hot hot! Watch out for lava!"
            })
            // The safe spot can be gone by now (drilled, mined or caved in): never put him back over a hole,
            // or he'd fall again and again. With no ground anywhere near, back to the checkpoint.
            val x = standX(safeX, safeY)
            if (x != null) placeTeam(x - leader.facing * 8f, safeY) else placeTeam(respawnX, respawnY)
            invuln = HURT_SAFE_TIME
        }
    }

    /** [x] if there's still ground to stand on at [bottom], else the nearest spot in that row that has some (null if none is close). */
    private fun standX(x: Float, bottom: Float): Float? {
        val row = tileOf(bottom + 2)
        val c = tileOf(x + 6)
        if (Tile.solid(level[c, row]) || level[c, row] == Tile.CLOUD) return x
        for (d in 1..30) for (cc in listOf(c - d, c + d)) {
            if (cc in 1 until level.w - 1 && Tile.solid(level[cc, row]) && !Tile.solid(level[cc, row - 1])) return cc * TILE + 2f
        }
        return null
    }

    // ======================================================================== Player 2: LUGO

    /**
     * Every frame: with 2 PLAYERS on, player 2 joins with a button on the second controller, holds SELECT to
     * leave, and plays. With 1 PLAYER nothing here ever happens.
     */
    private fun updatePlayer2(dt: Float) {
        if (p2NoteT > 0f) p2NoteT -= dt
        if (!twoPlayers) {
            if (p2Joined) dropPlayer2()
            return
        }
        if (padSlots.takeLost() && p2Joined) {
            // (Plugging one back in and pressing a button brings LUGO back.)
            dropPlayer2("PLAYER 2'S CONTROLLER IS GONE")
        }
        if (!p2Joined) {
            if (input2.takeJoinPress(startOnly = false)) joinPlayer2()
            return
        }
        p2.read()
        if (input2.craft) {
            p2.selectT += dt
            if (p2.selectT >= LEAVE_HOLD) leavePlayer2()
        } else p2.selectT = 0f
    }

    /** "PLAYER 2: LUGO JOINED!": LUGO comes along wherever the game is (title, map, house or a level). */
    fun joinPlayer2() {
        if (p2Joined || !twoPlayers) return
        p2Joined = true
        p2.sync()
        input2.tap = false
        lugoInvuln = 0f
        lugoHidden = false
        lugo.facing = 1
        lugo.resetStretch()
        if (state in IN_LEVEL) popLugo()
        lugoHomeX = homeX + 26f
        lugoHomeFacing = homeFacing
        p2Message("PLAYER 2: LUGO JOINED!")
        sfx(Sound.ONEUP)
        sound.sayAs("It's-a me, Lugo! Let's-a go!", Voice.HERO)
    }

    /**
     * LUGO goes home and the game is 1 PLAYER again (holding SELECT, or the pause screen's 2 PLAYERS button).
     * The pause screen turns 2 PLAYERS back on.
     */
    fun leavePlayer2() = setPlayers(false, byPad = true)

    /** LUGO leaves the level/house (2 PLAYERS may still be on: then a button brings him back). */
    private fun dropPlayer2(note: String? = null) {
        if (!p2Joined) return
        if (lugoIn && state in IN_LEVEL) puff(lugo.cx, lugo.cy)
        p2Joined = false
        p2.selectT = 0f
        lugoHidden = false
        input2.releaseAll()
        homeCraft = false
        if (note != null) { p2Message(note); sfx(Sound.KICK) }
    }

    /**
     * 1 PLAYER or 2 PLAYERS (remembered for next time). [byPad]: picked with a controller, which is then
     * player 1's; with a finger, player 1 plays by touch and the first controller to press a button is player 2.
     */
    fun setPlayers(two: Boolean, byPad: Boolean) {
        storage.save(PLAYERS_KEY, if (two) 2 else 1)
        if (two == twoPlayers) return
        if (!two) dropPlayer2(if (p2Joined) "LUGO WENT HOME: 1 PLAYER" else null)
        padSlots.setTwoPlayers(two, byPad)
        input2.releaseAll()
        homeCraft = false
        if (two) { p2Message("2 PLAYERS! PLAYER 2: PRESS A BUTTON"); sfx(Sound.ONEUP) }
    }

    /** Player 2's controller hasn't pressed a button yet (LUGO isn't out until it does). */
    val p2Waiting get() = twoPlayers && !p2Joined

    private fun p2Message(s: String) { p2Note = s; p2NoteT = 2.6f }

    /** True if [h] is holding JUMP (stomping off a bad guy then bounces higher). */
    private fun jumpHeld(h: Hero) = (h === leader && input.jump) || (h === lugo && input2.jump)

    /** LUGO in a level: player 2's controller moves him; ACTION throws the team's flower power (or punches). */
    private fun updateLugo(dt: Float, grav: Float) {
        val p = p2
        if (lugoInvuln > 0f) lugoInvuln -= dt
        if (p.jumpE) p.jumpBufT = 0.13f else if (p.jumpBufT > 0f) p.jumpBufT -= dt
        if (p.actionE) p.actionBufT = 0.2f else if (p.actionBufT > 0f) p.actionBufT -= dt
        if (p.jumpHoldT > 0f) p.jumpHoldT -= dt
        // In player 1's minecart or cannon he rides along (out of sight), and hops back out once player 1 is on
        // his feet again.
        if (riding != null || inCannon != null || cannonFlyT > 0f) { lugoHidden = true; lugoHideT = 0f; return }
        if (lugoHidden) {
            // (Landing in the sea, a swimmer is never "on the ground": he comes out there too, or after a moment.)
            lugoHideT += dt
            if (!leader.onGround && !inWater(leader) && lugoHideT < 1f) return
            lugoHidden = false
            popLugo()
        }
        moveLugo(lugo, dt, grav)
        if ((input2.action || p.actionBufT > 0f) && lugo.cooldown <= 0f) {
            p.actionBufT = 0f
            lugoThrow(lugo)
        }
    }

    /**
     * LUGO runs, jumps (higher and floatier than Rocco), double jumps, squats, butt slams and long jumps: Rocco's
     * own moves ([updateLeader]), without the ones only player 1 has (Dash, captures, the propeller...).
     */
    private fun moveLugo(h: Hero, dt: Float, grav: Float) {
        val p = p2
        val inp = input2
        val dir = (if (inp.right) 1 else 0) - (if (inp.left) 1 else 0)
        if (dir != 0) h.facing = dir
        if (h.onGround) p.coyoteT = 0.1f else if (p.coyoteT > 0f) p.coyoteT -= dt
        if (inWater(h)) {
            h.crouching = false; h.slamming = false; h.longJumping = false
            h.vx = approach(h.vx, dir * h.speed * 0.85f, 500f * dt)
            if (p.jumpE) { h.vy = -170f; p.jumpBufT = 0f; sfx(Sound.SPLASH); bubbles(h) }
            if (inp.down) h.vy = approach(h.vy, 120f, 400f * dt)
            h.vy = min(h.vy + GRAVITY * 0.3f * dt, 80f)
            moveHero(h, dt)
            if (h.y < 34f) { h.y = 34f; h.vy = max(h.vy, 0f) }
            return
        }
        val wasSprinting = h.sprinting
        // Double-tap a direction (and keep holding it), or hold the run button, to sprint.
        if (dir != 0 && dir != p.prevDir) {
            h.sprinting = dir == p.lastTapDir && time - p.lastTapTime < 0.35f
            p.lastTapDir = dir
            p.lastTapTime = time
        }
        if (dir == 0) h.sprinting = false
        p.prevDir = dir
        val sprint = (h.sprinting || inp.run) && dir != 0
        h.sprinting = sprint
        if (sprint && !wasSprinting && h.onGround) {
            for (i in 0 until 3) dust(h, h.cx - dir * (4f + i * 3f), h.bottom, -dir * (40f + i * 25f), -10f - i * 6f, 4f - i * 0.4f)
        }
        if (h.onGround) h.doubleJumped = false
        if (h.flipT > 0) h.flipT -= dt
        // Double jump: JUMP again in mid-air.
        if (p.jumpE && !h.onGround && p.coyoteT <= 0f && !h.doubleJumped && !h.slamming) {
            p.jumpBufT = 0f
            h.doubleJumped = true
            h.longJumping = false
            h.vy = h.jumpV * 0.9f
            h.flipT = 0.35f
            p.jumpHoldT = 0.1f
            sfx(Sound.JUMP)
            for (i in 0 until 6) particles += Sparkle(h.cx, h.bottom, (i - 2.5f) * 30f, 40f, 0xFFB8FFB8.toInt())
            moveHero(h, dt)
            return
        }
        h.crouching = inp.down && h.onGround && !h.slamming
        // Butt slam (and holding DOWN keeps pounding).
        if (!inp.down) p.poundAgain = false
        if ((p.downE || (p.poundAgain && h.vy > -60f)) && !h.onGround && !h.slamming) {
            p.poundAgain = false
            h.slamming = true
            h.slamPause = 0.18f
            h.longJumping = false
            h.vx = 0f
            h.vy = 0f
            sfx(Sound.KICK)
        }
        if (h.onGround && !h.slamming && (p.longE || (p.jumpE && h.crouching && abs(h.vx) > 40f))) {
            p.jumpBufT = 0f
            h.longJumping = true
            h.crouching = false
            h.vx = h.facing * 270f
            h.vy = -250f
            sfx(Sound.JUMP)
            particles += FloatText(h.cx, h.y - 4, "LONG JUMP!", LugoArt.GREEN)
            moveHero(h, dt)
            return
        }
        if (h.slamming) {
            if (h.slamPause > 0) {
                h.slamPause -= dt
                h.vx = 0f
                h.vy = 0f
            } else h.vy = 560f
            moveHero(h, dt)
            if (h.onGround) slamImpact(h)
            return
        }
        if (h.longJumping) {
            h.vy = min(h.vy + GRAVITY * grav * 0.85f * dt, MAX_FALL)
            moveHero(h, dt)
            if (h.onGround) h.longJumping = false
            return
        }
        val walk = h.speed
        val top = h.speed * (if (sprint) 1.5f else 1f)
        val want = if (h.crouching) 0f else dir * top
        val braking = h.onGround && !h.crouching && (want == 0f || want * h.vx < 0f)
        val skid = braking && abs(h.vx) > walk * SKID_SPEED
        if (skid && !h.skidding) h.dustT = 0f
        h.skidding = skid
        if (skid) {
            h.dustT -= dt
            if (h.dustT <= 0f) {
                h.dustT = 0.05f
                val ahead = if (h.vx > 0f) 1f else -1f
                dust(h, h.cx + ahead * 4f, h.bottom, ahead * 30f, -18f, 3.3f)
            }
        }
        h.vx = approach(h.vx, want, (if (braking) GROUND_BRAKE else if (h.onGround) GROUND_ACCEL else 520f) * dt)
        if (p.jumpBufT > 0f && (h.onGround || (p.coyoteT > 0f && h.vy >= 0f))) {
            p.jumpBufT = 0f
            p.coyoteT = 0f
            p.jumpHoldT = 0.14f
            h.vy = h.jumpV * (if (sprint) 1.06f else 1f)
            sfx(Sound.JUMP)
        }
        if (!inp.jump && p.jumpHoldT <= 0f && h.vy < -130f) h.vy = -130f
        // Floatier than his brother: holding JUMP, he rises a little longer and drifts down slower.
        val g2 = if (inp.jump) grav * 0.85f else grav
        h.vy = min(h.vy + GRAVITY * g2 * dt, if (inp.jump) LUGO_FLUTTER_FALL else MAX_FALL)
        moveHero(h, dt)
    }

    /** LUGO's ACTION: he throws the team's flower power like Rocco does (or punches when there's nothing to throw). */
    private fun lugoThrow(h: Hero) {
        h.cooldown = 0.3f
        h.swing = 0.15f
        val p = power
        // The Wonder power-ups, Cappy and the blue shell are Rocco's own: LUGO punches.
        if (p == Power.NONE || PowerUps.isWonder(p) || p == Power.CAPPY || p == Power.SHELL) { punch(h); return }
        val lvl = flowerLevel[p.ordinal].coerceAtLeast(1)
        if (things.count { it is Shot && it.thrower === h } >= 1 + lvl) return
        val dmg = p.damage + lvl - 1
        val pierce = if (lvl >= 4) 2 else 0
        val sx = if (h.facing > 0) h.x + h.w else h.x - 9
        spawn(Shot(sx, h.y + 8, h.facing, p, dmg, h, pierce))
        if (p == Power.CRYSTAL) {
            spawn(Shot(sx, h.y + 8, h.facing, p, dmg, h, pierce, -70f))
            spawn(Shot(sx, h.y + 8, h.facing, p, dmg, h, pierce, 70f))
        } else if (lvl >= 3) spawn(Shot(sx, h.y - 1, h.facing, p, dmg, h, pierce))
        sfx(if (p == Power.THUNDER) Sound.ZAP else Sound.FIRE)
    }

    /** LUGO pops back in next to player 1, on solid ground (Mario style: nobody gets left behind). */
    private fun popLugo() {
        val h = lugo
        val l = leader
        val sx = standX(safeX, safeY)
        var vy = 0f
        when {
            // Standing, or swimming (the water holds him up too): right there with player 1.
            l.onGround || inWater(l) -> { h.x = l.x + (l.w - h.w) / 2; h.y = l.bottom - h.h }
            // In the air: the last safe spot player 1 stood on, if it's on the same screen...
            sx != null && abs(sx - l.cx) < viewW - SPREAD_MARGIN - 40f -> { h.x = sx; h.y = safeY - h.h }
            // ...else right beside him, going the same way (a far-away spot would only pop him again and
            // drag the camera away from player 1, like after a cannon shot or deep in the sea).
            else -> { h.x = l.x + (l.w - h.w) / 2; h.y = l.bottom - h.h; vy = l.vy }
        }
        h.vx = 0f; h.vy = vy; h.stuck = 0f
        h.crouching = false; h.slamming = false; h.longJumping = false; h.sprinting = false
        h.facing = l.facing
        h.resetStretch()
        p2.reset()
        // A moment to get going before anything can hurt him.
        lugoInvuln = max(lugoInvuln, 1f)
        puff(h.cx, h.cy)
    }

    /**
     * The two players always fit on one screen. When they get too far apart, the one behind is pulled up to the
     * one in front: LUGO pops back next to player 1, or player 1 is pulled up to LUGO once LUGO stands on solid
     * ground (until then, and whenever player 1 is busy, the edge of the screen holds LUGO back).
     */
    private fun keepLugoNear() {
        val h = lugo
        val l = leader
        val lock = camLock
        // A boss arena locked the screen: LUGO comes inside too.
        if (lock != null && (h.x < lock - 1f || h.x + h.w > lock + viewW + 1f)) { popLugo(); return }
        val most = viewW - SPREAD_MARGIN
        if (abs(h.cx - l.cx) <= most) return
        if (h.cx < l.cx) { popLugo(); return }
        val leaderFree = lock == null && riding == null && inCannon == null && cannonFlyT <= 0f && grabbing == null && portalPending == null
        if (leaderFree && h.onGround && !inWater(h)) {
            // Right where LUGO stands (that spot surely holds him).
            puff(l.cx, l.cy)
            l.x = h.x + (h.w - l.w) / 2
            l.y = h.bottom - l.h
            l.vx = 0f; l.vy = 0f; l.stuck = 0f
            l.facing = h.facing
            l.resetStretch()
            puff(l.cx, l.cy)
            safeX = l.x; safeY = l.bottom
        } else {
            h.x = l.cx + most - h.w / 2
            if (h.vx > 0f) h.vx = 0f
        }
    }

    /** LUGO fell in a pit (or lava): it costs one of the team's hearts, and he pops back next to player 1. */
    private fun checkLugoFalls() {
        val h = lugo
        if (h.y > level.h * TILE + 8 || level.inLava(h)) {
            if (starT <= 0) hearts--
            sfx(Sound.HURT)
            if (hearts <= 0) { knockedOut(); return }
            toast(if (level.inLava(h)) "LUGO! Hot hot hot!" else "LUGO! Mind the gap!")
            popLugo()
            lugoInvuln = HURT_SAFE_TIME
        }
    }

    /** A bad guy got LUGO: one of the team's hearts (or the armor), and he's safe for a moment. */
    private fun hurtLugo(from: Body?) {
        val h = lugo
        if (lugoInvuln > 0 || starT > 0 || state != State.PLAY) return
        takeHit(h)
        lugoInvuln = HURT_SAFE_TIME
        sfx(Sound.HURT)
        h.vy = -180f
        h.vx = if (from != null && from.cx > h.cx) -90f else if (from != null) 90f else -h.facing * 90f
        if (hearts <= 0) knockedOut()
    }

    /**
     * Player 2 walks LUGO around the house (a room, the garden or the roof) and uses whatever he stands at with
     * A or B, just like player 1 (the SHOP, the crafting table, the Pokemon mat...). Returns true when he used something.
     */
    private fun lugoAtHome(dt: Float, minX: Float, maxX: Float): Boolean {
        if (!p2Joined) return false
        val speed = 110f
        if (input2.left) { lugoHomeX -= speed * dt; lugoHomeFacing = -1; lugoHomeAnim += dt }
        if (input2.right) { lugoHomeX += speed * dt; lugoHomeFacing = 1; lugoHomeAnim += dt }
        lugoHomeX = lugoOnScreen(minX, maxX)
        // (Decorating is player 1's job: there's only one thing being carried.)
        if (!(p2.jumpE || p2.actionE) || decorating) return false
        val t = hereTarget(lugoHomeX) ?: return false
        // Whatever it is happens where LUGO stands.
        val keep = homeX
        homeX = lugoHomeX
        when {
            inGarden -> gardenAction(t)
            onRoof -> roofAction(t)
            else -> homeAction(t)
        }
        // Stairs, a door or the ladder took him somewhere new: player 1 comes along (the view goes with them).
        if (homeX == lugoHomeX) homeX = keep else lugoHomeX = homeX + 26f
        return true
    }

    /** Where LUGO stands at home: inside [minX]..[maxX] and on the screen (the view follows player 1). */
    private fun lugoOnScreen(minX: Float, maxX: Float): Float {
        val cam = homeCam()
        val lo = max(minX, cam + 12f)
        val hi = min(maxX, cam + viewW - 12f)
        return if (lo <= hi) lugoHomeX.coerceIn(lo, hi) else lugoHomeX.coerceIn(minX, maxX)
    }

    /** LUGO at home (Team Up!'s house is 2D only). */
    private fun drawHomeLugo(gfx: Gfx, ox: Float) {
        val feet = Homes.FLOOR_Y + 54
        val walking = input2.left || input2.right
        val step = if ((lugoHomeAnim * 8).toInt() % 2 == 0) 0 else 1
        val lx = lugoHomeX + ox
        val g = if (babyMode) Baby.shrink(gfx, lx, feet) else gfx
        val sc = ROCCO_SCALE
        PowerArt.box(g, LugoArt.lugo(power, if (walking) 1 + step else 0), lx - 8 * sc, feet - 24 * sc, 16f * sc, 24f * sc, flipX = lugoHomeFacing < 0)
        if (babyMode) Baby.dress(gfx, lx, feet, lugoHomeFacing, false, bonnet = true)
        // "P2" over his head, or what his button does where he stands ("P2: CRAFT?").
        val t = if (homeShop || plushBook || monMenu || homeCraft || decorating) null else hereTarget(lugoHomeX)
        if (t == null) gfx.shadowText("P2", lx, feet - 31f + (if (babyMode) 9f else 0f), 7f, LugoArt.GREEN, 1)
        else gfx.shadowText("P2: $t?", lx, Homes.FLOOR_Y + 22 + sin(time * 5 + 1f) * 1.5f, 8f, 0xFF9CF0A8.toInt(), 1)
    }

    /** Player 2's news ("LUGO JOINED!"), and the bar while SELECT is held to leave: on every screen. */
    private fun renderP2Note(gfx: Gfx) {
        if (p2NoteT > 0f) {
            val w = p2Note.length * 5.6f + 20f
            val a = (min(1f, p2NoteT / 0.4f) * 255).toInt()
            // (Over the top edge on menus, where the middle of the screen is full of cards and buttons.)
            val y = if (state in IN_LEVEL || state == State.MAP || state == State.HOME) 58f else 2f
            gfx.rect(viewW / 2 - w / 2, y, w, 18f, argb(a * 13 / 16, 0x0E3A16))
            gfx.rect(viewW / 2 - w / 2, y, w, 2f, argb(a, LugoArt.GREEN))
            gfx.text(p2Note, viewW / 2, y + 13f, 9f, argb(a, 0xFFFFFF), 1)
        }
        else if (p2Waiting && (state == State.MAP || state == State.HOME || (state == State.PLAY && !paused))) {
            // 2 PLAYERS is on but player 2's controller hasn't said hello yet: LUGO waits off screen.
            val msg = "PLAYER 2: PRESS A BUTTON ON YOUR CONTROLLER"
            val w = msg.length * 4.4f + 16f
            // (On the map it goes under the level dots, above the bottom bar.)
            val y = if (state == State.MAP) VIEW_H - 42f else P2_WAIT_Y
            val a = 150 + (sin(time * 3f) * 60f).toInt()
            gfx.rect(viewW / 2 - w / 2, y, w, 14f, 0xAA0E3A16.toInt())
            gfx.rect(viewW / 2 - w / 2, y, w, 1.5f, LugoArt.GREEN)
            gfx.text(msg, viewW / 2, y + 10f, 7f, argb(a + 45, 0xFFFFFF), 1)
        }
        if (p2Joined && p2.selectT > 0.15f) {
            val k = (p2.selectT / LEAVE_HOLD).coerceIn(0f, 1f)
            gfx.rect(viewW / 2 - 50f, 80f, 100f, 14f, 0xCC0E3A16.toInt())
            gfx.rect(viewW / 2 - 48f, 90f, 96f * k, 2f, LugoArt.GREEN)
            gfx.text("LUGO IS LEAVING...", viewW / 2, 89f, 7f, white, 1)
        }
    }

    internal fun p2NoteForTest() = if (p2NoteT > 0f) p2Note else ""
    internal fun craftCursorForTest() = craftCursor
    internal fun craftTabForTest() = craftTab
    internal fun lugoHomeXForTest() = lugoHomeX
    internal fun setLugoHomeXForTest(x: Float) { lugoHomeX = x }
    internal fun homeXForTest() = homeX
    internal fun homeTargetForTest() = hereTarget()
    internal fun camLockValueForTest() = camLock
    internal fun playersCursorForTest() = playersCursor
    internal fun playersCardXForTest(i: Int) = playersCardX(i)
    internal fun setHomeXForTest(x: Float) { homeX = x }
    internal fun camLockForTest(x: Float?) { camLock = x }
    internal fun powerForTest(p: Power) { power = p; flowerLevel[p.ordinal] = maxOf(1, flowerLevel[p.ordinal]) }
    internal fun starForTest(t: Float) { starT = t }
    internal fun fullHeartsForTest() { hearts = MAX_HEARTS }

    // ======================================================================== Partner, frog and bosses

    /** While following, the Pokemon zaps a nearby bad guy every few seconds. */
    private fun updatePartnerZap(dt: Float) {
        if (partner === leader) return
        followZap -= dt
        if (followZap > 0) return
        val sx = partner.cx
        val sy = partner.cy
        val target = foes.filter {
            it.active && !it.dying && it.x + it.w > camX && it.x < camX + viewW &&
                (it !is KragJr || it.engaged) && (it !is KingKrag || it.awake) && it !is TailKrag &&
                (it !is MechaKrag || it.awake) && (it !is GalaxyKrag || it.awake) && (it !is RockStarKrag || it.awake) && (it !is NamedBoss || it.awake) &&
                (it !is Warden || it.awake) && (it !is EnderDragon || it.engaged)
        }.minByOrNull { hypot(it.cx - sx, it.cy - sy) }
        if (target == null || hypot(target.cx - sx, target.cy - sy) > 180f) {
            followZap = 0.4f
            return
        }
        val color = mon.color
        particles += Bolt(sx, sy, target.cx, target.cy, color)
        target.hit(this, 1)
        sfx(Sound.ZAP)
        partner.swing = 0.4f
        followZap = 5f
        if (Random.nextInt(3) == 0) say(sx, partner.y - 12, "${mon.label}!", 1.1f)
    }

    private fun updateFrog() {
        val f = frog
        if (f != null && f.removed) frog = null
        val spot = frogSpots.firstOrNull { leader.cx > it * TILE } ?: return
        frogSpots.remove(spot)
        val fr = Frog(camX - 30f, leader.bottom - 26f)
        frog = fr
        spawn(fr)
        sound.say("Ring ding ding ding ding ding! Bing bong a dong!")
    }

    fun onBossEngaged(f: Foe) {
        if (boss != null) return
        boss = f
        // Two crazy mushrooms pop out to help: fire and ice.
        // (Not for the tail spin: only spike bombs hurt that King Krag.)
        if (f !is TailKrag) {
            spawn(CrazyMushroom(leader.cx + 40f, leader.y - 20f, true))
            spawn(CrazyMushroom(leader.cx + 80f, leader.y - 20f, false))
        }
        val home = when (f) {
            is KragJr -> f.homeX
            is KingKrag -> f.homeX
            is Warden -> f.homeX
            is WitchBoss -> f.homeX
            is KingBooHoo -> f.homeX
            is RockStarKrag -> f.homeX
            is TailKrag -> f.homeX
            is MechaKrag -> f.homeX
            is GalaxyKrag -> f.homeX
            is NamedBoss -> f.homeX
            is EnderDragon -> f.homeX + f.w / 2 - 16f
            else -> f.x
        }
        // An ambush in a normal level doesn't lock the screen: Krag Jr. chases you, and you can fight or run for the flag.
        camLock = if (f is KragJr && f.ambush) null else (home + 16f - viewW / 2).coerceIn(0f, max(0f, level.w * TILE - viewW))
        bannerT = 3f
        when {
            f is KragJr && f.wonderStyle -> {
                wonder = true
                bannerTitle = "WONDER KRAG JR.!"
                bannerSub = "Purple and green and twice as tough! The sky goes Wonder!"
                sfx(Sound.POWERUP)
            }
            f is KragJr && f.ambush -> {
                bannerTitle = "KRAG JR. AMBUSH!"
                bannerSub = "Stomp his clown car... or run for the flag!"
                sfx(Sound.KICK)
            }
            f is KragJr -> {
                bannerTitle = "KRAG JR.!"
                bannerSub = "Stomp his clown car or hit him with your flowers!"
                sfx(Sound.KICK)
            }
            f is KingKrag && f.dry -> {
                bannerTitle = "DRY BONES KING KRAG!"
                bannerSub = "Knock him into a pile of bones... and then do it again!"
                sfx(Sound.BREAK)
            }
            f is Warden && f.maxHp < 100 -> {
                bannerTitle = "THE WARDEN TWINS!"
                bannerSub = "TWO Wardens! Walk slowly and dodge the sonic booms!"
                sfx(Sound.BOSS_FIRE)
            }
            f is Warden -> {
                bannerTitle = "THE WARDEN!"
                bannerSub = "Walk slowly, he follows noise! Dodge his sonic booms!"
                sfx(Sound.BOSS_FIRE)
            }
            f is EnderDragon -> {
                bannerTitle = "THE ENDER DRAGON!"
                bannerSub = "Break the crystals, then hit it hard when it lands!"
                sfx(Sound.BOSS_FIRE)
            }
            f is KingKrag && f.wonderStyle -> {
                wonder = true
                bannerTitle = "WONDER KING KRAG!"
                bannerSub = "He's HUGE! Rainbow fire and spike ball rain!"
                sfx(Sound.BOSS_FIRE)
            }
            f is KingBooHoo -> {
                bannerTitle = "KING BOO-HOO!"
                bannerSub = "He hides his face when you look at him: that's when you hit him!"
                sfx(Sound.BOSS_FIRE)
            }
            f is RockStarKrag -> {
                bannerTitle = "ROCK STAR KRAG!"
                bannerSub = "Dodge the music notes and JUMP over the power chord waves!"
                sfx(Sound.BOSS_FIRE)
            }
            f is MechaKrag -> {
                bannerTitle = "MECHA KRAG!"
                bannerSub = "A giant wind-up robot! Dodge the missiles and JUMP over the stomp waves!"
                sfx(Sound.BOSS_FIRE)
            }
            f is NamedBoss -> {
                bannerTitle = f.bossName + "!"
                bannerSub = f.bossSub
                sfx(Sound.BOSS_FIRE)
            }
            f is GalaxyKrag -> {
                bannerTitle = "GALAXY KRAG!"
                // (Not "the final battle" any more: World 13 comes after THE GALAXY GRAND FINALE.)
                bannerSub = "The biggest battle in space! Dodge the stars, jump on him when he SWOOPS!"
                sfx(Sound.BOSS_FIRE)
            }
            f is TailKrag -> {
                bannerTitle = "KING KRAG: TAIL SPIN!"
                bannerSub = "Sneak BEHIND him, grab his TAIL (ACTION), spin him round and throw him into a SPIKE BOMB!"
                sfx(Sound.BOSS_FIRE)
            }
            f is WitchBoss -> {
                bannerTitle = "WITCH WANDA!"
                bannerSub = "Dodge the potions! Jump on her when she swoops down low!"
                sfx(Sound.BOSS_FIRE)
            }
            else -> {
                bannerTitle = "KING KRAG!"
                bannerSub = "Jump over the fire, hit him with everything!"
                sfx(Sound.BOSS_FIRE)
            }
        }
    }

    fun onBossBeaten(f: Foe) {
        bossDone = true
        bossDoneT = 0f
        shake = 0.5f
        sfx(Sound.VICTORY)
        say(leader.cx, leader.y - 10, if (f is KragJr) "Teamwork!" else "We did it!!", 2f)
        // Defeated bosses leave a pile of treasure behind, and a shower of coins.
        repeat(15) { i -> spawn(Coin(f.cx - 40 + i * 6f, f.y, popping = true)) }
        inventory[Ore.DIAMOND.ordinal] += 1
        inventory[Ore.GOLD.ordinal] += 1
        givePlushie(
            when (f) {
                is KragJr -> Plushies.KRAG_JR
                is KingKrag, is TailKrag, is MechaKrag, is GalaxyKrag, is NamedBoss -> Plushies.KING_KRAG
                is Warden -> Plushies.WARDEN
                is EnderDragon -> Plushies.DRAGON
                else -> null
            },
        )
    }

    private fun updateBoss(dt: Float) {
        if (wonder && !bossDone && Random.nextFloat() < dt * 10) {
            particles += Sparkle(camX + Random.nextFloat() * viewW, -4f, Random.nextFloat() * 20 - 10, 70f, solidRainbow(time, Random.nextFloat()))
        }
        if (!bossDone) return
        bossDoneT += dt
        if (bossDoneT > 2f) {
            wonder = false
            camLock = null
            val b = boss
            // Boss levels without a flag end when the boss is beaten.
            if (goal == null && state == State.PLAY && bossDoneT > 3f) {
                val nextBoss = foes.firstOrNull { it.boss && it.hp > 0 && it !== b }
                if (nextBoss != null) {
                    // A boss rush: the next boss is waiting further on. Patch up the team and keep going.
                    boss = null
                    bossDone = false
                    hearts = MAX_HEARTS
                    toast(if (nextBoss is EnderDragon) "Hearts refilled! Now... THE ENDER DRAGON!" else "Hearts refilled! One more boss!")
                    sfx(Sound.ONEUP)
                } else if (levelIndex == Levels.all.lastIndex) {
                    offerStickers(-1)
                } else {
                    heartBonus()
                    val nextName = Levels.all[levelIndex + 1].name
                    clearNote = when {
                        levelIndex + 1 == Wonder.WORLD13 -> "...but King Krag found a WONDER FLOWER! WORLD 13!"
                        levelIndex + 1 == Kingdoms.WORLD14 -> "...but Krag ran off on a KINGDOM TOUR! WORLD 14 IS NEXT!"
                        (levelIndex + 1) % WORLD_SIZE == 0 -> "World ${levelIndex / WORLD_SIZE + 1} is beaten... WORLD ${levelIndex / WORLD_SIZE + 2} is waiting!"
                        levelIndex >= WORLD_SIZE -> "Boss beaten! Next up: $nextName!"
                        b is KingKrag && b.dry -> "Only one enemy left... THE ENDER DRAGON!"
                        b is KingKrag && b.wonderStyle -> "...but something stirs in the DEEP DARK!"
                        b is KingKrag -> "...but King Krag found a WONDER FLOWER!"
                        b is Warden -> "The Warden is beaten! On to new lands!"
                        else -> "Great job, team!"
                    }
                    setState(State.CLEAR)
                    sfx(Sound.CLEAR)
                }
            }
        }
    }

    /** The camera glides after the leader (see [LevelCamera]); boss arenas hold it still while they're locked. */
    private fun updateCamera(dt: Float) {
        val l = leader
        if (lugoIn) {
            // Two players: the camera keeps both on the screen (it follows the middle of the pair).
            val left = min(l.x, lugo.x)
            camera.update(dt, left, max(l.x + l.w, lugo.x + lugo.w) - left, viewW, level.w * TILE - viewW, camLock)
        } else camera.update(dt, l.x, l.w, viewW, level.w * TILE - viewW, camLock)
        camX = camera.x
    }

    /** Puts the camera right on the leader with no glide (a level starting, going in or out of a bonus room). */
    private fun snapCamera() {
        val l = leader
        if (lugoIn) {
            val left = min(l.x, lugo.x)
            camera.snap(left, max(l.x + l.w, lugo.x + lugo.w) - left, l.facing, viewW, level.w * TILE - viewW, camLock)
        } else camera.snap(l.x, l.w, l.facing, viewW, level.w * TILE - viewW, camLock)
        camX = camera.x
    }

    private fun updateParticles(dt: Float) {
        puffs.update(dt, waterTop = 34f)
        for (i in hopX.indices) if (hopX[i] >= 0) { hopT[i] += dt; if (hopT[i] >= HOP_TIME) hopX[i] = -1 }
        for (p in particles) p.update(dt)
        particles.removeAll { it.life <= 0 }
        // Too many floating numbers and sparkles slow the phone down: the oldest ones go first.
        if (particles.size > MAX_PARTICLES) particles.subList(0, particles.size - MAX_PARTICLES).clear()
        // Lots of floating numbers at once (big stomp combos) are slow to draw and hard to read: keep the newest.
        var texts = 0
        for (i in particles.indices.reversed()) if (particles[i] is FloatText && ++texts > MAX_FLOAT_TEXTS) particles[i].life = 0f
    }

    private fun updateMusic() {
        val m = when {
            !musicOn -> Music.NONE
            state == State.TITLE || state == State.SLOTS || state == State.PICK || state == State.PLAYERS -> titleMusic ?: titleSong
            state == State.VICTORY -> Music.FROG
            state == State.STICKER -> Music.STAR
            state == State.HOME -> Music.COZY
            state == State.PARK -> Music.PARK
            state == State.GAMES -> when (monGames.game) { MonGame.DANCE -> Music.FUNKY; MonGame.SING -> if (monGames.done) Music.PARK else Music.THEME; else -> Music.PARK }
            state == State.SCENE -> Scenes.music(sceneKind)
            state == State.MAP -> Music.ADVENTURE
            state == State.OUCH || state == State.CLEAR || state == State.SLEEP -> Music.NONE
            starT > 0 -> Music.STAR
            // The Warden has his creepy heartbeat; other bosses take turns with the scary songs.
            boss is Warden && !bossDone -> Music.WARDEN
            boss is WitchBoss && !bossDone -> Music.WITCHY
            boss is KingBooHoo && !bossDone -> Music.SPOOKY
            boss is RockStarKrag && !bossDone -> Music.RACE
            boss is MechaKrag && !bossDone -> Music.ROBOT
            boss is GalaxyKrag && !bossDone -> Music.GALAXY
            wonder -> Music.WONDER
            boss != null && !bossDone -> Tunes.bossMusic(levelIndex, fighting = true)
            frog?.singing == true -> Music.FROG
            away != null -> level.def.place.music
            Levels.all[levelIndex].isBossLevel -> Tunes.bossMusic(levelIndex, fighting = false)
            else -> Tunes.levelMusic(levelIndex)
        }
        sound.music(m)
    }

    object Tunes {
        /** Each kind of place has three or four tunes; levels take turns so the music keeps changing. */
        private fun tunes(p: Place): List<Music> = when (p) {
            Place.HILLS -> listOf(Music.OVERWORLD, Music.MEADOW, Music.HEROIC, Music.FUNKY)
            Place.CAVE -> listOf(Music.UNDERGROUND, Music.CRYSTAL, Music.NIGHT, Music.FUNKY)
            Place.SKY -> listOf(Music.SKY, Music.HEROIC, Music.RACE, Music.MEADOW, Music.SPACE)
            Place.CASTLE -> listOf(Music.CASTLE, Music.DOOM, Music.HEROIC)
            Place.DESERT -> listOf(Music.DESERT, Music.FUNKY, Music.RACE, Music.OVERWORLD, Music.ADVENTURE)
            Place.SNOW -> listOf(Music.SNOW, Music.CRYSTAL, Music.SKY)
            Place.JUNGLE -> listOf(Music.JUNGLE, Music.TROPICAL, Music.MEADOW, Music.ADVENTURE)
            Place.VOLCANO -> listOf(Music.DESERT, Music.HEROIC, Music.CASTLE)
            Place.WATER -> listOf(Music.BEACH, Music.TROPICAL, Music.SKY)
            Place.NIGHT -> listOf(Music.NIGHT, Music.SPOOKY, Music.FUNKY, Music.UNDERGROUND, Music.SPACE)
            Place.DEEP -> listOf(Music.WARDEN, Music.CRYSTAL, Music.NIGHT)
            Place.END -> listOf(Music.SPACE, Music.NIGHT, Music.DOOM)
            Place.SUNSET -> listOf(Music.STAR, Music.TROPICAL, Music.ADVENTURE)
            Place.SHIP -> listOf(Music.SHANTY, Music.BEACH, Music.TROPICAL, Music.ADVENTURE)
            Place.RAINBOW -> listOf(Music.RACE, Music.STAR, Music.SPACE, Music.WONDER)
            Place.BLIZZARD -> listOf(Music.SNOW, Music.HEROIC, Music.CRYSTAL)
            Place.AURORA -> listOf(Music.DREAMY, Music.CRYSTAL, Music.SNOW)
            Place.CANDY -> listOf(Music.SILLY, Music.PARK, Music.FUNKY)
            Place.TOYS -> listOf(Music.TOYBOX, Music.PARADE, Music.SILLY, Music.FUNKY)
            Place.FUNGI -> listOf(Music.FUNGI, Music.DREAMY, Music.JUNGLE, Music.MEADOW)
            Place.MOON -> listOf(Music.MOON, Music.SPACE, Music.DREAMY, Music.CRYSTAL)
            Place.STATION -> listOf(Music.SPACE, Music.RACE, Music.HEROIC, Music.MOON)
            Place.ORBIT -> listOf(Music.SPACE, Music.MOON, Music.DREAMY, Music.STAR)
            Place.PREHISTORIC -> listOf(Music.JUNGLE, Music.ADVENTURE, Music.TROPICAL, Music.HEROIC)
            Place.MARS -> listOf(Music.SPACE, Music.DESERT, Music.HEROIC)
            Place.ICE_PLANET -> listOf(Music.SNOW, Music.CRYSTAL, Music.DREAMY)
            Place.CANDY_PLANET -> listOf(Music.SILLY, Music.PARK, Music.PARADE)
            Place.JUNGLE_PLANET -> listOf(Music.JUNGLE, Music.FUNGI, Music.TROPICAL)
            Place.RING_PLANET -> listOf(Music.DREAMY, Music.MOON, Music.STAR)
            Place.LAVA_PLANET -> listOf(Music.HEROIC, Music.CASTLE, Music.DOOM)
            Place.CRYSTAL_PLANET -> listOf(Music.CRYSTAL, Music.WONDER, Music.STAR)
            Place.WONDER -> listOf(Music.BLOOM, Music.PARADE, Music.MEADOW, Music.FUNKY)
            Place.CITY -> listOf(Music.METRO, Music.FUNKY, Music.RACE, Music.NIGHT)
            Place.FOOD -> listOf(Music.FEAST, Music.SILLY, Music.PARADE, Music.TROPICAL)
        }

        /** Every level's tune, worked out once in order so it's never the same as the level before. */
        private val levelTunes: List<Music> by lazy {
            val out = ArrayList<Music>()
            // On the Kingdom Tour each kingdom's first level plays its own song (the first in its list), and so does
            // every other level there after that. Taking turns by level number left the Big City's METRO for just one
            // city level, since the city levels are spread out between the other kingdoms.
            val stops = IntArray(Place.entries.size)
            for (i in Levels.all.indices) {
                val d = Levels.all[i]
                val opts = tunes(d.place)
                val k = when {
                    i < Kingdoms.WORLD14 -> i
                    d.isBossLevel -> 0 // (boss levels play the boss songs)
                    else -> {
                        val n = stops[d.place.ordinal]++
                        if (n % 2 == 0 || opts.size < 2) 0 else 1 + (n / 2) % (opts.size - 1)
                    }
                }
                val pick = opts[k % opts.size]
                val prev = if (i == 0 || Levels.all[i - 1].isBossLevel) null else out[i - 1]
                out += if (pick == prev) opts[(k + 1) % opts.size] else pick
            }
            out
        }

        /** The tune for a normal level, never the same as the level right before it. */
        fun levelMusic(i: Int): Music = levelTunes[i]

        /** How many boss levels come before each level (worked out once). */
        private val bossesBefore: IntArray by lazy {
            var n = 0
            IntArray(Levels.all.size) { i -> n.also { if (Levels.all[i].isBossLevel) n++ } }
        }

        /** Boss levels take turns between the scary songs. */
        fun bossMusic(i: Int, fighting: Boolean): Music {
            val n = bossesBefore[i]
            return if (fighting) listOf(Music.KRAG, Music.DOOM, Music.BOSS)[n % 3]
            else listOf(Music.DOOM, Music.CASTLE, Music.NIGHT)[n % 3]
        }
    }

    // ======================================================================== Rendering

    private val white = 0xFFFFFFFF.toInt()

    /**
     * Draws the current frame. With [drawWorld] false a level's picture is left out (only the HUD,
     * buttons and messages are drawn), so Team Up! 3D can draw the level itself underneath.
     */
    fun render(gfx: Gfx, drawWorld: Boolean = true) {
        renderScreen(gfx, drawWorld)
        // The circle wipe goes over everything (in Team Up! 3D too: it's drawn with the HUD, on top of the 3D level).
        renderIris(gfx, drawWorld)
        renderP2Note(gfx)
    }

    private fun renderScreen(gfx: Gfx, drawWorld: Boolean) {
        when (state) {
            State.TITLE -> renderTitle(gfx, drawWorld)
            State.SLOTS -> renderSlots(gfx)
            State.PLAYERS -> renderPlayersMenu(gfx)
            State.PICK -> renderPick(gfx)
            // Just picked a level: the map closes in a circle on the team, then the title card shows.
            State.INTRO -> if (irisFromMap && stateT < Iris.CLOSE) renderMap(gfx) else renderIntro(gfx)
            State.STICKER -> renderStickers(gfx)
            State.BOOK -> renderBook(gfx)
            State.HOME -> renderHome(gfx)
            State.PARK -> renderPark(gfx)
            State.GAMES -> monGames.render(gfx, viewW, VIEW_H, time)
            State.SCENE -> Scenes.draw(this, gfx, sceneKind, stateT, viewW, VIEW_H, mon)
            State.MAP -> renderMap(gfx)
            State.CONTROLS -> renderControls(gfx)
            else -> {
                if (drawWorld) renderWorld(gfx)
                renderHud(gfx)
                if (state == State.PLAY) hazards.draw(this, gfx, viewW)
                when (state) {
                    State.PLAY -> {
                        val l = leader
                        val label = when {
                            riding != null -> "RIDING"
                            bed?.overlaps(l) == true -> "SLEEP"
                            house?.atDoor(l) == true -> "ENTER"
                            things.any { it is Villager && abs(it.cx - l.cx) < 22f && abs(it.bottom - l.bottom) < 20f } -> "TALK"
                            things.any { it is Minecart && abs(it.cx - l.cx) < 24f && abs(it.bottom - l.bottom) < 20f } -> "RIDE"
                            dino != null && l === rocco -> "TONGUE"
                            l === rocco && things.any { it is Dino && it.rider == null && abs(it.cx - l.cx) < 22f } -> "RIDE"
                            l.who == Who.MON && mon.base == Mon.PUNCHO -> "PUNCH"
                            l.who == Who.BLOCKY -> "MINE"
                            l.who == Who.MON -> if (mon.base == Mon.BLOOM) "VINE" else "ATTACK"
                            crazyFireT > 0f -> "FIRE!"
                            crazyIceT > 0f -> "ICE!"
                            power == Power.NONE -> "PUNCH"
                            // Mini Rocco (or a captured bad guy) can't use the trunk, the drill or bubbles.
                            PowerUps.isWonder(power) && !powerShows(l, power) -> "PUNCH"
                            PowerUps.isWonder(power) && tanookiT <= 0f -> PowerUps.button(power)
                            else -> "THROW"
                        }
                        val next = allHeroes.first { it.who == nextWho() }
                        TeamControls.draw(
                            gfx, input, viewW, label, next.label, next.color, superCharge, mon.color, time,
                            tnt, coins >= POSEIDON_COST, (l.who == Who.ROCCO || (l.who == Who.BLOCKY && bow != Bow.NONE)) && riding == null,
                            l.sprinting, blackFlowers, if (l.who == Who.BLOCKY) "SHOOT" to bow.short else if (bljOn) "BLJ" to "MASH!" else if (bljReady) "BLJ" to "READY" else "LONG" to "JUMP",
                        )
                        TeamControls.drawTop(gfx, viewW, musicOn, canCraftSomething, time)
                    }
                    State.CRAFT -> renderCraft(gfx)
                    State.TRADE -> renderTrade(gfx)
                    State.SLEEP -> {
                        val a = (minOf(1f, stateT / 0.6f, (2.6f - stateT) / 0.6f) * 230).toInt().coerceIn(0, 230)
                        gfx.rect(0f, 0f, viewW, VIEW_H, argb(a, 0x0A0A2A))
                        gfx.oval(viewW - 80, 30f, 30f, 30f, argb(a, 0xFFF2C8))
                        gfx.oval(viewW - 72, 26f, 30f, 30f, argb(a, 0x0A0A2A))
                        for (i in 0 until 3) {
                            val zt = (stateT * 0.8f + i * 0.33f) % 1f
                            gfx.text("Z", viewW / 2 + i * 14f + zt * 10, 120f - zt * 30, 10f + i * 4, argb((a * (1 - zt)).toInt(), 0xFFFFFF), 1)
                        }
                        gfx.shadowText("Sleeping... saving your game", viewW / 2, 160f, 10f, argb(a, 0xFFFFFF), 1)
                    }
                    State.OUCH -> {
                        gfx.rect(0f, 0f, viewW, VIEW_H, 0x88000000.toInt())
                        gfx.shadowText("OH NO!", viewW / 2, 106f, 22f, 0xFFFF8080.toInt(), 1)
                        gfx.shadowText("Back to the checkpoint. You keep your ore!", viewW / 2, 128f, 9f, white, 1)
                    }
                    State.CLEAR -> {
                        gfx.shadowText("LEVEL CLEAR!", viewW / 2, 96f, 22f, 0xFFFFD21F.toInt(), 1)
                        gfx.shadowText("SCORE $score", viewW / 2, 118f, 10f, white, 1)
                        if (lastBonus > 0) gfx.shadowText("HEART BONUS +$lastBonus", viewW / 2, 154f, 9f, 0xFFFF9AB0.toInt(), 1)
                        if (clearNote.isNotEmpty()) gfx.shadowText(clearNote, viewW / 2, 138f, 10f, solidRainbow(time), 1)
                    }
                    State.VICTORY -> renderVictory(gfx)
                    else -> {}
                }
                if (bannerT > 0 && state == State.PLAY) {
                    gfx.shadowText(bannerTitle, viewW / 2, 74f, 16f, if (wonder) solidRainbow(time) else 0xFFFF6A3A.toInt(), 1)
                    if (bannerSub.isNotEmpty()) gfx.shadowText(bannerSub, viewW / 2, 90f, 8f, white, 1)
                }
                if (toastT > 0 && (state == State.PLAY || state == State.CRAFT || state == State.TRADE)) {
                    val w = toast.length * 5.4f + 16
                    val ty = if (state != State.PLAY) VIEW_H - 18 else 46f
                    gfx.rect(viewW / 2 - w / 2, ty, w, 16f, 0xCC000000.toInt())
                    gfx.text(toast, viewW / 2, ty + 12, 9f, white, 1)
                }
                if (paused && state == State.PLAY) {
                    gfx.rect(0f, 0f, viewW, VIEW_H, 0x99000000.toInt())
                    gfx.shadowText("PAUSED", viewW / 2, 100f, 20f, white, 1)
                    gfx.shadowText("Tap the pause button to keep playing", viewW / 2, 120f, 9f, 0xFFDDDDDD.toInt(), 1)
                    gfx.rect(viewW / 2 - 80, 136f, 160f, 26f, 0xFF7A4A20.toInt())
                    gfx.rect(viewW / 2 - 78, 138f, 156f, 22f, 0xFFB98A52.toInt())
                    gfx.text("STICKER BOOK  $stickerCount/${Stickers.all.size}", viewW / 2, 153f, 9f, white, 1)
                    gfx.rect(viewW / 2 - 80, 168f, 160f, 26f, 0xFF1E5A1E.toInt())
                    gfx.rect(viewW / 2 - 78, 170f, 156f, 22f, if (savedFlash > 0) 0xFF3CE070.toInt() else 0xFF2EB84A.toInt())
                    gfx.text(if (savedFlash > 0) "SAVED! (FILE ${slot + 1})" else "SAVE GAME", viewW / 2, 185f, 9f, white, 1)
                    gfx.rect(viewW / 2 - 80, 200f, 160f, 26f, 0xFF1A2A6A.toInt())
                    gfx.rect(viewW / 2 - 78, 202f, 156f, 22f, 0xFF2E6BE6.toInt())
                    gfx.text("SAVE & EXIT TO MAP", viewW / 2, 217f, 9f, white, 1)
                    // 2 PLAYERS: ON (green) or OFF (grey): pressing it switches.
                    gfx.rect(viewW / 2 - 80, PAUSE_LEAVE_Y, 160f, 24f, if (twoPlayers) 0xFF0E5A1E.toInt() else 0xFF2A2A3A.toInt())
                    gfx.rect(viewW / 2 - 78, PAUSE_LEAVE_Y + 2, 156f, 20f, if (twoPlayers) LugoArt.GREEN else 0xFF5A5A70.toInt())
                    gfx.text(if (twoPlayers) "2 PLAYERS: ON" else "2 PLAYERS: OFF", viewW / 2, PAUSE_LEAVE_Y + 15, 9f, white, 1)
                    if (padConnected) {
                        val cy = if (pauseCursor == 3) PAUSE_LEAVE_Y + 1f else 136f + pauseCursor * 32f
                        gfx.rect(viewW / 2 - 84, cy - 3, 4f, 32f, 0xFFFFD21F.toInt())
                        gfx.rect(viewW / 2 + 80, cy - 3, 4f, 32f, 0xFFFFD21F.toInt())
                    }
                    TeamControls.drawTop(gfx, viewW, musicOn, false, time)
                }
            }
        }
    }

    /**
     * The Mario-style circle wipe ([Iris]). It closes on the hero as LEVEL CLEAR! and OH NO! end,
     * walking into a portal and as the bonus room's sun goes down, and on the team on the map when a
     * level is picked; it opens on the hero when a level (or bonus room) starts, on the map, and on
     * the sticker screen. All of them happen during time the game already took, so nobody waits longer.
     */
    private fun renderIris(gfx: Gfx, drawWorld: Boolean) {
        var p = -1f
        var closing = true
        var focus = IrisFocus.HERO
        when {
            state == State.INTRO && irisFromMap && stateT < Iris.CLOSE -> { p = stateT / Iris.CLOSE; focus = IrisFocus.MAP }
            state == State.INTRO -> return
            state == State.CLEAR -> p = (stateT - (CLEAR_TIME - Iris.CLOSE)) / Iris.CLOSE
            state == State.OUCH -> p = (stateT - (OUCH_TIME - Iris.CLOSE)) / Iris.CLOSE
            // The pause screen's buttons always show.
            state == State.PLAY && paused -> return
            state == State.PLAY -> {
                if (portalPending != null) p = portalCloseT / Iris.PORTAL_CLOSE
                if (away != null && bonusT < Iris.CLOSE) p = max(p, 1f - bonusT / Iris.CLOSE)
            }
        }
        if (p < 0f && irisOpenT >= 0f && state == irisOpenIn) {
            p = irisOpenT / Iris.OPEN
            closing = false
            focus = irisFocus
        }
        if (p < 0f) return
        when (focus) {
            IrisFocus.MAP -> {
                val (mx, my) = mapSpot(mapSel)
                irisPt[0] = mx; irisPt[1] = my - 24f
            }
            IrisFocus.CENTER -> { irisPt[0] = viewW / 2; irisPt[1] = VIEW_H / 2 }
            IrisFocus.HERO -> {
                val l = leader
                irisPt[0] = l.cx - worldCam
                irisPt[1] = l.cy
                // In Team Up! 3D the level is a 3D picture: close on where the hero shows there.
                if (!drawWorld) levelToScreen?.invoke(irisPt)
            }
        }
        // Keep the middle on the screen (a hero who fell in a pit is below it).
        val cx = irisPt[0].coerceIn(16f, viewW - 16f)
        val cy = irisPt[1].coerceIn(16f, VIEW_H - 16f)
        val full = Iris.fullRadius(viewW, VIEW_H, cx, cy)
        iris.draw(gfx, viewW, VIEW_H, cx, cy, Iris.radius(p, closing, full))
    }

    // Generous margin includes glows, flags, roofs and projectile trails beyond collision bounds.
    private fun visibleThing(t: Thing, cam: Float) = !t.removed && t.x + t.w >= cam - 128f && t.x <= cam + viewW + 128f

    private fun renderWorld(gfx: Gfx) {
        val cam = worldCam
        renderBackground(gfx, cam)
        renderTiles(gfx, cam)
        renderWorldActors(gfx, cam)
    }

    // ---------------------------------------------------------------- hooks for Team Up! 3D
    // The 3D edition (teamup3d/) runs this same game and draws a level's pieces separately:
    // the backdrop flat behind, then tiles and characters turned into 3D shapes.

    /** The camera position a level is drawn from, including the earthquake shake. */
    val worldCam get() = camX + if (shake > 0) sin(time * 80) * 3f else 0f

    /** True when [render] draws a level (playing, or a menu or message on top of one). */
    val showsLevel get() = state in IN_LEVEL && state != State.INTRO || state == State.VICTORY

    /**
     * True while a level's INTRO card shows (after the circle closing on the map): a still picture, so Team Up! 3D
     * gets the level's 3D scenery ready then.
     */
    val showsIntroCard get() = state == State.INTRO && !(irisFromMap && stateT < Iris.CLOSE)

    /**
     * The sky behind a level. With [scenery] false only the sky itself is painted (its colours, sun, moon,
     * stars, aurora, snow...), without the flat hills, trees and mountains: Team Up! 3D builds those in 3D.
     */
    fun renderLevelBackdrop(gfx: Gfx, scenery: Boolean = true) = renderBackground(gfx, worldCam, scenery)
    fun renderLevelTiles(gfx: Gfx) = renderTiles(gfx, worldCam)

    /** Draws everything in the level except backdrop and tiles; [mark] is called before each object. */
    fun renderLevelActors(gfx: Gfx, mark: (Any) -> Unit) = renderWorldActors(gfx, worldCam, mark)

    private fun renderWorldActors(gfx: Gfx, cam: Float, mark: (Any) -> Unit = {}) {
        if (quakeWarn >= 0f) { mark(this); drawQuake(gfx, -cam) }
        val ox = -cam
        for (t in things) if (t is House && visibleThing(t, cam)) { mark(t); t.draw(this, gfx, ox) }
        for (t in things) if (t !is Shot && t !is MonShot && t !is Frog && t !is House && visibleThing(t, cam)) { mark(t); t.draw(this, gfx, ox) }
        for (f in foes) if (f.x + f.w > cam - 40 && f.x < cam + viewW + 40) {
            mark(f)
            if (f.onGround && !f.dying) softShadow(gfx, f.cx + ox, f.bottom, f.w)
            if (f.danceT > 0f && !f.dying) {
                // Wonder DANCE PARTY: a little hop to the beat (drawn higher for a moment), with music notes.
                val hop = abs(sin(time * 9f + f.x * 0.05f)) * 5f
                f.y -= hop
                f.draw(this, gfx, ox)
                f.y += hop
                gfx.text("♪", f.cx + ox + sin(time * 4f + f.x) * 6f, f.y - 4f - hop, 8f, solidRainbow(time, f.x * 0.01f), 1)
            } else f.draw(this, gfx, ox)
            if (f.frozenT > 0f) gfx.rect(f.x + ox - 2, f.y - 2, f.w + 4, f.h + 4, 0x887FD8FF.toInt())
            f.drawHealth(gfx, ox)
        }
        for (h in team) if (h.onGround) { mark(h); softShadow(gfx, h.cx + ox, h.bottom, if (h === rocco && megaT > 0f) h.w * 2 else h.w) }
        // Dust and bubbles go behind the team, so a landing puff never covers their legs.
        puffs.drawBehind(gfx, ox, mark)
        for (h in followers) { mark(h); h.draw(this, gfx, ox) }
        if (lugoIn) { mark(lugo); lugo.draw(this, gfx, ox) }
        mark(leader)
        leader.draw(this, gfx, ox)
        if (shieldType != Shield.NONE) {
            val hh = if (heroOut == Who.BLOCKY) blocky else rocco
            if (!hh.mini) TeamArt.shieldIcon(gfx, hh.cx + ox + hh.facing * 6f - 4f, hh.y + hh.h * 0.3f, 11f, shieldType)
        }
        for (t in things) if ((t is Shot || t is MonShot || t is Frog) && visibleThing(t, cam)) { mark(t); t.draw(this, gfx, ox) }
        puffs.drawFront(gfx, ox, mark)
        for (p in particles) { mark(p); p.draw(gfx, ox) }
        mark(this)
        // Underwater tint up to the shore, with a wavy surface line.
        if (level.def.shoreX >= 0) {
            val sx0 = level.def.shoreX * TILE + ox
            if (sx0 > 0) {
                val wEnd = min(viewW, sx0)
                gfx.rect(0f, 32f, wEnd, VIEW_H - 32f, 0x442E8AC8)
                var wx = 0f
                while (wx < wEnd) {
                    gfx.rect(wx, 32f + sin(time * 3 + (wx - ox) * 0.08f) * 2f, 16f, 2f, 0xAABFE8FF.toInt())
                    wx += 16f
                }
            }
        }
        if (floodT > 0) drawWave(gfx, ox)
        val l = leader
        if (state == State.PLAY) {
            val ay = l.y - 10 + sin(time * 6) * 1.5f
            gfx.poly(floatArrayOf(l.cx + ox - 4, l.cx + ox + 4, l.cx + ox), floatArrayOf(ay, ay, ay + 5), white)
            // LUGO's arrow is green (he's a little taller, so it's a little higher).
            if (lugoIn) {
                val gy = lugo.y - 13 + sin(time * 6 + 1.5f) * 1.5f
                gfx.poly(floatArrayOf(lugo.cx + ox - 4, lugo.cx + ox + 4, lugo.cx + ox), floatArrayOf(gy, gy, gy + 5), LugoArt.GREEN)
            }
        }
    }

    /** Poseidon riding his giant curling wave as it crashes forward. */
    private fun drawWave(gfx: Gfx, ox: Float) {
        val front = waveS
        val d = waveDir.toFloat()
        val p = WAVE_TIME - floodT
        val rise = min(1f, p / 0.4f) * min(1f, floodT / 0.5f)
        val top = VIEW_H - rise * (VIEW_H - 46f)
        val back = if (d > 0) -20f else viewW + 20f
        val x0 = min(back, front)
        val x1 = max(back, front)
        // The big body of water behind the front, darker at the bottom.
        gfx.rect(x0, top + 14, x1 - x0, VIEW_H - top, 0xCC1E5AA8.toInt())
        gfx.rect(x0, top + 40, x1 - x0, VIEW_H - top, 0x661A3A7A)
        // Poseidon rides the wave, trident first.
        TeamArt.poseidon(gfx, front - d * 70f, top + 130f, time)
        // The curling crest leaning forward over the front.
        gfx.oval(front - 44, top - 4, 88f, 60f, 0xEE2E7AC8.toInt())
        gfx.oval(front - 28 + d * 10, top + 4, 56f, 38f, 0xFF4A9AE0.toInt())
        gfx.oval(front - 14 + d * 22, top + 18, 26f, 22f, 0xCC1E5AA8.toInt())
        // Foam along the top and spilling off the crest.
        var fx = x0
        while (fx < x1) {
            gfx.oval(fx - 8, top + 8 + sin(time * 9 + fx * 0.08f) * 3f, 22f, 12f, 0xEEEAF8FF.toInt())
            fx += 14f
        }
        for (i in 0 until 6) {
            val k = (time * 3 + i * 0.37f) % 1f
            gfx.oval(front + d * (10f + k * 40f) - 4, top + 6 + k * k * 120f, 8f - k * 4, 8f - k * 4, 0xDDFFFFFF.toInt())
        }
        gfx.oval(front - 30 + d * 18, top - 2, 46f, 14f, 0xFFFFFFFF.toInt())
    }

    // ======================================================================== World map

    /** Goes to the world map, with [sel] picked (a level, or -1 for home). */
    fun goToMap(sel: Int = mapSel) {
        if (dino != null) dismount()
        paused = false
        away = null
        homeShop = false
        plushBook = false
        mapSel = sel.coerceIn(-1, unlocked - 1)
        if (mapSel >= 0) mapWorld = mapSel / WORLD_SIZE
        setState(State.MAP)
        irisOpen(IrisFocus.MAP)
    }

    /** Pause menu: save and go back to the map. */
    fun saveAndExitToMap() {
        save()
        toast("Game saved!")
        goToMap(levelIndex)
    }

    /** Where map spot [i] sits on screen (World page [mapWorld]). Home is spot -1. */
    fun mapSpot(i: Int): Pair<Float, Float> {
        if (i < 0) return 34f to 196f
        val k = i - mapWorld * WORLD_SIZE
        val row = k / 7
        val col = if (row % 2 == 0) k % 7 else 6 - k % 7
        val left = 82f
        val step = (viewW - left - 36f) / 6f
        return (left + col * step) to (70f + row * 58f)
    }

    private fun mapLevels() = (mapWorld * WORLD_SIZE) until minOf(Levels.all.size, (mapWorld + 1) * WORLD_SIZE)

    /** "1-3" style names for the map. */
    /** Levels with the 100 coins: every level of the game (not the house or the bonus rooms). */
    private fun showsLevelCoins() = state == State.PLAY || state == State.INTRO || state == State.CLEAR || state == State.OUCH

    fun levelLabel(i: Int) = "${i / WORLD_SIZE + 1}-${i % WORLD_SIZE + 1}"

    /** Worlds you can visit so far. */
    private fun openWorlds() = (unlocked - 1) / WORLD_SIZE + 1

    /** The world button shows the next world you can go to (and wraps back to World 1). */
    private fun nextWorld() = (mapWorld + 1) % openWorlds()

    /** Saves the file being played and goes back to the file screen, to pick a different one. */
    private fun backToFiles() {
        save()
        slotCursor = slot
        sfx(Sound.KICK)
        setState(State.SLOTS)
    }

    private fun mapButtons(): List<Pair<String, Float>> = buildList {
        // FILES: save and go back to the save files, to play a different file.
        add("FILES" to (viewW - 58f))
        if (openWorlds() > 1) add("WORLD ${nextWorld() + 1}" to (viewW - 120f))
    }

    private fun updateMap(tapped: Boolean, pauseE: Boolean, num: Int) {
        // On a touch screen every tap also lands on an (invisible) game button, like JUMP or the
        // arrows. The map only listens to those from a controller or keyboard ([nav]), never from
        // a finger, otherwise tapping a level could start whatever was picked before (like the house).
        val leftE = nav.left
        val rightE = nav.right
        val jumpE = nav.a
        if (backNow) { backToFiles(); return }
        if (pauseE && !input.touching) { save(); setState(State.TITLE); return }
        if ((nav.lb || nav.rb) && openWorlds() > 1) {
            mapWorld = (mapWorld + (if (nav.rb) 1 else openWorlds() - 1)) % openWorlds()
            mapSel = mapLevels().first.coerceAtMost(unlocked - 1)
            sfx(Sound.KICK)
        }
        if (leftE) mapSel = (mapSel - 1).coerceAtLeast(-1)
        if (rightE) mapSel = (mapSel + 1).coerceAtMost(unlocked - 1)
        if (leftE || rightE) { if (mapSel >= 0) mapWorld = mapSel / WORLD_SIZE; sfx(Sound.KICK) }
        if ((jumpE || num > 0) && stateT > 0.3f) { playSelected(); return }
        if (!tapped || stateT < 0.3f) return
        val x = input.tapX
        val y = input.tapY
        if (y < 24f) {
            for ((n, bx) in mapButtons()) if (x in bx..(bx + 54f)) {
                if (n == "FILES") { backToFiles() } else { mapWorld = nextWorld(); mapSel = mapLevels().first.coerceAtMost(unlocked - 1); sfx(Sound.KICK) }
                return
            }
            return
        }
        // The PLAY button on the info strip at the bottom.
        if (y > VIEW_H - 26f && x > viewW - 90f) { playSelected(); return }
        val spots = listOf(-1) + mapLevels().toList()
        for (i in spots) {
            if (i >= unlocked) continue
            val (sx, sy) = mapSpot(i)
            if (abs(x - sx) < 16f && abs(y - sy) < 16f) {
                if (mapSel == i) playSelected() else { mapSel = i; sfx(Sound.KICK) }
                return
            }
        }
    }

    private fun playSelected() {
        if (mapSel < 0) { enterHome(); return }
        sfx(Sound.COIN)
        val blocky = heroOut == Who.BLOCKY
        startLevel(mapSel, restoreHome = true)
        // The title card waits a moment anyway: let the map close in a circle on the team first.
        irisFromMap = true
        mapBlocky = blocky
    }

    private fun renderMap(gfx: Gfx) {
        val w2 = mapWorld == 1 || mapWorld == 3
        // Each world has its own colors: green, purple night, sandy orange, icy blue.
        val (sea, land, land2) = when (mapWorld) {
            0 -> Triple(0xFF4AA8E8, 0xFF6AC85A, 0xFF7FD86A)
            1 -> Triple(0xFF2A1E48, 0xFF4A3A6A, 0xFF5A4A7A)
            2 -> Triple(0xFF3A8AC8, 0xFFD8A85A, 0xFFE8BA6A)
            4 -> Triple(0xFF1A4A8A, 0xFF3AA8C8, 0xFF5AC8E0)
            // Spooky World: dark purple. Winter World: snowy white.
            5 -> Triple(0xFF120A20, 0xFF3A2A4A, 0xFF4A3A5A)
            6 -> Triple(0xFF3A5A8A, 0xFFE8F0FF, 0xFFFFFFFF)
            // Toy World: bright toy colors. Galaxy World: deep space and grey moon rock.
            7 -> Triple(0xFF6AC8FF, 0xFFF4C83A, 0xFFFF8A8A)
            8 -> Triple(0xFF060418, 0xFF8A8A9A, 0xFFB8B8C8)
            // Wonder World: a violet sea around bright flower meadows.
            Wonder.WORLD13 / WORLD_SIZE -> Triple(0xFF7A4AE8, 0xFF5AC86A, 0xFF8AE07A)
            // The Kingdom Tour: an evening-blue sea around warm, toasty lands.
            Kingdoms.WORLD14 / WORLD_SIZE -> Triple(0xFF3A4AA8, 0xFFE8B86A, 0xFFF4CC84)
            else -> Triple(0xFF1A2A4A, 0xFF8AB8D8, 0xFFA8D0E8)
        }
        gfx.gradient(0f, 0f, viewW, VIEW_H, mixColor(sea.toInt(), 0xFFFFFFFF.toInt(), 0.15f), mixColor(sea.toInt(), 0xFF000000.toInt(), 0.3f))
        // Land
        gfx.oval(-40f, 30f, viewW + 80f, 230f, land.toInt())
        gfx.oval(-20f, 44f, viewW + 40f, 204f, land2.toInt())
        if (w2 || mapWorld == 5 || mapWorld == 8) for (k in 0 until 20) gfx.rect((k * 71f) % viewW, (k * 37f) % 30f + 4f, 1.5f, 1.5f, 0xFFFFFFFF.toInt())
        // Snow falling on the Winter World map.
        if (mapWorld == 6) for (k in 0 until 40) gfx.oval((k * 61f + time * 8f) % viewW, (k * 43f + time * 25f) % VIEW_H, 2.5f, 2.5f, 0xDDFFFFFF.toInt())
        // Wonder World: a rainbow over the meadows, and Wonder Flowers growing between the rows of levels.
        if (mapWorld == Wonder.WORLD13 / WORLD_SIZE) {
            WonderArt.rainbowArc(gfx, viewW / 2, 210f, viewW * 0.42f, 5f, 110)
            val step = (viewW - 82f - 36f) / 6f
            for (c in 0 until 6) WonderArt.wonderFlower(gfx, 82f + (c + 0.5f) * step, if (c % 2 == 0) 106f else 164f, time + c, 0.7f)
        }
        // The Kingdom Tour: little skylines and giant food between the rows of levels.
        if (mapWorld == Kingdoms.WORLD14 / WORLD_SIZE) KingdomMap.draw(gfx, viewW, time)
        // The path between levels
        val levels = mapLevels().toList()
        var prev = if (mapWorld == 0) mapSpot(-1) else null
        for (i in levels) {
            val p = mapSpot(i)
            if (prev != null) {
                val n = 8
                for (k in 1 until n) {
                    val px = prev.first + (p.first - prev.first) * k / n
                    val py = prev.second + (p.second - prev.second) * k / n
                    gfx.oval(px - 2, py - 2, 4f, 4f, if (i < unlocked) 0xFFF4E8C0.toInt() else 0x66F4E8C0)
                }
            }
            prev = p
        }
        // Home
        val (hx, hy) = mapSpot(-1)
        Homes.drawHouse(ScaledGfx(gfx, 0.36f, hx - 14f, hy - 22f), houseType, 0f, 56f, time, housePaint, houseFloors)
        gfx.shadowText("HOME", hx, hy + 14, 7f, 0xFFFFF2C8.toInt(), 1)
        // Level spots
        for (i in levels) {
            val (sx, sy) = mapSpot(i)
            val open = i < unlocked
            val boss = Levels.all[i].isBossLevel
            val c = when {
                !open -> 0xFF6A6A7A.toInt()
                cleared[i] -> 0xFFFFD21F.toInt()
                boss -> 0xFFE53A1E.toInt()
                else -> 0xFFFFFFFF.toInt()
            }
            gfx.oval(sx - 12, sy - 12, 24f, 24f, 0xFF2A1A10.toInt())
            gfx.oval(sx - 10, sy - 10, 20f, 20f, c)
            gfx.text(if (open) levelLabel(i) else "?", sx, sy + 3.5f, 7f, if (open && !cleared[i] && !boss) 0xFF2A1A10.toInt() else 0xFF1A1A1A.toInt(), 1)
            if (cleared[i]) {
                gfx.rect(sx + 7, sy - 18, 1.5f, 10f, 0xFF3A3A3A.toInt())
                gfx.poly(floatArrayOf(sx + 8.5f, sx + 15, sx + 8.5f), floatArrayOf(sy - 18, sy - 15, sy - 12), 0xFF2EB84A.toInt())
            }
            if (boss && open) gfx.text("!", sx - 10, sy - 10, 8f, 0xFFFF4040.toInt(), 1)
            // A little gold star for every level whose 100 coins were all grabbed.
            if (coinStars[i]) gfx.shadowText("\u2605", sx - 10, sy + 16, 8f, 0xFFFFE14D.toInt(), 1)
        }
        // The team stands on the picked spot.
        val (px, py) = mapSpot(mapSel)
        if (mapSel < 0 || mapSel in levels) {
            val bob = abs(sin(time * 5)) * 3f
            val blockyOut = if (state == State.INTRO) mapBlocky else heroOut == Who.BLOCKY
            val hero = if (blockyOut) TeamArt.blocky(power, false) else TeamArt.rocco(power, 0)
            // With player 2, LUGO stands next to him.
            PowerArt.box(gfx, hero, if (p2Joined) px - 12 else px - 6, py - 34 - bob, 12f, 18f)
            if (p2Joined) PowerArt.box(gfx, LugoArt.lugo(power, 0), px + 1, py - 34 - abs(sin(time * 5 + 0.8f)) * 3f, 12f, 18f, flipX = true)
        }
        // Top bar
        gfx.rect(0f, 0f, viewW, 24f, 0xCC1A1008.toInt())
        gfx.shadowText("WORLD ${mapWorld + 1}", 8f, 16f, 10f, 0xFFFFD21F.toInt())
        gfx.sprite(com.roccoquest.game.Sprites.coin, 80f, 6f, w = 8f, h = 11f)
        gfx.shadowText("x$coins", 90f, 16f, 8f, white)
        gfx.shadowText("PLUSHIES $plushieCount/${Plushies.all.size}", 130f, 16f, 8f, 0xFFFF9AD0.toInt())
        for ((n, bx) in mapButtons()) {
            gfx.rect(bx, 3f, 54f, 18f, 0xFF2A1808.toInt())
            gfx.rect(bx + 1.5f, 4.5f, 51f, 15f, if (n == "TITLE") 0xFF8A1010.toInt() else 0xFF2E6BE6.toInt())
            gfx.text(n, bx + 27, 15.5f, 7f, white, 1)
        }
        // Info strip
        gfx.rect(0f, VIEW_H - 26f, viewW, 26f, 0xCC1A1008.toInt())
        val info = if (mapSel < 0) "YOUR ${houseType.label}: shop, sleep and your plushies" else
            "${levelLabel(mapSel)}  ${Levels.all[mapSel].name}" + (if (cleared[mapSel]) "  (beaten)" else "")
        gfx.shadowText(info, 8f, VIEW_H - 9f, 8f, white)
        gfx.rect(viewW - 86f, VIEW_H - 23f, 80f, 20f, 0xFF1E5A1E.toInt())
        gfx.rect(viewW - 84.5f, VIEW_H - 21.5f, 77f, 17f, 0xFF2EB84A.toInt())
        gfx.text(if (mapSel < 0) "GO HOME" else "PLAY!", viewW - 46f, VIEW_H - 9f, 9f, white, 1)
        gfx.shadowText("Tap a level, then tap it again (or PLAY!) to go", viewW / 2, 38f, 7f, 0xFFFFF2C8.toInt(), 1)
        if (toastT > 0) {
            gfx.rect(20f, VIEW_H - 48, viewW - 40, 18f, 0xDD101828.toInt())
            gfx.text(toast, viewW / 2, VIEW_H - 35, 8f, white, 1)
        }
    }

    // ======================================================================== Home sweet home

    /** Gives a plushie you don't have yet ([pref] if you're missing that one). Bosses' plushies only come from bosses. */
    fun givePlushie(pref: Plushie? = null): Plushie? {
        val missing = Plushies.all.filter { !hasPlushie(it) && (it == pref || !it.boss) }
        if (missing.isEmpty()) { coins += 5; return null }
        val p = if (pref != null && pref in missing) pref else missing.random()
        plushOwned[p.id] = true
        sfx(Sound.ONEUP)
        toast("NEW PLUSHIE: ${p.name}! ($plushieCount/${Plushies.all.size}) It's on your shelf at home.")
        sound.sayAs("A ${p.name.lowercase()} plushie!", Voice.HERO)
        return p
    }

    /** Where the house view starts, so it follows you around the room. */
    private fun homeCam(): Float {
        val w = if (inGarden) Garden.WIDTH else Homes.ROOM_W
        return if (viewW >= w) -(viewW - w) / 2 else (homeX - viewW / 2).coerceIn(0f, w - viewW)
    }

    fun enterHome() {
        homeFloor = 0
        onRoof = false
        inGarden = false
        decorating = false
        carrying = null
        homeShop = false
        monMenu = false
        plushBook = false
        homeCraft = false
        homeX = Homes.DOOR_X + 40f
        homeFacing = 1
        lugoHomeX = homeX + 26f
        lugoHomeFacing = 1
        mapSel = -1
        setState(State.HOME)
        sfx(Sound.PORTAL)
        sound.sayAs("Home sweet home!", Voice.HERO)
    }

    private fun leaveHome() {
        homeShop = false
        homeCraft = false
        monMenu = false
        plushBook = false
        particles.removeAll { it is FloatText }
        sfx(Sound.KICK)
        // Out the door: you're standing on the next level to play, ready to go.
        goToMap(unlocked - 1)
    }

    private var craftXAt = -1f
    private var craftXTime = -1f

    /**
     * Where the crafting table stands (2 PLAYERS only): at [Homes.CRAFT_X], or the next free spot to the right
     * if furniture or decorations stand there (a bookshelf at its usual spot would cover it).
     */
    internal fun craftX(): Float {
        if (craftXTime == time) return craftXAt
        val w = Homes.CRAFT_W
        val blocked = Homes.blocked(0, 0, hasBed(), true)
        fun free(x: Float) = blocked.none { x + w > it.start && x < it.endInclusive } &&
            Furniture.entries.none { f ->
                hasFurniture(f) && f != carrying && furnFloor(f) == 0 && Homes.layer(f) == 0 &&
                    x + w > furnX(f) && x < furnX(f) + Homes.width(f)
            } &&
            decor.none { it !== carryingDecor && it.floor == 0 && it.item.layer == 0 && x + w > it.x && x < it.x + it.item.w }
        var x = Homes.CRAFT_X
        while (x + w < Homes.STAIRS_X - 8f && !free(x)) x += 6f
        craftXAt = if (x + w < Homes.STAIRS_X - 8f) x else Homes.CRAFT_X
        craftXTime = time
        return craftXAt
    }

    /** What's in front of you in the house (standing at [x]), for the action button. */
    private fun homeTarget(x: Float = homeX): String? {
        val upstairs = houseFloors > homeFloor + 1 && x >= Homes.STAIRS_X + 2f
        fun near(f: Furniture) = hasFurniture(f) && furnFloor(f) == homeFloor && x in (furnX(f) - 8f)..(furnX(f) + Homes.width(f) + 8f)
        if (x < Homes.DOOR_X + 36f) return if (homeFloor == 0) (if (carrying != null) null else "EXIT") else "DOWNSTAIRS"
        if (hasElevator && !decorating && x >= Homes.STAIRS_X + 2f) return "ELEVATOR"
        if (upstairs) return "UPSTAIRS"
        if (!decorating && x >= Homes.STAIRS_X + 2f) return "ROOF"
        if (decorating) return if (carrying != null || carryingDecor != null) "PLACE" else if (furnitureAt(x) != null || decorAt(x) != null) "MOVE" else null
        if (homeFloor == 0) when {
            x in (Homes.SHOP_X - 4f)..(Homes.SHOP_X + 72f) -> return "SHOP"
            x in (Homes.MON_X - 12f)..(Homes.MON_X + 50f) -> return "POKEMON"
            hasBed() && x in (Homes.BED_X - 6f)..(Homes.BED_X + 62f) -> return "SLEEP"
        }
        return when {
            near(Furniture.CLAW_MACHINE) -> "PLAY"
            near(Furniture.ARCADE) -> "GAME"
            near(Furniture.TRAMPOLINE) -> "BOUNCE"
            near(Furniture.PIANO) -> "MUSIC"
            near(Furniture.BABY_MACHINE) -> "BABY"
            near(Furniture.TV) || near(Furniture.MOVIE_SCREEN) -> "MOVIES"
            near(Furniture.DRUM_SET) -> "DRUMS"
            near(Furniture.CANDY_MACHINE) -> "CANDY"
            // The crafting table (furniture put down in front of it comes first).
            twoPlayers && homeFloor == 0 && x in (craftX() - 6f)..(craftX() + 32f) -> "CRAFT"
            x in Homes.SHELF_X..(Homes.SHELF_X + 210f) && !near(Furniture.TV) -> "LOOK"
            else -> null
        }
    }

    /**
     * The plushie shelves on this floor: the newest plushies downstairs (the rest are in the PLUSHIE BOOK),
     * and the 36 before those in the playroom.
     */
    /** Draws furniture [f] at [x] in the room (and the plushies, if it's a plushie shelf). */
    fun drawFurnitureAt(gfx: Gfx, f: Furniture, x: Float, ox: Float = 0f) {
        Homes.drawFurniture(gfx, f, ox + x - Homes.spot(f), time)
        val j = f.plushShelf
        if (j < 0) return
        // These come after the plushies on the three floors' wall shelves.
        Plushies.all.filter(::hasPlushie).dropLast(Homes.SHELF_SLOTS * 3 + 12 * j).takeLast(12).forEachIndexed { k, p ->
            val (px, py) = Homes.plushShelfSpot(x, k)
            Plushies.draw(this, gfx, p, px + ox, py, 9f)
        }
    }

    fun drawShelvesWithPlushies(gfx: Gfx, ox: Float) {
        Homes.drawShelves(gfx, ox)
        val owned = Plushies.all.filter(::hasPlushie)
        val shown = owned.dropLast(Homes.SHELF_SLOTS * homeFloor).takeLast(Homes.SHELF_SLOTS)
        shown.forEachIndexed { k, p ->
            val (px, py) = Homes.shelfSpot(k)
            Plushies.draw(this, gfx, p, px + ox, py, 14f)
        }
    }

    // ---------------------------------------------------------------- The house in 3D

    /** JUMP this frame (BREAK in the 3D house). */
    private var jumpE3d = false

    /** Showing the house in 3D (walk around and build with blocks). */
    var home3d = false
        private set
    val house3d = House3D(this)

    fun enter3d() {
        if (decorating) toggleDecorate()
        home3d = true
        house3d.enter()
        TeamControls.mode3d = true
        sfx(Sound.PORTAL)
        toast("3D! Arrows walk and turn, PLACE and BREAK blocks. Tap 2D to go back.")
    }

    fun exit3d() {
        home3d = false
        TeamControls.mode3d = false
        homeX = (house3d.x * House3D.PX).coerceIn(Homes.DOOR_X + 40f, (if (inGarden) Garden.WIDTH else Homes.ROOM_W) - 30f)
        sfx(Sound.KICK)
    }

    internal fun slotLoad(name: String) = storage.load(key(name))
    internal fun slotSave(name: String, v: Int) = storage.save(key(name), v)
    internal fun toastFrom3D(s: String) = toast(s)
    internal fun inputForDraw() = input

    // ---------------------------------------------------------------- Decorating: move furniture anywhere

    /** Moving furniture around (the DECORATE button at home). */
    var decorating = false
        private set
    /** CONSTRUCTION ROCCO: placing blocks on the walls (the BUILD button at home). */
    var building = false
        private set
    var buildBlock = BuildBlock.BRICK
    /** The blocks built on each floor: cell (row * COLS + column) to block. */
    val blocks = Array(Homes.MAX_FLOORS) { HashMap<Int, BuildBlock>() }

    /** Decorations put down around the house and backyard (you can have lots of each). */
    val decor = ArrayList<Placed>()
    /** The decoration you're carrying while decorating. */
    var carryingDecor: Placed? = null
        private set

    /** The piece of furniture you're carrying while decorating. */
    var carrying: Furniture? = null
        private set
    /** Where each piece of furniture is: 0 for its usual spot, else (x + 1) + floor * 10000. */
    private val furnPos = IntArray(Furniture.entries.size)

    fun furnX(f: Furniture): Float = if (furnPos[f.ordinal] == 0) Homes.spot(f) else ((furnPos[f.ordinal] - 1) % 10000).toFloat()
    fun furnFloor(f: Furniture): Int = if (furnPos[f.ordinal] == 0) f.floor else (furnPos[f.ordinal] - 1) / 10000

    /** The piece of furniture you're standing in front of on this floor (if any). */
    private fun furnitureAt(x: Float): Furniture? = Furniture.entries
        .filter { hasFurniture(it) && Homes.movable(it) && furnFloor(it) == homeFloor && x in furnX(it)..(furnX(it) + Homes.width(it)) }
        .minByOrNull { Homes.layer(it) }

    /** True if [f] has room at [x] on [floor]: not on the stairs, doors, shop or bed, and not on other furniture. */
    fun fits(f: Furniture, x: Float, floor: Int): Boolean {
        val w = Homes.width(f)
        val layer = Homes.layer(f)
        if (x < 0f || x + w > Homes.ROOM_W) return false
        if (Homes.blocked(floor, layer, hasBed(), true).any { x + w > it.start && x < it.endInclusive }) return false
        return Furniture.entries.none { g ->
            g != f && hasFurniture(g) && Homes.movable(g) && furnFloor(g) == floor && Homes.layer(g) == layer &&
                x + w - 2f > furnX(g) && x + 2f < furnX(g) + Homes.width(g)
        }
    }

    fun toggleDecorate() {
        decorating = !decorating
        carrying = null
        carryingDecor = null
        sfx(Sound.KICK)
        toast(if (decorating) "DECORATE: walk to furniture and tap MOVE, then walk somewhere and tap PLACE!" else "All done decorating!")
    }

    private fun pickUp() {
        val f = furnitureAt(homeX) ?: return pickUpDecor()
        carrying = f
        sfx(Sound.KICK)
        toast("Carrying the ${f.label}. Walk anywhere (even up the stairs) and tap PLACE.")
    }

    /** Puts what you're carrying down right where you're standing, if there's room. */
    fun placeCarried(at: Float = homeX) {
        if (carryingDecor != null) { placeDecor(at); return }
        val f = carrying ?: return
        val x = (at - Homes.width(f) / 2).coerceAtLeast(0f).toInt().toFloat()
        if (!fits(f, x, homeFloor)) { sfx(Sound.BUMP); toast("No room for the ${f.label} here! Try another spot."); return }
        furnPos[f.ordinal] = (x.toInt() + 1) + homeFloor * 10000
        carrying = null
        sfx(Sound.POWERUP)
        toast("${f.label} placed!")
        save()
    }

    internal fun pickUpForTest(f: Furniture) { carrying = f }

    // ---------------------------------------------------------------- Construction Rocco (the BUILD button)

    fun toggleBuild() {
        building = !building
        if (building && decorating) toggleDecorate()
        sfx(Sound.KICK)
        if (building) {
            sound.sayAs("Let's-a build!", Voice.HERO)
            toast("CONSTRUCTION ROCCO! Tap the wall to build!")
        } else toast("All done building!")
    }

    private fun paletteX(i: Int) = viewW / 2 - BuildBlock.entries.size * 26f / 2 + i * 26f

    fun canAfford(b: BuildBlock) = coins >= b.coins && (b.ore == null || inventory[b.ore.ordinal] >= 1)

    /** Puts a [buildBlock] in [cell] on this floor (it costs one material, or a few coins). */
    fun placeBlock(cell: Int): Boolean {
        val here = blocks[homeFloor]
        if (cell < 0 || here.containsKey(cell)) return false
        if (here.size >= Build.MAX) { toast("That's a lot of blocks! Take some down first."); return false }
        val b = buildBlock
        if (!canAfford(b)) { needToast(listOfNotNull(b.ore?.let { it to 1 }), b.coins); return false }
        b.ore?.let { inventory[it.ordinal] -= 1 }
        coins -= b.coins
        here[cell] = b
        sfx(Sound.BUMP)
        return true
    }

    /** Takes a block back down (you get its material back). */
    fun removeBlock(cell: Int): Boolean {
        val b = blocks[homeFloor].remove(cell) ?: return false
        b.ore?.let { inventory[it.ordinal] += 1 }
        coins += b.coins
        sfx(Sound.BREAK)
        return true
    }

    /** The cell in front of Rocco, on top of whatever is already built there. */
    private fun frontCell(): Int {
        val col = ((homeX + homeFacing * 14f) / Build.CELL).toInt().coerceIn(0, Build.COLS - 1)
        val row = (0 until Build.ROWS).firstOrNull { !blocks[homeFloor].containsKey(it * Build.COLS + col) } ?: return -1
        return row * Build.COLS + col
    }

    private fun updateBuild(dt: Float, tapped: Boolean, actionE: Boolean) {
        // (B is the ACTION button on a controller, so it builds too: PAUSE or DONE stops building.)
        if (nav.up || nav.down) {
            val i = (buildBlock.ordinal + (if (nav.down) 1 else BuildBlock.entries.size - 1)) % BuildBlock.entries.size
            buildBlock = BuildBlock.entries[i]; sfx(Sound.KICK)
        }
        val speed = 110f
        if (input.left) { homeX -= speed * dt; homeFacing = -1; homeAnim += dt }
        if (input.right) { homeX += speed * dt; homeFacing = 1; homeAnim += dt }
        homeX = homeX.coerceIn(Homes.DOOR_X + 4f, Homes.ROOM_W - 20f)
        // (Player 2's A doesn't build: it's player 1's hammer.)
        if (actionE || nav.a1) { if (placeBlock(frontCell())) save(); return }
        if (!tapped || stateT < 0.2f || input.tapX < 0f) return
        val x = input.tapX
        val y = input.tapY
        // The block picker along the bottom.
        if (y in 24f..56f && x in paletteX(0)..(paletteX(BuildBlock.entries.size))) {
            BuildBlock.entries.forEachIndexed { i, b -> if (x in paletteX(i)..(paletteX(i) + 24f)) { buildBlock = b; sfx(Sound.KICK); toast("${b.label} blocks"); return } }
        }
        val cell = Build.cellAt(x + homeCam(), y)
        if (cell < 0) return
        if (removeBlock(cell) || placeBlock(cell)) save()
    }

    private fun drawBlocks(gfx: Gfx, ox: Float) {
        for ((cell, b) in blocks[homeFloor]) {
            val x = Build.cellX(cell % Build.COLS) + ox
            if (x < -16f || x > viewW) continue
            Build.draw(gfx, b, x, Build.cellY(cell / Build.COLS), time)
        }
        if (!building) return
        // Building: a faint grid, and the block that ACTION would place.
        var gx = (-ox / Build.CELL).toInt() * Build.CELL + ox
        while (gx < viewW) { gfx.rect(gx, Build.cellY(Build.ROWS - 1), 0.6f, Build.ROWS * Build.CELL, 0x22000000); gx += Build.CELL }
        for (r in 0..Build.ROWS) gfx.rect(0f, Build.cellY(r - 1), viewW, 0.6f, 0x22000000)
        val fc = frontCell()
        if (fc >= 0) {
            val fx = Build.cellX(fc % Build.COLS) + ox
            val fy = Build.cellY(fc / Build.COLS)
            gfx.rect(fx, fy, 16f, 16f, 0x55FFFFFF)
            gfx.rect(fx, fy, 16f, 1.5f, 0xFFFFE14D.toInt()); gfx.rect(fx, fy + 14.5f, 16f, 1.5f, 0xFFFFE14D.toInt())
            gfx.rect(fx, fy, 1.5f, 16f, 0xFFFFE14D.toInt()); gfx.rect(fx + 14.5f, fy, 1.5f, 16f, 0xFFFFE14D.toInt())
        }
    }

    private fun renderBuildPalette(gfx: Gfx) {
        val w = BuildBlock.entries.size * 26f + 8f
        // The block picker sits at the top, under the buttons (out of Rocco's way).
        gfx.rect(viewW / 2 - w / 2, 24f, w, 34f, 0xCC1A1008.toInt())
        BuildBlock.entries.forEachIndexed { i, b ->
            val x = paletteX(i)
            if (b == buildBlock) gfx.rect(x - 1, 26f, 26f, 22f, 0xFFFFD21F.toInt())
            Build.draw(gfx, b, x + 4, 28f, time)
            gfx.text(if (b.ore != null) "1 ${b.ore.label.take(5)}" else "${b.coins}c", x + 12, 55f, 4.5f, if (canAfford(b)) white else 0xFFFF8A8A.toInt(), 1)
        }
        gfx.shadowText("Tap the wall to build, tap a block to take it back. ACTION builds in front of you!", viewW / 2, 66f, 6f, 0xFFFFE14D.toInt(), 1)
    }

    // ---------------------------------------------------------------- Decorations (DECOR and YARD shop tabs)

    /** Where you are: a floor of the house, or the backyard. */
    private fun hereFloor() = if (inGarden) Decor.YARD else if (onRoof) Decor.ROOF else homeFloor

    private fun decorAt(x: Float): Placed? = decor
        .filter { it !== carryingDecor && it.floor == hereFloor() && x in it.x..(it.x + it.item.w) }
        .minByOrNull { it.item.layer }

    /** True if [d] has room at [x] on [floor] (in the yard: past the garden; inside: not on doors, stairs or furniture). */
    fun decorFits(d: DecorItem, x: Float, floor: Int, ignore: Placed? = null): Boolean {
        if (floor == Decor.YARD) {
            if (x < Pumpkins.TABLE_X + Pumpkins.TABLE_W + 4f || x + d.w > Garden.WIDTH - 10f) return false
        } else if (floor == Decor.ROOF) {
            if (x < Roof.DECOR_MIN_X || x + d.w > Roof.DECOR_MAX_X) return false
        } else {
            if (x < 0f || x + d.w > Homes.ROOM_W) return false
            if (Homes.blocked(floor, d.layer, hasBed(), true).any { x + d.w > it.start && x < it.endInclusive }) return false
            if (Furniture.entries.any { g -> hasFurniture(g) && Homes.movable(g) && furnFloor(g) == floor && Homes.layer(g) == d.layer && x + d.w - 2f > furnX(g) && x + 2f < furnX(g) + Homes.width(g) }) return false
        }
        return decor.none { o -> o !== ignore && o.floor == floor && o.item.layer == d.layer && x + d.w - 2f > o.x && x + 2f < o.x + o.item.w }
    }

    /** The nearest free spot to [near] (or null if this floor is full). */
    private fun freeSpot(d: DecorItem, floor: Int, near: Float): Float? {
        for (step in 0 until 200) for (sgn in intArrayOf(1, -1)) {
            val x = (near - d.w / 2 + sgn * step * 10f)
            if (decorFits(d, x, floor)) return x
        }
        return null
    }

    fun buyDecor(d: DecorItem) {
        if (coins < d.coins) { needToast(emptyList(), d.coins); return }
        if (decor.size >= Decor.MAX) { sfx(Sound.BUMP); toast("That's a LOT of decorations! Move some around instead."); return }
        val floor = if (d.yard) (if (onRoof) Decor.ROOF else Decor.YARD) else if (inGarden || onRoof) houseFloors - 1 else homeFloor
        val near = if (floor == hereFloor()) homeX else if (floor == Decor.YARD) Garden.YARD_X + 60f else 300f
        val x = freeSpot(d, floor, near)
        if (x == null) { sfx(Sound.BUMP); toast("No room for the ${d.label} ${when (floor) { Decor.YARD -> "in the backyard"; Decor.ROOF -> "on the roof"; else -> "on this floor" }}!"); return }
        coins -= d.coins
        decor += Placed(d, x, floor)
        sfx(Sound.POWERUP)
        toast(when {
            floor == Decor.YARD && !inGarden -> "New ${d.label}! It's out in the BACKYARD (GARDEN button, then walk right)."
            floor == Decor.YARD -> "New ${d.label} in the backyard!"
            floor == Decor.ROOF -> "New ${d.label} up on the roof!"
            else -> "New ${d.label}! Use DECORATE to move it anywhere."
        })
        save()
    }

    private fun pickUpDecor() {
        val d = decorAt(homeX) ?: return
        carryingDecor = d
        sfx(Sound.KICK)
        toast("Carrying the ${d.item.label}. Walk anywhere and tap PLACE.")
    }

    private fun placeDecor(at: Float) {
        val d = carryingDecor ?: return
        if (d.item.yard != Decor.outside(hereFloor())) {
            sfx(Sound.BUMP); toast(if (d.item.yard) "The ${d.item.label} goes outside (backyard or roof)!" else "The ${d.item.label} goes inside the house!"); return
        }
        val x = (at - d.item.w / 2).toInt().toFloat()
        if (!decorFits(d.item, x, hereFloor(), d)) { sfx(Sound.BUMP); toast("No room for the ${d.item.label} here! Try another spot."); return }
        d.x = x
        d.floor = hereFloor()
        carryingDecor = null
        sfx(Sound.POWERUP)
        toast("${d.item.label} placed!")
        save()
    }

    /** Draws the decorations on [floor] (flat ones first), and the one you're carrying. */
    private fun drawDecor(gfx: Gfx, ox: Float, floor: Int) {
        for (layerPass in intArrayOf(2, 1, 0)) for (d in decor) {
            if (d.floor != floor || d.item.layer != layerPass || d === carryingDecor) continue
            if (d.x + d.item.w + ox < -60f || d.x + ox > viewW + 60f) continue
            Decor.draw(gfx, d.item, d.x + ox, Homes.FLOOR_Y, time)
        }
        carryingDecor?.let { d ->
            val fx = homeX - d.item.w / 2
            Decor.draw(gfx, d.item, fx + ox, Homes.FLOOR_Y, time)
            val ok = d.item.yard == Decor.outside(floor) && decorFits(d.item, fx.toInt().toFloat(), floor, d)
            gfx.rect(fx + ox, Homes.FLOOR_Y - 4f, d.item.w, 4f, if (ok) 0xCC3CE070.toInt() else 0xCCFF4A4A.toInt())
        }
    }

    /** Fun things to do with backyard decorations. */
    private fun yardTarget(x: Float, floor: Int = Decor.YARD): String? {
        val d = decor.firstOrNull { it.floor == floor && x in (it.x - 6f)..(it.x + it.item.w + 6f) } ?: return null
        return when (d.item) {
            DecorItem.KIDDIE_POOL, DecorItem.ROUND_POOL, DecorItem.BIG_POOL, DecorItem.SLIDE_POOL, DecorItem.LAZY_RIVER, DecorItem.POND -> "SWIM"
            DecorItem.HOT_SPRING -> "RELAX"
            DecorItem.BIG_TRAMPOLINE, DecorItem.BOUNCY_HOUSE -> "BOUNCE"
            DecorItem.SWING_SET -> "SWING"
            DecorItem.SLIDE_TOWER -> "SLIDE"
            DecorItem.BBQ -> "COOK"
            else -> null
        }
    }

    private fun yardAction(what: String) {
        when (what) {
            "SWIM" -> { sfx(Sound.SPLASH); homeHopT = 0.6f; toast("SPLASH! ${mon.label} jumps in too!") }
            "RELAX" -> { sfx(Sound.ONEUP); toast("Ahhh... nice and warm. (+1 Pokemon play energy)"); monEnergy = minOf(5, monEnergy + 1) }
            "BOUNCE", "SLIDE", "SWING" -> if (homeHopT <= 0f) { homeHopT = 0.8f; sfx(Sound.JUMP); sound.sayAs(if (what == "SLIDE") "Wheee!" else "Boing!", Voice.HERO) }
            "COOK" -> { sfx(Sound.COIN); sound.sayAs("Burgers for everyone!", Voice.HERO); toast("Yum! ${mon.label} loves the BBQ.") }
        }
    }

    private fun homeAction(what: String?) {
        when (what) {
            "EXIT" -> leaveHome()
            "SHOP" -> { homeShop = true; sfx(Sound.KICK) }
            "CRAFT" -> { homeCraft = true; craftCursor = 0; pendingPick = null; sfx(Sound.BUMP) }
            "SLEEP" -> sleepAtHome()
            "LOOK" -> { plushBook = true; sfx(Sound.KICK) }
            "PLAY" -> playClaw()
            "BUILD STAIRS" -> openFloorShop()
            "ROOF" -> enterRoof()
            "UPSTAIRS" -> changeFloor(homeFloor + 1)
            "ELEVATOR" -> { elevatorMenu = true; sfx(Sound.COIN); sound.say("Ding!") }
            "DOWNSTAIRS" -> changeFloor(homeFloor - 1)
            "GAME" -> startPark()
            "BOUNCE" -> if (homeHopT <= 0f) { homeHopT = 0.8f; sfx(Sound.JUMP) }
            "MUSIC" -> { sfx(Sound.ONEUP); sound.say("Do re mi fa so la ti do!") }
            "BABY" -> babyMachine()
            "MOVIES" -> { theater = true; theaterPage = 0; shopCursor = 0; sfx(Sound.KICK); sound.sayAs("Movie time!", Voice.HERO) }
            "DRUMS" -> { sfx(Sound.STOMP); sound.say("Boom boom bap! Boom boom bap!") }
            "CANDY" -> { sfx(Sound.COIN); sound.sayAs("Yummy candy!", Voice.HERO); toast("A gumball! Yum!") }
            "MOVE" -> pickUp()
            "PLACE" -> placeCarried()
            "POKEMON" -> { monMenu = true; monSwitch = false; monCursor = 0; sfx(Sound.KICK); sound.sayAs(mon.label, Voice.MON) }
        }
    }

    // ---------------------------------------------------------------- Pokemon Park: BERRY CATCH

    /** Something falling in the park: 0 a berry, 1 a golden berry, 2 a rock. */
    private class Drop(var x: Float, var y: Float, val kind: Int, val vy: Float)

    private val drops = ArrayList<Drop>()
    var parkTime = 0f
        private set
    var parkBerries = 0
        private set
    var parkLives = 3
        private set
    private var parkX = 0f
    private var parkY = 0f
    private var parkVy = 0f
    private var parkSpawn = 0f
    private var parkFacing = 1
    var parkDone = false
        private set
    private var parkResult = ""
    /** True while the Pokemon still has energy, so this game earns XP and coins. */
    private var parkRewards = true
    private val PARK_GROUND = 190f
    private val PARK_LENGTH = 40f

    /** Off to the Pokemon Park for a game of BERRY CATCH. */
    fun startPark() {
        monMenu = false
        drops.clear()
        particles.clear()
        parkTime = PARK_LENGTH
        parkBerries = 0
        parkLives = 3
        parkX = viewW / 2
        parkY = 0f
        parkVy = 0f
        parkSpawn = 0.8f
        parkDone = false
        parkRewards = monEnergy > 0
        if (parkRewards) monEnergy--
        setState(State.PARK)
        sfx(Sound.PORTAL)
        sound.sayAs("${mon.label}! Let's catch berries!", Voice.HERO)
        toast(if (parkRewards) "Catch the berries! Gold ones are worth 5. Dodge the rocks!" else "${mon.label} is sleepy: this game is just for fun (no prizes).")
    }

    private fun updatePark(dt: Float, tapped: Boolean, jumpE: Boolean, close: Boolean) {
        if (parkDone) {
            if ((tapped || jumpE || close || nav.a || nav.b) && stateT > 1f) { setState(State.HOME); sfx(Sound.KICK) }
            return
        }
        if (close) { finishPark(); return }
        // Run left and right, jump to reach the high berries.
        val speed = 150f + if (mon.base == Mon.SPARKY || mon.base == Mon.EMBER) 20f else 0f
        if (input.left) { parkX -= speed * dt; parkFacing = -1 }
        if (input.right) { parkX += speed * dt; parkFacing = 1 }
        parkX = parkX.coerceIn(16f, viewW - 16f)
        if (jumpE && parkY >= 0f) { parkVy = -300f; sfx(Sound.JUMP) }
        parkVy += 800f * dt
        parkY = minOf(0f, parkY + parkVy * dt)
        if (parkY >= 0f) parkVy = 0f
        // Things fall faster and more often as time runs out.
        val k = 1f - parkTime / PARK_LENGTH
        parkSpawn -= dt
        if (parkSpawn <= 0f) {
            parkSpawn = 0.75f - 0.4f * k
            val roll = Random.nextFloat()
            val kind = when { roll < 0.14f -> 1; roll < 0.14f + 0.12f + 0.15f * k && parkTime < PARK_LENGTH - 4f -> 2; else -> 0 }
            drops += Drop(20f + Random.nextFloat() * (viewW - 40f), 20f, kind, (if (kind == 1) 95f else 70f) + 70f * k + Random.nextFloat() * 30f)
        }
        val my = PARK_GROUND - 14f + parkY
        val it = drops.iterator()
        while (it.hasNext()) {
            val d = it.next()
            d.y += d.vy * dt
            if (abs(d.x - parkX) < 17f && abs(d.y - my) < 17f) {
                it.remove()
                when (d.kind) {
                    0 -> { parkBerries++; sfx(Sound.COIN); particles += FloatText(d.x, d.y - 10, "+1", 0xFFFF6A9A.toInt()) }
                    1 -> { parkBerries += 5; sfx(Sound.ONEUP); particles += FloatText(d.x, d.y - 10, "+5!", 0xFFFFD21F.toInt()) }
                    else -> {
                        parkLives--
                        shake = 0.3f
                        sfx(Sound.BUMP)
                        particles += FloatText(d.x, d.y - 10, "OUCH!", 0xFFFF4A4A.toInt())
                        if (parkLives <= 0) { finishPark(); return }
                    }
                }
            } else if (d.y > PARK_GROUND + 10f) it.remove()
        }
        if (shake > 0) shake -= dt
        parkTime -= dt
        if (parkTime <= 0f) finishPark()
    }

    /** Game over: count the berries and hand out the prizes. */
    private fun finishPark() {
        parkDone = true
        stateT = 0f
        drops.clear()
        val xp = minOf(20, parkBerries / 2)
        val prize = minOf(40, parkBerries / 2)
        parkResult = if (!parkRewards) "Just for fun! (Play a level so ${mon.label} has energy again.)" else "+$xp XP for ${mon.label}   +$prize coins"
        if (parkRewards) {
            coins += prize
            gainXp(xp)
            if (parkBerries >= 40) giveNewStickers(1).firstOrNull()?.let { parkResult += "   + a ${Stickers.all[it].name} sticker!" }
            save()
        }
        sfx(Sound.CLEAR)
        sound.sayAs("${parkBerries} berries! Yummy!", Voice.MON)
    }

    private fun renderPark(gfx: Gfx) {
        val sx = if (shake > 0) sin(time * 80) * 3f else 0f
        // Sky, sun, hills and trees
        gfx.gradient(0f, 0f, viewW, VIEW_H, 0xFF4AA4F0.toInt(), 0xFFD0F0FF.toInt())
        gfx.oval(viewW - 70, 30f, 34f, 34f, 0xFFFFE87A.toInt())
        for (i in 0 until 3) {
            val cx = ((time * 8 + i * 160f) % (viewW + 80f)) - 40f
            gfx.oval(cx, 40f + i * 18f, 46f, 14f, 0xEEFFFFFF.toInt())
        }
        gfx.oval(-60f, PARK_GROUND - 50f, viewW * 0.7f, 120f, 0xFF6ACB5A.toInt())
        gfx.oval(viewW * 0.4f, PARK_GROUND - 40f, viewW * 0.8f, 110f, 0xFF5AB84A.toInt())
        for (tx in listOf(26f, viewW - 40f)) {
            gfx.rect(tx + 8, PARK_GROUND - 50f, 10f, 50f, 0xFF7A4A20.toInt())
            gfx.oval(tx - 10, PARK_GROUND - 92f, 46f, 50f, 0xFF2E9A3A.toInt())
            for (b in 0 until 4) gfx.oval(tx - 2 + b * 9f, PARK_GROUND - 78f + (b % 2) * 12f, 6f, 6f, 0xFFE84A6A.toInt())
        }
        gfx.rect(0f, PARK_GROUND, viewW, VIEW_H - PARK_GROUND, 0xFF4AA83A.toInt())
        for (i in 0 until (viewW / 16).toInt() + 1) gfx.rect(i * 16f + 4, PARK_GROUND + 2, 2f, 5f, 0xFF3A8A2A.toInt())
        // Falling things
        for (d in drops) {
            val x = d.x + sx
            when (d.kind) {
                0 -> {
                    gfx.oval(x - 6, d.y - 6, 12f, 12f, 0xFFE84A6A.toInt())
                    gfx.oval(x - 3, d.y - 4, 4f, 3f, 0x99FFFFFF.toInt())
                    gfx.oval(x - 1, d.y - 10, 6f, 4f, 0xFF3CB84A.toInt())
                }
                1 -> {
                    gfx.oval(x - 8, d.y - 8, 16f, 16f, argb(90, 0xFFF27A))
                    gfx.oval(x - 6, d.y - 6, 12f, 12f, 0xFFFFD21F.toInt())
                    gfx.oval(x - 3, d.y - 4, 4f, 3f, 0xCCFFFFFF.toInt())
                    gfx.oval(x - 1, d.y - 10, 6f, 4f, 0xFF3CB84A.toInt())
                }
                else -> {
                    gfx.oval(x - 8, d.y - 7, 16f, 14f, 0xFF6A6A72.toInt())
                    gfx.oval(x - 5, d.y - 5, 6f, 4f, 0xFF8A8A92.toInt())
                }
            }
        }
        TeamArt.mon(ScaledGfx(gfx, 1.4f, parkX + sx, PARK_GROUND + parkY), mon, 0f, 0f, time, parkFacing, false, input.left || input.right)
        for (p in particles) p.draw(gfx, 0f)
        // Top bar
        gfx.rect(0f, 0f, viewW, 24f, 0xCC10301A.toInt())
        gfx.shadowText("POKEMON PARK: BERRY CATCH", 8f, 15f, 8f, 0xFFFFD21F.toInt())
        gfx.shadowText("BERRIES $parkBerries", viewW / 2 + 10, 15f, 8f, 0xFFFF9AC8.toInt())
        gfx.shadowText("TIME ${maxOf(0, kotlin.math.ceil(parkTime).toInt())}", viewW - 120f, 15f, 8f, white)
        for (i in 0 until 3) TeamArt.heart(gfx, viewW - 56f + i * 12f, 6f, 10f, if (i < parkLives) 0xFFE52521.toInt() else 0x66000000)
        if (parkDone) {
            gfx.rect(viewW / 2 - 150, 60f, 300f, 100f, 0xEE10301A.toInt())
            gfx.shadowText("${mon.label} caught $parkBerries berries!", viewW / 2, 90f, 12f, 0xFFFFD21F.toInt(), 1)
            gfx.text(parkResult, viewW / 2, 115f, 7f, white, 1)
            gfx.text("Tap to go home", viewW / 2, 145f, 7f, 0xFFB8E8B8.toInt(), 1)
        } else {
            TeamControls.layout(viewW)
            TeamControls.drawHome(gfx, input, "JUMP", time)
            if (stateT < 3f && toastT > 0) gfx.shadowText(toast, viewW / 2, 40f, 7f, white, 1)
        }
    }

    /** Up or down the stairs: you come out at the other end of the new floor. */
    fun changeFloor(f: Int) {
        if (f !in 0 until houseFloors) return
        val up = f > homeFloor
        homeFloor = f
        homeX = if (up) Homes.DOOR_X + 42f else Homes.STAIRS_X - 12f
        homeFacing = if (up) 1 else -1
        sfx(Sound.KICK)
        toast(if (f == 0) "Back downstairs." else "FLOOR ${f + 1}: " + FLOOR_NAMES.getOrElse(f) { "way up high!" } +
            if (f == houseFloors - 1) " (The ladder on the right goes up to the ROOF.)" else "")
    }

    /** The BABY MACHINE: ZAP! Everyone is a baby (zap again to grow back up). */
    fun babyMachine() {
        babyMode = !babyMode
        babyZapT = 1.2f
        sfx(Sound.ZAP)
        if (babyMode) {
            sound.sayAs("Goo goo ga ga!", Voice.HERO)
            toast("ZAP! Everybody is a BABY! (Use the machine again to grow back up.)")
        } else {
            sound.sayAs("We're big again!", Voice.HERO)
            toast("ZAP! Back to normal size.")
        }
        save()
    }

    /** How many levels you've beaten (furniture unlocks as this goes up). */
    fun clearedCount() = cleared.count { it }

    /** Opens the priced upgrade card; building always requires an explicit purchase. */
    fun openFloorShop() {
        homeShop = true
        shopTab = 3
        shopPage = 0
        shopCursor = HOUSES_PER_PAGE
        toast("Build an upstairs room + stairs for your ${houseType.label}.")
    }

    /** Adding a floor to the house: a playroom first, then a top floor. */
    fun floorCost(): Pair<List<Pair<Ore, Int>>, Int> =
        when (houseFloors) {
            1 -> listOf(Ore.STONE to 12, Ore.IRON to 4) to 150
            2 -> listOf(Ore.STONE to 20, Ore.GOLD to 5) to 300
            3 -> listOf(Ore.STONE to 20, Ore.DIAMOND to 2) to 500
            // Skyscraper floors: each one a bit more.
            else -> listOf(Ore.STONE to 25, Ore.GOLD to houseFloors, Ore.DIAMOND to houseFloors / 2) to 500 + (houseFloors - 3) * 200
        }

    private val FLOOR_NAMES = listOf("downstairs", "the playroom!", "the big room!", "the sky room!", "the cloud room!",
        "the bird's nest!", "the airplane level!", "the rainbow room!", "the star room!", "the very top floor!")

    fun buyFloor() {
        if (houseFloors >= Homes.MAX_FLOORS) { toast("Your house is as tall as it can be!"); return }
        val (costs, c) = floorCost()
        if (!has(costs, c)) { needToast(costs, c); return }
        for ((o, n) in costs) inventory[o.ordinal] -= n
        coins -= c
        houseFloors++
        sfx(Sound.POWERUP)
        toast("FLOOR $houseFloors built! Take the stairs (on the right) up to decorate it." + if (houseFloors == Homes.MAX_FLOORS) " Your house is a SKYSCRAPER!" else "")
        save()
    }

    private val ELEVATOR_ORES = listOf(Ore.IRON to 6, Ore.GOLD to 2)
    private val ELEVATOR_COST = 400

    fun buyElevator() {
        if (hasElevator) { toast("You already have an elevator. Ding!"); return }
        if (!has(ELEVATOR_ORES, ELEVATOR_COST)) { needToast(ELEVATOR_ORES, ELEVATOR_COST); return }
        for ((o, n) in ELEVATOR_ORES) inventory[o.ordinal] -= n
        coins -= ELEVATOR_COST
        hasElevator = true
        sfx(Sound.POWERUP)
        toast("ELEVATOR! Walk to the right end of any floor and ride it anywhere (even the backyard).")
        save()
    }

    /** The elevator's buttons: every floor, the backyard, and BUILD if the house can get taller. */
    private fun elevatorStops(): List<Pair<String, () -> Unit>> =
        (0 until houseFloors).map { f -> "${f + 1}F" to { elevatorMenu = false; if (f != homeFloor) { changeFloor(f); homeX = Homes.STAIRS_X - 12f; homeFacing = -1 } } } +
            listOf("ROOF" to { elevatorMenu = false; enterRoof() }, "YARD" to { elevatorMenu = false; enterGarden() }) +
            (if (houseFloors < Homes.MAX_FLOORS) listOf("BUILD" to { elevatorMenu = false; openFloorShop() }) else emptyList())

    /** The elevator buttons go in rows of up to 7. */
    private fun elevatorButtonX(i: Int, n: Int): Float { val per = minOf(n, 7); return viewW / 2 - per * 48f / 2 + (i % 7) * 48f + 4f }
    private fun elevatorButtonY(i: Int) = 92f + (i / 7) * 40f

    private fun updateElevator(tapped: Boolean) {
        val stops = elevatorStops()
        if (nav.left) shopCursor = (shopCursor + stops.size - 1) % stops.size
        if (nav.right) shopCursor = (shopCursor + 1) % stops.size
        if (nav.down && shopCursor + 7 < stops.size) shopCursor += 7
        if (nav.up && shopCursor >= 7) shopCursor -= 7
        if (nav.a) { stops.getOrNull(shopCursor)?.second?.invoke(); sfx(Sound.COIN); return }
        if (nav.b) { elevatorMenu = false; return }
        if (!tapped || input.tapX < 0f) return
        for (i in stops.indices) {
            val bx = elevatorButtonX(i, stops.size)
            val by = elevatorButtonY(i)
            if (input.tapX in bx..(bx + 40f) && input.tapY in by..(by + 34f)) { stops[i].second(); sfx(Sound.COIN); return }
        }
        elevatorMenu = false
    }

    private fun renderElevator(gfx: Gfx) {
        val stops = elevatorStops()
        val w = minOf(stops.size, 7) * 48f + 16f
        val h = 74f + (stops.size - 1) / 7 * 40f
        gfx.rect(viewW / 2 - w / 2, 62f, w, h, 0xEE2A2A34.toInt())
        gfx.rect(viewW / 2 - w / 2 + 2, 64f, w - 4, h - 4, 0xFF4A4A58.toInt())
        gfx.shadowText("ELEVATOR: WHERE TO?", viewW / 2, 80f, 9f, 0xFFFFD21F.toInt(), 1)
        stops.forEachIndexed { i, (label, _) ->
            val bx = elevatorButtonX(i, stops.size)
            val by = elevatorButtonY(i)
            val here = label == "${homeFloor + 1}F"
            gfx.oval(bx, by, 40f, 34f, if (here) 0xFFFFD21F.toInt() else 0xFFE8E8F0.toInt())
            gfx.text(label, bx + 20f, by + 21f, if (label.length > 3) 7f else 10f, 0xFF2A2A34.toInt(), 1)
            if (padConnected && shopCursor == i) padFrame(gfx, bx - 2, by - 2f, 44f, 38f)
        }
    }

    /** Sleeping in your bed at home saves the game. */
    fun sleepAtHome() {
        if (!hasBed()) return
        hearts = MAX_HEARTS
        save()
        storage.save(key("spotLevel"), 0)
        sfx(Sound.CLEAR)
        sound.say("Good night!")
        toast("Zzz... Good morning! Game saved in FILE ${slot + 1}.")
        savedFlash = 2f
    }

    fun buyFurniture(f: Furniture) {
        if (hasFurniture(f)) { toast("You already have the ${f.label}."); return }
        if (f.floor >= houseFloors) { sfx(Sound.BUMP); toast("The ${f.label} goes on FLOOR ${f.floor + 1}: build it first (HOUSES tab)."); return }
        if (clearedCount() < f.unlock) { sfx(Sound.BUMP); toast("LOCKED! Beat ${f.unlock} levels to unlock the ${f.label} (${clearedCount()} so far)."); return }
        if (!has(f.costs, f.coins)) { needToast(f.costs, f.coins); return }
        for ((o, n) in f.costs) inventory[o.ordinal] -= n
        coins -= f.coins
        furnitureBits = furnitureBits or (1L shl f.ordinal)
        sfx(Sound.POWERUP)
        toast(if (f == Furniture.CLAW_MACHINE) "CLAW MACHINE! Walk to it and press PLAY ($CLAW_COST coins a try)." else "New ${f.label}!")
        save()
    }

    fun buyBed(b: BedStyle) {
        if (ownsBed(b)) { bedStyle = b; toast("The ${b.label} is in your room now."); save(); return }
        if (coins < b.coins) { needToast(emptyList(), b.coins); return }
        coins -= b.coins
        bedsOwned = bedsOwned or (1 shl b.ordinal)
        bedStyle = b
        sfx(Sound.POWERUP)
        toast("A ${b.label}! Walk to it and press SLEEP to save.")
        save()
    }

    fun buyPlushie(p: Plushie) {
        if (hasPlushie(p)) { toast("You already have the ${p.name} plushie."); return }
        if (coins < p.price) { needToast(emptyList(), p.price); return }
        coins -= p.price
        plushOwned[p.id] = true
        sfx(Sound.ONEUP)
        toast("${p.name} plushie! ($plushieCount/${Plushies.all.size})")
        sound.sayAs("A ${p.name.lowercase()} plushie!", Voice.HERO)
        save()
    }

    fun ownsHouse(t: HouseType) = housesOwned and (1L shl t.ordinal) != 0L

    fun buyHouse(t: HouseType) {
        if (houseType == t) { toast("You already live in the ${t.label}!"); return }
        if (ownsHouse(t)) {
            houseType = t
            sfx(Sound.POWERUP)
            toast("You moved back into your ${t.label}!")
            save()
            return
        }
        if (!has(t.costs, t.coins)) { needToast(t.costs, t.coins); return }
        for ((o, n) in t.costs) inventory[o.ordinal] -= n
        coins -= t.coins
        houseType = t
        housesOwned = housesOwned or (1L shl t.ordinal)
        sfx(Sound.POWERUP)
        toast("Welcome to your new ${t.label}! (Your furniture and plushies moved in too.)")
        save()
    }

    fun ownsPlanet(p: HomePlanet) = planetsOwned and (1 shl p.ordinal) != 0

    /** Moving the house to another planet (buy it once, then move back and forth for free). */
    fun moveToPlanet(p: HomePlanet) {
        if (homePlanet == p) { toast("You already live on ${p.label}!"); return }
        if (!ownsPlanet(p)) {
            if (coins < p.coins) { needToast(emptyList(), p.coins); return }
            coins -= p.coins
            planetsOwned = planetsOwned or (1 shl p.ordinal)
        }
        homePlanet = p
        sfx(Sound.POWERUP)
        sound.sayAs("Blast off! We live on ${p.label.lowercase()} now!", Voice.HERO)
        toast("WHOOSH! Your house flew to ${p.label}!")
        save()
    }

    // ---------------------------------------------------------------- The house & planet picker

    /** The big HOUSE PICKER: one house at a time, big, with arrows (and the PLANET picker on its other tab). */
    var housePicker = false
        private set
    var pickerPlanets = false
        private set
    private var pickerHouse = 0
    private var pickerPlanet = 0

    fun openHousePicker(t: HouseType = houseType, planets: Boolean = false) {
        housePicker = true
        pickerPlanets = planets
        pickerHouse = t.ordinal
        pickerPlanet = homePlanet.ordinal
        sfx(Sound.KICK)
    }

    private fun pickerCount() = if (pickerPlanets) HomePlanet.entries.size else HouseType.entries.size
    private fun pickerStep(d: Int) {
        val n = pickerCount()
        if (pickerPlanets) pickerPlanet = (pickerPlanet + d + n) % n else pickerHouse = (pickerHouse + d + n) % n
        sfx(Sound.KICK)
    }
    private fun pickerChoose() {
        if (pickerPlanets) moveToPlanet(HomePlanet.entries[pickerPlanet]) else buyHouse(HouseType.entries[pickerHouse])
    }
    /** The little pictures along the top: the 7 around the one you're looking at. */
    private fun pickerThumbX(k: Int) = viewW / 2 - 7 * 52f / 2 + k * 52f

    private fun updateHousePicker(tapped: Boolean) {
        if (nav.left) pickerStep(-1)
        if (nav.right) pickerStep(1)
        if (nav.lb || nav.rb || nav.up || nav.down) { pickerPlanets = !pickerPlanets; sfx(Sound.KICK) }
        if (nav.a) { pickerChoose(); return }
        if (nav.b) { housePicker = false; return }
        if (!tapped || input.tapX < 0f || stateT < 0.2f) return
        val x = input.tapX; val y = input.tapY
        when {
            y < 24f -> pickerPlanets = x > viewW / 2
            y in 26f..62f -> {
                val k = ((x - pickerThumbX(0)) / 52f).toInt()
                if (x >= pickerThumbX(0) && k in 0 until 7) pickerStep(k - 3)
            }
            x < 56f && y in 70f..170f -> pickerStep(-1)
            x > viewW - 56f && y in 70f..170f -> pickerStep(1)
            y > 204f && x > viewW - 130f -> pickerChoose()
            y > 204f && x < 90f -> housePicker = false
        }
    }

    private fun renderHousePicker(gfx: Gfx) {
        val pl = HomePlanet.entries[if (pickerPlanets) pickerPlanet else homePlanet.ordinal]
        val t = HouseType.entries[if (pickerPlanets) houseType.ordinal else pickerHouse]
        // The planet it would be on, with the house standing in the middle.
        gfx.gradient(0f, 0f, viewW, 172f, pl.skyTop, pl.skyBottom)
        pl.drawSky(gfx, viewW, 172f, time)
        gfx.oval(-60f, 140f, viewW * 0.6f, 70f, pl.hill1); gfx.oval(viewW * 0.5f, 132f, viewW * 0.7f, 80f, pl.hill2)
        gfx.rect(0f, 172f, viewW, VIEW_H - 172f, pl.ground)
        gfx.rect(0f, 186f, viewW, VIEW_H - 186f, pl.ground2)
        val scale = 1.15f
        Homes.drawHouse(ScaledGfx(gfx, scale, viewW / 2 - 36f * scale, 174f - 172f * scale), t, 0f, 172f, time, housePaint, houseFloors)
        // Tabs
        gfx.rect(0f, 0f, viewW, 24f, 0xCC1A1008.toInt())
        for ((i, name) in listOf("PICK YOUR HOUSE", "PICK YOUR PLANET").withIndex()) {
            val on = pickerPlanets == (i == 1)
            gfx.rect(i * viewW / 2 + 4f, 3f, viewW / 2 - 8f, 18f, if (on) 0xFFE8A82A.toInt() else 0xFF7A4A20.toInt())
            gfx.text(name, i * viewW / 2 + viewW / 4, 16f, 8f, white, 1)
        }
        // The ones around it, small: tap one to jump there.
        val n = pickerCount()
        val cur = if (pickerPlanets) pickerPlanet else pickerHouse
        for (k in 0 until 7) {
            val i = (cur + k - 3 + n * 3) % n
            val bx = pickerThumbX(k)
            gfx.rect(bx + 2f, 27f, 48f, 34f, if (k == 3) 0xEEFFD21F.toInt() else 0x88000000.toInt())
            if (pickerPlanets) {
                val p = HomePlanet.entries[i]
                gfx.oval(bx + 13f, 30f, 26f, 26f, p.ground)
                gfx.oval(bx + 16f, 33f, 10f, 8f, p.hill1)
                if (p.extra == 2) gfx.rect(bx + 6f, 42f, 40f, 2f, 0xCCF4E0B0.toInt())
                if (ownsPlanet(p)) gfx.text("✓", bx + 45f, 37f, 6f, 0xFF3CE070.toInt(), 2)
            } else {
                val h = HouseType.entries[i]
                Homes.drawHouse(ScaledGfx(gfx, 0.3f, bx + 15f, 60f - 172f * 0.3f), h, 0f, 172f, time)
                if (ownsHouse(h)) gfx.text("✓", bx + 47f, 37f, 6f, 0xFF3CE070.toInt(), 2)
            }
        }
        gfx.shadowText("${cur + 1} / $n", viewW / 2, 70f, 7f, white, 1)
        // Big arrows
        for ((x, label) in listOf(8f to "<", viewW - 48f to ">")) {
            gfx.oval(x, 96f, 40f, 40f, 0xCC1A1008.toInt())
            gfx.shadowText(label, x + 20f, 124f, 18f, white, 1)
        }
        // Name, note and price, and the big button
        gfx.rect(0f, 196f, viewW, 44f, 0xDD1A1008.toInt())
        val mine: Boolean; val owned: Boolean; val label: String; val note: String
        if (pickerPlanets) {
            val p = HomePlanet.entries[pickerPlanet]
            mine = homePlanet == p; owned = ownsPlanet(p); label = p.label; note = p.note
            if (!owned) priceTag(gfx, viewW / 2 - 40f, 220f, emptyList(), p.coins)
        } else {
            mine = houseType == t; owned = ownsHouse(t); label = t.label; note = t.note
            if (!owned) priceTag(gfx, viewW / 2 - 40f, 220f, t.costs, t.coins)
        }
        gfx.shadowText(label, viewW / 2, 208f, 9f, 0xFFFFD21F.toInt(), 1)
        gfx.text(note, viewW / 2, 218f, 5.5f, 0xFFFFF2C8.toInt(), 1)
        if (owned && !mine) gfx.text("Yours already: moving is free!", viewW / 2, 234f, 5.5f, 0xFF3CE070.toInt(), 1)
        gfx.rect(viewW - 126f, 204f, 120f, 30f, if (mine) 0xFF5A5A6A.toInt() else 0xFF2EB84A.toInt())
        gfx.text(if (mine) "YOU LIVE HERE" else if (owned) "MOVE HERE!" else "BUY & MOVE IN", viewW - 66f, 223f, 7.5f, white, 1)
        gfx.rect(6f, 204f, 80f, 30f, 0xFF8A3A2A.toInt())
        gfx.text("CLOSE", 46f, 223f, 8f, white, 1)
        if (padConnected) gfx.text("< > pick   A choose   up/down: houses / planets   B close", viewW / 2, 192f, 5f, white, 1)
        renderHomeToast(gfx)
    }

    private fun needToast(costs: List<Pair<Ore, Int>>, coinsNeeded: Int) {
        sfx(Sound.BUMP)
        toast("Need " + (costs.map { "${it.second} ${it.first.label}" } + (if (coinsNeeded > 0) listOf("$coinsNeeded COINS") else emptyList())).joinToString(" + ") + "!")
    }

    /** The claw machine always wins (it's a nice one): a new plushie for some coins. */
    fun playClaw() {
        when {
            !hasFurniture(Furniture.CLAW_MACHINE) -> return
            Plushies.all.none { !hasPlushie(it) && !it.boss } -> toast("The claw machine is empty: you have them all!")
            coins < CLAW_COST -> { sfx(Sound.BUMP); toast("The claw machine needs $CLAW_COST coins.") }
            else -> { coins -= CLAW_COST; givePlushie(); save() }
        }
    }

    val SHOP_TABS = listOf("FURNITURE", "BEDS", "PLUSHIES", "HOUSES", "COLORS", "STICKERS", "DECOR", "YARD", "STYLE")

    /** Outfits and costumes bought so far (bits), saved as outfits / skins / costumes. */
    var outfitsOwned = 1
    var skinsOwned = 1
    var costumesOwned = 0

    /** Everything in the STYLE tab: Rocco's outfits, Blocky's skins and the Pokemon costumes. */
    private val styleItems: List<Any> = RoccoOutfit.entries + BlockySkin.entries + MonCostume.entries
    private fun bedPage() = BedStyle.entries.drop(shopPage * PLUSH_PER_PAGE).take(PLUSH_PER_PAGE)
    private fun stylePage() = styleItems.drop(shopPage * PLUSH_PER_PAGE).take(PLUSH_PER_PAGE)
    private fun styleLabel(it: Any) = when (it) { is RoccoOutfit -> it.label; is BlockySkin -> it.label; is MonCostume -> it.label; else -> "" }
    private fun styleOwned(it: Any) = when (it) {
        is RoccoOutfit -> outfitsOwned and (1 shl it.ordinal) != 0
        is BlockySkin -> skinsOwned and (1 shl it.ordinal) != 0
        is MonCostume -> costumesOwned and (1 shl it.ordinal) != 0
        else -> false
    }
    private fun styleWorn(it: Any) = it == Style.rocco || it == Style.blocky || it == Style.monCostume
    private fun styleCost(it: Any) = when (it) { is RoccoOutfit -> it.coins; is BlockySkin -> it.coins; is MonCostume -> it.coins; else -> 0 }

    /** Buys an outfit or costume, or puts on one you already have (tap a worn costume to take it off). */
    fun buyStyle(it: Any) {
        if (!styleOwned(it)) {
            val c = styleCost(it)
            if (coins < c) { needToast(emptyList(), c); return }
            coins -= c
            when (it) {
                is RoccoOutfit -> outfitsOwned = outfitsOwned or (1 shl it.ordinal)
                is BlockySkin -> skinsOwned = skinsOwned or (1 shl it.ordinal)
                is MonCostume -> costumesOwned = costumesOwned or (1 shl it.ordinal)
            }
            sfx(Sound.POWERUP)
        } else sfx(Sound.KICK)
        when (it) {
            is RoccoOutfit -> { Style.rocco = it; toast("Rocco is wearing: ${it.label}!") }
            is BlockySkin -> { Style.blocky = it; toast("Blocky is wearing: ${it.label}!") }
            is MonCostume -> if (Style.monCostume == it && styleOwned(it)) { Style.monCostume = null; toast("${mon.label} took off the ${it.label}.") } else { Style.monCostume = it; toast("${mon.label} is wearing the ${it.label}!") }
        }
        save()
    }
    private fun decorTab(tab: Int) = DecorItem.entries.filter { it.yard == (tab == 7) }
    private fun decorPage() = decorTab(shopTab).drop(shopPage * PLUSH_PER_PAGE).take(PLUSH_PER_PAGE)
    private val PLUSH_PER_PAGE = 12

    /** One card in the shop grid (3 across, 4 down). */
    private fun shopCard(i: Int): Pair<Float, Float> {
        val w = min(130f, (viewW - 40f) / 3f)
        val left = viewW / 2 - (w * 3 + 8f) / 2
        return (left + (i % 3) * (w + 4f)) to (52f + (i / 3) * 44f)
    }
    private fun shopCardW() = min(130f, (viewW - 40f) / 3f)

    /** The things for sale on the current shop tab, each with what tapping it does. */
    private fun shopItems(): List<Pair<String, () -> Unit>> = when (shopTab) {
        0 -> furniturePage().map { f -> f.label to { buyFurniture(f) } }
        1 -> bedPage().map { b -> b.label to { buyBed(b) } }
        2 -> Plushies.all.drop(shopPage * PLUSH_PER_PAGE).take(PLUSH_PER_PAGE).map { p -> p.name to { buyPlushie(p) } }
        // (The ADD A FLOOR card always sits in the same spot: the middle of the bottom row.)
        3 -> housePage().map { t -> t.label to { openHousePicker(t) } }.let { it + List(HOUSES_PER_PAGE - it.size) { "" to {} } } + listOf("ADD A FLOOR" to { buyFloor() }, "ELEVATOR" to { buyElevator() })
        4 -> Homes.PAINTS.indices.map { i -> Homes.PAINT_NAMES[i] to { paintHouse(i) } } + listOf("PLANET" to { openHousePicker(planets = true) })
        6, 7 -> decorPage().map { d -> d.label to { buyDecor(d) } }
        8 -> stylePage().map { it -> styleLabel(it) to { buyStyle(it) } }
        else -> listOf("STICKER PACK" to { buyStickerPack() })
    }

    /** Painting the house costs a few coins (going back to its normal look is free). */
    fun paintHouse(i: Int) {
        if (houseColor == i) { toast("Your house is already ${Homes.PAINT_NAMES[i].lowercase()}!"); return }
        val cost = if (i == 0) 0 else PAINT_COST
        if (coins < cost) { needToast(emptyList(), cost); return }
        coins -= cost
        houseColor = i
        sfx(Sound.POWERUP)
        toast(if (i == 0) "Your house looks like new again!" else "Your house is painted ${Homes.PAINT_NAMES[i]}!")
        save()
    }

    /** Three stickers you don't have yet (normal ones first). Returns how many you got. */
    private fun giveNewStickers(n: Int): List<Int> {
        val got = Stickers.all.indices.filter { !hasSticker(it) }.map { it to Stickers.all[it].style + Random.nextFloat() * 2.5f }.sortedBy { it.second }.map { it.first }.take(n)
        for (i in got) stickerOwned[i] = true
        return got
    }

    fun buyStickerPack() {
        if (stickerCount >= Stickers.all.size) { toast("You have every sticker! WOW!"); return }
        if (coins < STICKER_PACK_COST) { needToast(emptyList(), STICKER_PACK_COST); return }
        coins -= STICKER_PACK_COST
        val got = giveNewStickers(3)
        sfx(Sound.ONEUP)
        toast("New stickers: " + got.joinToString(", ") { Stickers.all[it].name } + " ($stickerCount/${Stickers.all.size})")
        save()
    }

    // ---------------------------------------------------------------- Playing with the Pokemon at home

    private val MON_BUTTONS = listOf("PET", "PLAY BALL", "TRAIN", "GAMES", "SWITCH")
    private fun monPanelX() = viewW / 2 - 150f
    private fun monButtonX(i: Int) = monPanelX() + 6f + i * 58f

    /** PET, PLAY BALL or TRAIN with the Pokemon: a little show, then it learns a bit. */
    fun playWithMon(what: String) {
        if (monPlayT > 0f) return
        if (monEnergy <= 0) { sfx(Sound.BUMP); toast("${mon.label} is sleepy. Play a level, then come back!"); return }
        if (monLevel() >= MON_MAX_LEVEL && what == "TRAIN") { toast("${mon.label} is already the top level! It still loves to play."); }
        monPlay = what
        monPlayT = 1.6f
        monEnergy--
        sfx(if (what == "TRAIN") Sound.BOSS_HIT else Sound.KICK)
        sound.sayAs(mon.label + "!", Voice.MON)
    }

    /** The next form this Pokemon can evolve into right now, if any. */
    fun evolveReady(): Mon? = mon.nextForm?.takeIf { monUnlocked(it) }

    /** Evolving: the Pokemon flashes white, then it's the next form! (SWITCH can always go back.) */
    fun evolve() {
        val next = evolveReady() ?: return
        if (monPlayT > 0f) return
        monPlay = "EVOLVE"
        monPlayT = 1.6f
        evolveTo = next
        sfx(Sound.POWERUP)
        sound.sayAs("What? ${mon.label} is evolving!", Voice.HERO)
    }
    private var evolveTo: Mon? = null

    private fun finishMonPlay() {
        if (monPlay == "EVOLVE") {
            evolveTo?.let { n ->
                val old = mon.label
                mon = n
                sfx(Sound.ONEUP)
                sound.sayAs("$old evolved into ${n.label}!", Voice.HERO)
                toast("$old evolved into ${n.label}! (SWITCH can change back any time.)")
                save()
            }
            evolveTo = null
            monPlay = ""
            return
        }
        val (xp, msg) = when (monPlay) {
            "PET" -> 1 to "${mon.label} loves you!"
            "BALL" -> 3 to "Great catch, ${mon.label}!"
            else -> 4 to "${mon.label} trained hard!"
        }
        toast(msg)
        gainXp(xp)
        // Sometimes the Pokemon finds a sticker while playing.
        if (monPlay != "PET" && Random.nextInt(5) == 0) {
            giveNewStickers(1).firstOrNull()?.let { toast("${mon.label} found a sticker: ${Stickers.all[it].name}!"); sfx(Sound.ONEUP) }
        }
        monPlay = ""
        save()
    }

    fun switchMon(m: Mon) {
        if (!monUnlocked(m)) {
            sfx(Sound.BUMP)
            toast(if (m == Mon.LUGIA) "LUGIA is a legendary! Beat level 3 to meet it."
                else if (m.root in NEW_MONS && clearedCount() < newMonNeeds(m.root)) "Beat ${newMonNeeds(m.root)} levels and ${m.root.label} joins you!"
                else "${m.root.label} has to reach LEVEL ${m.evolveLevel} to evolve into ${m.label}.")
            return
        }
        if (m == mon) { monSwitch = false; return }
        mon = m
        monSwitch = false
        sfx(Sound.POWERUP)
        sound.sayAs("${m.label}! I choose you!", Voice.HERO)
        toast("${m.label} is your partner now! (Lv${monLevel(m)})")
        save()
    }

    private fun monSwitchCard(i: Int): Pair<Float, Float> { val j = i % PAGE_MONS; return (monPanelX() + 6f + (j % 7) * 41.5f) to (62f + (j / 7) * 45f) }
    private val SWITCH_CARD = 39f
    /** The switch grid shows 21 Pokemon per page; the page follows the cursor. */
    private val PAGE_MONS = 21
    private fun monPage() = monCursor.coerceIn(0, Mon.entries.size - 1) / PAGE_MONS
    private fun monPages() = (Mon.entries.size + PAGE_MONS - 1) / PAGE_MONS

    private fun updateMonMenu(dt: Float, tapped: Boolean) {
        if (monPlayT > 0f) { monPlayT -= dt; if (monPlayT <= 0f) finishMonPlay(); return }
        if (gamePick) {
            val n = MonGame.entries.size
            if (nav.up) monCursor = (monCursor + n - 1) % n
            if (nav.down) monCursor = (monCursor + 1) % n
            if (nav.a && stateT > 0.2f) { startMonGame(MonGame.entries[monCursor]); return }
            if (nav.b) { gamePick = false; return }
            if (!tapped || input.tapX < 0f) return
            MonGame.entries.forEachIndexed { i, g -> if (input.tapX in (monPanelX() + 20f)..(monPanelX() + 280f) && input.tapY in (62f + i * 27f)..(87f + i * 27f)) { startMonGame(g); return } }
            gamePick = false
            return
        }
        if (monSwitch) {
            val n = Mon.entries.size
            if (nav.left) monCursor = (monCursor + n - 1) % n
            if (nav.right) monCursor = (monCursor + 1) % n
            if (nav.up) monCursor = (monCursor + n - 7).mod(n)
            if (nav.down) monCursor = (monCursor + 7) % n
            if (nav.a && stateT > 0.2f) { switchMon(Mon.entries[monCursor]); return }
            if (nav.b) { monSwitch = false; monCursor = 5; return }
            if (!tapped || input.tapX < 0f) return
            if (input.tapY in 38f..62f && input.tapX in monPanelX()..(monPanelX() + 300f)) {
                // The page arrows in the title row.
                val dir = if (input.tapX < monPanelX() + 150f) -1 else 1
                val page = (monPage() + dir + monPages()) % monPages()
                monCursor = minOf(page * PAGE_MONS, Mon.entries.size - 1)
                sfx(Sound.KICK)
                return
            }
            val first = monPage() * PAGE_MONS
            for (i in first until minOf(first + PAGE_MONS, Mon.entries.size)) {
                val (cx, cy) = monSwitchCard(i)
                if (input.tapX in cx..(cx + SWITCH_CARD) && input.tapY in cy..(cy + 43f)) { switchMon(Mon.entries[i]); return }
            }
            monSwitch = false
            return
        }
        if (nav.left) monCursor = (monCursor + MON_BUTTONS.size - 1) % MON_BUTTONS.size
        if (nav.right) monCursor = (monCursor + 1) % MON_BUTTONS.size
        if (nav.a && stateT > 0.2f) { monButton(monCursor); return }
        if (nav.b) { monMenu = false; return }
        if (nav.up && evolveReady() != null) { evolve(); return }
        if (!tapped || input.tapX < 0f) return
        if (evolveReady() != null && input.tapX in (monPanelX() + 206f)..(monPanelX() + 294f) && input.tapY in 80f..104f) { evolve(); return }
        for (i in MON_BUTTONS.indices) {
            val bx = monButtonX(i)
            if (input.tapX in bx..(bx + 54f) && input.tapY in 168f..194f) { monButton(i); return }
        }
        if (input.tapX !in monPanelX()..(monPanelX() + 300f) || input.tapY !in 40f..200f) monMenu = false
    }

    private fun monButton(i: Int) {
        when (i) {
            0 -> playWithMon("PET")
            1 -> playWithMon("BALL")
            2 -> playWithMon("TRAIN")
            3 -> { gamePick = true; monCursor = 0; sfx(Sound.KICK) }
            else -> { monSwitch = true; monCursor = mon.ordinal; sfx(Sound.KICK) }
        }
    }

    private fun renderMonMenu(gfx: Gfx) {
        val px = monPanelX()
        gfx.rect(0f, 22f, viewW, VIEW_H - 22, 0x88000000.toInt())
        gfx.rect(px - 2, 38f, 304f, 164f, 0xFF1A3A2A.toInt())
        gfx.rect(px, 40f, 300f, 160f, 0xFFE8F4E0.toInt())
        if (gamePick) {
            gfx.shadowText("PICK A GAME", px + 150, 56f, 10f, 0xFFFFD21F.toInt(), 1)
            MonGame.entries.forEachIndexed { i, g ->
                val y = 62f + i * 27f
                gfx.rect(px + 20, y, 260f, 25f, listOf(0xFFE84A4A, 0xFF3A7AE8, 0xFF4AB85A, 0xFF8A3AD8, 0xFFE8A82A)[i].toInt())
                gfx.text(g.label, px + 30, y + 11, 8.5f, white)
                gfx.text(g.blurb, px + 30, y + 21, 5.5f, 0xFFF4F4F4.toInt())
                if (padConnected && monCursor == i) padFrame(gfx, px + 18, y - 2, 264f, 29f)
            }
            if (monEnergy <= 0) gfx.text("${mon.label} is sleepy: games are just for fun (no prizes)", px + 150, 196f, 5.5f, 0xFF8A1010.toInt(), 1)
            return
        }
        if (monSwitch) {
            gfx.shadowText("SWITCH POKEMON", px + 150, 56f, 10f, 0xFFFFD21F.toInt(), 1)
            val cw = SWITCH_CARD
            if (monPages() > 1) {
                gfx.shadowText("◀", px + 20, 56f, 12f, white, 1)
                gfx.shadowText("▶", px + 280, 56f, 12f, white, 1)
                gfx.text("page ${monPage() + 1}/${monPages()}", px + 240, 56f, 5f, 0xFF2A3A2A.toInt(), 2)
            }
            val first = monPage() * PAGE_MONS
            Mon.entries.forEachIndexed { i, m ->
                if (i !in first until first + PAGE_MONS) return@forEachIndexed
                val (cx, cy) = monSwitchCard(i)
                val open = monUnlocked(m)
                gfx.rect(cx, cy, cw, 43f, if (m == mon) 0xFFFFD21F.toInt() else argb(255, m.color))
                gfx.rect(cx + 1.5f, cy + 1.5f, cw - 3, 40f, 0xEEFFFFFF.toInt())
                TeamArt.mon(ScaledGfx(gfx, 0.8f, cx + cw / 2, cy + 29f), m, 0f, 0f, time + i, 1, false)
                gfx.text(m.label, cx + cw / 2, cy + 35f, minOf(5f, (cw - 3) / (m.label.length * 0.62f)), 0xFF202020.toInt(), 1)
                gfx.text("Lv${monLevel(m)}" + if (m.stage > 1) " ★".repeat(m.stage - 1) else "", cx + cw / 2, cy + 41f, 4.5f, 0xFF1E5A1E.toInt(), 1)
                if (!open) {
                    gfx.rect(cx, cy, cw, 43f, 0xAA101018.toInt())
                    gfx.shadowText("LOCKED", cx + cw / 2, cy + 20f, 6f, 0xFFFFD21F.toInt(), 1)
                    gfx.text(when {
                        m == Mon.LUGIA -> "beat level 3"
                        m.root in NEW_MONS && clearedCount() < newMonNeeds(m.root) -> "beat ${newMonNeeds(m.root)} lvls"
                        else -> "${m.root.label} Lv${m.evolveLevel}"
                    }, cx + cw / 2, cy + 29f, 4.5f, white, 1)
                }
                if (padConnected && monCursor == i) padFrame(gfx, cx - 2, cy - 2, cw + 4, 47f)
            }
            return
        }
        val lv = monLevel()
        gfx.shadowText("${mon.label}   LEVEL $lv" + if (lv >= MON_MAX_LEVEL) " (TOP!)" else "", px + 150, 56f, 10f, argb(255, mon.color) and 0xFF7F7F7F.toInt() or 0xFF000000.toInt(), 1)
        // Experience bar
        gfx.rect(px + 60, 62f, 180f, 7f, 0xFF3A3A48.toInt())
        gfx.rect(px + 60, 62f, 180f * monXpFraction(), 7f, 0xFF4AD8FF.toInt())
        gfx.text("SUPER: ${superTime().toInt()}s charge, ${superDmg(10) * 10}% power", px + 292, 160f, 6f, 0xFF2A3A2A.toInt(), 2)
        gfx.text("Play energy:", px + 10, 160f, 6.5f, 0xFF2A3A2A.toInt())
        for (k in 0 until 5) TeamArt.heart(gfx, px + 62 + k * 10f, 153f, 8f, if (k < monEnergy) 0xFFFF6A9A.toInt() else 0xFF8A8A9A.toInt())
        // The Pokemon, big, doing whatever you're playing.
        val k = 1.6f - monPlayT
        val hop = when (monPlay) { "BALL" -> -abs(sin(k * 6f)) * 14f; "TRAIN" -> sin(k * 30f) * 2f; else -> sin(time * 3) * 1.5f }
        val mx = px + 150f + (if (monPlay == "TRAIN") sin(k * 10f) * 6f else 0f)
        TeamArt.mon(ScaledGfx(gfx, 2f, mx, 146f + hop), mon, 0f, 0f, time, 1, monPlay.isNotEmpty(), monPlay == "TRAIN")
        Style.drawCostume(ScaledGfx(gfx, 2f, mx, 146f + hop), mon, 0f, 0f, 1, time)
        if (monPlay == "EVOLVE") {
            // Flashing white, and the new form showing through more and more.
            if ((k * 10).toInt() % 2 == 0) gfx.oval(mx - 34, 90f, 68f, 60f, argb((k / 1.6f * 255).toInt().coerceIn(0, 255), 0xFFFFFF))
            if (k > 0.8f) evolveTo?.let { TeamArt.mon(ScaledGfx(gfx, 2f, mx, 146f), it, 0f, 0f, time, 1, true) }
        }
        evolveReady()?.let { n ->
            if (monPlay.isEmpty()) {
                val pulse = (sin(time * 6) * 30).toInt()
                gfx.rect(px + 206, 80f, 88f, 24f, argb(200 + pulse, 0xFF6AA8))
                gfx.shadowText("EVOLVE!", px + 250, 92f, 9f, 0xFFFFFFFF.toInt(), 1)
                gfx.text("into ${n.label}", px + 250, 101f, 5.5f, 0xFFFFFFFF.toInt(), 1)
            }
        }
        when (monPlay) {
            "PET" -> for (i in 0 until 4) TeamArt.heart(gfx, mx - 30 + i * 18f, 120f - k * 30f - (i % 2) * 8f, 9f, 0xFFFF6A9A.toInt())
            "BALL" -> {
                val bx = mx - 60f + (k / 1.6f) * 120f
                val by = 96f - sin(k / 1.6f * 3.14f) * 14f
                gfx.oval(bx - 6, by - 6, 12f, 12f, 0xFFE84A4A.toInt())
                gfx.rect(bx - 6, by - 0.5f, 12f, 1.5f, 0xFF202020.toInt())
                gfx.oval(bx - 6, by, 12f, 6f, 0xFFF4F4F4.toInt())
                gfx.oval(bx - 2, by - 2, 4f, 4f, 0xFFFFFFFF.toInt())
            }
            "TRAIN" -> {
                val tx = px + 230f
                gfx.rect(tx, 112f, 4f, 34f, 0xFF7A4A20.toInt())
                gfx.oval(tx - 12 + sin(k * 25f) * 2f, 98f, 28f, 28f, 0xFFE84A4A.toInt())
                gfx.oval(tx - 6 + sin(k * 25f) * 2f, 104f, 16f, 16f, 0xFFFFFFFF.toInt())
                gfx.oval(tx - 1 + sin(k * 25f) * 2f, 109f, 6f, 6f, 0xFFE84A4A.toInt())
                if ((k * 4).toInt() % 2 == 0) gfx.shadowText("POW!", tx, 94f, 10f, 0xFFFFD21F.toInt(), 1)
            }
        }
        MON_BUTTONS.forEachIndexed { i, b ->
            val bx = monButtonX(i)
            val c = when { i == 4 -> 0xFF3A6AC8.toInt(); i == 3 -> 0xFFFF8A2A.toInt(); monEnergy > 0 -> 0xFF2EB84A.toInt(); else -> 0xFF8A8A9A.toInt() }
            gfx.rect(bx, 168f, 54f, 26f, 0xFF0A1A10.toInt())
            gfx.rect(bx + 2, 170f, 50f, 22f, c)
            gfx.text(b, bx + 27f, 185f, 6.5f, white, 1)
            if (padConnected && monCursor == i) padFrame(gfx, bx - 2, 166f, 58f, 30f)
        }
    }

    private fun updateHome(dt: Float, tapped: Boolean, close: Boolean, actionE: Boolean) {
        if (carver != null) { updateCarving(dt, tapped, close); return }
        if (close) {
            when { homeCraft -> closeCraft(); home3d -> exit3d(); housePicker -> housePicker = false; theater -> theater = false; elevatorMenu -> elevatorMenu = false; building -> toggleBuild(); inGarden -> leaveGarden(); onRoof && !homeShop -> leaveRoof(); monMenu && gamePick -> gamePick = false; monMenu && monSwitch -> monSwitch = false; monMenu -> monMenu = false; homeShop -> homeShop = false; plushBook -> plushBook = false; else -> leaveHome() }
            return
        }
        if (homeHopT > 0f) homeHopT -= dt
        // The crafting table at home (either player can pick and make things).
        if (homeCraft) { padCraft(); updateCraft(tapped, nav.b, 0); return }
        if (monMenu) { updateMonMenu(dt, tapped); return }
        if (elevatorMenu) { updateElevator(tapped); return }
        if (theater) { updateTheater(tapped); return }
        if (housePicker) { updateHousePicker(tapped); return }
        if (homeShop) { padShop(); updateShop(tapped); return }
        if (plushBook) {
            if (nav.left) bookPage = (bookPage + PLUSH_PAGES - 1) % PLUSH_PAGES
            if (nav.right) bookPage = (bookPage + 1) % PLUSH_PAGES
            if (nav.a || nav.b) { plushBook = false; return }
            updateBook(tapped); return
        }
        if (home3d) {
            if (tapped && input.tapX >= 0f && house3d.tap(input.tapX, input.tapY, viewW)) return
            house3d.update(dt, input, actionE, jumpE3d)
            return
        }
        if (inGarden) { updateGarden(dt, tapped, actionE); return }
        if (onRoof) { updateRoof(dt, tapped, actionE); return }
        if (nav.up) { enterGarden(); return }
        if (nav.rb) { toggleDecorate(); return }
        if (nav.lb) { enter3d(); return }
        if (tapped && input.tapX >= 0f && input.tapY < 22f && stateT > 0.2f) {
            if (input.tapX > viewW - 84f) { toggleDecorate(); return }
            if (input.tapX in (viewW - 122f)..(viewW - 88f)) { enter3d(); return }
            if (input.tapX in (viewW - 176f)..(viewW - 126f)) { enterGarden(); return }
            if (input.tapX in (viewW - 214f)..(viewW - 180f)) { homeShop = true; sfx(Sound.KICK); return }
            if (input.tapX in (viewW - 254f)..(viewW - 216f)) { toggleBuild(); return }
        }
        if (building) { updateBuild(dt, tapped, actionE); return }
        if (lugoAtHome(dt, Homes.DOOR_X + 4f, Homes.ROOM_W - 20f)) return
        if (nav.a1) { homeAction(homeTarget()); return }
        // Walk around the room.
        val speed = 110f
        if (input.left) { homeX -= speed * dt; homeFacing = -1; homeAnim += dt }
        if (input.right) { homeX += speed * dt; homeFacing = 1; homeAnim += dt }
        homeX = homeX.coerceIn(Homes.DOOR_X + 4f, Homes.ROOM_W - 20f)
        if (actionE) { homeAction(homeTarget()); return }
        if (!tapped || stateT < 0.3f) return
        val x = input.tapX
        val y = input.tapY
        // Tap a spot in the room to use it (walks you there).
        if (y in 30f..(Homes.FLOOR_Y + 4f)) {
            val rx = x + homeCam()
            val old = homeX
            homeX = rx.coerceIn(Homes.DOOR_X + 4f, Homes.ROOM_W - 20f)
            val t = homeTarget()
            if (t != null && !(input.left || input.right)) homeAction(t) else homeX = old
        }
    }

    fun enterGarden() {
        if (decorating) toggleDecorate()
        if (building) toggleBuild()
        onRoof = false
        inGarden = true
        homeFloor = 0
        homeX = Garden.DOOR_X + 44f
        homeFacing = 1
        sfx(Sound.KICK)
        toast("The GARDEN! Get SEEDS, PLANT them in the dirt, WATER them, then PICK!")
    }

    // ---------------------------------------------------------------- The ROOF

    fun enterRoof() {
        if (building) toggleBuild()
        carrying?.let { sfx(Sound.BUMP); toast("Put the ${it.label} down first!"); return }
        inGarden = false
        onRoof = true
        homeFloor = houseFloors - 1
        homeX = Homes.STAIRS_X - 14f
        homeFacing = -1
        sfx(Sound.KICK)
        toast("The ROOF! Look at the city! (Pools and yard things can go up here too.)")
    }

    fun leaveRoof() {
        onRoof = false
        homeFloor = houseFloors - 1
        homeX = Homes.STAIRS_X - 12f
        homeFacing = -1
        sfx(Sound.KICK)
    }

    private fun roofTarget(x: Float = homeX): String? = when {
        decorating -> if (carryingDecor != null) "PLACE" else if (decorAt(x) != null) "MOVE" else null
        x >= Homes.STAIRS_X - 10f -> "DOWNSTAIRS"
        houseFloors < Homes.MAX_FLOORS && x in (Roof.SIGN_X - 30f)..(Roof.SIGN_X + 30f) -> "BUILD STAIRS"
        x < Roof.SCOPE_X + 34f -> "TELESCOPE"
        else -> yardTarget(x, Decor.ROOF)
    }

    private fun roofAction(t: String?) {
        when (t) {
            null -> {}
            "DOWNSTAIRS" -> leaveRoof()
            "BUILD STAIRS" -> openFloorShop()
            "MOVE" -> pickUpDecor()
            "PLACE" -> placeDecor(homeX)
            "TELESCOPE" -> {
                val what = Roof.SIGHTS.random()
                sfx(Sound.ONEUP)
                toast("Through the telescope you see... $what")
                sound.sayAs("Whoa! I can see " + what.trimEnd('!'), Voice.HERO)
                if (what.startsWith("the stadium") || Random.nextInt(3) == 0) fireworksT = 3f
            }
            else -> yardAction(t)
        }
    }

    private fun updateRoof(dt: Float, tapped: Boolean, actionE: Boolean) {
        if (fireworksT > 0f) fireworksT -= dt
        if (nav.rb) { toggleDecorate(); return }
        if (nav.lb) { enter3d(); return }
        if (tapped && input.tapX >= 0f && input.tapY < 22f && stateT > 0.2f) {
            if (input.tapX in (viewW - 176f)..(viewW - 126f)) { leaveRoof(); return }
            if (input.tapX > viewW - 84f) { toggleDecorate(); return }
            if (input.tapX in (viewW - 122f)..(viewW - 88f)) { enter3d(); return }
            if (input.tapX in (viewW - 214f)..(viewW - 180f)) { homeShop = true; shopTab = SHOP_TABS.indexOf("YARD"); shopPage = 0; sfx(Sound.KICK); return }
        }
        if (lugoAtHome(dt, Homes.DOOR_X + 14f, Homes.ROOM_W - 20f)) return
        if (nav.a1) { roofAction(roofTarget()); return }
        val speed = 110f
        if (input.left) { homeX -= speed * dt; homeFacing = -1; homeAnim += dt }
        if (input.right) { homeX += speed * dt; homeFacing = 1; homeAnim += dt }
        homeX = homeX.coerceIn(Homes.DOOR_X + 14f, Homes.ROOM_W - 20f)
        if (actionE) { roofAction(roofTarget()); return }
        if (!tapped || stateT < 0.3f || input.tapX < 0f) return
        if (input.tapY in 30f..(Homes.FLOOR_Y + 4f)) {
            val old = homeX
            homeX = (input.tapX + homeCam()).coerceIn(Homes.DOOR_X + 14f, Homes.ROOM_W - 20f)
            val t = roofTarget()
            if (t != null && !(input.left || input.right)) roofAction(t) else homeX = old
        }
    }

    fun leaveGarden() {
        inGarden = false
        homeX = Homes.DOOR_X + 50f
        homeFacing = 1
        sfx(Sound.KICK)
    }

    /** What the action button does where you're standing (in the house or the garden). */
    private fun hereTarget(x: Float = homeX): String? = if (inGarden) gardenTarget(x) else if (onRoof) roofTarget(x) else homeTarget(x)

    /** What the action button does in the garden or backyard. */
    private fun gardenTarget(x: Float = homeX): String? = when {
        decorating -> if (carryingDecor != null) "PLACE" else if (decorAt(x) != null) "MOVE" else null
        x in Pumpkins.TABLE_X..(Pumpkins.TABLE_X + Pumpkins.TABLE_W) -> "CARVE"
        lanternAt(x) != null -> if (removeArmT > 0f && removeArm === lanternAt(x)) "REMOVE!" else "PUMPKIN"
        x >= Garden.YARD_X -> yardTarget(x)
        else -> garden.target(x)
    }

    private fun gardenAction(t: String?) {
        when (t) {
            null -> {}
            "INSIDE" -> leaveGarden()
            "MOVE" -> pickUpDecor()
            "PLACE" -> placeDecor(homeX)
            "SWIM", "RELAX", "BOUNCE", "SLIDE", "SWING", "COOK" -> yardAction(t)
            "CARVE" -> startCarving()
            "PUMPKIN", "REMOVE!" -> removeLantern()
            else -> garden.action(t, homeX)
        }
    }

    // ---------------------------------------------------------------- Pumpkin carving

    private fun lanternAt(x: Float) = lanterns.firstOrNull { x in (it.x - 4f)..(it.x + Pumpkins.LANTERN_W + 4f) }

    fun startCarving() {
        if (lanterns.size >= Pumpkins.MAX) { sfx(Sound.BUMP); toast("That's a lot of jack-o'-lanterns! Remove one first (walk to it)."); return }
        if (garden.basket[Crop.PUMPKIN.ordinal] <= 0 && coins < Pumpkins.COINS) { needToast(emptyList(), Pumpkins.COINS); return }
        carver = Carver()
        sfx(Sound.KICK)
        sound.sayAs("Let's carve a pumpkin!", Voice.HERO)
    }

    /** DONE on the carving screen: the pumpkin goes out in the yard, glowing. */
    fun finishCarving() {
        val c = carver ?: return
        if (c.cuts == 0) { sfx(Sound.BUMP); toast("Carve something first! (Or tap FACE.)"); return }
        val fromGarden = garden.basket[Crop.PUMPKIN.ordinal] > 0
        if (fromGarden) garden.basket[Crop.PUMPKIN.ordinal]--
        else if (coins >= Pumpkins.COINS) coins -= Pumpkins.COINS
        else { needToast(emptyList(), Pumpkins.COINS); return }
        var x = Pumpkins.TABLE_X + Pumpkins.TABLE_W + 8f
        while (x < Garden.WIDTH - 50f && lanterns.any { kotlin.math.abs(it.x - x) < Pumpkins.LANTERN_W + 4f }) x += 10f
        lanterns += Lantern(c.rows.copyOf(), x)
        carver = null
        sfx(Sound.POWERUP)
        sound.sayAs("A spooky jack-o-lantern!", Voice.HERO)
        toast("JACK-O'-LANTERN! It's glowing in the yard. ${if (fromGarden) "(Used a pumpkin from your garden.)" else "(${Pumpkins.COINS} coins for the pumpkin.)"}")
        save()
    }

    /** Walk up to a jack-o'-lantern and press twice to take it away. */
    private fun removeLantern() {
        val l = lanternAt(homeX) ?: return
        if (removeArmT > 0f && removeArm === l) {
            lanterns.remove(l)
            removeArmT = 0f; removeArm = null
            sfx(Sound.BREAK)
            toast("Jack-o'-lantern removed. Carve a new one any time!")
            save()
        } else {
            removeArm = l
            removeArmT = 3f
            sfx(Sound.KICK)
            toast("Press again to REMOVE this jack-o'-lantern.")
        }
    }

    private fun updateCarving(dt: Float, tapped: Boolean, close: Boolean) {
        val c = carver ?: return
        if (close || nav.b) { carver = null; sfx(Sound.KICK); toast("No carving today."); return }
        if (nav.rb) { finishCarving(); return }
        if (nav.lb) { c.face(); sfx(Sound.KICK) }
        if (tapped && input.tapX >= 0f) when (c.buttonAt(input.tapX, input.tapY, viewW)) {
            "DONE" -> { finishCarving(); return }
            "FACE" -> { c.face(); sfx(Sound.KICK) }
            "CLEAR" -> { c.clear(); sfx(Sound.BREAK) }
            "CANCEL" -> { carver = null; sfx(Sound.KICK); return }
        }
        val fx = input.fingerX; val fy = input.fingerY
        if (input.touching && fx >= 0f) c.touch(fx, fy, viewW)
        else if (padConnected) {
            val sp = 14f * dt
            if (input.left) c.curX -= sp
            if (input.right) c.curX += sp
            if (input.up) c.curY -= sp
            if (input.down) c.curY += sp
            c.curX = c.curX.coerceIn(0f, Pumpkins.GW.toFloat()); c.curY = c.curY.coerceIn(0f, Pumpkins.GH.toFloat())
            if (input.jump) c.drag(c.curX, c.curY) else c.lift()
        } else c.lift()
    }

    private fun updateGarden(dt: Float, tapped: Boolean, actionE: Boolean) {
        if (removeArmT > 0f) removeArmT -= dt
        if (nav.up) { leaveGarden(); return }
        if (nav.rb) { toggleDecorate(); return }
        if (nav.lb) { enter3d(); return }
        if (tapped && input.tapX >= 0f && input.tapY < 22f && stateT > 0.2f) {
            if (input.tapX in (viewW - 122f)..(viewW - 88f)) { enter3d(); return }
            if (input.tapX in (viewW - 176f)..(viewW - 126f)) { leaveGarden(); return }
            if (input.tapX > viewW - 84f) { toggleDecorate(); return }
            if (input.tapX in (viewW - 214f)..(viewW - 180f)) { homeShop = true; shopTab = SHOP_TABS.indexOf("YARD"); shopPage = 0; sfx(Sound.KICK); return }
        }
        if (lugoAtHome(dt, Garden.DOOR_X + 4f, Garden.WIDTH - 20f)) return
        if (nav.a1) { gardenAction(gardenTarget()); return }
        val speed = 110f
        if (input.left) { homeX -= speed * dt; homeFacing = -1; homeAnim += dt }
        if (input.right) { homeX += speed * dt; homeFacing = 1; homeAnim += dt }
        homeX = homeX.coerceIn(Garden.DOOR_X + 4f, Garden.WIDTH - 20f)
        if (actionE) { gardenAction(gardenTarget()); return }
        if (!tapped || stateT < 0.3f || input.tapX < 0f) return
        // Tap a spot in the garden to use it (walks you there).
        if (input.tapY in 30f..(Homes.FLOOR_Y + 4f)) {
            val old = homeX
            homeX = (input.tapX + homeCam()).coerceIn(Garden.DOOR_X + 4f, Garden.WIDTH - 20f)
            val t = gardenTarget()
            if (t != null && !(input.left || input.right)) gardenAction(t) else homeX = old
        }
    }

    /** Shopping with a controller: move around the cards, A buys, B closes, L/R change tabs. */
    private fun padShop() {
        val n = shopItems().size
        if (nav.lb || nav.rb) { shopTab = (shopTab + (if (nav.rb) 1 else SHOP_TABS.size - 1)) % SHOP_TABS.size; shopPage = 0; shopCursor = 0; sfx(Sound.KICK) }
        val pages = shopPages()
        val paged = shopTab <= 3 || shopTab >= 6
        when {
            nav.left && shopCursor % 3 == 0 && paged -> { shopPage = (shopPage + pages - 1) % pages; shopCursor += 2 }
            nav.right && (shopCursor % 3 == 2 || shopCursor == n - 1) && paged -> { shopPage = (shopPage + 1) % pages; shopCursor -= shopCursor % 3 }
            nav.left -> shopCursor -= 1
            nav.right -> shopCursor += 1
            nav.up -> shopCursor -= 3
            nav.down -> shopCursor += 3
        }
        shopCursor = shopCursor.coerceIn(0, maxOf(0, shopItems().size - 1))
        if (nav.a && stateT > 0.2f) shopItems().getOrNull(shopCursor)?.second?.invoke()
        if (nav.b) homeShop = false
    }

    /** The FURNITURE tab: each floor's furniture, 12 to a page. */
    private fun furniturePages(): List<List<Furniture>> =
        (0 until houseFloors).flatMap { fl -> Furniture.entries.filter { it.floor == fl }.chunked(PLUSH_PER_PAGE) }
    private fun furniturePage() = furniturePages().getOrElse(shopPage) { emptyList() }

    /** The FURNITURE tab has pages for each floor; PLUSHIES has 12 to a page. */
    private fun shopPages() = when (shopTab) {
        0 -> furniturePages().size
        1 -> (BedStyle.entries.size + PLUSH_PER_PAGE - 1) / PLUSH_PER_PAGE
        3 -> (HouseType.entries.size + HOUSES_PER_PAGE - 1) / HOUSES_PER_PAGE
        6, 7 -> (decorTab(shopTab).size + PLUSH_PER_PAGE - 1) / PLUSH_PER_PAGE
        8 -> (styleItems.size + PLUSH_PER_PAGE - 1) / PLUSH_PER_PAGE
        else -> (Plushies.all.size + PLUSH_PER_PAGE - 1) / PLUSH_PER_PAGE
    }

    /** The HOUSES tab: 10 kinds of house to a page, then the ADD A FLOOR card. */
    private val HOUSES_PER_PAGE = 10
    private fun housePage() = HouseType.entries.drop(shopPage * HOUSES_PER_PAGE).take(HOUSES_PER_PAGE)

    private fun updateShop(tapped: Boolean) {
        // (A controller button is a "tap" at no spot: only real taps count here.)
        if (!tapped || stateT < 0.2f || input.tapX < 0f) return
        val x = input.tapX
        val y = input.tapY
        val tw = shopCardW() * 3 / SHOP_TABS.size
        val (left, _) = shopCard(0)
        if (y in 30f..46f) {
            val t = ((x - left) / tw).toInt()
            if (t in SHOP_TABS.indices) { shopTab = t; shopPage = 0; sfx(Sound.KICK) }
            return
        }
        if ((shopTab <= 3 || shopTab >= 6) && y > VIEW_H - 22f) {
            val pages = shopPages()
            shopPage = if (x < viewW / 2) (shopPage + pages - 1) % pages else (shopPage + 1) % pages
            sfx(Sound.KICK)
            return
        }
        val items = shopItems()
        for (i in items.indices) {
            val (cx, cy) = shopCard(i)
            val wide = if (shopTab == 5) shopCardW() * 3 + 8f else shopCardW()
            if (x in cx..(cx + wide) && y in cy..(cy + (if (shopTab == 5) 84f else 40f))) {
                if (items[i].first.isEmpty()) return
                // Houses open the big picker straight away (nothing is bought until MOVE IN there).
                if ((shopTab == 3 && i < HOUSES_PER_PAGE) || (shopTab == 4 && i == Homes.PAINTS.size)) { items[i].second(); return }
                if (confirmTap("shop:$shopTab:$shopPage:$i", items[i].first, "buy")) items[i].second()
                return
            }
        }
        homeShop = false
    }

    private fun updateBook(tapped: Boolean) {
        if (!tapped || stateT < 0.2f || input.tapX < 0f) return
        val x = input.tapX
        val y = input.tapY
        if (y > VIEW_H - 22f) {
            bookPage = if (x < viewW / 2) (bookPage + PLUSH_PAGES - 1) % PLUSH_PAGES else (bookPage + 1) % PLUSH_PAGES
            sfx(Sound.KICK)
            return
        }
        for (k in 0 until 25) {
            val id = bookPage * 25 + k
            if (id >= Plushies.all.size) break
            val (bx, by) = bookCard(k)
            if (x in bx..(bx + bookW()) && y in by..(by + 34f)) {
                val p = Plushies.all[id]
                if (hasPlushie(p)) sound.sayAs(p.name.lowercase(), Voice.MON)
                toast(if (hasPlushie(p)) p.name else "??? (find it, or buy it in the SHOP for ${p.price} coins${if (p.boss) " - or beat its boss" else ""})")
                return
            }
        }
        plushBook = false
    }

    private fun bookW() = min(76f, (viewW - 30f) / 5f - 4f)
    private fun bookCard(k: Int): Pair<Float, Float> {
        val w = bookW()
        val left = viewW / 2 - (w + 4f) * 5 / 2
        return (left + (k % 5) * (w + 4f)) to (30f + (k / 5) * 37f)
    }

    private fun renderHome(gfx: Gfx) {
        if (home3d) {
            house3d.render(gfx, viewW, VIEW_H)
            if (toastT > 0) {
                gfx.rect(20f, 40f, viewW - 40, 16f, 0xDD101828.toInt())
                gfx.text(toast, viewW / 2, 51f, 7f, white, 1)
            }
            return
        }
        val cam = homeCam()
        val ox = -cam
        when {
            inGarden -> {
                garden.draw(gfx, ox, viewW, VIEW_H, time)
                Pumpkins.drawTable(gfx, ox + Pumpkins.TABLE_X, Homes.FLOOR_Y)
                drawDecor(gfx, ox, Decor.YARD)
                for (l in lanterns) if (l.x + ox > -50f && l.x + ox < viewW + 10f) Pumpkins.draw(gfx, l, l.x + ox, Homes.FLOOR_Y + 2f, time)
            }
            onRoof -> {
                Roof.draw(gfx, ox, viewW, VIEW_H, time, houseFloors, fireworksT, homePlanet)
                drawDecor(gfx, ox, Decor.ROOF)
                if (decorating) gfx.shadowText(if (carryingDecor != null) "Walk to a spot and tap PLACE" else "DECORATING: walk to a decoration and tap MOVE", viewW / 2, 34f, 7f, 0xFFFFE14D.toInt(), 1)
            }
            else -> drawRoomInside(gfx, ox)
        }
        // You (and your Pokemon) walking around, and LUGO when player 2 plays.
        drawHomeHero(gfx, ox)
        if (p2Joined) drawHomeLugo(gfx, ox)
        val target = hereTarget()
        if (target != null && !homeShop && !plushBook && !monMenu) {
            val what = if (inGarden && target == "PLANT") "PLANT ${garden.seed.label}" else target
            gfx.shadowText(what + "?", homeX + ox, Homes.FLOOR_Y + 22 + sin(time * 5) * 1.5f, 8f, 0xFFFFF2C8.toInt(), 1)
        }
        // Top bar
        gfx.rect(0f, 0f, viewW, 22f, 0xCC1A1008.toInt())
        gfx.shadowText(if (inGarden) "MY GARDEN" else if (onRoof) "ON THE ROOF" else "MY ${houseType.label}" + if (houseFloors > 1) " ${homeFloor + 1}F" else "", 8f, 15f, 9f, 0xFFFFD21F.toInt())
        gfx.sprite(com.roccoquest.game.Sprites.coin, 120f, 5f, w = 8f, h = 11f)
        gfx.shadowText("x$coins", 130f, 15f, 8f, white)
        if (!inGarden && !onRoof) {
            gfx.rect(viewW - 254f, 2f, 38f, 18f, if (building) 0xFFF4C83A.toInt() else 0xFF8A6A3A.toInt())
            gfx.text(if (building) "DONE" else "BUILD", viewW - 235f, 15f, 7f, if (building) 0xFF2A1808.toInt() else white, 1)
        }
        // SHOP (works on every floor), GARDEN, DECORATE and 3D buttons
        gfx.rect(viewW - 214f, 2f, 34f, 18f, 0xFFE8A82A.toInt())
        gfx.text("SHOP", viewW - 197f, 15f, 7f, white, 1)
        if (inGarden) {
            gfx.rect(viewW - 84f, 2f, 80f, 18f, if (decorating) 0xFFE8A82A.toInt() else 0xFF7A4A20.toInt())
            gfx.text(if (decorating) "DONE" else "DECORATE", viewW - 44f, 15f, 7.5f, white, 1)
        }
        gfx.rect(viewW - 176f, 2f, 50f, 18f, 0xFF5AB84A.toInt())
        gfx.text(if (inGarden) "INSIDE" else if (onRoof) "DOWN" else "GARDEN", viewW - 151f, 15f, 7f, white, 1)
        if (!inGarden) {
            gfx.rect(viewW - 84f, 2f, 80f, 18f, if (decorating) 0xFFE8A82A.toInt() else 0xFF7A4A20.toInt())
            gfx.text(if (decorating) "DONE" else "DECORATE", viewW - 44f, 15f, 7.5f, white, 1)
        }
        gfx.rect(viewW - 122f, 2f, 34f, 18f, 0xFF2EB84A.toInt())
        gfx.text("3D", viewW - 105f, 15f, 9f, white, 1)
        if (babyZapT > 0f) {
            // The Baby Machine's zap: a flash of pink sparkles.
            gfx.rect(0f, 0f, viewW, VIEW_H, argb((babyZapT / 1.2f * 160).toInt().coerceIn(0, 255), 0xFFB8E0))
            for (k in 0 until 12) gfx.shadowText("★", homeX + ox + sin(k * 1.7f + time * 4) * (40f + k * 3), 120f + kotlin.math.cos(k * 2.3f) * 40f, 8f, 0xFFFFE14D.toInt(), 1)
        }
        // Controls: walk left/right, and the action button.
        TeamControls.layout(viewW)
        carver?.let { it.draw(gfx, viewW, VIEW_H, time, padConnected && !input.touching); renderHomeToast(gfx); return }
        if (!homeShop && !plushBook && !monMenu && !elevatorMenu && !theater && !homeCraft) TeamControls.drawHome(gfx, input, if (building) "BUILD" else target ?: "", time)
        if (building && !homeShop) renderBuildPalette(gfx)
        if (homeShop) renderShop(gfx)
        if (homeCraft) renderCraft(gfx)
        if (housePicker) renderHousePicker(gfx)
        if (monMenu) renderMonMenu(gfx)
        if (plushBook) renderPlushBook(gfx, true)
        if (elevatorMenu) renderElevator(gfx)
        if (theater) renderTheater(gfx)
        renderHomeToast(gfx)
    }

    private fun drawRoomInside(gfx: Gfx, ox: Float) {
        Homes.drawRoom(gfx, houseType, ox, viewW, VIEW_H, housePaint)
        Homes.drawWindow(gfx, ox + Homes.BED_X - 2f, 40f, time, homePlanet)
        if (homeFloor == 0) Homes.drawDoor(gfx, ox + Homes.DOOR_X) else Homes.drawStairs(gfx, ox + Homes.DOOR_X - 6f, false)
        drawBlocks(gfx, ox)
        if (hasElevator) Homes.drawElevator(gfx, ox + Homes.STAIRS_X - 8f, time)
        else if (houseFloors > homeFloor + 1) Homes.drawStairs(gfx, ox + Homes.STAIRS_X - 4f, true)
        else Roof.drawLadderUp(gfx, ox + Homes.STAIRS_X - 4f, Homes.FLOOR_Y)
        if (homeFloor == 0) Homes.drawShop(this, gfx, ox + Homes.SHOP_X, time)
        if (homeFloor == 0 && twoPlayers) Homes.drawCraftTable(gfx, ox + craftX())
        // Rugs first, then everything else, each wherever it was put.
        for (layerPass in listOf(2, 1, 0)) for (f in Furniture.entries) {
            if (Homes.layer(f) != layerPass || !hasFurniture(f) || furnFloor(f) != homeFloor || f == carrying) continue
            drawFurnitureAt(gfx, f, furnX(f), ox)
        }
        drawDecor(gfx, ox, homeFloor)
        if (homeFloor == 0) {
            Homes.drawMonMat(gfx, ox, time)
            if (hasBed()) Homes.drawBed(gfx, bedStyle, ox + Homes.BED_X)
            drawShelvesWithPlushies(gfx, ox)
        } else {
            drawShelvesWithPlushies(gfx, ox)
            if (Furniture.entries.none { furnFloor(it) == homeFloor && hasFurniture(it) }) {
                gfx.shadowText("An empty floor! Buy furniture for it in the SHOP downstairs.", viewW / 2, 100f, 8f, 0xFFFFF2C8.toInt(), 1)
            }
        }
        // The furniture you're carrying (green: it fits here, red: no room).
        carrying?.let { f ->
            val fx = homeX - Homes.width(f) / 2
            Homes.drawFurniture(gfx, f, ox + fx - Homes.spot(f), time)
            val ok = fits(f, fx.coerceAtLeast(0f).toInt().toFloat(), homeFloor)
            gfx.rect(fx + ox, Homes.FLOOR_Y - 4f, Homes.width(f), 4f, if (ok) 0xCC3CE070.toInt() else 0xCCFF4A4A.toInt())
        }
        if (decorating) gfx.shadowText(if (carrying != null || carryingDecor != null) "Walk to a spot and tap PLACE" else "DECORATING: walk to furniture and tap MOVE", viewW / 2, 34f, 7f, 0xFFFFE14D.toInt(), 1)
    }

    private fun drawHomeHero(gfx: Gfx, ox: Float) {
        val step = if ((homeAnim * 8).toInt() % 2 == 0) 0 else 1
        val hero = if (heroOut == Who.BLOCKY) TeamArt.blocky(power, step == 1) else TeamArt.rocco(power, if (input.left || input.right) 1 + step else 0)
        val hop = if (homeHopT > 0f) -sin(homeHopT / 0.8f * 3.1416f) * 40f else 0f
        val feet = Homes.FLOOR_Y + 54
        val hx = homeX + ox
        val mx = homeX + ox - homeFacing * 26f
        val hg = if (babyMode) Baby.shrink(gfx, hx, feet + hop) else gfx
        val sc = if (heroOut == Who.BLOCKY) 1f else ROCCO_SCALE
        PowerArt.box(hg, hero, hx - 8 * sc, feet + hop - 24 * sc, 16f * sc, 24f * sc, flipX = homeFacing < 0)
        // (Drill Rocco's drill is his hat: a bonnet would hide it.)
        if (babyMode) Baby.dress(gfx, hx, feet + hop, homeFacing, false, bonnet = heroOut == Who.BLOCKY || power != Power.DRILL)
        // Construction Rocco wears a hard hat.
        if (building) Build.hardHat(gfx, hx, feet + hop - 24f * sc - (if (babyMode) -7f else 0f))
        val heroHat = if (power != Power.NONE) HatKind.NONE else if (heroOut == Who.BLOCKY) Style.blocky.hat else Style.rocco.hat
        if (!building) {
            Style.hat(hg, heroHat, hx, Homes.FLOOR_Y + 30 + hop + 24f * (1 - sc), 12f * sc, homeFacing, time, behind = true)
            Style.hat(hg, heroHat, hx, Homes.FLOOR_Y + 30 + hop + 24f * (1 - sc), 12f * sc, homeFacing, time)
        }
        val mg = if (babyMode) Baby.shrink(gfx, mx, feet) else gfx
        TeamArt.mon(mg, mon, mx, feet, time, homeFacing, false)
        Style.drawCostume(mg, mon, mx, feet, homeFacing, time)
        if (babyMode) Baby.dress(gfx, mx, feet, homeFacing, true)
    }

    private fun renderHomeToast(gfx: Gfx) {
        if (toastT > 0) {
            gfx.rect(20f, VIEW_H - 46, viewW - 40, 18f, 0xDD101828.toInt())
            gfx.text(toast, viewW / 2, VIEW_H - 33, 8f, white, 1)
        }
    }

    /** A blinking yellow frame showing what the controller is pointing at. */
    private fun padFrame(gfx: Gfx, x: Float, y: Float, w: Float, h: Float) {
        val c = if ((time * 4).toInt() % 2 == 0) 0xFFFFD21F.toInt() else 0xFFFFF2A0.toInt()
        gfx.rect(x, y, w, 2f, c); gfx.rect(x, y + h - 2, w, 2f, c)
        gfx.rect(x, y, 2f, h, c); gfx.rect(x + w - 2, y, 2f, h, c)
    }

    private fun renderShop(gfx: Gfx) {
        gfx.rect(0f, 22f, viewW, VIEW_H - 22, 0xAA000000.toInt())
        val cw = shopCardW()
        val (left, _) = shopCard(0)
        gfx.rect(left - 6, 26f, cw * 3 + 20f, VIEW_H - 28f, 0xFF3A2410.toInt())
        gfx.rect(left - 4, 28f, cw * 3 + 16f, VIEW_H - 32f, 0xFFB98A52.toInt())
        val tw = cw * 3 / SHOP_TABS.size
        SHOP_TABS.forEachIndexed { i, n ->
            val tx = left + i * tw
            gfx.rect(tx + 1, 30f, tw - 2, 16f, if (i == shopTab) 0xFF7A4A20.toInt() else 0xFF9A6A3A.toInt())
            gfx.text(n, tx + tw / 2, 41f, 7f, if (i == shopTab) 0xFFFFF2C8.toInt() else 0xFFE0C8A0.toInt(), 1)
        }
        when (shopTab) {
            0 -> furniturePage().forEachIndexed { i, f ->
                val (cx, cy) = shopCard(i)
                val locked = clearedCount() < f.unlock
                shopCardBg(gfx, cx, cy, hasFurniture(f), !locked && !hasFurniture(f) && has(f.costs, f.coins))
                gfx.text(f.label, cx + 4, cy + 11, 7f, 0xFF2A1808.toInt())
                when {
                    hasFurniture(f) -> gfx.text("OWNED!", cx + 4, cy + 30, 8f, 0xFF1E4A1E.toInt())
                    locked -> gfx.text("LOCKED: beat ${f.unlock} levels", cx + 4, cy + 30, 5.5f, 0xFF8A1010.toInt())
                    else -> priceTag(gfx, cx + 4, cy + 21, f.costs, f.coins)
                }
                val dy = when (f) {
                    Furniture.RUG, Furniture.TOY_TRAIN -> 22f
                    Furniture.DISCO_BALL, Furniture.CHANDELIER, Furniture.WALL_CLOCK -> 52f
                    else -> 38f
                }
                if (f == Furniture.STAR_LIGHTS) {
                    for (k in 0 until 5) gfx.oval(cx + cw - 44f + k * 8f, cy + 20f + (k % 2) * 3f, 4f, 4f, solidRainbow(time + k * 0.2f, 0f))
                } else {
                    val pv = ScaledGfx(gfx, 0.3f, cx + cw - 36f - Homes.spot(f) * 0.3f, cy + dy - Homes.FLOOR_Y * 0.3f)
                    Homes.drawFurniture(pv, f, 0f, time)
                }
            }.also {
                val fl = furniturePage().firstOrNull()?.floor ?: 0
                gfx.shadowText("< PREV    ${if (fl == 0) "DOWNSTAIRS" else "FLOOR ${fl + 1}"}  (${shopPage + 1}/${shopPages()})    NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1)
                if (houseFloors == 1) gfx.shadowText("Build more floors (HOUSES tab) for even more furniture!", viewW / 2, VIEW_H - 20f, 6f, 0xFFFFF2C8.toInt(), 1)
            }
            6, 7 -> decorPage().forEachIndexed { i, d ->
                val (cx, cy) = shopCard(i)
                val n = decor.count { it.item == d }
                shopCardBg(gfx, cx, cy, false, coins >= d.coins)
                gfx.text(d.label, cx + 4, cy + 11, if (d.label.length > 14) 5.5f else 7f, 0xFF2A1808.toInt())
                priceTag(gfx, cx + 4, cy + 21, emptyList(), d.coins)
                if (n > 0) gfx.text("you have $n", cx + 4, cy + 37, 5f, 0xFF1E4A1E.toInt())
                // A little picture: scaled to fit the card.
                val k = minOf(0.32f, 40f / d.w)
                val oy = when (d.layer) {
                    1 -> cy + 4f - 40f * k // wall things hang from y = 40
                    2 -> cy + 22f - Homes.FLOOR_Y * k // flat things lie just below the floor line
                    else -> cy + 37f - Homes.FLOOR_Y * k
                }
                Decor.draw(ScaledGfx(gfx, k, cx + cw - 6f - d.w * k, oy), d, 0f, Homes.FLOOR_Y, time)
            }.also { gfx.shadowText("< PREV      PAGE ${shopPage + 1}/${shopPages()}      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1) }
            8 -> stylePage().forEachIndexed { i, it ->
                val (cx, cy) = shopCard(i)
                val owned = styleOwned(it)
                val worn = styleWorn(it)
                shopCardBg(gfx, cx, cy, worn, !owned && coins >= styleCost(it))
                gfx.text(styleLabel(it), cx + 4, cy + 11, 6.5f, 0xFF2A1808.toInt())
                when {
                    worn -> gfx.text(if (it is MonCostume) "WEARING (tap: off)" else "WEARING!", cx + 4, cy + 30, 6f, 0xFF1E4A1E.toInt())
                    owned -> gfx.text("TAP TO WEAR", cx + 4, cy + 30, 6.5f, 0xFF1E4A1E.toInt())
                    else -> priceTag(gfx, cx + 4, cy + 21, emptyList(), styleCost(it))
                }
                val px = cx + cw - 20f
                when (it) {
                    is RoccoOutfit -> {
                        val sp = Outline.of(if (it == RoccoOutfit.CLASSIC) com.roccoquest.game.Sprites.bigStand else TeamArt.roccoOutfit(it, 0))
                        Style.hat(gfx, it.hat, px, cy + 12f, 12f, 1, time, behind = true)
                        gfx.sprite(sp, px - 8f, cy + 12f)
                        Style.hat(gfx, it.hat, px, cy + 12f, 12f, 1, time)
                    }
                    is BlockySkin -> {
                        gfx.sprite(TeamArt.blockySkin(it, false), px - 8f, cy + 12f)
                        Style.hat(gfx, it.hat, px, cy + 12f, 12f, 1, time)
                    }
                    is MonCostume -> {
                        TeamArt.mon(gfx, mon, px, cy + 36f, time, 1, false)
                        Style.drawCostume(gfx, mon, px, cy + 36f, 1, time, it)
                    }
                }
            }.also { gfx.shadowText("< PREV      PAGE ${shopPage + 1}/${shopPages()}      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1) }
            1 -> bedPage().forEachIndexed { i, b ->
                val (cx, cy) = shopCard(i)
                val owned = ownsBed(b)
                shopCardBg(gfx, cx, cy, owned, !owned && coins >= b.coins)
                gfx.text(b.label, cx + 4, cy + 11, 7f, 0xFF2A1808.toInt())
                when {
                    owned && bedStyle == b && hasBed() -> gfx.text("IN YOUR ROOM", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt())
                    owned -> gfx.text("TAP TO USE", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt())
                    else -> priceTag(gfx, cx + 4, cy + 21, emptyList(), b.coins)
                }
                Homes.drawBed(ScaledGfx(gfx, 0.5f, cx + cw - 34f, cy + 38f - Homes.FLOOR_Y * 0.5f), b, 0f)
            }.also { gfx.shadowText("< PREV      PAGE ${shopPage + 1}/${shopPages()}      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1) }
            2 -> {
                Plushies.all.drop(shopPage * PLUSH_PER_PAGE).take(PLUSH_PER_PAGE).forEachIndexed { i, p ->
                    val (cx, cy) = shopCard(i)
                    val owned = hasPlushie(p)
                    shopCardBg(gfx, cx, cy, owned, !owned && coins >= p.price)
                    gfx.text(p.name, cx + 4, cy + 11, if (p.name.length > 14) 5.5f else 7f, 0xFF2A1808.toInt())
                    if (owned) gfx.text("GOT IT!", cx + 4, cy + 30, 8f, 0xFF1E4A1E.toInt()) else priceTag(gfx, cx + 4, cy + 21, emptyList(), p.price)
                    Plushies.draw(this, gfx, p, cx + cw - 16f, cy + 38f, 22f)
                }
                gfx.shadowText("< PREV      PAGE ${shopPage + 1}/${shopPages()}      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1)
            }
            4 -> Homes.PAINTS.forEachIndexed { i, p ->
                val (cx, cy) = shopCard(i)
                val mine = houseColor == i
                shopCardBg(gfx, cx, cy, mine, !mine && coins >= PAINT_COST)
                gfx.text(Homes.PAINT_NAMES[i], cx + 4, cy + 11, 7f, 0xFF2A1808.toInt())
                when {
                    mine -> gfx.text("YOUR COLOR", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt())
                    i == 0 -> gfx.text("FREE", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt())
                    else -> priceTag(gfx, cx + 4, cy + 21, emptyList(), PAINT_COST)
                }
                Homes.drawHouse(ScaledGfx(gfx, 0.32f, cx + cw - 30f, cy + 6f), houseType, 0f, 72f, time, p)
            }.also {
                // Moving the whole house to another planet.
                val (cx, cy) = shopCard(Homes.PAINTS.size)
                shopCardBg(gfx, cx, cy, false, true)
                gfx.text("MOVE TO A PLANET", cx + 4, cy + 11, 6.5f, 0xFF2A1808.toInt())
                gfx.text("Now: ${homePlanet.label}", cx + 4, cy + 26, 5.5f, 0xFF1E4A1E.toInt())
                gfx.oval(cx + cw - 30f, cy + 8f, 24f, 24f, homePlanet.ground); gfx.oval(cx + cw - 26f, cy + 12f, 9f, 7f, homePlanet.hill1)
            }
            5 -> {
                val (cx, cy) = shopCard(0)
                gfx.rect(cx, cy, cw * 3 + 8f, 84f, if (coins >= STICKER_PACK_COST) 0xFFE8C88A.toInt() else 0xFFA8885A.toInt())
                gfx.text("STICKER PACK: 3 new stickers!", cx + 6, cy + 14, 8f, 0xFF2A1808.toInt())
                priceTag(gfx, cx + 6, cy + 22, emptyList(), STICKER_PACK_COST)
                gfx.text("Your sticker book: $stickerCount / ${Stickers.all.size}", cx + 6, cy + 46, 7f, 0xFF2A1808.toInt())
                gfx.text("Every sticker comes in NORMAL, SILVER, GOLD, RAINBOW and MIDNIGHT!", cx + 6, cy + 58, 5.5f, 0xFF2A1808.toInt())
                gfx.text("Tap here to buy a pack.", cx + 6, cy + 72, 6f, 0xFF1E4A1E.toInt())
                for (k in 0 until 3) Stickers.drawCard(this, gfx, Stickers.BASE * (k + 1) + k * 7, cx + cw * 3 - 86f + k * 30f, cy + 6f, 26f, 34f, true, false)
            }
            else -> housePage().forEachIndexed { i, t ->
                val (cx, cy) = shopCard(i)
                val mine = houseType == t
                shopCardBg(gfx, cx, cy, mine, !mine && has(t.costs, t.coins))
                gfx.text(t.label, cx + 4, cy + 11, 7f, 0xFF2A1808.toInt())
                if (mine) gfx.text("YOU LIVE HERE", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt()) else priceTag(gfx, cx + 4, cy + 21, t.costs, t.coins)
                Homes.drawHouse(ScaledGfx(gfx, 0.32f, cx + cw - 30f, cy + 6f), t, 0f, 72f, time)
            }.also {
                gfx.shadowText("< PREV      PAGE ${shopPage + 1}/${shopPages()}      NEXT >", viewW / 2, VIEW_H - 8f, 8f, white, 1)
                val (cx, cy) = shopCard(HOUSES_PER_PAGE)
                val full = houseFloors >= Homes.MAX_FLOORS
                val (costs, c) = floorCost()
                shopCardBg(gfx, cx, cy, full, !full && has(costs, c))
                gfx.text("UPSTAIRS + STAIRS", cx + 4, cy + 11, 6.5f, 0xFF2A1808.toInt())
                if (full) gfx.text("SO TALL!", cx + 4, cy + 30, 7f, 0xFF1E4A1E.toInt()) else priceTag(gfx, cx + 4, cy + 21, costs, c)
                Homes.drawHouse(ScaledGfx(gfx, 0.22f, cx + cw - 22f, cy + 6f), houseType, 0f, 150f, time, housePaint, minOf(houseFloors + 1, Homes.MAX_FLOORS))
                val (ex, ey) = shopCard(HOUSES_PER_PAGE + 1)
                shopCardBg(gfx, ex, ey, hasElevator, !hasElevator && has(ELEVATOR_ORES, ELEVATOR_COST))
                gfx.text("ELEVATOR", ex + 4, ey + 11, 7f, 0xFF2A1808.toInt())
                if (hasElevator) gfx.text("DING! GOT IT", ex + 4, ey + 30, 7f, 0xFF1E4A1E.toInt()) else priceTag(gfx, ex + 4, ey + 21, ELEVATOR_ORES, ELEVATOR_COST)
                Homes.drawElevator(ScaledGfx(gfx, 0.4f, ex + cw - 18f, ey + 2f), 0f, time, 70f)
            }
        }
        if (padConnected) { val (fx, fy) = shopCard(shopCursor); padFrame(gfx, fx - 2, fy - 2, shopCardW() + 4, 44f) }
        for (i in shopItems().indices) if (picked("shop:$shopTab:$shopPage:$i")) {
            val (fx, fy) = shopCard(i)
            padFrame(gfx, fx - 2, fy - 2, (if (shopTab == 5) shopCardW() * 3 + 8f else shopCardW()) + 4, if (shopTab == 5) 88f else 44f)
            gfx.shadowText("TAP AGAIN TO BUY", fx + shopCardW() / 2, fy + 46f, 6f, 0xFFFFE14D.toInt(), 1)
        }
    }

    private fun shopCardBg(gfx: Gfx, cx: Float, cy: Float, owned: Boolean, can: Boolean) {
        gfx.rect(cx, cy, shopCardW(), 40f, if (owned) 0xFF7A9A5A.toInt() else if (can) 0xFFE8C88A.toInt() else 0xFFA8885A.toInt())
    }

    private fun priceTag(gfx: Gfx, x0: Float, y: Float, costs: List<Pair<Ore, Int>>, coinsNeeded: Int) {
        var x = x0
        if (coinsNeeded > 0) {
            gfx.sprite(com.roccoquest.game.Sprites.coin, x, y, w = 7f, h = 10f)
            gfx.text("$coinsNeeded", x + 9, y + 8, 7f, if (coins >= coinsNeeded) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
            x += 26f
        }
        for ((o, n) in costs) {
            TeamArt.oreIcon(gfx, o, x, y, 9f)
            gfx.text("$n", x + 11, y + 8, 7f, if (inventory[o.ordinal] >= n) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
            x += 24f
        }
    }

    /** The PLUSHIE BOOK: all the plushies, 25 to a page. */
    private fun renderPlushBook(gfx: Gfx, overlay: Boolean) {
        gfx.rect(0f, if (overlay) 22f else 0f, viewW, VIEW_H, 0xEE2A1A30.toInt())
        for (k in 0 until 25) {
            val id = bookPage * 25 + k
            if (id >= Plushies.all.size) break
            val p = Plushies.all[id]
            val (bx, by) = bookCard(k)
            val owned = hasPlushie(p)
            gfx.rect(bx, by, bookW(), 34f, if (owned) 0xFFFFE8F2.toInt() else 0xFF4A3A5A.toInt())
            if (owned) Plushies.draw(this, gfx, p, bx + bookW() / 2, by + 26f, 20f)
            else gfx.text("?", bx + bookW() / 2, by + 22f, 12f, 0x66FFFFFF, 1)
            gfx.text(if (owned) p.name else "#${id + 1}", bx + bookW() / 2, by + 32f, if (owned && p.name.length > 12) 4f else 5f, if (owned) 0xFF5A2A4A.toInt() else 0x99FFFFFF.toInt(), 1)
        }
        gfx.shadowText("< PREV     PLUSHIE BOOK  page ${bookPage + 1}/$PLUSH_PAGES  ($plushieCount/${Plushies.all.size})     NEXT >", viewW / 2, VIEW_H - 8f, 8f, 0xFFFF9AD0.toInt(), 1)
    }

    // ======================================================================== Earthquakes

    /** Every fourth level shakes (but not boss fights, underwater or up in the clouds). */
    private fun isQuakeLevel(index: Int): Boolean {
        val d = Levels.all[index]
        // Every fourth level (it used to be every other one, which got too wild).
        return index % 4 == 1 && d.shoreX < 0 && d.place != Place.SKY && d.rows.none { r -> r.any { it in BOSS_CHARS } }
    }

    private fun updateQuake(dt: Float) {
        if (quakeWarn < 0f) {
            quakeT -= dt
            if (quakeT <= 0f) startQuake()
            return
        }
        quakeWarn -= dt
        shake = max(shake, 0.12f)
        if (quakeWarn <= 0f) {
            collapse()
            quakeWarn = -1f
            quakeT = 20f + Random.nextFloat() * 10f
        }
    }

    /** The top of the ground in column [tx], or -1 if it isn't plain ground the quake can break. */
    private fun surfaceRow(tx: Int): Int {
        if (tx < 1 || tx >= level.w - 1) return -1
        val y = (3 until ROWS).firstOrNull { Tile.solid(level[tx, it]) || level[tx, it] == Tile.RAIL || level[tx, it] == Tile.SPIKES } ?: return -1
        val t = level[tx, y]
        if (t != Tile.GROUND && t != Tile.DIRT) return -1
        return y
    }

    private fun isPit(tx: Int) = (3 until ROWS).none { Tile.solid(level[tx, it]) }

    private fun startQuake() {
        val blocked = things.filter { it is Checkpoint || it is Goal || it is House || it is Bed || it is Portal || it is Villager || it is Minecart }
            .map { tileOf(it.cx) }
        fun ok(c: Int): Boolean {
            if (c !in 2 until level.w - 3) return false
            if (abs(c - tileOf(respawnX)) < 3) return false
            if (blocked.any { abs(it - c) <= 3 }) return false
            if (surfaceRow(c) < 0 || surfaceRow(c + 1) < 0) return false
            return !isPit(c - 1) && !isPit(c + 2) && !isPit(c - 2) && !isPit(c + 3)
        }
        quakeCols.clear()
        val first = tileOf(camX)
        val last = tileOf(camX + viewW) - 2
        // One crack right under the team (so you have to move!) and a couple more nearby.
        val starts = ArrayList<Int>()
        val under = tileOf(leader.cx)
        if (ok(under)) starts += under
        repeat(12) {
            if (starts.size >= 3 || last <= first) return@repeat
            val c = first + Random.nextInt(last - first + 1)
            if (ok(c) && starts.none { abs(it - c) < 5 }) starts += c
        }
        for (c in starts) { quakeCols += c; quakeCols += c + 1 }
        if (quakeCols.isEmpty()) { quakeT = 6f; return }
        quakeWarn = QUAKE_WARN
        shake = 0.6f
        sfx(Sound.BOSS_FIRE)
        bannerTitle = "EARTHQUAKE!"
        bannerSub = "Get off the red cracks before the ground caves in!"
        bannerT = 1.8f
    }

    private fun collapse() {
        for (c in quakeCols) {
            val top = surfaceRow(c)
            if (top < 0) continue
            for (y in top until ROWS) {
                level[c, y] = Tile.EMPTY
                if (y < top + 2) debris(c, y, 0xFF8A5A2A.toInt(), 3)
            }
        }
        sfx(Sound.BREAK)
        shake = 0.8f
        // Don't respawn anyone over a brand new pit.
        safeX = standX(safeX, safeY) ?: safeX
        respawnX = standX(respawnX, respawnY) ?: respawnX
        quakeCols.clear()
    }

    /** Red flashing cracks where the ground is about to go, and boulders crashing down at the end. */
    private fun drawQuake(gfx: Gfx, ox: Float) {
        val flash = (time * 8).toInt() % 2 == 0
        for (c in quakeCols) {
            val top = surfaceRow(c)
            if (top < 0) continue
            val x = c * TILE + ox
            val y = top * TILE.toFloat()
            gfx.rect(x, y, TILE.toFloat(), TILE.toFloat(), if (flash) 0x88FF2020.toInt() else 0x44FF2020)
            gfx.poly(floatArrayOf(x + 3, x + 8, x + 6, x + 12, x + 9, x + 4), floatArrayOf(y, y + 6, y + 9, y + 16, y + 9, y + 7), 0xFF2A0A0A.toInt())
            if (c % 2 == 0) {
                gfx.shadowText("!", x + TILE, y - 6 + sin(time * 10) * 2, 10f, 0xFFFF3030.toInt(), 1)
                // A boulder falls during the last moment.
                val p = 1f - (quakeWarn / 0.9f)
                if (p in 0f..1f) {
                    val by = -20f + p * (y + 20f) - 14f
                    gfx.oval(x + 2, by, 28f, 24f, 0xFF4A3A2A.toInt())
                    gfx.oval(x + 6, by + 3, 18f, 14f, 0xFF7A6A5A.toInt())
                }
            }
        }
    }

    // ======================================================================== Sunset bonus rooms

    private fun enterPortal(p: Portal) {
        if (dino != null) dismount()
        // A minecart or cannon stays behind in the level: sitting in one in the bonus room, nobody could move.
        riding?.let { leaveCart(it, false) }
        inCannon?.let { it.loaded = false; inCannon = null }
        p.used = true
        away = Away(
            level, ArrayList(foes), ArrayList(things), ArrayList(frogSpots), goal, house, bed,
            respawnX, respawnY, p.cx - 6f, p.bottom,
        )
        level = Level(Levels.bonusRoom)
        foes.clear(); things.clear(); pending.clear(); frogSpots.clear()
        goal = null; house = null; bed = null; frog = null; camLock = null
        for (ty in 0 until ROWS) for (tx in 0 until level.w) {
            val px = tx * TILE.toFloat()
            val bottom = (ty + 1) * TILE.toFloat()
            when (level.def.rows[ty][tx]) {
                '@' -> { respawnX = px; respawnY = bottom }
                'c' -> things += Coin(px, ty * TILE.toFloat())
                't' -> things += Chest(px, bottom)
                'P' -> things += Portal(px, bottom, exit = true)
            }
        }
        placeTeam(respawnX, respawnY)
        snapCamera()
        portalPending = null
        irisOpen(IrisFocus.HERO)
        bonusT = BONUS_TIME
        sfx(Sound.PORTAL)
        bannerTitle = "SUNSET BONUS!"
        bannerSub = "Grab the coins, mine the new materials, open the chest!"
        bannerT = 2.5f
        sound.sayAs("Whoa! A secret bonus room!", Voice.HERO)
    }

    private fun exitBonus() {
        val a = away ?: return
        away = null
        bonusT = 0f
        level = a.level
        foes.clear(); foes += a.foes
        things.clear(); things += a.things.filter { !(it is Portal && it.used) }
        pending.clear()
        frogSpots.clear(); frogSpots += a.frogSpots
        goal = a.goal; house = a.house; bed = a.bed
        respawnX = a.respawnX; respawnY = a.respawnY
        placeTeam(a.backX, a.backY)
        snapCamera()
        portalPending = null
        irisOpen(IrisFocus.HERO)
        sfx(Sound.PORTAL)
        toast("Back to ${level.def.name}!")
    }

    /** The treasure chest: some of every new material, plus one special surprise. */
    private fun openChest(c: Chest) {
        c.open = true
        sfx(Sound.ONEUP)
        for (o in listOf(Ore.RUBY, Ore.SAPPHIRE, Ore.OBSIDIAN)) inventory[o.ordinal] += 1
        repeat(10) { particles += Sparkle(c.cx, c.y, Random.nextFloat() * 120f - 60f, -100f - Random.nextFloat() * 80f, Portal.sunset(Random.nextFloat())) }
        val prize = when (Random.nextInt(6)) {
            0 -> { startStar(); "a SUPER STAR" }
            1 -> { tnt += 3; "3 TNT" }
            2 -> { coins += 10; "10 COINS" }
            3 -> { blackFlowers++; "a BLACK FLOWER" }
            4 -> { hearts = MAX_HEARTS; armor = min(MAX_ARMOR, armor + 2); "full hearts and 2 armor" }
            else -> { for (o in listOf(Ore.RUBY, Ore.SAPPHIRE, Ore.OBSIDIAN)) inventory[o.ordinal] += 1; "EXTRA materials" }
        }
        toast("TREASURE! Ruby, sapphire, obsidian AND $prize!")
        if (Random.nextInt(2) == 0) givePlushie()
        sound.sayAs("Treasure! You got $prize!", Voice.HERO)
    }

    /** A soft shadow on the ground under someone's feet. */
    private fun softShadow(gfx: Gfx, cx: Float, bottom: Float, w: Float) {
        gfx.oval(cx - w * 0.6f, bottom - 2f, w * 1.2f, 4f, 0x33000000)
    }

    /** A smooth sky: [top] color at the top fading to [bottom] at the horizon (a real gradient, no stripes). */
    private fun sky(gfx: Gfx, top: Int, bottom: Int) = gfx.gradient(0f, 0f, viewW, VIEW_H, top, bottom)

    private fun renderBackground(gfx: Gfx, cam: Float, scenery: Boolean = true) {
        if (wonder || state == State.VICTORY) {
            gfx.gradientStops(0f, 0f, viewW, VIEW_H, *IntArray(7) { solidRainbow(time * 0.2f, it / 7f) })
            // Wonder bosses tint the sky purple and green.
            val b = boss
            val wonderBoss = (b is KragJr && b.wonderStyle) || (b is KingKrag && b.wonderStyle)
            gfx.rect(0f, 0f, viewW, VIEW_H, if (wonderBoss) argb(90, if ((time * 2).toInt() % 2 == 0) 0x8A3AD8 else 0x2EB84A) else 0x66FFFFFF)
            return
        }
        when (level.def.place) {
            Place.HILLS, Place.JUNGLE -> {
                val jungle = level.def.place == Place.JUNGLE
                if (jungle) sky(gfx, 0xFF3EA878.toInt(), 0xFFC8F0C8.toInt()) else sky(gfx, 0xFF3A86F0.toInt(), 0xFFC8ECFF.toInt())
                if (!scenery) return
                layer(cam, 0.2f, 260f) { i, x ->
                    gfx.oval(x, 150f - (i % 3) * 18f, 220f, 160f, if (jungle) 0xFF3E8A4A.toInt() else 0xFF7FCB6A.toInt())
                }
                layer(cam, 0.35f, 180f) { i, x ->
                    if (jungle) {
                        // Giant mushrooms
                        gfx.rect(x + 40, 150f, 12f, 60f, 0xFFF0E0C0.toInt())
                        gfx.oval(x + 16, 128f - (i % 2) * 12, 60f, 34f, if (i % 2 == 0) 0xFFE53A3A.toInt() else 0xFF8A3AD8.toInt())
                        gfx.oval(x + 30, 136f - (i % 2) * 12, 8f, 6f, white)
                    } else {
                        gfx.rect(x + 40, 170f, 10f, 40f, 0xFF6B4423.toInt())
                        gfx.rect(x + 25, 140f - (i % 2) * 10, 40f, 34f, 0xFF3E9A3A.toInt())
                    }
                }
                layer(cam, 0.1f, 200f) { i, x -> cloud(gfx, x + 30, 30f + (i % 3) * 22f) }
            }
            Place.DESERT -> {
                sky(gfx, 0xFFFF7A4A.toInt(), 0xFFFFE4A8.toInt())
                gfx.oval(viewW * 0.7f, 30f, 40f, 40f, 0xFFFFF0A0.toInt())
                if (!scenery) return
                layer(cam, 0.2f, 240f) { i, x ->
                    gfx.poly(floatArrayOf(x, x + 70, x + 140), floatArrayOf(200f, 120f - (i % 2) * 20, 200f), 0xFFD88A4A.toInt())
                }
                layer(cam, 0.4f, 170f) { _, x ->
                    gfx.rect(x + 60, 160f, 8f, 50f, 0xFF3E9A3A.toInt())
                    gfx.rect(x + 52, 172f, 8f, 4f, 0xFF3E9A3A.toInt())
                    gfx.rect(x + 50, 160f, 4f, 16f, 0xFF3E9A3A.toInt())
                }
            }
            Place.SNOW -> {
                sky(gfx, 0xFF6A9CE0.toInt(), 0xFFEAF4FF.toInt())
                if (scenery) layer(cam, 0.2f, 220f) { i, x ->
                    gfx.poly(floatArrayOf(x, x + 90, x + 180), floatArrayOf(210f, 90f - (i % 3) * 15, 210f), 0xFF8AA8C8.toInt())
                    gfx.poly(floatArrayOf(x + 70, x + 90, x + 110), floatArrayOf(110f - (i % 3) * 15, 90f - (i % 3) * 15, 110f - (i % 3) * 15), white)
                }
                for (i in 0 until 30) {
                    val fx = (i * 73f + time * 15f - cam * 0.5f) % viewW
                    val fy = (i * 37f + time * 30f) % VIEW_H
                    gfx.oval((fx + viewW) % viewW, fy, 2f, 2f, white)
                }
            }
            Place.CAVE -> {
                sky(gfx, 0xFF0C0A16.toInt(), 0xFF2E2844.toInt())
                if (scenery) layer(cam, 0.3f, 90f) { i, x ->
                    gfx.poly(floatArrayOf(x, x + 18, x + 9), floatArrayOf(32f, 32f, 60f + (i % 4) * 14f), 0xFF2E2840.toInt())
                    if (i % 3 == 0) gfx.oval(x + 40, 120f + (i % 5) * 12f, 3f, 3f, Ore.entries[i % Ore.entries.size].color)
                }
            }
            Place.SKY -> {
                sky(gfx, 0xFF4AA4FF.toInt(), 0xFFE0F4FF.toInt())
                if (!scenery) return
                layer(cam, 0.15f, 150f) { i, x -> cloud(gfx, x, 40f + (i % 4) * 30f) }
                layer(cam, 0.3f, 210f) { i, x -> cloud(gfx, x + 20, 170f + (i % 2) * 20f) }
            }
            Place.WATER -> {
                gfx.gradient(0f, 0f, viewW, 32f, 0xFF6AB8F0.toInt(), 0xFFB8E4FF.toInt())
                gfx.gradientStops(0f, 32f, viewW, VIEW_H - 32f, 0xFF2A78C0.toInt(), 0xFF1E5A9A.toInt(), 0xFF123C6E.toInt())
                // Sunbeams shining down through the water
                for (k in 0 until 4) {
                    val bx = (k * 150f - cam * 0.1f).mod(viewW + 100f) - 50f
                    gfx.poly(floatArrayOf(bx, bx + 24f, bx + 70f, bx + 30f), floatArrayOf(32f, 32f, 220f, 220f), 0x14FFFFFF)
                }
                if (scenery) layer(cam, 0.3f, 110f) { i, x ->
                    // Swaying seaweed and coral
                    for (k in 0 until 4) gfx.oval(x + 20 + sin(time * 2 + k + i) * 3, 200f - k * 12, 6f, 14f, 0xFF2E9E5A.toInt())
                    gfx.oval(x + 60, 196f, 22f, 16f, if (i % 2 == 0) 0xFFE86A8A.toInt() else 0xFFFF9A4A.toInt())
                }
                layer(cam, 0.15f, 70f) { i, x ->
                    val by = (200f - (time * 25f + i * 37f) % 170f)
                    gfx.oval(x, by, 4f, 4f, 0x66BFE8FF)
                }
            }
            Place.NIGHT -> {
                sky(gfx, 0xFF060A22.toInt(), 0xFF2E2A5C.toInt())
                for (i in 0 until 40) gfx.rect((i * 97f - cam * 0.05f).mod(viewW), (i * 53f) % 150f, 1.5f, 1.5f, white)
                gfx.oval(viewW * 0.75f, 24f, 28f, 28f, 0xFFF0F0D0.toInt())
                if (scenery) layer(cam, 0.25f, 200f) { i, x ->
                    gfx.oval(x, 160f - (i % 3) * 12f, 220f, 140f, 0xFF1E2A4A.toInt())
                }
            }
            Place.DEEP -> {
                sky(gfx, 0xFF02060A.toInt(), 0xFF0C2630.toInt())
                if (scenery) layer(cam, 0.3f, 80f) { i, x ->
                    // Glowing sculk
                    val glow = (120 + sin(time * 2 + i) * 80).toInt().coerceIn(0, 255)
                    gfx.oval(x + 10, 190f - (i % 3) * 30f, 10f, 6f, argb(glow, 0x2AE8E0))
                    gfx.rect(x + 40, 40f, 2f, 30f + (i % 4) * 10, 0xFF0E2A34.toInt())
                }
            }
            Place.SUNSET -> Sunset.drawSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.BLIZZARD -> {
                sky(gfx, 0xFF56688A.toInt(), 0xFFC0CEDE.toInt())
                if (scenery) layer(cam, 0.2f, 220f) { i, x ->
                    gfx.poly(floatArrayOf(x, x + 90, x + 180), floatArrayOf(210f, 100f - (i % 3) * 15, 210f), 0xFF6A7C94.toInt())
                    gfx.poly(floatArrayOf(x + 70, x + 90, x + 110), floatArrayOf(120f - (i % 3) * 15, 100f - (i % 3) * 15, 120f - (i % 3) * 15), white)
                }
                // Snow blowing sideways in the wind.
                for (i in 0 until 45) {
                    val fx = (i * 73f - time * 140f - cam * 0.6f).mod(viewW + 20f) - 10f
                    val fy = (i * 37f + time * 40f + i * i) % VIEW_H
                    gfx.rect(fx, fy, 6f, 1.5f, 0xCCFFFFFF.toInt())
                }
            }
            Place.AURORA -> {
                sky(gfx, 0xFF040A18.toInt(), 0xFF1E3458.toInt())
                for (i in 0 until 30) gfx.rect((i * 97f - cam * 0.05f).mod(viewW), (i * 53f) % 120f, 1.5f, 1.5f, white)
                // The northern lights: wavy green and purple curtains.
                for (band in 0 until 3) {
                    val n = 12
                    val xs = FloatArray(n * 2)
                    val ys = FloatArray(n * 2)
                    for (k in 0 until n) {
                        val x = k * viewW / (n - 1)
                        val y = 40f + band * 18f + sin(time * 0.8f + k * 0.6f + band) * 10f
                        xs[k] = x; ys[k] = y
                        xs[n * 2 - 1 - k] = x; ys[n * 2 - 1 - k] = y + 26f
                    }
                    gfx.poly(xs, ys, if (band == 1) 0x44C870FF else 0x553CF0A0)
                }
                if (scenery) layer(cam, 0.25f, 200f) { i, x -> gfx.oval(x, 165f - (i % 3) * 12f, 220f, 140f, 0xFFDDEEFF.toInt()) }
            }
            Place.CANDY -> {
                sky(gfx, 0xFFFF9AC8.toInt(), 0xFFFFF0F8.toInt())
                if (!scenery) return
                layer(cam, 0.15f, 170f) { i, x -> cloud(gfx, x, 30f + (i % 3) * 25f) }
                layer(cam, 0.3f, 130f) { i, x ->
                    // Gumdrop hills and lollipop trees
                    gfx.oval(x, 170f - (i % 2) * 14f, 120f, 90f, if (i % 2 == 0) 0xFFB8F0C8.toInt() else 0xFFFFE0A0.toInt())
                    gfx.rect(x + 60, 110f, 4f, 70f, 0xFFF4F4F4.toInt())
                    gfx.oval(x + 46, 86f, 32f, 32f, listOf(0xFFFF6A9A, 0xFF6AC8FF, 0xFFFFC82A)[i % 3].toInt())
                    gfx.oval(x + 54, 94f, 16f, 16f, 0xFFFFFFFF.toInt())
                    gfx.oval(x + 58, 98f, 8f, 8f, listOf(0xFFFF6A9A, 0xFF6AC8FF, 0xFFFFC82A)[i % 3].toInt())
                }
            }
            Place.SHIP -> SeaArt.seaSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.TOYS, Place.FUNGI, Place.MOON, Place.STATION, Place.ORBIT -> GalaxyArt.drawSky(gfx, level.def.place, viewW, VIEW_H, cam, time, scenery)
            Place.RAINBOW -> SeaArt.space(gfx, viewW, VIEW_H, cam, time)
            Place.PREHISTORIC -> DinoArt.drawSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.WONDER -> WonderArt.drawSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.CITY -> CityArt.drawSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.FOOD -> FoodArt.drawSky(gfx, viewW, VIEW_H, cam, time, scenery)
            Place.MARS, Place.ICE_PLANET, Place.CANDY_PLANET, Place.JUNGLE_PLANET, Place.RING_PLANET, Place.LAVA_PLANET, Place.CRYSTAL_PLANET ->
                PlanetArt.drawSky(gfx, level.def.place, viewW, VIEW_H, cam, time, scenery)
            Place.END -> {
                sky(gfx, 0xFF04020A.toInt(), 0xFF1E1030.toInt())
                for (i in 0 until 30) gfx.rect((i * 89f - cam * 0.03f).mod(viewW), (i * 41f) % 200f, 1.5f, 1.5f, 0xFFE0D0FF.toInt())
                if (scenery) layer(cam, 0.2f, 160f) { i, x ->
                    gfx.rect(x + 40, 90f - (i % 3) * 20f, 24f, 160f, 0xFF1A1028.toInt())
                }
            }
            Place.CASTLE, Place.VOLCANO -> {
                val volcano = level.def.place == Place.VOLCANO
                if (volcano) gfx.gradient(0f, 0f, viewW, VIEW_H, 0xFF1E0804.toInt(), 0xFF6A2410.toInt())
                else gfx.gradient(0f, 0f, viewW, VIEW_H, 0xFF14060A.toInt(), 0xFF3A141A.toInt())
                if (!scenery) return
                if (volcano) {
                    layer(cam, 0.2f, 260f) { _, x ->
                        gfx.poly(floatArrayOf(x, x + 100, x + 200), floatArrayOf(220f, 90f, 220f), 0xFF5A2A18.toInt())
                        gfx.oval(x + 88, 84f, 24f, 12f, 0xFFFF6A00.toInt())
                    }
                    gfx.rect(0f, 200f, viewW, 40f, 0x55FF6A00)
                } else {
                    layer(cam, 0.3f, 120f) { i, x ->
                        gfx.rect(x + 20, 60f, 30f, 60f, 0xFF3A1A1E.toInt())
                        gfx.rect(x + 30, 75f, 10f, 16f, if (i % 2 == 0) 0xFFFF8A00.toInt() else 0xFF5A2A20.toInt())
                    }
                }
            }
        }
    }

    private inline fun layer(cam: Float, factor: Float, spacing: Float, draw: (Int, Float) -> Unit) {
        val off = cam * factor
        val first = (off / spacing).toInt() - 1
        val last = ((off + viewW) / spacing).toInt() + 1
        for (i in first..last) draw(i and 0xFFFF, i * spacing - off)
    }

    private fun cloud(gfx: Gfx, x: Float, y: Float) {
        gfx.oval(x, y, 50f, 20f, white)
        gfx.oval(x + 12, y - 10, 28f, 22f, white)
    }

    private fun renderTiles(gfx: Gfx, cam: Float) {
        val first = (cam / TILE).toInt() - 1
        val last = ((cam + viewW) / TILE).toInt() + 1
        val place = level.def.place
        val hopping = hopX[0] >= 0 || hopX[1] >= 0 || hopX[2] >= 0 || hopX[3] >= 0
        for (ty in 0 until ROWS) for (tx in first..last) {
            if (tx < 0 || tx >= level.w) continue
            val t = level[tx, ty]
            if (t == Tile.EMPTY) continue
            val under = level[tx, ty - 1].let { it == Tile.GROUND || it == Tile.DIRT }
            val s = when (t) {
                Tile.GROUND -> when (place) {
                    Place.CAVE -> Sprites.stone
                    Place.CASTLE, Place.VOLCANO -> Sprites.hardGrey
                    Place.WATER -> if (under) Sprites.sandstone else Sprites.sandTop
                    Place.DEEP -> TeamArt.deepStone
                    Place.END -> TeamArt.endStone
                    Place.DESERT -> if (under) Sprites.sandstone else Sprites.sandTop
                    Place.SNOW, Place.BLIZZARD, Place.AURORA -> if (under) Sprites.frozenDirt else Sprites.snowTop
                    Place.CANDY -> if (under) TeamArt.candyDirt else TeamArt.candyTop
                    Place.TOYS, Place.FUNGI, Place.MOON, Place.STATION, Place.ORBIT -> GalaxyArt.ground(place, under)
                    Place.MARS, Place.ICE_PLANET, Place.CANDY_PLANET, Place.JUNGLE_PLANET, Place.RING_PLANET, Place.LAVA_PLANET, Place.CRYSTAL_PLANET -> PlanetArt.ground(place, under)
                    Place.WONDER -> WonderArt.ground(under)
                    Place.CITY -> CityArt.ground(under, tx, ty)
                    Place.FOOD -> if (under) FoodArt.groundUnder else FoodArt.groundTop
                    else -> if (under) Sprites.dirt else Sprites.grassTop
                }
                Tile.DIRT -> Sprites.dirt
                Tile.BRICK -> if (place == Place.CAVE) Sprites.brickBlue else if (place == Place.FOOD) FoodArt.cheese else Sprites.brick
                Tile.QCOIN, Tile.QHEART, Tile.QSTAR, Tile.QPOWER -> if ((time * 3).toInt() % 3 == 0) Sprites.question2 else Sprites.question1
                Tile.QMYSTERY -> Sprites.question1
                Tile.USED -> Sprites.used
                Tile.HARD -> when (place) {
                    Place.CASTLE, Place.VOLCANO, Place.STATION, Place.CITY -> Sprites.hardGrey
                    Place.END, Place.DEEP -> TeamArt.obsidian
                    Place.FOOD -> FoodArt.toast
                    else -> Sprites.hard
                }
                Tile.RAIL -> { TeamArt.rail(gfx, tx * TILE - cam, (ty + 1) * TILE.toFloat()); null }
                Tile.SPIKES -> { TeamArt.spikes(gfx, tx * TILE - cam, (ty + 1) * TILE.toFloat()); null }
                Tile.VENT -> TeamArt.vent
                Tile.PLANK -> { SeaArt.plank(gfx, tx * TILE - cam, ty * TILE.toFloat(), level[tx, ty - 1] != Tile.PLANK, tx); null }
                Tile.MAST -> {
                    val top = level[tx, ty - 1] != Tile.MAST
                    val sail = !top && level[tx, ty - 2] != Tile.MAST
                    SeaArt.mast(gfx, tx * TILE - cam, ty * TILE.toFloat(), top, sail, time)
                    null
                }
                Tile.RAINBOW -> { SeaArt.rainbowTile(gfx, tx * TILE - cam, ty * TILE.toFloat(), time, tx); null }
                // (In the Food Kingdom the "lava" is hot tomato soup.)
                Tile.LAVA -> if (place == Place.FOOD) (if (level[tx, ty - 1] == Tile.LAVA) FoodArt.soupDeep else FoodArt.soupTop)
                    else if (level[tx, ty - 1] == Tile.LAVA) Sprites.lava else Sprites.lavaTop
                Tile.CLOUD -> Sprites.cloud
                else -> Tile.ore(t)?.let { TeamArt.ores[it] }
            } ?: continue
            val wob = if (wonder) sin(time * 4 + tx * 0.6f) * 2f else 0f
            val px = tx * TILE - cam
            val py = ty * TILE + wob + if (hopping) hopLift(tx, ty) else 0f
            gfx.sprite(s, px, py)
            // Mystery blocks shimmer in rainbow colors.
            if (t == Tile.QMYSTERY) gfx.rect(px, py, 16f, 16f, argb(110, com.roccoquest.game.rainbow(time, tx * 0.1f)))
            val crack = level.cracks[ty * level.w + tx]
            if (crack != null) {
                val f = crack.toFloat() / Tile.toughness(t).coerceAtLeast(1)
                val c = 0xCC101010.toInt()
                gfx.rect(px + 7, py + 2, 2f, 12f * f, c)
                gfx.rect(px + 3, py + 6, 8f * f, 2f, c)
                if (f > 0.5f) { gfx.rect(px + 10, py + 9, 4f, 2f, c); gfx.rect(px + 2, py + 11, 2f, 4f, c) }
            }
        }
    }

    private fun renderHud(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, 30f, 0x55000000)
        for (i in 0 until MAX_HEARTS) {
            TeamArt.heart(gfx, 6f + i * 12f, 4f, 10f, if (i < hearts) 0xFFE52521.toInt() else 0x66000000)
        }
        for (i in 0 until armor) TeamArt.shield(gfx, 6f + MAX_HEARTS * 12f + i * 9f, 3f, 8f)
        if (armorType != Armor.NONE) {
            // Armor durability bar under the hearts.
            val bw = MAX_HEARTS * 12f - 2
            gfx.rect(6f, 15f, bw, 3f, 0x88000000.toInt())
            gfx.rect(6f, 15f, bw * armorHp / armorType.durability, 3f, armorType.color)
        }
        gfx.sprite(Sprites.coin, 6f, 17f, w = 8f, h = 11f)
        gfx.shadowText("x$coins", 16f, 26f, 8f, white)
        gfx.shadowText("\u2605$score", 42f, 26f, 7f, 0xFFFFE14D.toInt())
        var x = max(112f, viewW * 0.25f)
        // Ten materials now: squeeze them in so they stop before the CRAFT button.
        // Only the materials you actually have, so the top of the screen stays tidy.
        val have = Ore.entries.filter { inventory[it.ordinal] > 0 }
        val step = min(25f, (viewW - 106f - x) / maxOf(1, have.size))
        // When there are lots of materials, shrink the icons and numbers so they never run into each other.
        val tight = step < 23f
        val icon = if (tight) 7f else 10f
        for (o in have) {
            val n = inventory[o.ordinal]
            val label = if (tight && n > 99) "99+" else n.toString()
            TeamArt.oreIcon(gfx, o, x, if (tight) 6.5f else 5f, icon)
            gfx.shadowText(label, x + icon + 1, 13f, if (tight) minOf(6f, (step - icon - 2) / (label.length * 0.62f)) else 7f, white)
            x += step
        }
        if (shieldType != Shield.NONE) {
            TeamArt.shieldIcon(gfx, 84f, 17f, 10f, shieldType)
            gfx.shadowText("$shieldHp", 94f, 26f, 7f, white)
        }
        val powerText = if (power == Power.NONE) "" else "${power.label} Lv${flowerLevel[power.ordinal]}"
        val starText = (if (away != null) "  •  BONUS ${bonusT.toInt() + 1}" else "") +
            (if (starT > 0) "  •  STAR ${starT.toInt() + 1}" else "") +
            (if (miniT > 0) "  •  MINI ${miniT.toInt() + 1}" else "") +
            (if (tanookiT > 0) "  •  TANOOKI ${tanookiT.toInt() + 1}" else "") +
            (if (metalT > 0) "  •  METAL ${metalT.toInt() + 1}" else "") +
            (if (ghostT > 0) "  •  BLUE CAP ${ghostT.toInt() + 1}" else "") +
            (if (wingT > 0) "  •  WINGS ${wingT.toInt() + 1}" else "") +
            (if (megaT > 0) "  •  MEGA ${megaT.toInt() + 1}" else "") +
            (if (wonderT > 0) "  •  WONDER ${wonderT.toInt() + 1}" else "") +
            (if (propT > 0) "  •  PROPELLER ${propT.toInt() + 1}" else "") +
            (captureKind?.let { "  •  ${it.label} ${captureT.toInt() + 1}" } ?: "")
        val swordText = if (sword != Sword.NONE) "  •  ${sword.label.removeSuffix(" SWORD")} SWORD ${swordHp * 100 / sword.durability}%" else ""
        val pickText = if (pickTier > 1) " ${pickHp * 100 / pickDurability(pickTier)}%" else ""
        gfx.shadowText("${TeamArt.pickName(pickTier)} PICK$pickText$swordText" + (if (powerText.isEmpty()) "" else "  •  $powerText") + "  •  ${mon.label} Lv${monLevel()}", max(112f, viewW * 0.25f), 26f, 7f, 0xFFDDEEFF.toInt())
        // Power-up timers get their own line so they never run under the buttons.
        // The level's 100 coins (not in bonus rooms): a gold star shows once you have the 100-COIN STAR here.
        val coinLine = if (away == null && showsLevelCoins()) {
            "COINS ${minOf(levelCoins, Levels.COINS_PER_LEVEL)}/${Levels.COINS_PER_LEVEL}" + (if (hasCoinStar(levelIndex)) " \u2605" else "")
        } else ""
        val timerLine = (if (coinLine.isEmpty()) "" else "$coinLine  •  ") + starText.removePrefix("  •  ")
        if (timerLine.isNotEmpty()) gfx.shadowText(timerLine.removeSuffix("  •  "), 6f, if (level.def.shoreX >= 0 && inWater(leader)) 54f else 41f, 7f, 0xFFFFE14D.toInt())

        if (level.def.shoreX >= 0 && inWater(leader)) {
            // Air meter: a row of bubbles under the HUD.
            val n = 10
            for (i in 0 until n) {
                val full = air / AIR_MAX * n > i
                gfx.oval(8f + i * 10f, 34f, 8f, 8f, if (full) 0xDDBFE8FF.toInt() else 0x44FFFFFF)
            }
            gfx.shadowText("AIR", 8f + n * 10f + 2, 41f, 7f, if (air < 8f && (time * 4).toInt() % 2 == 0) 0xFFFF6060.toInt() else white)
        }
        if (p2Joined) {
            // Player 2's tag: a little LUGO and P2.
            val tx = viewW - 128f
            gfx.rect(tx, 32f, 50f, 12f, 0x88000000.toInt())
            gfx.sprite(LugoArt.lugo(Power.NONE, 0), tx + 2f, 32.5f, w = 6f, h = 10.8f)
            gfx.shadowText("P2 LUGO", tx + 10f, 41.5f, 7f, LugoArt.GREEN)
        }
        val b = boss
        if (b != null && !bossDone && (b !is KragJr || b.engaged)) {
            if (b is KingKrag && b.inBones) {
                gfx.shadowText("...he's getting back up!", viewW / 2, 58f, 8f, 0xFFFFE8A0.toInt(), 1)
            }
            val name = when {
                b is KragJr && b.wonderStyle -> "WONDER KRAG JR."
                b is KragJr -> "KRAG JR."
                b is KingKrag && b.wonderStyle -> "WONDER KING KRAG"
                b is KingKrag && b.dry -> "DRY BONES KING KRAG"
                b is Warden && b.maxHp < 100 -> "WARDEN TWIN"
                b is Warden -> "THE WARDEN"
                b is EnderDragon -> "ENDER DRAGON"
                b is KingBooHoo -> "KING BOO-HOO"
                b is WitchBoss -> "WITCH WANDA"
                b is RockStarKrag -> "ROCK STAR KRAG"
                b is MechaKrag -> "MECHA KRAG"
                b is GalaxyKrag -> "GALAXY KRAG"
                b is NamedBoss -> b.bossName
                else -> "KING KRAG"
            }
            val wonderBoss = (b is KragJr && b.wonderStyle) || (b is KingKrag && b.wonderStyle)
            val bw = 140f
            val bx = viewW / 2 - bw / 2
            gfx.shadowText("$name  ${b.hp}/${b.maxHp}", viewW / 2, 40f, 8f, 0xFFFFB0A0.toInt(), 1)
            gfx.rect(bx - 1, 43f, bw + 2, 7f, 0xFF000000.toInt())
            gfx.rect(bx, 44f, bw * b.hp / b.maxHp, 5f, if (wonderBoss) solidRainbow(time) else 0xFFE53A1E.toInt())
        }
    }

    private fun renderCraft(gfx: Gfx) {
        gfx.rect(0f, 30f, viewW, VIEW_H - 30f, 0x88000000.toInt())
        val px = panelX()
        val pw = panelW()
        val rows = recipes()
        val rh = craftRowH()
        val ph = rowsTop - panelTop + rh * rows.size + 2
        gfx.rect(px - 2, panelTop - 2, pw + 4, ph + 4, 0xFF3A2410.toInt())
        gfx.rect(px, panelTop, pw, ph, 0xFFB98A52.toInt())
        gfx.shadowText("CRAFTING TABLE", px + pw / 2, panelTop + 14, 11f, 0xFFFFF2C8.toInt(), 1)
        gfx.oval(px + pw - 23, panelTop + 1, 18f, 18f, 0xFF8A1010.toInt())
        gfx.text("X", px + pw - 14, panelTop + 14, 10f, white, 1)
        // Tabs
        val tw = pw / TABS.size
        TABS.forEachIndexed { i, name ->
            val tx = px + i * tw
            gfx.rect(tx + 2, tabTop, tw - 4, 17f, if (i == craftTab) 0xFF7A4A20.toInt() else 0xFF9A6A3A.toInt())
            gfx.text(name, tx + tw / 2, tabTop + 12, 8f, if (i == craftTab) 0xFFFFF2C8.toInt() else 0xFFE0C8A0.toInt(), 1)
        }
        if (padConnected && rows.isNotEmpty()) padFrame(gfx, px + 1, rowsTop + craftCursor.coerceAtMost(rows.lastIndex) * rh, pw - 2, rh)
        for (i in rows.indices) if (picked("craft:$craftTab:$i")) padFrame(gfx, px + 1, rowsTop + i * rh, pw - 2, rh)
        rows.forEachIndexed { i, r ->
            val y = rowsTop + i * rh
            gfx.rect(px, y + rh - 1, pw, 1f, 0x55000000)
            when {
                r.icon != null -> gfx.sprite(TeamArt.flowerSprite(r.icon), px + 6, y + 5, w = 17f, h = 17f)
                r.kind == Kind.HEART -> TeamArt.heart(gfx, px + 8, y + 7, 13f, 0xFFE52521.toInt())
                r.kind == Kind.APPLE -> {
                    gfx.oval(px + 7, y + 7, 14f, 14f, 0xFFFFD21F.toInt())
                    gfx.rect(px + 13, y + 3, 2f, 5f, 0xFF7A4A20.toInt())
                    gfx.oval(px + 15, y + 3, 5f, 3f, 0xFF2EB84A.toInt())
                }
                r.kind == Kind.TNT -> {
                    gfx.rect(px + 6, y + 6, 16f, 15f, 0xFFE53A1E.toInt())
                    gfx.rect(px + 6, y + 11, 16f, 5f, white)
                    gfx.text("TNT", px + 14, y + 15.5f, 5f, 0xFF101010.toInt(), 1)
                }
                r.kind == Kind.STAR -> gfx.sprite(Sprites.star1, px + 6, y + 5, w = 17f, h = 17f)
                r.kind == Kind.HOUSE -> Homes.drawHouse(ScaledGfx(gfx, 0.28f, px + 3, y + 3), r.house, 4f, 72f, time)
                r.kind == Kind.BED -> TeamArt.bed(gfx, px + 2, y + 20)
                r.kind == Kind.SWORD -> TeamArt.sword(gfx, px + 7, y + 20, -0.8f, r.sword)
                r.kind == Kind.BOW -> drawBowIcon(gfx, px + 6, y + 4, r.bow)
                r.kind == Kind.BLACK -> TeamArt.blackFlower(gfx, px + 5, y + 3, 19f, time)
                r.kind == Kind.SHIELD -> TeamArt.shieldIcon(gfx, px + 7, y + 4, 15f, r.shield)
                r.kind == Kind.ARMOR -> {
                    val c = r.armor.color
                    gfx.rect(px + 8, y + 4, 12f, 5f, c)
                    gfx.rect(px + 6, y + 10, 16f, 9f, c)
                    gfx.rect(px + 9, y + 12, 3f, 2f, 0x88FFFFFF.toInt())
                }
                r.kind == Kind.MINI -> gfx.sprite(Sprites.miniMushroom, px + 8, y + 7, w = 12f, h = 12f)
                r.kind == Kind.TRAP -> TeamArt.spikes(gfx, px + 6, y + 20)
                else -> TeamArt.pickaxe(gfx, px + 9, y + 22, -0.9f, min(5, pickTier + 1))
            }
            gfx.text(r.title, px + 30, y + 12, 8f, 0xFF2A1808.toInt())
            gfx.text(r.note, px + 30, y + 22, 6f, 0xFF4A3018.toInt())
            // Costs, right to left before the button
            var cx = px + pw - 60f
            if (r.coinCost > 0) {
                cx -= 30f
                gfx.sprite(Sprites.coin, cx, y + 8, w = 8f, h = 11f)
                gfx.text("${r.coinCost}", cx + 10, y + 17, 7f, if (coins >= r.coinCost) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
            }
            for ((o, n) in r.costs.reversed()) {
                cx -= 30f
                TeamArt.oreIcon(gfx, o, cx, y + 8, 10f)
                gfx.text("$n", cx + 12, y + 17, 7f, if (inventory[o.ordinal] >= n) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
            }
            val bx = px + pw - 52
            // (At home, what's used right away in a level says so.)
            val levelOnly = homeCraft && r.kind in NOT_AT_HOME
            val color = when {
                !r.enabled || levelOnly -> 0xFF8A7A6A.toInt()
                r.button == "EQUIP" -> 0xFF2E6BE6.toInt()
                else -> 0xFF2EB84A.toInt()
            }
            gfx.rect(bx, y + 4, 46f, 19f, 0xFF2A1808.toInt())
            gfx.rect(bx + 1.5f, y + 5.5f, 43f, 16f, color)
            if (levelOnly) gfx.text("IN A LEVEL", bx + 23, y + 16.5f, 5.5f, white, 1)
            else gfx.text(r.button, bx + 23, y + 17, 8f, white, 1)
            gfx.text("${i + 1}", px + 2, y + 9, 5f, 0x88000000.toInt())
        }
    }

    /** The title screen shows level 1 scrolling slowly by. */
    fun prepareTitle() {
        if (level.def !== Levels.all[0]) level = Level(Levels.all[0])
        camX = time * 20f % (level.w * TILE - viewW)
    }

    /** With [drawWorld] false only the words and buttons are drawn (Team Up! 3D draws the rest in 3D). */
    private fun renderTitle(gfx: Gfx, drawWorld: Boolean = true) {
        prepareTitle()
        if (drawWorld) {
            renderBackground(gfx, camX)
            renderTiles(gfx, camX)
        }
        gfx.rect(0f, 0f, viewW, VIEW_H, 0x44000000)
        if (drawWorld) {
            gfx.shadowText("ROCCO & BLOCKY", viewW / 2, 52f, 24f, 0xFFFFD21F.toInt(), 1)
            gfx.shadowText("TEAM UP!", viewW / 2, 78f, 18f, solidRainbow(time * 0.3f), 1)
        }
        gfx.shadowText("Mine • Craft • Build • Stop Wonder King Krag", viewW / 2, 94f, 8f, white, 1)
        if (drawWorld) renderTitleCast(gfx)
        if ((time * 2).toInt() % 2 == 0) gfx.shadowText(if (padConnected) "PRESS A TO START" else "TAP TO START", viewW / 2, 222f, 12f, white, 1)
        // Controller setup button (or press - on a controller).
        gfx.rect(viewW - 110f, 6f, 102f, 18f, 0xCC1A1A2E.toInt())
        gfx.text("CONTROLLER", viewW - 59f, 18.5f, 7f, if (padConnected) 0xFF7FE07F.toInt() else white, 1)
        // UPDATE button: gets the newest version of the game (when the app knows how).
        if (onUpdate != null) {
            gfx.rect(8f, 6f, UPDATE_W, 18f, 0xCC1E6E2E.toInt())
            gfx.text("UPDATE", 8f + UPDATE_W / 2, 18.5f, 7f, white, 1)
            val status = updateStatus
            if (status.isNotEmpty()) gfx.shadowText(status, 8f, 36f, 7f, 0xFFFFE070.toInt())
        }
    }

    /**
     * Set by the Android apps: checks GitHub for a newer version of the game and installs it.
     * When set, the title screen shows an UPDATE button (top left).
     */
    @Volatile var onUpdate: (() -> Unit)? = null

    /** What the updater is doing right now, shown under the UPDATE button (empty: nothing). */
    @Volatile var updateStatus = ""

    /** Rocco, Blocky, the Pokemon and Ring-Ding Frog lined up on the title screen. */
    fun renderTitleCast(gfx: Gfx, mark: (Any) -> Unit = {}) {
        val bob = abs(sin(time * 4)) * 3f
        val base = 190f
        mark(rocco)
        gfx.sprite(TeamArt.rocco(Power.NONE, 0), viewW / 2 - 84, base - 24 - bob)
        mark(blocky)
        gfx.sprite(TeamArt.blocky(Power.NONE, false), viewW / 2 - 60, base - 24)
        TeamArt.pickaxe(gfx, viewW / 2 - 52, base - 11, -2.3f, 4)
        Mon.entries.take(9).forEachIndexed { i, m -> mark(m); TeamArt.mon(gfx, m, viewW / 2 - 18 + i * 24f, base, time + i, -1, false) }
        mark(this)
        TeamArt.frog(gfx, viewW / 2 + 82, base - 26 - abs(sin(time * 9)) * 4, time)
    }

    private fun renderSlots(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF1A2A4A.toInt())
        gfx.shadowText("CHOOSE A SAVE FILE", viewW / 2, 40f, 14f, 0xFFFFD21F.toInt(), 1)
        for (i in 0 until SLOTS) {
            val x = slotCardX(i)
            val w = slotCardW()
            val lv = slotLevel(i)
            gfx.rect(x - 2, 58f, w + 4, 144f, 0xFF0A1428.toInt())
            gfx.rect(x, 60f, w, 140f, if (lv >= 0) 0xFF2E6BE6.toInt() else 0xFF3A4A6A.toInt())
            gfx.shadowText("FILE ${i + 1}", x + w / 2, 76f, 11f, white, 1)
            val armedR = recoverArmed == i
            if (lv < 0) {
                gfx.shadowText("NEW GAME", x + w / 2, 130f, 10f, 0xFFDDEEFF.toInt(), 1)
                gfx.shadowText("+", x + w / 2, 160f, 22f, 0xFFDDEEFF.toInt(), 1)
                if (hasBackup(i)) {
                    gfx.rect(x + 8, 180f, w - 16, 16f, if (armedR) 0xFF2EB84A.toInt() else 0xFF1E7A2E.toInt())
                    gfx.text(if (armedR) "TAP AGAIN: RECOVER" else "RECOVER ERASED SAVE", x + w / 2, 191f, 5.5f, white, 1)
                }
            } else {
                if (hasBackup(i)) {
                    gfx.rect(x + 8, 204f, w - 16, 14f, if (armedR) 0xFF2EB84A.toInt() else 0xFF1E7A2E.toInt())
                    gfx.text(if (armedR) "TAP AGAIN: SWAP BACK" else "RECOVER OLDER SAVE", x + w / 2, 214f, 5.5f, white, 1)
                }
                val m = slotMon(i)
                gfx.shadowText("LEVEL ${lv + 1}", x + w / 2, 94f, 9f, white, 1)
                gfx.shadowText(Levels.all[lv].name, x + w / 2, 106f, 6f, 0xFFDDEEFF.toInt(), 1)
                TeamArt.mon(gfx, m, x + w / 2, 146f, time + i, 1, false)
                gfx.shadowText(m.label, x + w / 2, 160f, 7f, m.color, 1)
                if (slotSlept(i)) gfx.shadowText("Saved in bed ♥", x + w / 2, 170f, 6f, 0xFFFFC8D8.toInt(), 1)
                else if (slotSpotSaved(i)) gfx.shadowText("Saved mid-level", x + w / 2, 170f, 6f, 0xFFC8FFD8.toInt(), 1)
                if (i == 0) {
                    gfx.text("♥ SAFE: CAN'T BE ERASED", x + w / 2, 191f, 5.5f, 0xFFC8FFD8.toInt(), 1)
                } else {
                    val armed = eraseArmed == i
                    gfx.rect(x + 8, 180f, w - 16, 16f, if (armed) 0xFFE53A1E.toInt() else 0x66000000)
                    gfx.text(if (armed) "TAP AGAIN TO ERASE" else "ERASE", x + w / 2, 191f, 6f, white, 1)
                }
            }
        }
        if (padConnected) padFrame(gfx, slotCardX(slotCursor) - 4, 56f, slotCardW() + 8, 148f)
        gfx.shadowText(if (padConnected) "Pick a file and press A" else "Tap a file to play", viewW / 2, 232f, 9f, 0xFFDDDDDD.toInt(), 1)
        renderBackButton(gfx)
    }

    private fun renderPick(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF1A3A2A.toInt())
        gfx.shadowText("CHOOSE YOUR POKEMON!", viewW / 2, 24f, 13f, 0xFFFFD21F.toInt(), 1)
        gfx.shadowText("FILE ${slot + 1}  \u2022  tap one to see it, tap again to pick", viewW / 2, 37f, 7f, 0xFFDDDDDD.toInt(), 1)
        STARTERS.forEachIndexed { i, m ->
            val x = pickCardX(i)
            val y = pickCardY(i)
            val w = pickCardW()
            val sel = m == pickChoice
            gfx.rect(x - 2, y - 2, w + 4, pickCardH + 4, if (sel) 0xFFFFD21F.toInt() else 0xFF0A1A10.toInt())
            gfx.rect(x, y, w, pickCardH, argb(255, m.color))
            gfx.rect(x + 2, y + 2, w - 4, pickCardH - 4, 0xEEFFFFFF.toInt())
            gfx.oval(x + w / 2 - 20, y + 6, 40f, 40f, argb(70, m.color))
            TeamArt.mon(gfx, m, x + w / 2, y + 40f, time * 1.5f + i, 1, sel, sel)
            gfx.text(m.label, x + w / 2, y + 56, 8f, 0xFF202020.toInt(), 1)
            gfx.text(m.superName, x + w / 2, y + 67, 5.5f, argb(255, m.color) and 0xFF7F7F7F.toInt() or 0xFF000000.toInt(), 1)
            if (!monUnlocked(m)) {
                gfx.rect(x, y, w, pickCardH, 0xAA101018.toInt())
                gfx.shadowText("LOCKED", x + w / 2, y + 34, 8f, 0xFFFFD21F.toInt(), 1)
                gfx.text("beat level 3", x + w / 2, y + 46, 5.5f, white, 1)
            }
        }
        if (toastT > 0) {
            gfx.rect(20f, 186f, viewW - 40, 16f, 0xDD101828.toInt())
            gfx.text(toast, viewW / 2, 197f, 7f, white, 1)
        }
        // The chosen one's description and a GO button
        val m = pickChoice
        gfx.rect(10f, 206f, viewW - 100f, 30f, 0xCC000000.toInt())
        gfx.text(m.label + ": SUPER " + m.superName, 16f, 218f, 7f, argb(255, m.color))
        gfx.text(m.blurb, 16f, 230f, 6f, white)
        val gx = goButtonX()
        gfx.rect(gx - 28, 206f, 84f, 30f, 0xFF0A1A10.toInt())
        gfx.rect(gx - 26, 208f, 80f, 26f, 0xFF2EB84A.toInt())
        gfx.text("GO!", gx + 14, 226f, 12f, white, 1)
        renderBackButton(gfx)
    }

    private fun renderTrade(gfx: Gfx) {
        val v = trader ?: return
        gfx.rect(0f, 30f, viewW, VIEW_H - 30f, 0x88000000.toInt())
        val px = panelX()
        val pw = panelW()
        val trades = tradesOf(v)
        val ph = rowsTop - panelTop + rowH * trades.size + 4
        gfx.rect(px - 2, panelTop - 2, pw + 4, ph + 4, 0xFF1E4A2A.toInt())
        gfx.rect(px, panelTop, pw, ph, 0xFFE8D8B0.toInt())
        gfx.shadowText("VILLAGER TRADES", px + pw / 2, panelTop + 14, 11f, 0xFFFFF2C8.toInt(), 1)
        gfx.oval(px + pw - 23, panelTop + 1, 18f, 18f, 0xFF8A1010.toInt())
        gfx.text("X", px + pw - 14, panelTop + 14, 10f, white, 1)
        gfx.text("\"" + greetings[v.seed % greetings.size] + "\"", px + pw / 2, panelTop + 32, 7f, 0xFF2A1808.toInt(), 1)
        if (padConnected && trades.isNotEmpty()) padFrame(gfx, px + 1, rowsTop + tradeCursor.coerceAtMost(trades.lastIndex) * rowH, pw - 2, rowH)
        for (i in trades.indices) if (picked("trade:$i")) padFrame(gfx, px + 1, rowsTop + i * rowH, pw - 2, rowH)
        trades.forEachIndexed { i, t ->
            val y = rowsTop + i * rowH
            gfx.rect(px, y + rowH - 1, pw, 1f, 0x55000000)
            gfx.text("${i + 1}", px + 4, y + 16, 7f, 0x88000000.toInt())
            // What you pay
            var cx = px + 16f
            for ((o, n) in t.costs) {
                TeamArt.oreIcon(gfx, o, cx, y + 8, 10f)
                gfx.text("$n", cx + 12, y + 17, 8f, if (inventory[o.ordinal] >= n) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
                cx += 30f
            }
            if (t.coinCost > 0) {
                gfx.sprite(Sprites.coin, cx, y + 8, w = 8f, h = 11f)
                gfx.text("${t.coinCost}", cx + 10, y + 17, 8f, if (coins >= t.coinCost) 0xFF1E5A1E.toInt() else 0xFF8A1010.toInt())
                cx += 30f
            }
            gfx.text("\u2192", cx + 4, y + 17, 10f, 0xFF2A1808.toInt())
            gfx.text(t.title, cx + 22, y + 17, 8f, 0xFF2A1808.toInt())
            val ok = has(t.costs, t.coinCost)
            val bx = px + pw - 52
            gfx.rect(bx, y + 4, 46f, 19f, 0xFF2A1808.toInt())
            gfx.rect(bx + 1.5f, y + 5.5f, 43f, 16f, if (ok) 0xFF2EB84A.toInt() else 0xFF8A7A6A.toInt())
            gfx.text("TRADE", bx + 23, y + 17, 8f, white, 1)
        }
    }

    private fun renderIntro(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0xFF101018.toInt())
        // The Kingdom Tour names its stop on a row of its own at the top, so an EARTHQUAKE warning never hides it.
        val tour = Kingdoms.isTourLevel(levelIndex)
        if (tour && !level.def.isBossLevel) gfx.shadowText("KINGDOM TOUR: ${Kingdoms.kingdomName(level.def.place)}!", viewW / 2, 32f, 9f, 0xFFFFC86A.toInt(), 1)
        if (levelIndex >= WORLD_SIZE) gfx.shadowText("WORLD ${levelIndex / WORLD_SIZE + 1}", viewW / 2, 52f, 12f, solidRainbow(time * 0.5f), 1)
        gfx.shadowText("LEVEL ${levelIndex + 1} of ${Levels.all.size}", viewW / 2, 70f, 12f, 0xFFDDDDDD.toInt(), 1)
        gfx.shadowText(level.def.name, viewW / 2, 96f, 20f, 0xFFFFD21F.toInt(), 1)
        PowerArt.box(gfx, TeamArt.rocco(power, 0), viewW / 2 - 36, 112f, 16f, 24f)
        gfx.sprite(TeamArt.blocky(power, false), viewW / 2 - 14, 112f)
        TeamArt.mon(gfx, mon, viewW / 2 + 18, 136f, time, -1, false)
        gfx.shadowText(level.def.tip, viewW / 2, 162f, 8f, white, 1)
        if (isQuakeLevel(levelIndex)) gfx.shadowText("EARTHQUAKE LEVEL! When the ground cracks red, MOVE!", viewW / 2, 196f, 8f, 0xFFFF6A4A.toInt(), 1)
        else if (Hazards.eruptionLevel(levelIndex, level.def)) gfx.shadowText("VOLCANO LEVEL! When it ERUPTS, jump over the lava!", viewW / 2, 196f, 8f, 0xFFFF6A4A.toInt(), 1)
        else if (level.def.place == Place.ORBIT) gfx.shadowText("SPACE WALK! Spacesuits on. Super floaty jumps!", viewW / 2, 196f, 8f, 0xFF8AD8FF.toInt(), 1)
        // (The tour's Dino Kingdom is just one stop, not Dino World: its card says KINGDOM TOUR instead.)
        else if ((level.def.place == Place.PREHISTORIC && !tour) || levelIndex in WORLD_SIZE * 10 until WORLD_SIZE * 11) gfx.shadowText("DINO WORLD! Grab CAPPY and capture a dinosaur!", viewW / 2, 196f, 8f, 0xFF8AE86A.toInt(), 1)
        else if (Wonder.isWonderLevel(levelIndex) && !level.def.isBossLevel) gfx.shadowText("WONDER FLOWERS: touch them for a surprise!", viewW / 2, 196f, 8f, solidRainbow(time * 0.5f), 1)
        if (level.def.place == Place.WONDER) WonderArt.wonderFlower(gfx, viewW / 2 + 52f, 150f, time, 1.6f)
        // The Kingdom Tour: a little skyline for the Big City, a fork and a tomato for the Food Kingdom.
        if (level.def.place == Place.CITY) CityArt.miniSkyline(gfx, viewW / 2 + 40f, 150f, time)
        if (level.def.place == Place.FOOD) { FoodArt.fork(gfx, viewW / 2 + 46f, 118f, 150f, 0.55f); FoodArt.tomato(gfx, viewW / 2 + 60f, 144f, 6f) }
        PlanetArt.planetOf(level.def.place)?.let { pl ->
            PlanetArt.drawTrip(gfx, level.def.place, viewW, cardT)
            gfx.shadowText("ROCKET TRIP TO ${pl.label}!", viewW / 2, 208f, 8f, 0xFF8AD8FF.toInt(), 1)
        }
        gfx.shadowText("FILE ${slot + 1}   Hearts: $MAX_HEARTS   Pickaxe: ${TeamArt.pickName(pickTier)}", viewW / 2, 180f, 8f, 0xFFAADDFF.toInt(), 1)
    }

    private fun renderVictory(gfx: Gfx) {
        gfx.rect(0f, 0f, viewW, VIEW_H, 0x55000000)
        gfx.shadowText("YOU BEAT ALL ${worldCount()} WORLDS!", viewW / 2, 70f, 16f, solidRainbow(time * 0.5f), 1)
        gfx.shadowText("Rocco + Blocky + ${mon.label} = BEST TEAM EVER!", viewW / 2, 90f, 9f, white, 1)
        gfx.shadowText("SCORE $score", viewW / 2, 106f, 10f, 0xFFFFD21F.toInt(), 1)
        val dance = abs(sin(time * 6)) * 6f
        val base = 170f
        PowerArt.box(gfx, TeamArt.rocco(power, 2), viewW / 2 - 60, base - 24 - dance, 16f, 24f)
        gfx.sprite(TeamArt.blocky(power, (time * 4).toInt() % 2 == 0), viewW / 2 - 30, base - 24 - (6 - dance))
        TeamArt.mon(gfx, mon, viewW / 2 + 8, base - dance, time, 1, true)
        TeamArt.frog(gfx, viewW / 2 + 30, base - 26 - (6 - dance), time)
        if (stateT > 3f) gfx.shadowText("Tap to play again", viewW / 2, 206f, 9f, 0xFFDDDDDD.toInt(), 1)
    }
}
