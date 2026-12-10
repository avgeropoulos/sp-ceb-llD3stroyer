class_name Mons
## The partner lines (same names as the real Team Up!), how they level up and evolve.
## Our own designs: a water turtle, a grass dino, a fire lizard, the electric puffball,
## and 12 newer lines (rock armadillo, sheet ghost, bird, psychic fox, ice seal, beetle,
## little dragon, fairy bunny, goo frog, steel hedgehog, boxing kangaroo, singing puff,
## friendly blue bomb, little star,
## prickly cactus, football critter, honey bee, magnet robot). Evolving takes a while: Lv 7 and Lv 14 (Sparky: Lv 10).

const ORDER := ["water", "grass", "fire", "spark", "rock", "ghost", "bird", "mind", "ice", "bug", "dragon", "fairy",
	"poison", "steel", "fight", "sound", "bomb", "star", "cactus", "kicker", "bee", "robot", "clock", "dino", "rocket", "whale", "train", "knight", "pinball", "puck", "bubble", "domino"]

const LINES := {
	"water": {"names": ["SPLASHY", "TIDAL", "HYDRO"], "type": "WATER", "color": Color("3f9fe0"),
		"action": "WATER GUN", "super": "HYDRO WAVE", "evolve": [7, 14],
		"speed": [5.4, 5.2, 5.0], "jump": [12.6, 12.4, 12.2],
		"about": "Water turtle. Heavy stomps. SUPER: a giant wave both ways!"},
	"grass": {"names": ["SEEDY", "SPROUT", "BLOOM"], "type": "GRASS", "color": Color("3cb878"),
		"action": "VINE WHIP", "super": "SOLAR BEAM", "evolve": [7, 14],
		"speed": [5.6, 5.5, 5.3], "jump": [12.8, 12.6, 12.4],
		"about": "Grass dino. Vine whip hits hard and digs. SUPER: a huge beam!"},
	"fire": {"names": ["EMBER", "SCORCH", "BLAZE"], "type": "FIRE", "color": Color("ff7a3a"),
		"action": "FIREBALL", "super": "FIRE SPIN", "evolve": [7, 14],
		"speed": [6.4, 6.6, 6.8], "jump": [13.0, 13.2, 13.4],
		"about": "Fire lizard. Bouncing fireballs. BLAZE glides! SUPER: a ring of fire!"},
	"spark": {"names": ["SPARKY", "ZAPPER"], "type": "ELECTRIC", "color": Color("ffcf33"),
		"action": "ZAP", "super": "THUNDERBOLT", "evolve": [10],
		"speed": [6.6, 6.9], "jump": [13.2, 13.6],
		"about": "Electric puffball. Fast, jumps highest. SUPER: thunderbolts!"},
	"rock": {"names": ["PEBBLIT", "BOULDRO", "TERRADON"], "type": "ROCK", "color": Color("9a7b5a"),
		"action": "ROCK THROW", "super": "EARTHQUAKE", "evolve": [7, 14],
		"speed": [5.0, 4.9, 4.8], "jump": [12.2, 12.1, 12.0],
		"about": "Rocky armadillo. Boulders that bounce and smash blocks. SUPER: an earthquake!"},
	"ghost": {"names": ["BOOLET", "SPOOKLE", "PHANTOMA"], "type": "GHOST", "color": Color("8a6fd6"),
		"action": "SHADOW BALL", "super": "BIG SCARE", "evolve": [7, 14],
		"speed": [5.8, 6.0, 6.2], "jump": [12.6, 12.8, 13.0],
		"about": "Floaty sheet ghost. Shots fly through walls. Floats down slowly. SUPER: scares everyone!"},
	"bird": {"names": ["PIPWING", "SWOOPER", "SKYHAWK"], "type": "FLYING", "color": Color("5ab0e8"),
		"action": "GUST", "super": "TORNADO", "evolve": [7, 14],
		"speed": [6.2, 6.5, 6.8], "jump": [13.0, 13.3, 13.6],
		"about": "Little bird. Hold JUMP to glide! Gusts push bad guys away. SUPER: a tornado!"},
	"mind": {"names": ["MYSTIKIT", "FOXSEER", "ASTRAFOX"], "type": "PSYCHIC", "color": Color("e05fb0"),
		"action": "PSY ORB", "super": "MIND BLAST", "evolve": [7, 14],
		"speed": [5.9, 6.1, 6.3], "jump": [12.8, 13.0, 13.2],
		"about": "Floaty fox with a gem. Orbs chase bad guys. SUPER: hits everyone near!"},
	"ice": {"names": ["SNOWPUP", "FROSTEAL", "BLIZZARC"], "type": "ICE", "color": Color("7fd8f0"),
		"action": "ICE BEAM", "super": "BLIZZARD", "evolve": [7, 14],
		"speed": [5.5, 5.4, 5.3], "jump": [12.4, 12.3, 12.2],
		"about": "Snow seal. Ice beams go through a whole line of bad guys. SUPER: a blizzard!"},
	"bug": {"names": ["BUZZLET", "BEETLEBUD", "TITANBUG"], "type": "BUG", "color": Color("7cb342"),
		"action": "STRING SHOT", "super": "BUG SWARM", "evolve": [7, 14],
		"speed": [5.7, 5.6, 5.5], "jump": [12.6, 12.6, 12.6],
		"about": "Beetle with a horn. Long sticky string. SUPER: a swarm of bugs!"},
	"dragon": {"names": ["DRAKLET", "WYVERNO", "DRAGOROAR"], "type": "DRAGON", "color": Color("5a6fd6"),
		"action": "DRAGON BREATH", "super": "DRAGON METEOR", "evolve": [7, 14],
		"speed": [6.0, 6.2, 6.4], "jump": [12.8, 13.0, 13.2],
		"about": "Little dragon. Breathes fire in front. SUPER: meteors from the sky!"},
	"fairy": {"names": ["PIXIBUN", "FLUFFAIRY", "STARABBIT"], "type": "FAIRY", "color": Color("ff8fc8"),
		"action": "SPARKLE", "super": "HEAL BLOOM", "evolve": [7, 14],
		"speed": [6.0, 6.2, 6.4], "jump": [13.4, 13.6, 13.8],
		"about": "Pink bunny. Jumps high. SUPER: hurts bad guys and heals your hearts!"},
	"poison": {"names": ["GLOOPLET", "TOADZOO", "VENOTOAD"], "type": "POISON", "color": Color("a45bd6"),
		"action": "GOO BALL", "super": "TOXIC CLOUD", "evolve": [7, 14],
		"speed": [5.6, 5.7, 5.8], "jump": [13.4, 13.6, 13.8],
		"about": "Goo frog. Big froggy jumps. Goo balls bounce along. SUPER: a toxic cloud!"},
	"steel": {"names": ["CLANKIT", "GEARHOG", "IRONSPINE"], "type": "STEEL", "color": Color("8f9bb0"),
		"action": "STEEL SPIKE", "super": "SPIKE STORM", "evolve": [7, 14],
		"speed": [6.2, 6.5, 6.8], "jump": [12.6, 12.7, 12.8],
		"about": "Steel hedgehog. Spikes fly through a whole line of bad guys. SUPER: a storm of spikes!"},
	"fight": {"names": ["PUNCHKIN", "BOXAROO", "CHAMPAROO"], "type": "FIGHTING", "color": Color("d84a4a"),
		"action": "MEGA PUNCH", "super": "CHAMP COMBO", "evolve": [7, 14],
		"speed": [6.0, 6.2, 6.4], "jump": [13.2, 13.4, 13.6],
		"about": "Boxing kangaroo. Short, super strong punches. SUPER: a huge combo!"},
	"sound": {"names": ["HUMMI", "MELODEE", "SYMPHONIA"], "type": "MUSIC", "color": Color("f2a93b"),
		"action": "SONG NOTE", "super": "LULLABY", "evolve": [7, 14],
		"speed": [5.8, 6.0, 6.2], "jump": [12.8, 13.0, 13.2],
		"about": "Singing puff. Notes wave through walls. SUPER: a lullaby that sends bad guys to sleep!"},
	"bomb": {"names": ["BOOMLET", "BLASTO", "KABOOMER"], "type": "BOMB", "color": Color("3f7fe8"),
		"action": "BOMB TOSS", "super": "BIG BANG", "evolve": [7, 14],
		"speed": [5.6, 5.7, 5.8], "jump": [12.8, 13.0, 13.2],
		"about": "Friendly blue bomb. Tosses bombs that go BOOM on everyone near. SUPER: one huge bang!"},
	"star": {"names": ["TWINKLE", "COMETTA", "GALAXIA"], "type": "STAR", "color": Color("ffd84a"),
		"action": "STAR SHOT", "super": "STARFALL", "evolve": [7, 14],
		"speed": [6.2, 6.4, 6.6], "jump": [13.4, 13.6, 13.8],
		"about": "Little star. Quick twin star shots. SUPER: falling stars, and every bad guy hit drops coins!"},
	"cactus": {"names": ["PRICKLE", "THORNY", "CACTORN"], "type": "CACTUS", "color": Color("4fa85a"),
		"action": "NEEDLES", "super": "NEEDLE STORM", "evolve": [7, 14],
		"speed": [5.7, 5.8, 5.9], "jump": [12.8, 13.0, 13.2],
		"about": "Prickly cactus. Shoots five needles in a wide fan. SUPER: needles fly out all round!"},
	"kicker": {"names": ["KICKY", "DRIBBLO", "GOALIATH"], "type": "SPORT", "color": Color("3f8fff"),
		"action": "POWER SHOT", "super": "HAT TRICK", "evolve": [7, 14],
		"speed": [6.3, 6.5, 6.7], "jump": [13.2, 13.4, 13.6],
		"about": "Football critter. Fast and kicks a hard ball. SUPER: GOAL! GOAL! GOAL! Three big hits!"},
	"bee": {"names": ["BIZZY", "BUMBLOW", "QUEENBUZZ"], "type": "HONEY", "color": Color("ffc21e"),
		"action": "HONEY BLOB", "super": "HONEY FLOOD", "evolve": [7, 14],
		"speed": [6.2, 6.4, 6.6], "jump": [13.6, 13.8, 14.0],
		"about": "Honey bee. Its honey blob makes a bad guy STUCK. SUPER: a flood of honey sticks everybody!"},
	"robot": {"names": ["BEEPO", "WHIRRO", "GIGABEEP"], "type": "MAGNET", "color": Color("7fd4ff"),
		"action": "MAGNET BOLT", "super": "MEGA MAGNET", "evolve": [7, 14],
		"speed": [5.8, 5.9, 6.0], "jump": [12.8, 13.0, 13.2],
		"about": "Magnet robot. Its bolt tugs a bad guy closer. SUPER: drags them all into one heap and zaps them!"},
	"clock": {"names": ["TICKLET", "TOCKLE", "CHRONOX"], "type": "TIME", "color": Color("9fe8ff"),
		"action": "TICK SHOT", "super": "TIME STOP", "evolve": [7, 14],
		"speed": [6.0, 6.2, 6.4], "jump": [13.2, 13.4, 13.6],
		"about": "Alarm clock. Its tick shot FREEZES a bad guy for a moment. SUPER: stops time for everybody near!"},
	"dino": {"names": ["DINOBIT", "RAPTORO", "TYRANTO"], "type": "DINO", "color": Color("5fc45a"),
		"action": "CHOMP", "super": "DINO STOMP", "evolve": [7, 14],
		"speed": [6.3, 6.5, 6.7], "jump": [13.0, 13.2, 13.4],
		"about": "Little dinosaur. Its CHOMP bites hard up close. SUPER: a giant stomp throws everybody in the air!"},
	"rocket": {"names": ["POPLET", "SPARKLO", "FIREWORX"], "type": "FIREWORK", "color": Color("ff6ad0"),
		"action": "POP SHOT", "super": "GRAND FINALE", "evolve": [7, 14],
		"speed": [6.4, 6.6, 6.8], "jump": [13.6, 13.8, 14.0],
		"about": "Little firework. Its shot goes POP and hits the bad guys standing next to it too. SUPER: a sky full of fireworks!"},
	"train": {"names": ["TOOTLE", "TOOTRAIN", "EXPRESSO"], "type": "STEAM", "color": Color("ff8a6a"),
		"action": "WHISTLE", "super": "FULL STEAM", "evolve": [7, 14],
		"speed": [6.6, 6.9, 7.2], "jump": [12.8, 13.0, 13.2],
		"about": "Little engine, and fast! Its WHISTLE blows a bad guy backwards. SUPER: steam blows everybody away!"},
	"pinball": {"names": ["BUMPLE", "BUMPSTER", "JACKPOT"], "type": "BOUNCY", "color": Color("ff5aa8"),
		"action": "PING", "super": "MULTIBALL", "evolve": [7, 14],
		"speed": [6.2, 6.4, 6.6], "jump": [13.6, 13.9, 14.2],
		"about": "A bouncy silver ball with a bumper hat. Its PING bounces a bad guy up in the air. SUPER: MULTIBALL pings everybody!"},
	"bubble": {"names": ["BUBBLY", "SUDSY", "BIG SUDS"], "type": "BUBBLE", "color": Color("9fe0ff"),
		"action": "BUBBLE", "super": "BUBBLE BATH", "evolve": [7, 14],
		"speed": [6.0, 6.2, 6.4], "jump": [13.8, 14.1, 14.4],
		"about": "A wobbly soap bubble with a rubber-duck hat. Its BUBBLE traps a bad guy for a moment. SUPER: BUBBLE BATH traps everybody!"},
	"domino": {"names": ["DOTSO", "DOUBLE SIX", "TIMBER"], "type": "DOMINO", "color": Color("fdfdf4"),
		"action": "TOPPLE", "super": "CHAIN REACTION", "evolve": [7, 14],
		"speed": [6.1, 6.3, 6.5], "jump": [13.0, 13.2, 13.4],
		"about": "A little domino on two feet. Its TOPPLE knocks one bad guy into the next. SUPER: CHAIN REACTION, CLACK CLACK CLACK!"},
	"puck": {"names": ["PUCKY", "SLAPPY", "SLAPSHOT"], "type": "HOCKEY", "color": Color("bfe6ff"),
		"action": "SLAP SHOT", "super": "POWER PLAY", "evolve": [7, 14],
		"speed": [6.4, 6.7, 7.0], "jump": [12.8, 13.0, 13.2],
		"about": "A little hockey puck with a helmet and a stick. Its SLAP SHOT is super fast and slides a bad guy away. SUPER: POWER PLAY!"},
	"knight": {"names": ["SQUIRE", "SIR SHINE", "LORD LANCE"], "type": "KNIGHT", "color": Color("c4cede"),
		"action": "LANCE", "super": "ROYAL CHARGE", "evolve": [7, 14],
		"speed": [5.8, 6.0, 6.2], "jump": [13.2, 13.4, 13.6],
		"about": "Tiny knight in shiny armour. Its LANCE goes through every bad guy in its way. SUPER: CLANG! A royal charge!"},
	"whale": {"names": ["SPOUTY", "WHALEO", "GEYZAR"], "type": "SPLASH", "color": Color("5ab8ff"),
		"action": "SPOUT", "super": "BIG SPLASH", "evolve": [7, 14],
		"speed": [5.9, 6.1, 6.3], "jump": [13.0, 13.2, 13.4],
		"about": "Baby whale. Its SPOUT shoots a bad guy up in the air. SUPER: a giant wave washes everybody away!"},
}

