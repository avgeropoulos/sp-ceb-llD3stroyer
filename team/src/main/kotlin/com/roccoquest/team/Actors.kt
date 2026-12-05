package com.roccoquest.team

import com.roccoquest.game.Body
import com.roccoquest.game.Gfx
import com.roccoquest.game.Sprite
import com.roccoquest.game.argb
import com.roccoquest.game.rainbow
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.sign

const val GRAVITY = 900f
const val MAX_FALL = 420f
const val MAX_FLOWER_LV = 5

/**
 * Flower powers the team can craft. The metal sets the strength: iron is the weakest,
 * then gold, then diamond. Emerald makes the Grass Flower, which gives green armor.
 * Copper and amethyst are found in the later levels.
 */
enum class Power(val label: String, val ore: Ore?, val damage: Int) {
    NONE("", null, 0),
    BOOM("BOOMERANG FLOWER", Ore.IRON, 1),
    FIRE("FIRE FLOWER", Ore.GOLD, 2),
    ICE("ICE FLOWER", Ore.DIAMOND, 3),
    GRASS("GRASS FLOWER", Ore.EMERALD, 1),
    THUNDER("THUNDER FLOWER", Ore.COPPER, 2),
    CRYSTAL("CRYSTAL FLOWER", Ore.AMETHYST, 2),
    /** Rocco wears a blue shell: homing shells to throw, and a spin dash when sprinting. */
    SHELL("BLUE SHELL", Ore.DIAMOND, 2),
    /** Cappy: throw Rocco's cap to capture a bad guy and use its power. */
    CAPPY("CAPPY", Ore.SAPPHIRE, 2),
    /** Gold Flower: golden fireballs that turn hits into coins. */
    GOLD("GOLD FLOWER", Ore.GOLD, 3),
    // Wonder power-ups (PowerUps.kt): from power blocks or the crafting table's WONDER tab. Saved by
    // name and number like the flowers, so new ones always go at the END.
    /** Elephant Rocco: his trunk whacks bad guys and smashes blocks. */
    ELEPHANT("ELEPHANT FRUIT", Ore.RUBY, 3),
    /** Drill Rocco: drills up through blocks, stomps spiky bad guys and spins. */
    DRILL("DRILL HAT", Ore.IRON, 2),
    /** Bubble Rocco: blows bubbles that pop bad guys, and he can bounce on them. */
    BUBBLE("BUBBLE FLOWER", Ore.SAPPHIRE, 2),
}

/**
 * The Pokemon partners. Each has a weak normal attack and one huge SUPER move that
 * takes a long time to charge, so it's a boost rather than something to spam.
 */
