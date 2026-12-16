class_name Team
## Everyone you can play as. Pick 2 human-like heroes and 1 partner on the TEAM screen.
## Our own look-alikes with made-up names: LUCKY (tall green brother), ALIX (Minecraft girl
## with orange hair), PETAL (a princess who floats), SPOTTY (mushroom-cap kid, super fast)
## BRAWLO (a big yellow-capped bruiser who shoulder-bashes), NINJA KIKO (throws ninja stars)
## and ROBO BOLT (a little robot with a rocket pack). Then 4 friends who aren't people at all:
## TWINKLE (a happy Christmas tree), ROBO POOPY (a silly robot poop), BOOMER (a friendly blue
## bomb) and REXY (a little dino). They're ready from the start.
##
## The game keeps two human slots, heroes.rocco (slot 1) and heroes.blocky (slot 2); the
## hero in each slot is whoever `Hero.who` says (Rocco and Blocky by default).

const ORDER := ["rocco", "blocky", "lucky", "alix", "petal", "spotty", "brawlo", "kiko", "bolt", "twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy"]
## The friends who aren't built like people (their own 3D models and paper pictures).
const CRITTERS := ["twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy"]

const INFO := {
	"rocco": {"name": "ROCCO", "speed": 5.6, "jump": 12.6, "hw": 0.3, "h": 1.45, "size": 1.8, "feet": 28.0,
		"action": "LONG JUMP", "need": 0, "pitch": 1.15, "italian": true,
		"about": "Long jump, triple jump, backflip, wall kick, dive. The Mario 64 moves!",
		"go": "Okey dokey!", "hi": "Let's-a go!", "color": Color("e8413b")},
	"blocky": {"name": "BLOCKY", "speed": 5.0, "jump": 10.8, "hw": 0.32, "h": 1.5, "size": 1.9, "feet": 30.0,
		"action": "MINE", "need": 0, "pitch": 0.8,
		"about": "Digs through any block with his pickaxe. Finds ores!",
		"go": "Let's dig!", "hi": "Time to mine!", "color": Color("3f7fd9")},
	"lucky": {"name": "LUCKY", "speed": 5.4, "jump": 14.2, "hw": 0.3, "h": 1.7, "size": 2.1, "feet": 28.0,
		"action": "SPIN JUMP", "need": 1, "pitch": 1.0, "italian": true,
		"about": "Jumps the highest and floats down slowly. ACTION: a spinning super jump!",
		"go": "Lucky time!", "hi": "Okey dokey, I'm-a ready!", "color": Color("3cb85a")},
	"alix": {"name": "ALIX", "speed": 5.2, "jump": 11.4, "hw": 0.3, "h": 1.5, "size": 1.9, "feet": 30.0,
		"action": "MINE / BOW", "need": 2, "pitch": 1.25,
		"about": "Mines blocks like Blocky, and shoots arrows at bad guys in front of her!",
		"go": "Bow ready!", "hi": "Let's build something awesome!", "color": Color("ff8a2a")},
	"petal": {"name": "PETAL", "speed": 5.3, "jump": 12.0, "hw": 0.3, "h": 1.55, "size": 1.95, "feet": 28.0,
		"action": "TWIRL", "need": 3, "pitch": 1.4,
		"about": "Hold JUMP in the air to float! ACTION: a twirl that bonks bad guys around her.",
		"go": "Here I come!", "hi": "A princess can jump too!", "color": Color("ff8fc0")},
	"spotty": {"name": "SPOTTY", "speed": 7.0, "jump": 12.2, "hw": 0.28, "h": 1.2, "size": 1.55, "feet": 26.0,
		"action": "DASH", "need": 4, "pitch": 1.6,
		"about": "The fastest runner! ACTION: a super-speed dash that knocks bad guys over.",
		"go": "Zoom zoom!", "hi": "Hooray! I'm on the team!", "color": Color("e8413b")},
	"brawlo": {"name": "BRAWLO", "speed": 4.8, "jump": 11.0, "hw": 0.38, "h": 1.5, "size": 2.0, "feet": 30.0,
		"action": "BASH", "need": 5, "pitch": 0.7,
		"about": "Big and strong! ACTION: a shoulder bash that smashes blocks and bad guys.",
		"go": "Wa ha ha!", "hi": "BRAWLO is the BEST!", "color": Color("ffd23a")},
	"kiko": {"name": "KIKO", "speed": 6.2, "jump": 12.8, "hw": 0.3, "h": 1.5, "size": 1.9, "feet": 28.0,
		"action": "NINJA STARS", "need": 6, "pitch": 1.3,
		"about": "A super fast ninja! Double jump, and ACTION throws three spinning ninja stars.",
		"go": "Hi-yah!", "hi": "Ninja KIKO, ready!", "color": Color("2a2e45")},
	"bolt": {"name": "BOLT", "speed": 5.0, "jump": 11.4, "hw": 0.32, "h": 1.45, "size": 1.85, "feet": 30.0,
		"action": "ROCKET", "need": 8, "pitch": 0.9,
		"about": "A little robot with a rocket pack! ACTION blasts him up into the sky, even in the air.",
		"go": "Beep boop!", "hi": "BOLT ONLINE. LET'S GO!", "color": Color("54c8ff")},
	"twinkle": {"name": "TWINKLE", "speed": 5.0, "jump": 11.8, "hw": 0.34, "h": 1.5, "size": 1.95, "feet": 30.0,
		"action": "ORNAMENTS", "need": 0, "pitch": 1.35,
		"about": "A happy Christmas tree! ACTION throws shiny ornaments all around her. Ho ho ho!",
		"go": "Ho ho ho!", "hi": "Merry Christmas! Let's go!", "color": Color("2fa84f")},
	"poopy": {"name": "ROBO POOPY", "speed": 5.4, "jump": 11.8, "hw": 0.32, "h": 1.3, "size": 1.75, "feet": 30.0,
		"action": "TOOT BOOST", "need": 0, "pitch": 1.1,
		"about": "A silly robot poop! ACTION: a stinky TOOT zooms him forward, and the stink cloud makes bad guys dizzy.",
		"go": "Toot toot!", "hi": "ROBO POOPY ONLINE. PFFFT!", "color": Color("8a5a35")},
	"boomer": {"name": "BOOMER", "speed": 5.0, "jump": 11.4, "hw": 0.34, "h": 1.3, "size": 1.75, "feet": 30.0,
		"action": "KA-BOOM", "need": 0, "pitch": 0.9,
		"about": "A friendly blue bomb! ACTION: KA-BOOM blows up the bad guys all around him (it never hurts him).",
		"go": "Ka-boom!", "hi": "Let's go boom!", "color": Color("2a6ae8")},
	"rexy": {"name": "REXY", "speed": 5.8, "jump": 12.4, "hw": 0.32, "h": 1.4, "size": 1.85, "feet": 30.0,
		"action": "CHOMP", "need": 0, "pitch": 1.2,
		"about": "A little dino! Double jump, and ACTION is a big CHOMP that bites the bad guy in front.",
		"go": "Rawr!", "hi": "Rexy wants to play!", "color": Color("4fc05a")},
	"snowy": {"name": "SNOWY", "speed": 4.8, "jump": 11.4, "hw": 0.34, "h": 1.55, "size": 2.0, "feet": 30.0,
		"action": "SNOWBALL", "need": 0, "pitch": 1.0,
		"about": "A jolly snowman! ACTION throws a big SNOWBALL that freezes the bad guy it hits. Brrr!",
		"go": "Brrr!", "hi": "Let it snow! Let's go!", "color": Color("5aa8e0")},
	"ginger": {"name": "GINGER", "speed": 6.6, "jump": 12.2, "hw": 0.3, "h": 1.35, "size": 1.8, "feet": 30.0,
		"action": "CATCH ME!", "need": 0, "pitch": 1.1,
		"about": "A speedy gingerbread kid! The fastest runner, and ACTION zooms ahead, knocking bad guys over.",
		"go": "Catch me!", "hi": "Run, run, as fast as you can!", "color": Color("c8803f")},
	"rudy": {"name": "RUDY", "speed": 5.6, "jump": 12.6, "hw": 0.32, "h": 1.5, "size": 1.95, "feet": 30.0,
		"action": "NOSE GLOW", "need": 0, "pitch": 1.0,
		"about": "A little reindeer with a glowing red nose! Double jump, and ACTION flashes his nose so bad guys get dizzy.",
		"go": "Jingle jingle!", "hi": "Rudy's nose is ready!", "color": Color("9a6236")},
}