const MAX_LEVEL := 20
## Size (sprite height), collision half-width and height for each evolution stage.
const STAGE_SIZE := [[1.95, 0.32, 0.9], [2.4, 0.4, 1.1], [3.0, 0.5, 1.4]]

const XP_FOE := 12
const XP_BOSS := 60
const XP_CLEAR := 40


## XP needed to go from level L to L+1.
static func need(level: int) -> int:
	return 30 + 18 * level


static func level_of(xp: int) -> int:
	var lv := 1
	var left := xp
	while lv < MAX_LEVEL and left >= need(lv):
		left -= need(lv)
		lv += 1
	return lv


## How far into the current level (0..1), for the XP bar.
static func progress(xp: int) -> float:
	var lv := 1
	var left := xp
	while lv < MAX_LEVEL and left >= need(lv):
		left -= need(lv)
		lv += 1
	return 1.0 if lv >= MAX_LEVEL else float(left) / need(lv)


static func stage_of(line: String, level: int) -> int:
	var st := 0
	for e in LINES[line].evolve:
		if level >= e:
			st += 1
	return st


static func name_of(line: String, stage: int) -> String:
	return LINES[line].names[stage]


## Picture / model name, e.g. "water1". Sparky's first form keeps its old pictures.
static func form(line: String, stage: int) -> String:
	return "%s%d" % [line, stage]


## The paper picture used for faces on menus.
static func face(line: String, stage: int) -> String:
	return "mon_%s_face" % form(line, stage)