enum class Mon(val label: String, val color: Int, val superName: String, val blurb: String) {
    SPARKY("SPARKY", 0xFFFFD82A.toInt(), "THUNDERBOLT", "Electric mouse. Fast, high jumps. SUPER zaps every bad guy on screen!"),
    BLAZE("BLAZE", 0xFFFF8A3A.toInt(), "FLAMETHROWER", "Fire dragon. Glides when you hold JUMP. SUPER burns everything in front!"),
    HYDRO("HYDRO", 0xFF4A8AE8.toInt(), "HYDRO CANNON", "Water turtle with cannons. SUPER blasts both ways at once!"),
    BLOOM("BLOOM", 0xFF3CB878.toInt(), "SOLAR BEAM", "Flower dino. Strong vine whip. SUPER fires a giant beam across the screen!"),
    EMBER("EMBER", 0xFFFF9A4A.toInt(), "FIRE SPIN", "Little fire lizard. SUPER spins a ring of fire all around!"),
    SPLASHY("SPLASHY", 0xFF6AB8F0.toInt(), "BUBBLE BEAM", "Tiny turtle. Holds its breath longer underwater. SUPER blasts bubbles!"),
    MYSTIC("MYSTIC", 0xFFFF9AD0.toInt(), "PSYCHIC", "Pink mystery cat. Floats when you hold JUMP. SUPER hits everyone AND heals!"),
    PUNCHO("PUNCHO", 0xFF8A9AB8.toInt(), "DYNAMIC PUNCH", "Super strong. Punches hard up close. SUPER is the biggest hit in the game!"),
    SPOOKY("SPOOKY", 0xFF7A4AA8.toInt(), "NIGHT SHADE", "Floaty ghost. Glides when you hold JUMP. SUPER scares every bad guy on screen!"),
    LUGIA("LUGIA", 0xFFDCE6F5.toInt(), "AEROBLAST", "Legendary sea bird! Glides AND swims. SUPER blows a giant wind across the screen!"),
    // Evolutions (unlocked by levelling up their first form)
    SCORCH("SCORCH", 0xFFE8502A.toInt(), "FIRE FANG", "Ember evolved! A fiery lizard with a horn. SUPER: a bigger ring of fire!"),
    TIDAL("TIDAL", 0xFF3A6AD8.toInt(), "AQUA TAIL", "Splashy evolved! Fluffy ears, strong swimmer. SUPER: big bubble blast!"),
    SEEDY("SEEDY", 0xFF5AC8A8.toInt(), "LEAF BLADE", "A little seed dino. Evolves into Sprout, then Bloom!"),
    SPROUT("SPROUT", 0xFF4AB890.toInt(), "PETAL BEAM", "Seedy evolved! Its bud is about to bloom. SUPER: a beam across the screen!"),
    ZAPPER("ZAPPER", 0xFFF0942A.toInt(), "THUNDER", "Sparky evolved! Orange and super charged. SUPER zaps everything on screen!"),
    BRAWLER("BRAWLER", 0xFF7A8AA8.toInt(), "CROSS CHOP", "Puncho evolved! Stronger punches. SUPER: a huge chop!"),
    MEGAPUNCH("MEGAPUNCH", 0xFF6A7A98.toInt(), "MEGA FISTS", "Four arms! The strongest puncher. SUPER: the biggest hit of all!"),
    SHADE("SHADE", 0xFF6A3AA8.toInt(), "SHADOW HANDS", "Spooky evolved! Floating ghost hands. SUPER scares everyone!"),
    PHANTOM("PHANTOM", 0xFF5A2A88.toInt(), "SHADOW BALL", "The grinning ghost! Floats. SUPER: a giant shadow ball!"),
    PSYKO("PSYKO", 0xFFB8A0D8.toInt(), "PSYSTRIKE", "Mystic's powerful cousin! Floats. SUPER hits everyone AND heals!"),
    // 20 more (a new one joins every 3 levels you beat)
    EEVO("EEVO", 0xFFB8885A.toInt(), "SWIFT", "Fluffy brown fox pup. Fast! Evolves into Ribbon. SUPER zaps every bad guy!"),
    RIBBON("RIBBON", 0xFFFFB8D8.toInt(), "FAIRY WIND", "Eevo evolved! Pink ribbons. Floats. SUPER hits everyone AND heals!"),
    NIGHTFUR("NIGHTFUR", 0xFF2A2A3A.toInt(), "DARK PULSE", "Black fox with glowing rings. Floats. SUPER scares every bad guy!"),
    SNOOZER("SNOOZER", 0xFF3A6A7A.toInt(), "BODY SLAM", "Big sleepy blob. Super strong. SUPER is a giant body slam!"),
    PUFFLE("PUFFLE", 0xFFFFA8C8.toInt(), "SING", "Round pink singer. Floats. SUPER sings everyone to sleep AND heals!"),
    PSYQUACK("PSYQUACK", 0xFFF4D84A.toInt(), "CONFUSION", "Yellow duck with a headache. SUPER confuses everyone AND heals!"),
    LUKO("LUKO", 0xFF3A6AC8.toInt(), "AURA SPHERE", "Blue fighter dog. Strong punches. SUPER: a big aura blast!"),
    SHURIKEN("SHURIKEN", 0xFF2A4A8A.toInt(), "WATER SHURIKEN", "Ninja frog! Great swimmer. SUPER throws water stars!"),
    MIMIC("MIMIC", 0xFFE8D088.toInt(), "SHADOW CLAW", "Wears a Sparky costume! Floats. SUPER scares everyone!"),
    RAYZOR("RAYZOR", 0xFF2E9A4A.toInt(), "DRAGON ASCENT", "Legendary sky dragon! Glides AND swims. SUPER: a giant wind!"),
    DRAGOBUD("DRAGOBUD", 0xFFF0A040.toInt(), "HURRICANE", "Friendly orange dragon. Glides. SUPER breathes a big blast!"),
    FLOPFISH("FLOPFISH", 0xFFE8603A.toInt(), "SPLASH", "Floppy red fish. Evolves into Ragefish at level 5!"),
    RAGEFISH("RAGEFISH", 0xFF3A7AD8.toInt(), "HYPER BEAM", "Flopfish evolved! A giant sea dragon. SUPER blasts both ways!"),
    EGGBABY("EGGBABY", 0xFFF4F0D8.toInt(), "METRONOME", "Baby in an egg shell. Floats. SUPER: who knows! (It heals too.)"),
    MEOWZER("MEOWZER", 0xFFF0E0B0.toInt(), "PAY DAY", "Cat with a gold coin. Fast. SUPER zaps everyone on screen!"),
    FOXFIRE("FOXFIRE", 0xFFE8603A.toInt(), "FIRE SPIN", "Fox with six curly tails. SUPER spins fire all around!"),
    FIREPUP("FIREPUP", 0xFFF08A3A.toInt(), "FLARE BLITZ", "Striped fire puppy. SUPER: a ring of fire!"),
    BLOBBY("BLOBBY", 0xFFC8A0E8.toInt(), "TRANSFORM", "Purple goo that copies things. SUPER: a big squishy hit!"),
    SEASONG("SEASONG", 0xFF5AA0E8.toInt(), "ICE BEAM", "Gentle sea ride with a shell. Swims. SUPER blasts both ways!"),
    PENGI("PENGI", 0xFF4A8AD8.toInt(), "BUBBLE", "Little blue penguin. Swims great. SUPER blasts bubbles!"),
    // Mega evolutions (a line at LEVEL 10)
    MEGA_BLAZE("MEGA BLAZE", 0xFF2A2A3A.toInt(), "BLAST BURN", "Mega Blaze! Black wings and blue fire. SUPER burns everything!"),
    MEGA_HYDRO("MEGA HYDRO", 0xFF2A4AC8.toInt(), "MEGA LAUNCHER", "Mega Hydro! A giant cannon on its back. SUPER blasts both ways!"),
    MEGA_BLOOM("MEGA BLOOM", 0xFF2E9A6A.toInt(), "FRENZY PLANT", "Mega Bloom! A huge flower. SUPER: the biggest beam ever!"),
    // 50 more (one joins every 2 levels after the first 18)
    LEAFLING("LEAFLING", 0xFF8CD86A.toInt(), "RAZOR LEAF", "Little leaf deer with a leaf on its head. SUPER: razor leaf!"),
    FLAMEBACK("FLAMEBACK", 0xFF2A3A6A.toInt(), "FLAME WHEEL", "Shy hedgehog with fire on its back! SUPER: flame wheel!"),
    CHOMPODILE("CHOMPODILE", 0xFF4A8AE8.toInt(), "WATER GUN", "Snappy blue gator. Loves to chomp! SUPER: water gun!"),
    MUDKIPPY("MUDKIPPY", 0xFF5AA0E8.toInt(), "MUD SHOT", "Blue mud fish with orange cheeks. SUPER: mud shot!"),
    GECKLE("GECKLE", 0xFF5AB85A.toInt(), "BULLET SEED", "Cool green gecko with a leafy tail. SUPER: bullet seed!"),
    CHIRPY("CHIRPY", 0xFFFF9A3A.toInt(), "EMBER", "Fluffy orange chick. Hot hot hot! SUPER: ember!"),
    TURTLEAF("TURTLEAF", 0xFF7AC85A.toInt(), "LEAF STORM", "Tiny turtle with a sprout on its head. SUPER: leaf storm!"),
    MONKEYFIRE("MONKEYFIRE", 0xFFF08A3A.toInt(), "FLAME PUNCH", "Cheeky fire monkey! SUPER: flame punch!"),
    SNIVVY("SNIVVY", 0xFF5AB85A.toInt(), "VINE WHIP", "A proud little grass snake. SUPER: vine whip!"),
    TEPPY("TEPPY", 0xFFF08A3A.toInt(), "FLAME CHARGE", "Fire piglet! Oink oink! SUPER: flame charge!"),
    OTTERSHELL("OTTERSHELL", 0xFFF4F4F4.toInt(), "RAZOR SHELL", "Brave otter with a shell sword. SUPER: razor shell!"),
    FENNEX("FENNEX", 0xFFF4D86A.toInt(), "FLAMETHROWER", "Fox with giant ears and a fiery tail. SUPER: flamethrower!"),
    HOOTLET("HOOTLET", 0xFFC8A06A.toInt(), "LEAFAGE", "Round baby owl with a leaf bowtie. SUPER: leafage!"),
    LITTY("LITTY", 0xFF2A2A30.toInt(), "FIRE FANG", "Cool kitty with red stripes. SUPER: fire fang!"),
    SEALY("SEALY", 0xFF5AB0F0.toInt(), "BUBBLE BEAM", "Silly baby seal with a clown nose! SUPER: bubble beam!"),
    GROOKY("GROOKY", 0xFF6AC85A.toInt(), "DRUM BEATING", "Monkey that drums with a stick! SUPER: drum beating!"),
    BUNBUN("BUNBUN", 0xFFF4F4F4.toInt(), "PYRO BALL", "Super fast fire bunny! SUPER: pyro ball!"),
    SOBBY("SOBBY", 0xFF6AA8E8.toInt(), "WATER GUN", "Shy lizard. Cries when it's scared. SUPER: water gun!"),
    KITTLEAF("KITTLEAF", 0xFF7AC85A.toInt(), "MAGICAL LEAF", "Grass kitty with a flower on its face. SUPER: magical leaf!"),
    CROCO("CROCO", 0xFFF05A3A.toInt(), "FIRE BLAST", "Happy fire croc. Loves snacks! SUPER: fire blast!"),
    DUCKLY("DUCKLY", 0xFFF4F4F4.toInt(), "AQUA STEP", "Neat little duck with blue hair. SUPER: aqua step!"),
    PICHI("PICHI", 0xFFF4E04A.toInt(), "THUNDERSHOCK", "Tiny baby electric mouse! SUPER: thundershock!"),
    PACHI("PACHI", 0xFFF4F4F4.toInt(), "SPARK", "Electric squirrel with a fluffy tail. SUPER: spark!"),
    SHINXY("SHINXY", 0xFF4A8AE8.toInt(), "SPARK", "Little lion cub with a star tail. SUPER: spark!"),
    SHEEPZAP("SHEEPZAP", 0xFFF4F0D8.toInt(), "THUNDER WAVE", "Fluffy sheep full of static! SUPER: thunder wave!"),
    MORPO("MORPO", 0xFFF4D84A.toInt(), "AURA WHEEL", "Always hungry hamster. GRUMBLE! SUPER: aura wheel!"),
    YAMPY("YAMPY", 0xFFF4D86A.toInt(), "SPARK", "Zippy corgi puppy. Bark bark! SUPER: spark!"),
    JOLTEO("JOLTEO", 0xFFF4D84A.toInt(), "PIN MISSILE", "Spiky electric fox! SUPER: pin missile!"),
    FLAREO("FLAREO", 0xFFF08A3A.toInt(), "LAVA PLUME", "Fluffy fire fox. SUPER: lava plume!"),
    VAPEO("VAPEO", 0xFF5AB0E8.toInt(), "AQUA RING", "Mermaid fox. Swims great! SUPER: aqua ring!"),
    LEAFEO("LEAFEO", 0xFFF4E0A0.toInt(), "LEAF BLADE", "Leafy fox with a leaf tail. SUPER: leaf blade!"),
    GLACEO("GLACEO", 0xFF8AD8F0.toInt(), "ICE SHARD", "Icy fox. Brrr! SUPER: ice shard!"),
    ESPEO("ESPEO", 0xFFE8B8F0.toInt(), "PSYBEAM", "Purple fox with a red gem. Floats! SUPER: psybeam!"),
    MARRY("MARRY", 0xFF4A8AE8.toInt(), "BUBBLE", "Bouncy blue water mouse. SUPER: bubble!"),
    WOOPY("WOOPY", 0xFF6AB8F0.toInt(), "MUD BOMB", "Happy little mudfish. Always smiling. SUPER: mud bomb!"),
    TEDDO("TEDDO", 0xFFC8884A.toInt(), "FURY SWIPES", "Teddy bear with a moon on its head. SUPER: fury swipes!"),
    MUNCHY("MUNCHY", 0xFF2A5A6A.toInt(), "BODY SLAM", "Baby Snoozer. Eats EVERYTHING! SUPER: body slam!"),
    RIOLITTLE("RIOLITTLE", 0xFF4A8AE8.toInt(), "FORCE PALM", "Little aura pup. Practices every day! SUPER: force palm!"),
    GIBBLE("GIBBLE", 0xFF3A6AA8.toInt(), "DRAGON RAGE", "Little land shark. Chomp chomp! SUPER: dragon rage!"),
    SHARKCHOMP("SHARKCHOMP", 0xFF2A4A8A.toInt(), "DRAGON RUSH", "Gibble evolved! A super fast land shark! SUPER: dragon rush!"),
    ZORRY("ZORRY", 0xFF4A4A5A.toInt(), "NIGHT DAZE", "Tricky fox that plays pranks. SUPER: night daze!"),
    AXEY("AXEY", 0xFF6AA84A.toInt(), "DRAGON CLAW", "Little dragon with big tusks. SUPER: dragon claw!"),
    DEDDY("DEDDY", 0xFFF0A04A.toInt(), "NUZZLE", "Antenna mouse with giant ears. SUPER: nuzzle!"),
    WOOLY("WOOLY", 0xFFF4F4F4.toInt(), "ROLLOUT", "Fluffy sheep that rolls around! SUPER: rollout!"),
    PECKY("PECKY", 0xFF2A2A30.toInt(), "PECK", "Woodpecker. Tap tap tap! SUPER: peck!"),
    PUPROCK("PUPROCK", 0xFFC8A06A.toInt(), "ROCK THROW", "Puppy with a rocky collar. Good dog! SUPER: rock throw!"),
    BONEKID("BONEKID", 0xFFC8A06A.toInt(), "BONE CLUB", "Wears a skull helmet. Brave! SUPER: bone club!"),
    MEWLY("MEWLY", 0xFFFFB8D8.toInt(), "PSYCHIC", "Legendary pink cat. Floats everywhere! SUPER: psychic!"),
    TOGEKISSY("TOGEKISSY", 0xFFF4F4F4.toInt(), "AIR SLASH", "Happy white bird of joy. SUPER: air slash!"),
    DRATINY("DRATINY", 0xFF8AB8F0.toInt(), "TWISTER", "Rare little sea dragon. SUPER: twister!"),
}