## Heroes with a mid-air double jump (Rocco's is special: see main.gd _rocco_*).
const DOUBLE_JUMPERS := ["rocco", "lucky", "petal", "spotty", "kiko", "rexy", "rudy"]
## Heroes who mine with ACTION (and swing a pickaxe).
const MINERS := ["blocky", "alix"]


static func info(id: String) -> Dictionary:
	return INFO.get(id, INFO.rocco)


static func name_of(id: String) -> String:
	return String(info(id).name)


## Worlds you must clear to unlock this hero.
static func need(id: String) -> int:
	return int(info(id).need)


static func unlocked(cleared_w: Dictionary) -> Array:
	var n := 0
	for w in cleared_w:
		if int(cleared_w[w]) > 0:
			n += 1
	var out := []
	for id in ORDER:
		if need(id) <= n:
			out.append(id)
	return out


## Paper pictures for a hero (the same names for every look).
static func frames(id: String) -> Dictionary:
	match id:
		"rocco":
			return {"idle": ["rocco_idle"], "blink": ["rocco_blink"], "run": ["rocco_run1", "rocco_idle", "rocco_run2", "rocco_idle"],
				"jump": ["rocco_jump"], "fall": ["rocco_fall"], "slam": ["rocco_slam"], "hurt": ["rocco_hurt"], "win": ["rocco_win"],
				"long": ["rocco_long"], "dive": ["rocco_dive"], "slide": ["rocco_slide"], "wallkick": ["rocco_kick"], "sideflip": ["rocco_jump"],
				"flip": ["rocco_tuck0", "rocco_tuck1", "rocco_tuck2", "rocco_tuck3", "rocco_tuck4", "rocco_tuck5", "rocco_tuck6", "rocco_tuck7"],
				"backflip": ["rocco_tuck0", "rocco_tuck7", "rocco_tuck6", "rocco_tuck5", "rocco_tuck4", "rocco_tuck3", "rocco_tuck2", "rocco_tuck1"]}
		"blocky":
			return {"idle": ["blocky_idle"], "run": ["blocky_run1", "blocky_idle", "blocky_run2", "blocky_idle"],
				"jump": ["blocky_jump"], "fall": ["blocky_jump"], "mine": ["blocky_mine1", "blocky_mine2"], "hurt": ["blocky_hurt"], "win": ["blocky_mine1"]}
	var b := id + "_"
	return {"idle": [b + "idle"], "run": [b + "run1", b + "idle", b + "run2", b + "idle"], "jump": [b + "jump"], "fall": [b + "jump"],
		"slam": [b + "jump"], "hurt": [b + "hurt"], "win": [b + "jump"], "mine": [b + "act", b + "idle"], "act": [b + "act"]}