/** The first-form Pokemon whose moves (SUPER, speed, jumps) an evolution uses. */
val Mon.base: Mon get() = when (this) {
    Mon.SCORCH -> Mon.EMBER
    Mon.TIDAL -> Mon.SPLASHY
    Mon.SEEDY, Mon.SPROUT -> Mon.BLOOM
    Mon.ZAPPER -> Mon.SPARKY
    Mon.BRAWLER, Mon.MEGAPUNCH -> Mon.PUNCHO
    Mon.SHADE, Mon.PHANTOM -> Mon.SPOOKY
    Mon.PSYKO -> Mon.MYSTIC
    Mon.EEVO, Mon.MEOWZER -> Mon.SPARKY
    Mon.RIBBON, Mon.PUFFLE, Mon.PSYQUACK, Mon.EGGBABY -> Mon.MYSTIC
    Mon.NIGHTFUR, Mon.MIMIC -> Mon.SPOOKY
    Mon.SNOOZER, Mon.LUKO, Mon.BLOBBY -> Mon.PUNCHO
    Mon.SHURIKEN, Mon.FLOPFISH, Mon.PENGI -> Mon.SPLASHY
    Mon.RAYZOR -> Mon.LUGIA
    Mon.DRAGOBUD -> Mon.BLAZE
    Mon.RAGEFISH, Mon.SEASONG -> Mon.HYDRO
    Mon.FOXFIRE, Mon.FIREPUP -> Mon.EMBER
    Mon.MEGA_BLAZE -> Mon.BLAZE
    Mon.MEGA_HYDRO -> Mon.HYDRO
    Mon.MEGA_BLOOM -> Mon.BLOOM
    else -> Pokedex.specs[this]?.base ?: this
}

/** Evolution lines, first form first. All forms in a line share one level. */
val MON_LINES: List<List<Mon>> = listOf(
    listOf(Mon.EMBER, Mon.SCORCH, Mon.BLAZE, Mon.MEGA_BLAZE),
    listOf(Mon.SPLASHY, Mon.TIDAL, Mon.HYDRO, Mon.MEGA_HYDRO),
    listOf(Mon.SEEDY, Mon.SPROUT, Mon.BLOOM, Mon.MEGA_BLOOM),
    listOf(Mon.SPARKY, Mon.ZAPPER),
    listOf(Mon.PUNCHO, Mon.BRAWLER, Mon.MEGAPUNCH),
    listOf(Mon.SPOOKY, Mon.SHADE, Mon.PHANTOM),
    listOf(Mon.MYSTIC, Mon.PSYKO),
    listOf(Mon.LUGIA),
    listOf(Mon.EEVO, Mon.RIBBON),
    listOf(Mon.FLOPFISH, Mon.RAGEFISH),
    listOf(Mon.GIBBLE, Mon.SHARKCHOMP),
) + NEW_SINGLES.map { listOf(it) } + POKEDEX_SINGLES.map { listOf(it) }

/** The 50 newest Pokemon that don't evolve. */
private val POKEDEX_SINGLES get() = listOf(Mon.LEAFLING, Mon.FLAMEBACK, Mon.CHOMPODILE, Mon.MUDKIPPY, Mon.GECKLE, Mon.CHIRPY, Mon.TURTLEAF, Mon.MONKEYFIRE, Mon.SNIVVY, Mon.TEPPY, Mon.OTTERSHELL, Mon.FENNEX, Mon.HOOTLET, Mon.LITTY, Mon.SEALY, Mon.GROOKY, Mon.BUNBUN, Mon.SOBBY, Mon.KITTLEAF, Mon.CROCO, Mon.DUCKLY, Mon.PICHI, Mon.PACHI, Mon.SHINXY, Mon.SHEEPZAP, Mon.MORPO, Mon.YAMPY, Mon.JOLTEO, Mon.FLAREO, Mon.VAPEO, Mon.LEAFEO, Mon.GLACEO, Mon.ESPEO, Mon.MARRY, Mon.WOOPY, Mon.TEDDO, Mon.MUNCHY, Mon.RIOLITTLE, Mon.ZORRY, Mon.AXEY, Mon.DEDDY, Mon.WOOLY, Mon.PECKY, Mon.PUPROCK, Mon.BONEKID, Mon.MEWLY, Mon.TOGEKISSY, Mon.DRATINY)

/** Newer Pokemon with no evolution. */
private val NEW_SINGLES get() = listOf(Mon.NIGHTFUR, Mon.SNOOZER, Mon.PUFFLE, Mon.PSYQUACK, Mon.LUKO, Mon.SHURIKEN, Mon.MIMIC,
    Mon.RAYZOR, Mon.DRAGOBUD, Mon.EGGBABY, Mon.MEOWZER, Mon.FOXFIRE, Mon.FIREPUP, Mon.BLOBBY, Mon.SEASONG, Mon.PENGI)

/** The newer first forms in the order they join the team (one every [NEW_MON_EVERY] levels beaten). */
val NEW_MONS: List<Mon> = listOf(Mon.EEVO, Mon.PUFFLE, Mon.MEOWZER, Mon.FLOPFISH, Mon.FIREPUP, Mon.PSYQUACK, Mon.SNOOZER,
    Mon.PENGI, Mon.EGGBABY, Mon.LUKO, Mon.FOXFIRE, Mon.SHURIKEN, Mon.NIGHTFUR, Mon.BLOBBY, Mon.DRAGOBUD, Mon.MIMIC,
    Mon.SEASONG, Mon.RAYZOR,
    // The 50 newest (one every 2 levels after the first 18)
    Mon.LEAFLING, Mon.FLAMEBACK, Mon.CHOMPODILE, Mon.MUDKIPPY, Mon.GECKLE, Mon.CHIRPY, Mon.TURTLEAF, Mon.MONKEYFIRE, Mon.SNIVVY, Mon.TEPPY, Mon.OTTERSHELL, Mon.FENNEX, Mon.HOOTLET, Mon.LITTY, Mon.SEALY, Mon.GROOKY, Mon.BUNBUN, Mon.SOBBY, Mon.KITTLEAF, Mon.CROCO, Mon.DUCKLY, Mon.PICHI, Mon.PACHI, Mon.SHINXY, Mon.SHEEPZAP, Mon.MORPO, Mon.YAMPY, Mon.JOLTEO, Mon.FLAREO, Mon.VAPEO, Mon.LEAFEO, Mon.GLACEO, Mon.ESPEO, Mon.MARRY, Mon.WOOPY, Mon.TEDDO, Mon.MUNCHY, Mon.RIOLITTLE, Mon.GIBBLE, Mon.ZORRY, Mon.AXEY, Mon.DEDDY, Mon.WOOLY, Mon.PECKY, Mon.PUPROCK, Mon.BONEKID, Mon.MEWLY, Mon.TOGEKISSY, Mon.DRATINY)
const val NEW_MON_EVERY = 3

private val LINE_OF: Map<Mon, List<Mon>> by lazy { MON_LINES.flatMap { l -> l.map { it to l } }.toMap() }
val Mon.line: List<Mon> get() = LINE_OF.getValue(this)
/** The three MEGA forms (a line at its top level). */
val Mon.isMega get() = this == Mon.MEGA_BLAZE || this == Mon.MEGA_HYDRO || this == Mon.MEGA_BLOOM
/** The first form of this Pokemon's line (its level is kept there). */
val Mon.root: Mon get() = line.first()
/** 1 for a first form, 2 and 3 for evolutions. */
val Mon.stage: Int get() = line.indexOf(this) + 1
/** The level a line has to reach before this form can be used (the first 10 Pokemon are always there). */
val Mon.evolveLevel: Int get() = when (this) {
    Mon.SCORCH, Mon.TIDAL, Mon.SPROUT, Mon.BRAWLER, Mon.SHADE -> 4
    Mon.ZAPPER, Mon.RIBBON, Mon.RAGEFISH -> 5
    Mon.PSYKO -> 6
    Mon.MEGAPUNCH, Mon.PHANTOM -> 7
    Mon.SHARKCHOMP -> 6
    Mon.MEGA_BLAZE, Mon.MEGA_HYDRO, Mon.MEGA_BLOOM -> 10
    else -> 1
}
/** The Pokemon this one can evolve into next, if any. */
val Mon.nextForm: Mon? get() = line.getOrNull(line.indexOf(this) + 1)

/** Pokemon that are happy in the water: the team's air lasts twice as long. */
val Mon.swimmer get() = base == Mon.HYDRO || base == Mon.SPLASHY || this == Mon.LUGIA || this == Mon.TIDAL

/** Pokemon that float down slowly while JUMP is held. */
val Mon.floaty get() = base == Mon.BLAZE || base == Mon.MYSTIC || base == Mon.SPOOKY || this == Mon.LUGIA

/**
 * Blocky's swords. Each one is crafted from its material and hits harder than the last.
 * Gold swings fast, diamond and amethyst sweep every bad guy in reach, and amethyst
 * also shoots a magic slash.
 */
enum class Sword(
    val label: String, val ore: Ore?, val cost: Int, val damage: Int, val reach: Float, val cooldown: Float, val blade: Int,
    val note: String, val durability: Int,
) {
    NONE("NO SWORD", null, 0, 0, 16f, 0.24f, 0, "", 0),
    STONE("STONE SWORD", Ore.STONE, 8, 2, 22f, 0.26f, 0xFF9A9A9A.toInt(), "A good start: 2 damage", 25),
    IRON("IRON SWORD", Ore.IRON, 5, 3, 24f, 0.24f, 0xFFE0E0E8.toInt(), "Strong and long: 3 damage", 40),
    GOLD("GOLD SWORD", Ore.GOLD, 5, 4, 24f, 0.14f, 0xFFFFD82A.toInt(), "Super fast but wears out fast: 4", 30),
    DIAMOND("DIAMOND SWORD", Ore.DIAMOND, 5, 6, 28f, 0.24f, 0xFF7FF4F0.toInt(), "Sweeps every bad guy in reach: 6", 60),
    AMETHYST("AMETHYST SWORD", Ore.AMETHYST, 5, 8, 30f, 0.24f, 0xFFC890FF.toInt(), "Sweeps AND shoots magic slashes: 8", 70),
    RUBY("RUBY SWORD", Ore.RUBY, 6, 7, 26f, 0.12f, 0xFFFF3A5A.toInt(), "The fastest sword of all: 7", 50),
    OBSIDIAN("OBSIDIAN SWORD", Ore.OBSIDIAN, 6, 11, 32f, 0.26f, 0xFF7A5AB0.toInt(), "Heavy! Sweeps everything: 11", 90),
    ;

    val sweeps get() = this == DIAMOND || this == AMETHYST || this == OBSIDIAN
}

/**
 * Armor the team can wear. Every hit wears it down instead of costing a heart, and it
 * breaks when it's used up. It takes a lot of ore to make, so it's a real prize.
 */
enum class Armor(val label: String, val ore: Ore?, val cost: Int, val durability: Int, val color: Int) {
    NONE("NO ARMOR", null, 0, 0, 0),
    IRON("IRON ARMOR", Ore.IRON, 12, 3, 0xFFD8D8E0.toInt()),
    GOLD("GOLD ARMOR", Ore.GOLD, 12, 3, 0xFFFFD82A.toInt()),
    DIAMOND("DIAMOND ARMOR", Ore.DIAMOND, 12, 4, 0xFF7FF4F0.toInt()),
    AMETHYST("AMETHYST ARMOR", Ore.AMETHYST, 12, 5, 0xFFC890FF.toInt()),
    SAPPHIRE("SAPPHIRE ARMOR", Ore.SAPPHIRE, 12, 6, 0xFF4A7AFF.toInt()),
    OBSIDIAN("OBSIDIAN ARMOR", Ore.OBSIDIAN, 12, 8, 0xFF5A3A8A.toInt()),
}

/**
 * A shield for Rocco or Blocky. It blocks any hit coming from the way you're facing
 * (arrows, fire, bad guys bumping into you) and wears down a little each time.
 */
enum class Shield(val label: String, val costs: List<Pair<Ore, Int>>, val durability: Int, val color: Int, val rim: Int) {
    NONE("NO SHIELD", emptyList(), 0, 0, 0),
    STONE("STONE SHIELD", listOf(Ore.STONE to 12), 2, 0xFF9A9A9A.toInt(), 0xFF5A5A5A.toInt()),
    IRON("IRON SHIELD", listOf(Ore.IRON to 8), 3, 0xFFE0E0E8.toInt(), 0xFF8A8A9A.toInt()),
    RUBY("RUBY SHIELD", listOf(Ore.RUBY to 6, Ore.IRON to 4), 4, 0xFFFF3A5A.toInt(), 0xFFFFD82A.toInt()),
    SAPPHIRE("SAPPHIRE SHIELD", listOf(Ore.SAPPHIRE to 7, Ore.GOLD to 4), 5, 0xFF4A7AFF.toInt(), 0xFFFFD82A.toInt()),
    OBSIDIAN("OBSIDIAN SHIELD", listOf(Ore.OBSIDIAN to 7, Ore.DIAMOND to 3), 6, 0xFF3A2460.toInt(), 0xFFC890FF.toInt()),
}

/** LUGO (player 2) comes last: new ones always go at the end. */
enum class Who { ROCCO, BLOCKY, MON, LUGO }

abstract class Thing(x: Float, y: Float, w: Float, h: Float) : Body(x, y, w, h) {
    var removed = false
    var active = false
    abstract fun update(g: TeamGame, dt: Float)
    abstract fun draw(g: TeamGame, gfx: Gfx, ox: Float)
}

internal fun approach(v: Float, target: Float, step: Float) =
    if (v < target) min(v + step, target) else max(v - step, target)

internal fun signOf(v: Float) = sign(v).toInt()

/** [rainbow] gives a bare RGB color; this adds full opacity. */
fun solidRainbow(t: Float, offset: Float = 0f) = argb(255, rainbow(t, offset))

// ============================================================================ Heroes

/** Rocco is drawn at this size (his sprite is a bit tall next to Blocky and the Pokemon). */
const val ROCCO_SCALE = 0.88f

class Hero(val who: Who, x: Float, y: Float) :
    Body(x, y, if (who == Who.MON) 14f else 12f, if (who == Who.MON) 18f else 23f) {
    var facing = 1
    var anim = 0f
    /** Counts down while the pickaxe or an attack animation is playing. */
    var swing = 0f
    /** Counts down while Drill Rocco's drill spin is whirring (nothing small can touch him meanwhile). */
    var drillSpin = 0f
    var cooldown = 0f
    var jumpCooldown = 0f
    var stuck = 0f
    var crouching = false
    /** Butt slam: a short pause in the air, then a fast drop. */
    var slamming = false
    var slamPause = 0f
    var longJumping = false
    /** Rocco can jump once more in mid-air; this is set until he lands. */
    var doubleJumped = false
    /** Stomps in a row without touching the ground. */
    var combo = 0
    /** Counts down while the double-jump flip is showing. */
    var flipT = 0f
    /**
     * Squash and stretch (only how he's drawn, never his box): > 0 taller and thinner, < 0 shorter
     * and wider. Landing squashes him and it springs back with a little wobble; jumping stretches him.
     */
    var stretch = 0f
    private var stretchV = 0f
    /** Time until the next dust puff (sprinting, skidding), so they come a few at a time. */
    var dustT = 0f
    /** Was skidding (braking faster than walking) last frame, so a new skid puffs right away. */
    var skidding = false
    /** Was running into a wall last frame (a puff only on the bump, not every frame pushing on it). */
    var againstWall = false
    var sprinting = false
    /** Rocco's blue shell spin dash. */
    var shellSpin = false
    /** Blocky's last swing was with his sword (not the pickaxe). */
    var swordSwing = false
    /** Rocco ate a Mini Mushroom: tiny and floaty. */
    var mini = false
    /** Which Pokemon this is, when [who] is [Who.MON]. */
    var mon = Mon.SPARKY

    val label get() = when (who) {
        Who.ROCCO -> "ROCCO"
        Who.BLOCKY -> "BLOCKY"
        Who.MON -> mon.label
        Who.LUGO -> "LUGO"
    }

    val color get() = when (who) {
        Who.ROCCO -> 0xFFE52521.toInt()
        Who.BLOCKY -> 0xFF2AA7A7.toInt()
        Who.MON -> mon.color
        Who.LUGO -> LugoArt.GREEN
    }

    val speed get() = when (who) {
        Who.ROCCO -> 120f
        Who.BLOCKY -> 108f
        Who.MON -> when (mon.base) { Mon.SPARKY, Mon.EMBER -> 128f; Mon.BLAZE, Mon.MYSTIC, Mon.SPOOKY, Mon.LUGIA -> 115f; else -> 100f }
        Who.LUGO -> 116f
    }

    /** Rocco jumps higher; Blocky is the strong one; LUGO jumps highest of all (like his look-alike). */
    val jumpV get() = when (who) {
        Who.ROCCO -> -335f
        Who.BLOCKY -> -305f
        Who.MON -> when (mon.base) { Mon.SPARKY, Mon.EMBER, Mon.MYSTIC -> -340f; Mon.BLAZE, Mon.PUNCHO, Mon.LUGIA -> -310f; else -> -295f }
        Who.LUGO -> -352f
    }

    /** Springs [stretch] toward how he's moving: stretched going up fast, normal on the ground. */
    fun updateStretch(dt: Float, swimming: Boolean) {
        val target = when {
            onGround || swimming -> 0f
            vy < 0f -> min(Squash.MAX_STRETCH, -vy / 2600f)
            else -> min(0.05f, vy / 7000f)
        }
        // A springy pull (a little bouncy, like a rubber toy). Small steps keep it steady.
        val step = min(dt, 1f / 30f)
        stretchV += ((target - stretch) * STRETCH_PULL - stretchV * STRETCH_DAMP) * step
        stretch = (stretch + stretchV * step).coerceIn(-Squash.MAX_SQUASH, Squash.MAX_STRETCH)
    }

    /** Lands from a fall at speed [fall]: a quick squash (bigger for bigger falls). */
    fun land(fall: Float) {
        stretch = -min(Squash.MAX_SQUASH, 0.07f + fall / 3200f)
        stretchV = 0f
    }

    /** No squashing for a moment (teleported, swapped in, a new level). */
    fun resetStretch() { stretch = 0f; stretchV = 0f }

    /** The stretch to draw with: none for poses that already have their own shape (or when it's too small to see). */
    fun drawStretch(g: TeamGame): Float {
        if (who == Who.ROCCO && (crouching || slamming || shellSpin || (flipT > 0 && !onGround) || (longJumping && !onGround) ||
                g.dino != null || g.megaT > 0f || g.capture != null)) return 0f
        if (who == Who.LUGO && (crouching || slamming || (flipT > 0 && !onGround) || (longJumping && !onGround))) return 0f
        return if (abs(stretch) < 0.005f) 0f else stretch
    }

    private val stretchGfx = StretchGfx()
    /** Draws MEGA Rocco's trunk swing, drill whirl and bubble twice as big, like him. */
    private val megaGfx = StretchGfx()

    fun draw(g: TeamGame, gfx: Gfx, ox: Float) {
        if (this === g.leader && g.inCannon != null) return
        // Squash and stretch, around his feet. Team Up! 3D scales its 3D shapes itself ([StretchingGfx]);
        // anything else draws through this hero's [StretchGfx].
        val st = drawStretch(g)
        if (st == 0f) { drawSized(g, gfx, ox); return }
        val sx = Squash.widthFor(st)
        val native = gfx as? StretchingGfx
        if (native == null) { drawSized(g, stretchGfx.aim(gfx, sx, 1f + st, cx + ox, bottom), ox); return }
        native.stretch(sx, 1f + st, cx + ox, bottom)
        try { drawSized(g, gfx, ox) } finally { native.unstretch() }
    }

    private fun drawSized(g: TeamGame, gfx: Gfx, ox: Float) {
        // Rocco is drawn a little shorter than his box, so he isn't taller than everybody else.
        val small = (who == Who.ROCCO && !mini && g.megaT <= 0f && g.capture == null && g.dino == null) || who == Who.LUGO
        val base = if (small) ScaledGfx(gfx, ROCCO_SCALE, (cx + ox) * (1 - ROCCO_SCALE), bottom * (1 - ROCCO_SCALE)) else gfx
        if (!g.babyMode || mini || (who == Who.ROCCO && (g.megaT > 0f || g.capture != null))) { drawBody(g, base, ox); return }
        // Baby time (the BABY MACHINE at home): little, with a bonnet and a pacifier.
        drawBody(g, Baby.shrink(base, cx + ox, bottom), ox)
        if (!shellSpin && !crouching && !(who == Who.ROCCO && g.dino != null) && !flickers(g)) {
            // Drill Rocco's drill is his hat: a bonnet would hide it.
            Baby.dress(gfx, cx + ox, bottom, facing, who == Who.MON, bonnet = who == Who.BLOCKY || who == Who.LUGO || (who == Who.ROCCO && g.power != Power.DRILL))
        }
    }

    /** Blinking for a moment after a hit (the leader, or LUGO after his own hit). */
    private fun flickers(g: TeamGame): Boolean {
        val t = if (this === g.leader) g.invuln else if (this === g.lugo) g.lugoInvuln else 0f
        return t > 0 && g.starT <= 0 && (t * 20).toInt() % 2 == 0
    }

    private fun drawBody(g: TeamGame, gfx: Gfx, ox: Float) {
        if (flickers(g)) return
        val walking = onGround && abs(vx) > 10 && (anim * 10).toInt() % 2 == 0
        val px = x - 2 + ox
        val py = bottom - 24
        if (g.starT > 0) {
            gfx.oval(px - 3, py - 3, w + 10, h + 8, argb(110, rainbow(g.time * 2)))
        }
        // Outfits: some hats (and Super Rocco's cape) go on top, the cape behind.
        val outfitHat = when {
            Style.spaceSuit && !mini && g.megaT <= 0f && g.capture == null && (g.dino == null || who != Who.ROCCO) -> HatKind.SPACE
            mini || shellSpin || crouching || g.power != Power.NONE -> HatKind.NONE
            who == Who.ROCCO && g.megaT <= 0f && g.capture == null && g.dino == null -> Style.rocco.hat
            who == Who.BLOCKY -> Style.blocky.hat
            else -> HatKind.NONE
        }
        Style.hat(gfx, outfitHat, cx + ox, py, 12f, facing, g.time, behind = true)
        when (who) {
            Who.ROCCO -> {
                // Drill Rocco's drill always turns, and whirs round fast while he spins.
                val drillPhase = (g.time * (if (drillSpin > 0f) 40f else 8f)).toInt()
                // Metal Rocco is all shiny silver.
                fun rs(f: Int): Sprite {
                    val s = if (g.power == Power.DRILL) Outline.of(PowerArt.drillRocco(f, drillPhase)) else TeamArt.rocco(g.power, f)
                    // Blue Cap Rocco is almost invisible.
                    return if (g.ghost) Ghost.of(s) else if (g.metal) Metal.of(s) else s
                }
                // The Wonder power-up pictures are bigger than Rocco (a wide elephant, a drill on top): [PowerArt.box]
                // keeps his body in the usual spot and lets the extra spill over.
                fun put(s: Sprite, x: Float, y: Float, w: Float, h: Float, flipX: Boolean, flipY: Boolean = false) =
                    PowerArt.box(gfx, s, x, y, w, h, flipX, flipY)
                // Drill Rocco's whirl, and Elephant Rocco's trunk or Bubble Rocco's bubble while he swings.
                fun wonderMove(pen: Gfx) {
                    if (drillSpin > 0f && g.power == Power.DRILL) PowerArt.spin(pen, cx + ox, if (crouching) bottom - 8f else py + 14f, g.time)
                    if (swing <= 0 || g.tanookiT > 0) return
                    when (g.power) {
                        // Elephant Rocco's trunk swings out: WHAM!
                        Power.ELEPHANT -> PowerArt.trunk(pen, cx + ox, py, facing, (1f - swing / PowerUps.TRUNK_TIME).coerceIn(0f, 1f))
                        // Bubble Rocco: a little bubble at his lips as he blows.
                        Power.BUBBLE -> PowerArt.bubble(pen, cx + facing * 8f + ox - 3f, py + 6f, 6f)
                        else -> {}
                    }
                }
                val frame = if (!onGround) 2 else if (walking) 1 else 0
                if (g.capture != null) { g.drawCapture(gfx, this, ox); return }
                if (g.megaT > 0f) {
                    // MEGA: twice as big, growing up from the feet.
                    val flash = g.megaT < 2f && (g.megaT * 8).toInt() % 2 == 0
                    put(rs(frame), px - 8, bottom - 48, 32f, 48f, facing < 0)
                    if (flash) gfx.rect(px - 8, bottom - 48, 32f, 48f, 0x55FFFFFF)
                    // His trunk, drill and bubbles are giant too (they hit as far as they're drawn).
                    if (!mini && PowerUps.isWonder(g.power) && (swing > 0f || drillSpin > 0f)) wonderMove(megaGfx.aim(gfx, 2f, 2f, cx + ox, bottom))
                    return
                }
                if (g.propT > 0f && !mini) PropellerItem.drawPropeller(gfx, cx + ox, bottom - 24, g.time)
                if (g.dino != null) {
                    // Riding Dash: Dash runs along below, Rocco sits in the saddle.
                    Dino.drawBody(gfx, cx + ox, bottom, facing, anim, walking || !onGround)
                    put(rs(if (onGround) 0 else 2), px + 1 - facing * 3, bottom - 42, 16f, 24f, facing < 0)
                    return
                }
                // Spinning the drill: he whirls round and round.
                val spinFlip = drillSpin > 0f && g.power == Power.DRILL && (drillSpin * 30f).toInt() % 2 == 0
                val flip = (facing < 0) != spinFlip
                when {
                    mini -> {
                        val s = if (!onGround) com.roccoquest.game.Sprites.smallJump else if (walking) com.roccoquest.game.Sprites.smallWalk else com.roccoquest.game.Sprites.smallStand
                        gfx.sprite(s, x - 1.5f + ox, bottom - 10, flipX = facing < 0, w = 10f, h = 10f)
                    }
                    shellSpin -> {
                        // Tucked into the blue shell, spinning along.
                        val spin = (anim * 24).toInt() % 2 == 0
                        gfx.sprite(com.roccoquest.game.Sprites.blueShell, px, bottom - 16, flipX = spin)
                        gfx.rect(px - facing * 8 + 4, bottom - 9, 7f, 1.5f, 0x99FFFFFF.toInt())
                    }
                    // Squatting: squash the sprite down.
                    crouching -> put(rs(0), px, bottom - 15, 16f, 15f, flip)
                    // Butt slam: tucked in, spinning, with speed lines.
                    slamming -> {
                        put(rs(2), px, py + 4, 16f, 20f, (anim * 20).toInt() % 2 == 0)
                        if (slamPause <= 0) for (i in 0 until 3) gfx.rect(px + 2 + i * 5, py - 10, 1.5f, 10f, 0xAAFFFFFF.toInt())
                    }
                    // Double jump: a quick spinning flip.
                    flipT > 0 && !onGround -> {
                        val spin = (flipT * 24).toInt() % 4
                        put(rs(2), px, py, 16f, 24f, spin >= 2, spin == 1 || spin == 2)
                    }
                    // Long jump: stretched out flat like a superhero.
                    longJumping && !onGround -> {
                        put(rs(2), px - 3, py + 6, 22f, 18f, facing < 0)
                        gfx.rect(px - facing * 10 + 4, py + 14, 8f, 1.5f, 0x99FFFFFF.toInt())
                    }
                    // (Squash and stretch is done for the whole of him in [draw].)
                    else -> put(rs(frame), px, py, 16f, 24f, flip)
                }
                if (!mini && !shellSpin) {
                    if (g.tanookiT > 0) TeamArt.tanooki(gfx, cx + ox, py, bottom, facing, anim, swing > 0, crouching)
                    if (g.wingT > 0) TeamArt.wingCap(gfx, cx + ox, if (crouching) bottom - 16 else py, anim, !onGround)
                }
                // (Mini Rocco has no trunk or drill: he just punches.)
                if (!mini) wonderMove(gfx)
                if (swing > 0 && g.tanookiT <= 0 && (mini || !PowerUps.isWonder(g.power))) {
                    // His fist (Mini Rocco's little one is down by his middle).
                    if (mini) gfx.oval(cx + facing * 5f + ox - 1.5f, bottom - 6.5f, 3f, 3f, 0xFFFFC08A.toInt())
                    else gfx.oval(cx + facing * 8 + ox - 2, y + 11, 4f, 4f, 0xFFFFC08A.toInt())
                }
            }
            Who.BLOCKY -> {
                gfx.sprite(TeamArt.blocky(g.power, walking || !onGround), px, py, flipX = facing < 0)
                val p = if (swing > 0) 1f - swing / 0.22f else 0f
                val base = if (g.digDown && swing > 0) 0.6f else 0f
                val a = if (swing > 0) -1.9f + p * 2.6f + base else -2.3f
                val hx = cx + facing * 4 + ox
                val angle = if (facing > 0) a else (Math.PI.toFloat() - a)
                if (swordSwing && swing > 0) TeamArt.sword(gfx, hx, y + 13, angle, g.sword)
                else TeamArt.pickaxe(gfx, hx, y + 13, angle, g.pickTier)
                // His sword hangs on his back when he isn't using it.
                if (g.sword != Sword.NONE && !(swordSwing && swing > 0)) {
                    TeamArt.sword(gfx, cx - facing * 3 + ox, y + 20, if (facing > 0) -1.2f else (Math.PI.toFloat() + 1.2f), g.sword)
                }
            }
            Who.MON -> TeamArt.mon(gfx, mon, cx + ox, bottom, g.time + x * 0.01f, facing, swing > 0 || g.superFlash > 0, walking)
            Who.LUGO -> {
                // Rocco's poses with LUGO's (taller) pictures: [PowerArt.box] lets the extra height go up.
                fun put(s: Sprite, x: Float, y: Float, w: Float, h: Float, flipX: Boolean, flipY: Boolean = false) =
                    PowerArt.box(gfx, s, x, y, w, h, flipX, flipY)
                val flip = facing < 0
                when {
                    crouching -> put(LugoArt.lugo(g.power, 0), px, bottom - 15, 16f, 15f, flip)
                    slamming -> {
                        put(LugoArt.lugo(g.power, 2), px, py + 4, 16f, 20f, (anim * 20).toInt() % 2 == 0)
                        if (slamPause <= 0) for (i in 0 until 3) gfx.rect(px + 2 + i * 5, py - 10, 1.5f, 10f, 0xAAFFFFFF.toInt())
                    }
                    flipT > 0 && !onGround -> {
                        val spin = (flipT * 24).toInt() % 4
                        put(LugoArt.lugo(g.power, 2), px, py, 16f, 24f, spin >= 2, spin == 1 || spin == 2)
                    }
                    longJumping && !onGround -> {
                        put(LugoArt.lugo(g.power, 2), px - 3, py + 6, 22f, 18f, flip)
                        gfx.rect(px - facing * 10 + 4, py + 14, 8f, 1.5f, 0x99FFFFFF.toInt())
                    }
                    else -> put(LugoArt.lugo(g.power, if (!onGround) 2 else if (walking) 1 else 0), px, py, 16f, 24f, flip)
                }
                if (swing > 0) gfx.oval(cx + facing * 8 + ox - 2, y + 11, 4f, 4f, 0xFFFFC08A.toInt())
            }
        }
        Style.hat(gfx, outfitHat, cx + ox, py, 12f, facing, g.time)
        if (who == Who.MON) Style.drawCostume(gfx, mon, cx + ox, bottom, facing, g.time)
        // Worn armor: a helmet and a chest plate in the armor's color.
        if (g.armorType != Armor.NONE && who != Who.MON && !mini && !shellSpin && !crouching) {
            val c = (g.armorType.color and 0x00FFFFFF) or 0xE0000000.toInt()
            gfx.rect(px + 4, py - 1, 9f, 3f, c)
            gfx.rect(px + 3, py + 1, 2f, 4f, c)
            gfx.rect(px + 4, py + 9, 9f, 5f, c)
            gfx.rect(px + 5, py + 10, 2f, 1f, 0x88FFFFFF.toInt())
        }
        if (g.armor > 0 && who != Who.MON && (g.time * 4).toInt() % 2 == 0) {
            gfx.oval(px - 1, py - 1, 18f, 26f, argb(40, 0x2EB84A))
        }
    }

    private companion object {
        /** How hard a squash springs back, and how fast the wobble after it dies down. */
        const val STRETCH_PULL = 380f
        const val STRETCH_DAMP = 17f
    }
}
