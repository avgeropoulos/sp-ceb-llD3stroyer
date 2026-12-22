class_name HomePet
extends Node3D
## PETS at home. Beat a boss and a little friend from its world comes to live with you:
##
##   PIP the baby dino    (REX KRAG, World 20)     hops after you, digs up a coin now and then
##   POLLY the parrot     (CAPTAIN KRAG, World 19) flies beside you, finds a GEM now and then
##   WISP the little ghost (SPOOK KRAG, World 21)  floats after you, finds 3 coins now and then
##   BOLT the tiny robot  (ROBO KRAG, World 26)    rolls after you, digs up ORE now and then
##   BUZZY the bee        (BUZZ KRAG, World 27)    buzzes beside you, brings 2 coins of honey money
##   TOCK the cuckoo      (CLOCK KRAG, World 28)   flaps after you, finds 4 coins now and then
##   FIZZ the firework    (ROCKET KRAG, World 29)  zips after you, pops out 5 coins now and then
##   SPLISH the duck      (BLAZE KRAG, World 30)   waddles after you, finds a SAPPHIRE now and then
##   CHUFF the engine     (STEAM KRAG, World 31)   rolls after you, puffs out 6 coins now and then
##   TROT the pony        (KNIGHT KRAG, World 32)  trots after you, digs up ore now and then
##   DING the pinball     (PINBALL KRAG, World 33) rolls after you, rings up 7 coins now and then
##   WADDLES the penguin  (HOCKEY KRAG, World 34)  waddles after you, slides you 8 coins now and then
##   DOTTY the die        (DOMINO KRAG, World 35)  tumbles after you, rolls you a gem now and then
##
## They follow whoever you steer, sit (or hover) and look at you when you stop, and give you
## a heart when you come close to pet them. Each keeps its own place in the line.

const KINDS := {
	"pip": {"name": "PIP", "world": "dino", "color": "c8ff9a", "fly": 0.0, "every": 45.0, "coins": 1, "found": "PIP found a coin!"},
	"polly": {"name": "POLLY", "world": "pirate", "color": "ffd23a", "fly": 1.5, "every": 80.0, "gem": true, "found": "POLLY found a gem!"},
	"wisp": {"name": "WISP", "world": "spooky", "color": "d8d0ff", "fly": 0.7, "every": 60.0, "coins": 3, "found": "WISP found 3 coins!"},
	"bolt": {"name": "BOLT", "world": "factory", "color": "9fd8ff", "fly": 0.0, "every": 70.0, "ore": true, "found": "BOLT dug up some ore!"},
	"buzzy": {"name": "BUZZY", "world": "hive", "color": "ffd23a", "fly": 1.2, "every": 50.0, "coins": 2, "found": "BUZZY brought honey money!"},
	"tock": {"name": "TOCK", "world": "clock", "color": "ffb48a", "fly": 1.0, "every": 65.0, "coins": 4, "found": "TOCK found 4 coins!"},
	"fizz": {"name": "FIZZ", "world": "festival", "color": "ff6ad0", "fly": 1.1, "every": 55.0, "coins": 5, "found": "FIZZ popped out 5 coins!"},
	"splish": {"name": "SPLISH", "world": "splash", "color": "ffd23a", "fly": 0.0, "every": 90.0, "sapphire": true, "found": "SPLISH found a SAPPHIRE!"},
	"chuff": {"name": "CHUFF", "world": "train", "color": "ff8a6a", "fly": 0.0, "every": 60.0, "coins": 6, "found": "CHUFF puffed out 6 coins!"},
	"trot": {"name": "TROT", "world": "knight", "color": "f0d9a8", "fly": 0.0, "every": 75.0, "ore": true, "found": "TROT dug up some ore!"},
	"ding": {"name": "DING", "world": "pinball", "color": "dfe6f4", "fly": 0.0, "every": 60.0, "coins": 7, "found": "DING! DING rang up 7 coins!"},
	"waddles": {"name": "WADDLES", "world": "rink", "color": "bfe6ff", "fly": 0.0, "every": 60.0, "coins": 8, "found": "WADDLES slid you 8 coins!"},
	"dotty": {"name": "DOTTY", "world": "games", "color": "fdfdf4", "fly": 0.0, "every": 80.0, "gem": true, "found": "DOTTY rolled a six: a gem!"},
	"popsy": {"name": "POPSY", "world": "funhouse", "color": "3fbf5f", "fly": 0.0, "every": 80.0, "gem": true, "found": "SPROING! POPSY popped up with a gem!"},
	"mochi": {"name": "MOCHI", "world": "ninja", "color": "3a3f5a", "fly": 0.0, "every": 60.0, "coins": 11, "found": "HI-YA! MOCHI the ninja cat found 11 coins!"},
	"puff": {"name": "PUFF", "world": "windy", "color": "f4fbff", "fly": 1.4, "every": 60.0, "coins": 12, "found": "WHOOSH! PUFF the little cloud blew 12 coins your way!"},
	"bolts": {"name": "BOLTS", "world": "junk", "color": "c8733a", "fly": 0.0, "every": 80.0, "gem": true, "found": "BEEP! BOLTS dug a gem out of the scrap!"},
	"piggles": {"name": "PIGGLES", "world": "farm", "color": "ff9fc0", "fly": 0.0, "every": 60.0, "coins": 12, "found": "OINK OINK! PIGGLES sniffed out 12 coins!"},
	"ribby": {"name": "RIBBY", "world": "wizard", "color": "6ab04a", "fly": 0.0, "every": 80.0, "gem": true, "found": "RIBBIT! RIBBY hopped out of a puddle with a gem!"},
	"ziggy": {"name": "ZIGGY", "world": "safari", "color": "fdfdf4", "fly": 0.0, "every": 60.0, "coins": 13, "found": "NEIGH! ZIGGY the baby zebra found 13 coins in the grass!"},
	"snippy": {"name": "SNIPPY", "world": "reef", "color": "ff6a4a", "fly": 0.0, "every": 60.0, "coins": 14, "found": "SNIP SNIP! SNIPPY the little crab found 14 coins in the sand!"},
	"snoozy": {"name": "SNOOZY", "world": "dream", "color": "c8a8ff", "fly": 1.0, "every": 60.0, "coins": 15, "found": "HOO HOO! SNOOZY the sleepy owl found 15 coins!"},
	"sprinkles": {"name": "SPRINKLES", "world": "party", "color": "ffd23a", "fly": 0.0, "every": 60.0, "coins": 16, "found": "YIP YIP! SPRINKLES the party pup found 16 coins!"},
	"button": {"name": "BUTTON", "world": "shroom", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 17, "found": "BOING! BUTTON the little mushroom found 17 coins!"},
	"sundae": {"name": "SUNDAE", "world": "icecream", "color": "fdfdf4", "fly": 0.0, "every": 60.0, "coins": 17, "found": "ARF ARF! SUNDAE the little seal found 17 coins!"},
	"doodle": {"name": "DOODLE", "world": "artpark", "color": "5ef08a", "fly": 0.0, "every": 60.0, "coins": 18, "found": "BLINK BLINK! DOODLE the chameleon found 18 coins!"},
	"zip": {"name": "ZIP", "world": "alien", "color": "7dff8a", "fly": 0.0, "every": 60.0, "coins": 18, "found": "BEEP BOOP! ZIP the little alien found 18 coins!"},
	"pepper": {"name": "PEPPER", "world": "pizza", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 19, "found": "SQUEAK! PEPPER the mouse found 19 coins!"},
	"scarab": {"name": "SCARAB", "world": "pyramid", "color": "3a6ae8", "fly": 0.0, "every": 60.0, "coins": 19, "found": "CLICK CLICK! SCARAB the beetle found 19 coins!"},
	"ember": {"name": "EMBER", "world": "dragon", "color": "ff8a2a", "fly": 0.6, "every": 60.0, "coins": 20, "found": "PUFF PUFF! EMBER the baby dragon found 20 coins!"},
	"capey": {"name": "CAPEY", "world": "herocity", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 20, "found": "WOOF! SUPER CAPEY found 20 coins!"},
	"bleep": {"name": "BLEEP", "world": "robolab", "color": "6ad8ff", "fly": 0.5, "every": 60.0, "coins": 21, "found": "BLEEP BLOOP! BLEEP the little robot found 21 coins!"},
	"ollie": {"name": "OLLIE", "world": "skatepark", "color": "5ef08a", "fly": 0.0, "every": 60.0, "coins": 21, "found": "RADICAL! OLLIE the turtle found 21 coins!"},
	"turbo": {"name": "TURBO", "world": "trucks", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 22, "found": "VROOM! TURBO the little toy car found 22 coins!"},
	"squish": {"name": "SQUISH", "world": "gooey", "color": "7ef04a", "fly": 0.0, "every": 60.0, "coins": 22, "found": "BLORP! SQUISH the little slime found 22 coins!"},
	"rollo": {"name": "ROLLO", "world": "studio", "color": "23233a", "fly": 0.0, "every": 60.0, "coins": 23, "found": "ACTION! ROLLO the little film reel found 23 coins!"},
	"freckles": {"name": "FRECKLES", "world": "firestation", "color": "fdfdf4", "fly": 0.0, "every": 60.0, "coins": 23, "found": "WOOF! FRECKLES the fire puppy found 23 coins!"},
	"dozer": {"name": "DOZER", "world": "construction", "color": "ffd23a", "fly": 0.0, "every": 60.0, "coins": 24, "found": "BEEP BEEP! DOZER the little bulldozer dug up 24 coins!"},
	"hazel": {"name": "HAZEL", "world": "treehouse", "color": "c98a4a", "fly": 0.0, "every": 60.0, "coins": 24, "found": "CHITTER CHITTER! HAZEL the squirrel found 24 coins with her acorns!"},
	"muffin": {"name": "MUFFIN", "world": "bakery", "color": "ff8ac0", "fly": 0.0, "every": 60.0, "coins": 25, "found": "YUM YUM! MUFFIN the cupcake baked up 25 coins!"},
	"starla": {"name": "STARLA", "world": "unicorn", "color": "ff8ad8", "fly": 0.0, "every": 60.0, "coins": 25, "found": "NEIGH! STARLA the baby unicorn found 25 coins at the end of a rainbow!"},
	"waggy": {"name": "WAGGY", "world": "puppy", "color": "c99a5a", "fly": 0.0, "every": 60.0, "coins": 26, "found": "WOOF WOOF! WAGGY the puppy dug up 26 coins!"},
	"sniffy": {"name": "SNIFFY", "world": "police", "color": "2a4fb8", "fly": 0.0, "every": 60.0, "coins": 26, "found": "SNIFF SNIFF! SNIFFY the police pup found 26 coins!"},
	"shelby": {"name": "SHELBY", "world": "raceway", "color": "5ec04a", "fly": 0.0, "every": 60.0, "coins": 27, "found": "VROOM! SHELBY the racing turtle found 27 coins!"},
	"cubby": {"name": "CUBBY", "world": "campsite", "color": "8a5a2a", "fly": 0.0, "every": 60.0, "coins": 27, "found": "GRR-HUG! CUBBY the bear cub found 27 coins!"},
	"blinky": {"name": "BLINKY", "world": "northpole", "color": "a8743a", "fly": 0.0, "every": 60.0, "coins": 28, "found": "BLINK BLINK! BLINKY the little reindeer found 28 coins!"},
	"hootie": {"name": "HOOTIE", "world": "library", "color": "a8845a", "fly": 0.0, "every": 60.0, "coins": 28, "found": "HOO HOO! HOOTIE the little owl found 28 coins!"},
	"binky": {"name": "BINKY", "world": "magicshow", "color": "fdfdf4", "fly": 0.0, "every": 60.0, "coins": 29, "found": "TA-DA! BINKY the magic bunny found 29 coins!"},
	"swirly": {"name": "SWIRLY", "world": "themepark", "color": "ffb8dc", "fly": 0.0, "every": 60.0, "coins": 29, "found": "BAA BAA! SWIRLY the cotton candy lamb found 29 coins!"},
	"ottie": {"name": "OTTIE", "world": "subbay", "color": "8a5a3a", "fly": 0.0, "every": 60.0, "coins": 30, "found": "SPLASH! OTTIE the sea otter found 30 coins!"},
	"cosmo": {"name": "COSMO", "world": "spacestation", "color": "c88aff", "fly": 0.0, "every": 60.0, "coins": 31, "found": "ZOOM! COSMO the space cat found 31 coins!"},
	"byte": {"name": "BYTE", "world": "pixelpark", "color": "5ec04a", "fly": 0.0, "every": 60.0, "coins": 32, "found": "DING! BYTE the pixel puppy found 32 coins!"},
	"mallow": {"name": "MALLOW", "world": "chocofactory", "color": "fdfdf4", "fly": 0.0, "every": 60.0, "coins": 33, "found": "SQUISH! MALLOW the marshmallow bear found 33 coins!"},
	"flutterby": {"name": "FLUTTERBY", "world": "rainbowhills", "color": "c88aff", "fly": 1.2, "every": 60.0, "coins": 34, "found": "FLUTTER FLUTTER! FLUTTERBY the rainbow butterfly found 34 coins!"},
	"glimmer": {"name": "GLIMMER", "world": "nightforest", "color": "e8ff8a", "fly": 1.0, "every": 60.0, "coins": 35, "found": "BLINK BLINK! GLIMMER the firefly found 35 coins!"},
	"mittens": {"name": "MITTENS", "world": "kittytown", "color": "ff9a2e", "fly": 0.0, "every": 60.0, "coins": 36, "found": "MEOW! MITTENS the kitten found 36 coins!"},
	"piper": {"name": "PIPER", "world": "airport", "color": "3a8ae8", "fly": 1.1, "every": 60.0, "coins": 37, "found": "TWEET! PIPER the little pilot bird found 37 coins!"},
	"chewy": {"name": "CHEWY", "world": "gumland", "color": "5ec04a", "fly": 0.0, "every": 60.0, "coins": 38, "found": "BOING! CHEWY the gumdrop found 38 coins!"},
	"hopsy": {"name": "HOPSY", "world": "frogpond", "color": "5ec04a", "fly": 0.0, "every": 60.0, "coins": 39, "found": "RIBBIT! HOPSY the baby frog found 39 coins!"},
	"chirpy": {"name": "CHIRPY", "world": "breakfast", "color": "ffd23a", "fly": 0.0, "every": 60.0, "coins": 40, "found": "CHEEP CHEEP! CHIRPY the chick found 40 coins!"},
	"nutmeg": {"name": "NUTMEG", "world": "market", "color": "e8b060", "fly": 0.0, "every": 60.0, "coins": 41, "found": "SQUEAK! NUTMEG the hamster found 41 coins!"},
	"inchy": {"name": "INCHY", "world": "school", "color": "5ec04a", "fly": 0.0, "every": 60.0, "coins": 42, "found": "HOORAY! INCHY the inchworm found 42 coins!"},
	"blippy": {"name": "BLIPPY", "world": "bombfactory", "color": "3a6ae8", "fly": 0.0, "every": 60.0, "coins": 43, "found": "HOORAY! BLIPPY the friendly bomb found 43 coins!"},
	"sprout": {"name": "SPROUT", "world": "pipeland", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 44, "found": "HOORAY! SPROUT the friendly pipe plant found 44 coins!"},
	"socky": {"name": "SOCKY", "world": "laundry", "color": "ff5a6e", "fly": 0.0, "every": 60.0, "coins": 45, "found": "TA-DA! SOCKY the sock puppet found 45 coins!"},
	"drippy": {"name": "DRIPPY", "world": "rainyday", "color": "4aa8ff", "fly": 0.0, "every": 60.0, "coins": 46, "found": "SPLISH! DRIPPY the raindrop found 46 coins!"},
	"dimples": {"name": "DIMPLES", "world": "minigolf", "color": "3fb84a", "fly": 0.0, "every": 60.0, "coins": 47, "found": "FORE! DIMPLES the golf ball buddy rolled up 47 coins!"},
	"flakey": {"name": "FLAKEY", "world": "snowfort", "color": "8ad0ff", "fly": 0.8, "every": 60.0, "coins": 48, "found": "YAY! FLAKEY the snowflake found 48 coins!"},
	"speckle": {"name": "SPECKLE", "world": "pollenpark", "color": "e8413b", "fly": 0.0, "every": 60.0, "coins": 49, "found": "YAY! SPECKLE the ladybug found 49 coins!"},
	"pino": {"name": "PINO", "world": "tiki", "color": "ffc23a", "fly": 0.0, "every": 60.0, "coins": 50, "found": "ALOHA! PINO the pineapple found 50 coins!"},
	"pickles": {"name": "PICKLES", "world": "diner", "color": "5ab03a", "fly": 0.0, "every": 60.0, "coins": 51, "found": "CRUNCH CRUNCH! PICKLES the pickle found 51 coins!"},
	"meaty": {"name": "MEATY", "world": "noodle", "color": "8a4a2a", "fly": 0.0, "every": 60.0, "coins": 52, "found": "YUM YUM! MEATY the meatball found 52 coins!"},
	"flushy": {"name": "FLUSHY", "world": "potty", "color": "6ac8f0", "fly": 0.0, "every": 60.0, "coins": 53, "found": "FLUSH FLUSH! FLUSHY found 53 coins!"},
	"clawdy": {"name": "CLAWDY", "world": "lighthouse", "color": "ff7a4a", "fly": 0.0, "every": 60.0, "coins": 54, "found": "CLICK CLICK! CLAWDY the hermit crab found 54 coins!"},
	"nacho": {"name": "NACHO", "world": "taco", "color": "f4cc6a", "fly": 0.0, "every": 60.0, "coins": 55, "found": "CRUNCH CRUNCH! NACHO the chip found 55 coins!"},
	"kernel": {"name": "KERNEL", "world": "popcornpalace", "color": "ffe27a", "fly": 0.0, "every": 60.0, "coins": 56, "found": "POP POP! KERNEL the popcorn found 56 coins!"},
	"boingy": {"name": "BOINGY", "world": "bouncycastle", "color": "ff4f9a", "fly": 0.0, "every": 60.0, "coins": 57, "found": "BOING BOING! BOINGY bounced you 57 coins!"},
	"quackers": {"name": "QUACKERS", "world": "bath", "color": "ffd23a", "fly": 0.0, "every": 60.0, "coins": 10, "found": "QUACK! QUACKERS found 10 coins!"},
	"bouncy": {"name": "BOUNCY", "world": "playground", "color": "ff5a4a", "fly": 0.0, "every": 60.0, "coins": 9, "found": "BOING! BOUNCY bounced you 9 coins!"},
}
const ORDER := ["pip", "polly", "wisp", "bolt", "buzzy", "tock", "fizz", "splish", "chuff", "trot", "ding", "waddles", "dotty", "bouncy", "quackers", "popsy", "mochi", "puff", "bolts", "piggles", "ribby", "ziggy", "snippy", "snoozy", "sprinkles", "button", "sundae", "doodle", "zip", "pepper", "scarab", "ember", "capey", "bleep", "ollie", "turbo", "squish", "rollo", "freckles", "dozer", "hazel", "muffin", "starla", "waggy", "sniffy", "shelby", "cubby", "blinky", "hootie", "binky", "swirly", "ottie", "cosmo", "byte", "mallow", "flutterby", "glimmer", "mittens", "piper", "chewy", "hopsy", "chirpy", "nutmeg", "inchy", "blippy", "sprout", "socky", "drippy", "dimples", "flakey", "speckle", "pino", "pickles", "meaty", "flushy", "clawdy", "nacho", "kernel", "boingy"]
const ORES := ["iron", "gold", "diamond"]
const GEMS := ["emerald", "ruby", "amethyst"]

const FOLLOW := 3.2            # he starts moving when you're farther than this
const SPEED := 7.5
const FAR := 22.0              # ... and pops up beside you when you're this far (rocket, cannon)
const PET := 1.2
const PET_EVERY := 8.0
const DIG_EVERY := 45.0

var game
var kind := "pip"
var slot := 0                  # its place in the line (0 = closest to you)
var rng := RandomNumberGenerator.new()
var level: Level
var pos := Vector3.ZERO
var body: Node3D
var tag: Label3D
var t := 0.0
var pet_cool := 0.0
var dig_t := DIG_EVERY
var moving := false
var pets := 0                  # (for the test)
var coins_dug := 0
var gems_found := 0
var ores_found := 0


## Does this file have this pet yet? (PIP when no kind is given.)
static func has(g, k := "pip") -> bool:
	return int(g.cleared_w.get(KINDS[k].world, 0)) > 0


## Every pet this file has, in line order.
static func owned(g) -> Array:
	var out := []
	for k in ORDER:
		if has(g, k):
			out.append(k)
	return out


static func parrot() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var R := Color("e8413b")
	P.part(n, P.sph(0.22), Vector3(0, 0.3, 0), R, Vector3(1, 1.15, 1))
	P.part(n, P.sph(0.17), Vector3(0, 0.6, 0.06), R)
	P.part(n, P.cyl(0.0, 0.09, 0.2, 6), Vector3(0, 0.56, 0.26), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for s in [-1, 1]:
		P.part(n, P.sph(0.04), Vector3(s * 0.1, 0.66, 0.18), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.2), Vector3(s * 0.24, 0.32, -0.04), Color("3f8fff"), Vector3(0.35, 0.9, 1.1), Vector3(0, 0, s * 0.5))
	P.part(n, P.box(Vector3(0.14, 0.05, 0.4)), Vector3(0, 0.16, -0.3), Color("3fc06a"))
	return n


static func robot() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var S := Color("c4cede")
	P.part(n, P.cyl(0.16, 0.16, 0.12, 12), Vector3(0, 0.16, 0), Color("3a3f4f"), Vector3.ONE, Vector3(0, 0, PI / 2))   # one wheel
	P.part(n, P.box(Vector3(0.36, 0.3, 0.3)), Vector3(0, 0.42, 0), S)
	P.part(n, P.box(Vector3(0.3, 0.24, 0.26)), Vector3(0, 0.72, 0.02), S)
	P.part(n, P.box(Vector3(0.24, 0.1, 0.02)), Vector3(0, 0.73, 0.155), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.06, 0.73, 0.165), Color("7fd4ff"), Vector3.ONE, Vector3.ZERO, false, 1.5)
		P.part(n, P.box(Vector3(0.07, 0.2, 0.08)), Vector3(s * 0.22, 0.4, 0), Color("9aa8ba"))
	P.part(n, P.cyl(0.012, 0.012, 0.14, 4), Vector3(0, 0.9, 0), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.04), Vector3(0, 0.98, 0), Color("ff4a3d"), Vector3.ONE, Vector3.ZERO, false, 1.5)
	return n


static func bee() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var BK := Color("2b2b3a")
	P.part(n, P.sph(0.24), Vector3(0, 0.3, 0), Color("ffd23e"), Vector3(1, 1, 1.25))
	for z in [-0.12, 0.06]:
		var rr := sqrt(maxf(0.0, 1.0 - pow(z / 0.3, 2))) * 0.245
		P.part(n, P.cyl(rr, rr, 0.07, 12), Vector3(0, 0.3, z), BK, Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.part(n, P.sph(0.16), Vector3(0, 0.36, 0.3), BK)
	for s in [-1, 1]:
		P.part(n, P.sph(0.04), Vector3(s * 0.07, 0.4, 0.43), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.17), Vector3(s * 0.14, 0.54, -0.02), Color("dff3ff"), Vector3(1.0, 0.16, 0.7), Vector3(0, 0, s * 0.5), false)
	P.part(n, P.cyl(0.0, 0.05, 0.12, 6), Vector3(0, 0.3, -0.34), BK, Vector3.ONE, Vector3(-PI / 2, 0, 0))
	return n


static func sparkler() -> Node3D:   # FIZZ: a tiny flying firework rocket with a glowing spark
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.13, 0.13, 0.36, 10), Vector3(0, 0.34, 0), Color("ff6ad0"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.cyl(0.135, 0.135, 0.08, 10), Vector3(0, 0.34, 0.0), Color("fdfdff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.part(n, P.cyl(0.0, 0.14, 0.2, 10), Vector3(0, 0.34, 0.28), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.06, 0.4, 0.2), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.14, 0.02, 0.14)), Vector3(s * 0.16, 0.34, -0.14), Color("7fd4ff"), Vector3.ONE, Vector3(0, 0, s * 0.4))
	P.part(n, P.sph(0.07), Vector3(0, 0.34, -0.24), Color("ffb84a"), Vector3.ONE, Vector3.ZERO, false, 1.6)
	P.part(n, P.sph(0.04), Vector3(0, 0.34, -0.34), Color("ffe98a"), Vector3.ONE, Vector3.ZERO, false, 1.6)
	return n


static func duck() -> Node3D:   # SPLISH: a yellow rubber duck
	var P := Toys
	var n := Node3D.new()
	var Y := Color("ffd23a")
	P.part(n, P.sph(0.24), Vector3(0, 0.24, 0), Y, Vector3(1, 0.85, 1.25))
	P.part(n, P.sph(0.16), Vector3(0, 0.52, 0.14), Y)
	P.part(n, P.box(Vector3(0.14, 0.04, 0.12)), Vector3(0, 0.49, 0.32), Color("ff8a2a"))
	P.part(n, P.cyl(0.0, 0.08, 0.14, 6), Vector3(0, 0.34, -0.3), Y, Vector3.ONE, Vector3(-0.9, 0, 0))
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.08, 0.57, 0.26), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.14), Vector3(s * 0.2, 0.26, -0.02), Color("f2b81e"), Vector3(0.3, 0.7, 1.1))
		P.part(n, P.box(Vector3(0.1, 0.03, 0.14)), Vector3(s * 0.09, 0.02, 0.06), Color("ff8a2a"))
	return n


static func cuckoo() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var B := Color("5ab0ff")
	P.part(n, P.sph(0.2), Vector3(0, 0.28, 0), B, Vector3(1, 1.05, 1.15))
	P.part(n, P.sph(0.14), Vector3(0, 0.24, 0.08), Color("fff3d0"), Vector3(0.9, 0.9, 1), Vector3.ZERO, false)
	P.part(n, P.sph(0.15), Vector3(0, 0.54, 0.06), B)
	P.part(n, P.cyl(0.0, 0.05, 0.13, 5), Vector3(0, 0.52, 0.22), Color("ffb81e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for s in [-1, 1]:
		P.part(n, P.sph(0.035), Vector3(s * 0.08, 0.58, 0.17), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.17), Vector3(s * 0.2, 0.3, -0.03), Color("3f8fe0"), Vector3(0.3, 0.8, 1.1), Vector3(0, 0, s * 0.5))
	P.part(n, P.box(Vector3(0.1, 0.04, 0.26)), Vector3(0, 0.2, -0.26), Color("3f8fe0"))
	P.part(n, P.cyl(0.0, 0.05, 0.1, 5), Vector3(0, 0.7, 0.02), Color("e8413b"), Vector3.ONE, Vector3(-0.4, 0, 0))   # a little red crest
	return n


## CHUFF: a tiny red steam engine with a face.
static func engine() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.2, 0.2, 0.5, 10), Vector3(0, 0.34, 0.06), Color("e8413b"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.box(Vector3(0.42, 0.42, 0.26)), Vector3(0, 0.42, -0.26), Color("c42f2a"))
	P.part(n, P.box(Vector3(0.48, 0.05, 0.32)), Vector3(0, 0.65, -0.26), Color("23233a"))
	P.part(n, P.box(Vector3(0.44, 0.08, 0.7)), Vector3(0, 0.14, -0.02), Color("23233a"))
	P.part(n, P.cyl(0.09, 0.06, 0.2, 8), Vector3(0, 0.62, 0.2), Color("23233a"))
	P.part(n, P.sph(0.07), Vector3(0, 0.5, -0.02), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.19, 0.19, 0.03, 10), Vector3(0, 0.34, 0.32), Color("ffe9c8"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.035), Vector3(s * 0.07, 0.38, 0.34), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		for z in [-0.24, 0.0, 0.24]:
			P.part(n, P.cyl(0.1, 0.1, 0.05, 8), Vector3(s * 0.22, 0.1, z), Color("3a3f4f"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(n, P.box(Vector3(0.1, 0.025, 0.02)), Vector3(0, 0.28, 0.34), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	return n


## DING: a shiny steel pinball with a face, little red shoes and a gold star on top.
static func pinball() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.3), Vector3(0, 0.36, 0), Color("c4cede"))
	P.part(n, P.sph(0.1), Vector3(-0.1, 0.52, 0.2), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.045), Vector3(s * 0.1, 0.4, 0.27), Color("1e2a44"), Vector3(1, 1.3, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(s * 0.18, 0.31, 0.23), Color("ff9fc0"), Vector3(1, 0.7, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(s * 0.13, 0.06, 0.06), Color("e8413b"), Vector3(1, 0.6, 1.4))
	P.part(n, P.sph(0.035), Vector3(0, 0.3, 0.29), Color("1e2a44"), Vector3(1.6, 0.6, 0.5), Vector3.ZERO, false)
	for k in 5:
		var a := TAU * k / 5.0
		P.part(n, P.cyl(0.0, 0.035, 0.1, 4), Vector3(sin(a) * 0.06, 0.7 + cos(a) * 0.06, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, -a), false)
	return n


## BOINGY: a shiny pink bouncy rubber ball with a yellow stripe, big happy eyes and a smile (it always looks ready to hop).
static func bouncyball_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.19), Vector3(0, 0.21, 0), Color("ff6ab4"), Vector3(1.05, 0.95, 1.05))
	P.part(n, P.sph(0.2), Vector3(0, 0.12, 0), Color("ffd23a"), Vector3(1.0, 0.25, 1.0), Vector3.ZERO, false)
	P.part(n, P.sph(0.05), Vector3(-0.08, 0.33, 0.1), Color("ffd0e4"), Vector3(1, 0.6, 0.5), Vector3(0, 0, 0.5), false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.065, 0.28, 0.165), Color("fdfdf4"), Vector3(1, 1.25, 0.55), Vector3.ZERO, false)
		P.part(n, P.sph(0.026), Vector3(sx * 0.065, 0.275, 0.19), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.009), Vector3(sx * 0.065 - 0.009, 0.287, 0.208), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.024), Vector3(sx * 0.12, 0.2, 0.15), Color("ff8ab8"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.045), Vector3(0, 0.205, 0.18), Color("a8204a"), Vector3(1.4, 0.6, 0.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.02), Vector3(0, 0.188, 0.195), Color("ff6a8a"), Vector3(1.2, 0.6, 0.5), Vector3.ZERO, false)
	P.part(n, P.sph(0.07), Vector3(0, 0.012, 0), Color("c8a0d0"), Vector3(1.6, 0.12, 1.6), Vector3.ZERO, false)
	return n


## KERNEL: a fluffy popped popcorn piece with a buttery bit on top, tiny orange feet, big shiny eyes and a happy smile.
static func kernel_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var CR := Color("fff4d0")
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.014, 0.014, 0.07, 6), Vector3(sx * 0.05, 0.065, 0.0), Color("e8963a"))
		P.part(n, P.sph(0.035), Vector3(sx * 0.05, 0.022, 0.025), Color("e8963a"), Vector3(1, 0.6, 1.4))
	P.part(n, P.sph(0.14), Vector3(0, 0.2, 0), CR, Vector3(1.1, 1, 1), Vector3.ZERO, true, 0.3)
	var lumps := [[-0.11, 0.26, -0.01, 0.085], [0.11, 0.27, -0.01, 0.085], [0.0, 0.33, -0.03, 0.1], [-0.08, 0.34, 0.03, 0.065], [0.08, 0.35, 0.02, 0.065], [0.0, 0.14, -0.08, 0.09], [-0.11, 0.15, 0.0, 0.07], [0.11, 0.16, 0.0, 0.07], [0.0, 0.25, -0.11, 0.09]]
	for q in lumps:
		P.part(n, P.sph(q[3]), Vector3(q[0], q[1], q[2]), CR, Vector3.ONE, Vector3.ZERO, true, 0.3)
	P.part(n, P.sph(0.05), Vector3(0.05, 0.41, -0.02), Color("ffd23a"), Vector3(1, 0.7, 1), Vector3.ZERO, true, 0.3)
	for q in [[-0.16, 0.22, 0.05], [0.18, 0.28, 0.0], [-0.06, 0.42, -0.04]]:
		P.part(n, P.sph(0.028), Vector3(q[0], q[1], q[2]), Color("ffd23a"), Vector3(1, 0.6, 1), Vector3.ZERO, false, 0.3)
	P.part(n, P.sph(0.03), Vector3(-0.03, 0.08, -0.06), Color("e0a050"), Vector3(1.3, 0.6, 1))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.046), Vector3(sx * 0.052, 0.22, 0.13), Color("fdfdf4"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.028), Vector3(sx * 0.052, 0.215, 0.152), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.009), Vector3(sx * 0.052 - 0.009, 0.227, 0.176), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.1, 0.17, 0.115), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.05), Vector3(0, 0.155, 0.13), Color("7a1f2b"), Vector3(1.2, 0.5, 0.45), Vector3.ZERO, false)
	P.part(n, P.sph(0.02), Vector3(0, 0.145, 0.148), Color("ff6a8a"), Vector3(1.2, 0.6, 0.5), Vector3.ZERO, false)
	return n


## NACHO: a little triangle tortilla chip standing on its edge, with cheese drips, big shiny eyes and a big grin.
static func nacho_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var chip := PrismMesh.new()   # (a triangle)
	chip.size = Vector3(0.44, 0.39, 0.07)
	P.part(n, chip, Vector3(0, 0.325, 0), Color("f4cc6a"))
	var sp := [[-0.09, 0.2], [0.05, 0.33], [-0.05, 0.32], [-0.13, 0.16], [0.11, 0.17], [0.03, 0.15]]
	for s in sp:
		P.part(n, P.sph(0.014), Vector3(s[0], s[1], 0.037), Color("d8902e"), Vector3(1.3, 1, 0.4), Vector3.ZERO, false)
	var cheese := PrismMesh.new()   # (melted cheese on the tip)
	cheese.size = Vector3(0.19, 0.16, 0.08)
	P.part(n, cheese, Vector3(0, 0.44, 0.003), Color("ff9410"), Vector3.ONE, Vector3.ZERO, false)
	for q in [[-0.04, 0.37, 0.05], [0.035, 0.365, 0.07], [0.0, 0.375, 0.03]]:
		P.part(n, P.cap(0.017, q[2] + 0.04), Vector3(q[0], q[1], 0.04), Color("ff9410"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.055, 0.25, 0.045), Color("fdfdf4"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.026), Vector3(sx * 0.055, 0.245, 0.063), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.009), Vector3(sx * 0.055 - 0.009, 0.256, 0.077), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.02), Vector3(sx * 0.105, 0.195, 0.042), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.cap(0.02, 0.12), Vector3(sx * 0.07, 0.07, 0.0), Color("e8a03a"))
		P.part(n, P.sph(0.03), Vector3(sx * 0.07, 0.01, 0.02), Color("e8a03a"), Vector3(1, 0.6, 1.4))
		P.part(n, P.cap(0.018, 0.08), Vector3(sx * 0.2, 0.19, 0.0), Color("e8a03a"), Vector3.ONE, Vector3(0, 0, sx * 0.9))
	P.part(n, P.sph(0.05), Vector3(0, 0.18, 0.045), Color("7a1f2b"), Vector3(1.8, 0.55, 0.4), Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.08, 0.012, 0.01)), Vector3(0, 0.195, 0.063), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.018), Vector3(0, 0.168, 0.062), Color("ff6a8a"), Vector3(1.4, 0.6, 0.5), Vector3.ZERO, false)
	return n


## CLAWDY: a little orange hermit crab peeking out of a swirly peach and cream shell, with big eyes on stalks, a happy smile and two little claws.
static func hermitcrab_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.17), Vector3(0, 0.24, -0.06), Color("ffb8a0"), Vector3(0.85, 1, 1.05))
	P.part(n, P.sph(0.075), Vector3(0, 0.41, -0.1), Color("ffb8a0"))
	P.part(n, P.sph(0.042), Vector3(0, 0.48, -0.13), Color("fff0dc"))
	var sw := [[0.13, "fff0dc", 0.0, 0.0], [0.097, "ff7a8a", 0.018, 0.012], [0.065, "fff0dc", 0.032, 0.0], [0.035, "ff7a8a", 0.04, -0.016]]
	for sx in [-1.0, 1.0]:
		for i in 4:
			var q: Array = sw[i]
			P.part(n, P.cyl(q[0], q[0], 0.02, 20), Vector3(sx * (0.128 + i * 0.008), 0.24 + q[2], -0.06 + q[3]), Color(q[1]), Vector3.ONE, Vector3(0, 0, PI / 2), i == 0)
	P.part(n, P.sph(0.11), Vector3(0, 0.09, 0.08), Color("ff7a4a"), Vector3(1.3, 0.8, 1))
	for sx in [-1.0, 1.0]:
		for k in 3:
			P.part(n, P.cap(0.018, 0.12), Vector3(sx * (0.11 + k * 0.012), 0.04, 0.02 + k * 0.06), Color("e8603a"), Vector3.ONE, Vector3(0, 0, sx * 1.0))
		P.part(n, P.cyl(0.012, 0.012, 0.1, 6), Vector3(sx * 0.045, 0.19, 0.13), Color("ff7a4a"), Vector3.ONE, Vector3(0.2, 0, sx * -0.2), false)
		P.part(n, P.sph(0.036), Vector3(sx * 0.055, 0.25, 0.14), Color("fdfdf4"))
		P.part(n, P.sph(0.021), Vector3(sx * 0.055, 0.25, 0.168), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.007), Vector3(sx * 0.055 - 0.007, 0.258, 0.186), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.018), Vector3(sx * 0.075, 0.1, 0.17), Color("ffa0a8"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.055), Vector3(-0.15, 0.08, 0.17), Color("ff7a4a"), Vector3(1.1, 0.9, 0.9))
	P.part(n, P.sph(0.035), Vector3(-0.17, 0.12, 0.2), Color("ff7a4a"), Vector3(1, 0.7, 0.8))
	P.part(n, P.sph(0.075), Vector3(0.16, 0.09, 0.17), Color("ff7a4a"), Vector3(1.1, 0.9, 0.9))
	P.part(n, P.sph(0.045), Vector3(0.19, 0.15, 0.2), Color("ff7a4a"), Vector3(1, 0.7, 0.8))
	P.part(n, P.sph(0.035), Vector3(0, 0.07, 0.17), Color("7a1f2b"), Vector3(1.3, 0.5, 0.4), Vector3.ZERO, false)
	return n


## FLUSHY: a tiny smiling white toilet buddy: big eyes on its tank, rosy cheeks, and its lid flaps open like a mouth.
static func toilet_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.035), Vector3(sx * 0.06, 0.02, 0.05), Color("dfe8f2"), Vector3(1, 0.6, 1.4))
	P.part(n, P.cyl(0.065, 0.08, 0.1, 14), Vector3(0, 0.06, 0), Color("fdfdfd"), Vector3(1, 1, 1.15))
	P.part(n, P.cyl(0.13, 0.08, 0.11, 18), Vector3(0, 0.165, 0), Color("fdfdfd"), Vector3(1, 1, 1.15))
	P.part(n, P.cyl(0.135, 0.135, 0.02, 18), Vector3(0, 0.225, 0), Color("eef4fa"), Vector3(1, 1, 1.15))
	P.part(n, P.cyl(0.1, 0.1, 0.006, 16), Vector3(0, 0.236, 0), Color("6ac8f0"), Vector3(1, 1, 1.15), Vector3.ZERO, false)
	P.part(n, P.cyl(0.13, 0.13, 0.035, 18), Vector3(0, 0.3, -0.016), Color("f4f8ff"), Vector3(1, 1, 1.15), Vector3(-0.45, 0, 0))
	P.part(n, P.box(Vector3(0.12, 0.03, 0.03)), Vector3(0, 0.245, -0.14), Color("dfe8f2"))
	P.part(n, P.box(Vector3(0.26, 0.26, 0.1)), Vector3(0, 0.34, -0.2), Color("fdfdfd"))
	P.part(n, P.box(Vector3(0.28, 0.03, 0.12)), Vector3(0, 0.485, -0.2), Color("eef4fa"))
	P.part(n, P.box(Vector3(0.06, 0.02, 0.02)), Vector3(0.1, 0.44, -0.145), Color("c8ccd4"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.04), Vector3(sx * 0.06, 0.4, -0.145), Color("fdfdf4"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.06, 0.395, -0.128), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.008), Vector3(sx * 0.06 - 0.008, 0.405, -0.112), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.105, 0.36, -0.147), Color("ff9ab8"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.03), Vector3(0, 0.345, -0.148), Color("7a1f2b"), Vector3(1.5, 0.6, 0.4), Vector3.ZERO, false)
	return n


## MEATY: a round happy little meatball with a dab of tomato sauce and a basil leaf on top, big shiny eyes and rosy cheeks.
static func meatball_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.18, 0), Color("9a5430"))
	var bm := [[0.1, 0.25, -0.08], [-0.12, 0.2, -0.06], [0.0, 0.1, -0.14], [0.13, 0.12, 0.02], [-0.13, 0.1, 0.03], [-0.04, 0.3, -0.1], [0.07, 0.06, 0.1]]
	for b in bm:
		P.part(n, P.sph(0.022), Vector3(b[0], b[1], b[2]), Color("6a3a20"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.09), Vector3(0, 0.315, -0.01), Color("e8413b"), Vector3(1, 0.35, 1))
	P.part(n, P.sph(0.025), Vector3(0.06, 0.29, 0.06), Color("e8413b"), Vector3(1, 1.4, 1), Vector3.ZERO, false)
	P.part(n, P.sph(0.05), Vector3(0.02, 0.35, 0.0), Color("4aa83a"), Vector3(1.5, 0.3, 0.7), Vector3(0, 0.6, 0.2))
	P.part(n, P.cyl(0.006, 0.006, 0.04, 5), Vector3(-0.04, 0.35, -0.02), Color("3f8a2a"), Vector3.ONE, Vector3(0, 0, 0.9), false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.042), Vector3(sx * 0.055, 0.21, 0.13), Color("fdfdf4"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.024), Vector3(sx * 0.055, 0.205, 0.152), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.008), Vector3(sx * 0.055 - 0.008, 0.215, 0.172), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.024), Vector3(sx * 0.1, 0.15, 0.12), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(sx * 0.07, 0.03, 0.04), Color("6a3a20"), Vector3(1, 0.6, 1.3))
	P.part(n, P.sph(0.045), Vector3(0, 0.135, 0.14), Color("7a1f2b"), Vector3(1.3, 0.55, 0.45), Vector3.ZERO, false)
	P.part(n, P.sph(0.018), Vector3(0, 0.122, 0.155), Color("ff6a8a"), Vector3(1.2, 0.6, 0.5), Vector3.ZERO, false)
	return n


## PICKLES: a little green pickle standing up, with bumps, big shiny eyes, rosy cheeks and a big happy grin.
static func pickle_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cap(0.13, 0.42), Vector3(0, 0.23, 0), Color("5ab03a"), Vector3(1, 1, 0.9))
	var bu := [[-0.1, 0.12, 0.07], [0.11, 0.17, 0.05], [-0.12, 0.3, 0.02], [0.12, 0.33, -0.03], [0.0, 0.1, -0.12], [-0.05, 0.36, -0.11], [0.07, 0.2, -0.11]]
	for b in bu:
		P.part(n, P.sph(0.025), Vector3(b[0], b[1], b[2]), Color("3f8a2a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.042), Vector3(sx * 0.05, 0.31, 0.105), Color("fdfdf4"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.024), Vector3(sx * 0.05, 0.305, 0.128), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.008), Vector3(sx * 0.05 - 0.008, 0.315, 0.148), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.085, 0.24, 0.1), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.035), Vector3(sx * 0.05, 0.02, 0.02), Color("3f8a2a"), Vector3(1, 0.6, 1.4))
		P.part(n, P.cap(0.022, 0.12), Vector3(sx * 0.14, 0.2, 0.02), Color("5ab03a"), Vector3.ONE, Vector3(0, 0, sx * 0.5))
	P.part(n, P.sph(0.06), Vector3(0, 0.22, 0.105), Color("7a1f2b"), Vector3(1.3, 0.55, 0.45), Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.08, 0.016, 0.01)), Vector3(0, 0.238, 0.128), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.022), Vector3(0, 0.205, 0.128), Color("ff6a8a"), Vector3(1.2, 0.6, 0.5), Vector3.ZERO, false)
	return n


## PINO: a tiny golden pineapple with a leafy green top, happy eyes, rosy cheeks and little brown feet.
static func pineapple_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.06, 0.03, 0.03), Color("8a5a2e"), Vector3(1, 0.6, 1.3))
	P.part(n, P.sph(0.13), Vector3(0, 0.19, 0), Color("ffd03a"), Vector3(1, 1.2, 1), Vector3.ZERO, true, 0.3)
	for k in 7:
		var pa := k * TAU / 7.0 + 2.0
		for j in 3:
			var py := 0.1 + j * 0.08
			var pr := 0.13 * sqrt(maxf(0.0, 1.0 - pow((py - 0.19) / 0.156, 2.0)))
			P.part(n, P.sph(0.014), Vector3(cos(pa + j * 0.45) * pr, py, sin(pa + j * 0.45) * pr), Color("e0902a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.028), Vector3(sx * 0.045, 0.22, 0.115), Color("2b2233"), Vector3(1, 1.2, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.01), Vector3(sx * 0.045 - 0.008, 0.232, 0.13), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.08, 0.175, 0.1), Color("ff8a8a"), Vector3(1, 0.7, 0.5), Vector3.ZERO, false)
	P.part(n, P.sph(0.025), Vector3(0, 0.165, 0.125), Color("7a2a1a"), Vector3(1.4, 0.6, 0.5), Vector3.ZERO, false)
	for k in 6:
		var la := k * TAU / 6.0
		P.part(n, P.cap(0.03, 0.2), Vector3(cos(la) * 0.035, 0.42, sin(la) * 0.035), Color("4ec04a") if k % 2 == 0 else Color("2f9a3a"), Vector3(0.4, 1, 1), Vector3(0, -la, -0.45))
	P.part(n, P.cap(0.03, 0.22), Vector3(0, 0.44, 0), Color("3ab04a"), Vector3(1, 1, 0.4))
	return n


## SPECKLE: a little round red ladybug with black spots, a black head, big shiny eyes, little feelers and tiny legs.
static func ladybug_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for sx in [-1.0, 1.0]:
		for sz in [-0.08, 0.04]:
			P.part(n, P.cyl(0.012, 0.012, 0.07, 5), Vector3(sx * 0.12, 0.035, sz), Color("2b2233"), Vector3.ONE, Vector3(0, 0, sx * 0.5), false)
	P.part(n, P.sph(0.16), Vector3(0, 0.15, -0.02), Color("e8413b"), Vector3(1, 0.8, 1.1))
	for s in [[0.07, 0.262, -0.02, 0.035], [-0.07, 0.262, -0.02, 0.035], [0.11, 0.22, -0.1, 0.03], [-0.11, 0.22, -0.1, 0.03], [0.0, 0.252, -0.12, 0.03], [0.12, 0.218, 0.04, 0.026], [-0.12, 0.218, 0.04, 0.026]]:
		P.part(n, P.sph(s[3]), Vector3(s[0], s[1], s[2]), Color("2b2233"), Vector3(1, 0.6, 1), Vector3.ZERO, false)
	P.part(n, P.sph(0.1), Vector3(0, 0.15, 0.14), Color("2b2233"), Vector3(1.1, 0.95, 0.9))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.045, 0.18, 0.215), Color("ffffff"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.024), Vector3(sx * 0.045, 0.175, 0.235), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.009), Vector3(sx * 0.045 + 0.008, 0.188, 0.245), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.018), Vector3(sx * 0.075, 0.12, 0.225), Color("ff8ab0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.cyl(0.006, 0.006, 0.12, 5), Vector3(sx * 0.04, 0.27, 0.18), Color("2b2233"), Vector3.ONE, Vector3(0.4, 0, sx * -0.4), false)
		P.part(n, P.sph(0.016), Vector3(sx * 0.064, 0.325, 0.205), Color("2b2233"), Vector3.ONE, Vector3.ZERO, false)
	return n


## FLAKEY: a little icy blue snowflake buddy with six sparkly arms, a round white face, rosy cheeks and a big smile.
static func snowflake_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var c := Vector3(0, 0.28, 0)
	for k in 6:
		var a := k * TAU / 6.0 + PI / 2.0
		var dir := Vector3(cos(a), sin(a), 0)
		P.part(n, P.cap(0.028, 0.2), c + dir * 0.15, Color("9fd8ff"), Vector3.ONE, Vector3(0, 0, a - PI / 2.0))
		for s in [-1.0, 1.0]:
			var b: float = a + s * 0.75
			P.part(n, P.cap(0.018, 0.08), c + dir * 0.19 + Vector3(cos(b), sin(b), 0) * 0.03, Color("9fd8ff"), Vector3.ONE, Vector3(0, 0, b - PI / 2.0), false)
		P.part(n, P.sph(0.032), c + dir * 0.255, Color("ffffff"))
	P.part(n, P.sph(0.11), c, Color("f4faff"), Vector3(1, 1, 0.75))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.022), c + Vector3(sx * 0.038, 0.025, 0.075), Color("23233a"), Vector3(1, 1.3, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.008), c + Vector3(sx * 0.038 - 0.006, 0.035, 0.088), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.02), c + Vector3(sx * 0.07, -0.015, 0.068), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
	for k in 5:
		var sa := -0.7 + k * 0.35
		P.part(n, P.sph(0.009), c + Vector3(sin(sa) * 0.035, -0.03 - cos(sa) * 0.015, 0.082), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## DIMPLES: a little white golf ball buddy with dimples, big happy eyes, pink cheeks, a smile and little red feet.
static func golfball_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.055), Vector3(sx * 0.08, 0.035, 0.03), Color("e8413b"), Vector3(1, 0.6, 1.4))
	P.part(n, P.sph(0.17), Vector3(0, 0.2, 0), Color("ffffff"))
	for la: float in [-0.6, -0.15, 0.3, 0.8]:
		for k in 9:
			var lo := k * TAU / 9.0 + la
			var dv := Vector3(cos(la) * cos(lo), sin(la), cos(la) * sin(lo))
			if dv.z > 0.3 and absf(dv.x) < 0.8:
				continue
			P.part(n, P.sph(0.02), Vector3(0, 0.2, 0) + dv * 0.162, Color("e2e6ec"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.042), Vector3(sx * 0.06, 0.24, 0.145), Color("23233a"), Vector3(1, 1.25, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.014), Vector3(sx * 0.06 - 0.012, 0.26, 0.165), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(sx * 0.11, 0.18, 0.13), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
	for k in 5:
		var sa := -0.6 + k * 0.3
		P.part(n, P.sph(0.012), Vector3(sin(sa) * 0.045, 0.165 - cos(sa) * 0.02, 0.163), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## DRIPPY: a little blue raindrop with big shiny eyes, rosy cheeks and a big happy smile.
static func raindrop_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.16, 0), Color("4aa8ff"), Vector3(1, 0.95, 1))
	P.part(n, P.cyl(0.0, 0.133, 0.2, 16), Vector3(0, 0.33, 0), Color("4aa8ff"))
	P.part(n, P.sph(0.03), Vector3(-0.05, 0.31, 0.09), Color("d8f0ff"), Vector3(0.7, 1.5, 0.5), Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.036), Vector3(sx * 0.055, 0.2, 0.128), Color("23233a"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.012), Vector3(sx * 0.055 - 0.01, 0.215, 0.145), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.1, 0.14, 0.11), Color("ff9ab8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.035), Vector3(sx * 0.07, 0.025, 0.03), Color("2a78d8"), Vector3(1, 0.6, 1.3))
	for k in 7:
		var ma := -0.9 + k * 0.3
		P.part(n, P.sph(0.012), Vector3(sin(ma) * 0.05, 0.13 - cos(ma) * 0.025, 0.145), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## SOCKY: a little white sock puppet with pink stripes, button eyes, yarn hair, a yellow toe and a red mouth with a pink tongue.
static func sock_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.1, 0.11, 0.06, 14), Vector3(0, 0.03, 0), Color("ff5a6e"))
	P.part(n, P.cyl(0.09, 0.1, 0.26, 14), Vector3(0, 0.19, 0), Color("ffffff"))
	for k in 3:
		P.part(n, P.cyl(0.104 - k * 0.003, 0.104 - k * 0.003, 0.035, 14), Vector3(0, 0.12 + k * 0.08, 0), Color("ff5a6e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.11), Vector3(0, 0.36, 0.04), Color("ffffff"), Vector3(1, 0.85, 1.45))
	P.part(n, P.sph(0.09), Vector3(0, 0.355, 0.15), Color("ffd23a"), Vector3(1.0, 0.8, 0.72))
	P.part(n, P.sph(0.07), Vector3(0, 0.285, 0.15), Color("e8413b"), Vector3(1.1, 0.5, 1.0))
	P.part(n, P.sph(0.03), Vector3(0, 0.285, 0.215), Color("ff8ab0"), Vector3(1.3, 0.5, 0.7), Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.04, 0.04, 0.016, 12), Vector3(sx * 0.052, 0.438, 0.08), Color("23233a"), Vector3.ONE, Vector3(0.64, 0, 0), false)
		for hx in [-0.012, 0.012]:
			P.part(n, P.sph(0.009), Vector3(sx * 0.052 + hx, 0.446, 0.087), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		P.part(n, P.sph(0.028), Vector3(-0.03 + k * 0.03, 0.455 + (k % 2) * 0.012, -0.02), Color(["ffd23a", "3a8ae8", "ff5a6e"][k]), Vector3.ONE, Vector3.ZERO, false)
	return n


## SPROUT: a tiny friendly biting plant in a little green pipe pot, with big eyes and a toothy grin.
static func pipe_sprout() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.11, 0.11, 0.15, 16), Vector3(0, 0.075, 0), Color("34a844"))
	P.part(n, P.cyl(0.14, 0.14, 0.07, 16), Vector3(0, 0.17, 0), Color("3ec04e"))
	P.part(n, P.cyl(0.115, 0.115, 0.012, 16), Vector3(0, 0.206, 0), Color("5a3a22"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.025, 0.11, 0.015)), Vector3(-0.05, 0.075, 0.1), Color("b8ffa8"), Vector3.ONE, Vector3(0, -0.45, 0), false)
	P.part(n, P.cyl(0.022, 0.028, 0.12, 6), Vector3(0, 0.26, 0), Color("2f9a3a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.075), Vector3(sx * 0.08, 0.235, 0.01), Color("4fb35a"), Vector3(1, 0.22, 0.5), Vector3(0, 0, sx * 0.45))
	P.part(n, P.sph(0.1), Vector3(0, 0.39, -0.01), Color("8a2232"), Vector3(0.85, 0.5, 0.85), Vector3.ZERO, false)
	P.part(n, P.sph(0.14), Vector3(0, 0.44, -0.01), Color("e8413b"), Vector3(1, 0.65, 0.95), Vector3(-0.42, 0, 0))
	P.part(n, P.sph(0.12), Vector3(0, 0.335, 0), Color("e8413b"), Vector3(0.95, 0.45, 0.9), Vector3(0.32, 0, 0))
	P.part(n, P.cyl(0.006, 0.016, 0.03, 5), Vector3(-0.034, 0.414, 0.098), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
	P.part(n, P.cyl(0.006, 0.016, 0.03, 5), Vector3(0.034, 0.414, 0.098), Color("fdfdf4"), Vector3.ONE, Vector3(PI, 0, 0), false)
	P.part(n, P.cyl(0.006, 0.016, 0.03, 5), Vector3(-0.025, 0.346, 0.088), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.006, 0.016, 0.03, 5), Vector3(0.025, 0.346, 0.088), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.03), Vector3(0.132, 0.468, 0.022), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(0.564, 0, -1.181), false)
	P.part(n, P.sph(0.03), Vector3(-0.132, 0.468, 0.022), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(0.564, 0, 1.181), false)
	P.part(n, P.sph(0.028), Vector3(0.052, 0.484, -0.094), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-0.772, 0, -0.268), false)
	P.part(n, P.sph(0.028), Vector3(-0.052, 0.484, -0.094), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-0.772, 0, 0.268), false)
	P.part(n, P.sph(0.03), Vector3(0, 0.426, -0.136), Color("fdfdf4"), Vector3(1, 0.3, 1), Vector3(-1.393, 0, 0), false)
	for sx in [-1.0, 1.0]:   # big friendly eyes on top, looking ahead
		P.part(n, P.sph(0.045), Vector3(sx * 0.056, 0.53, 0.058), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.054, 0.528, 0.097), Color("23233a"), Vector3(1, 1.25, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.008), Vector3(sx * 0.054 + 0.008, 0.538, 0.106), Color("ffffff"), Vector3.ONE, Vector3.ZERO, false)
	return n


## BLIPPY: a tiny friendly blue bomb with yellow feet and a sparkly fuse (it never goes off).
static func bomb_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.2, 0), Color("3a6ae8"))
	P.part(n, P.sph(0.045), Vector3(-0.06, 0.26, 0.11), Color("8ab8ff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.045, 0.05, 0.05, 10), Vector3(0, 0.37, 0), Color("8a8f9a"))
	P.part(n, P.cyl(0.01, 0.01, 0.08, 5), Vector3(0.015, 0.43, 0), Color("c8a46a"), Vector3.ONE, Vector3(0, 0, -0.4), false)
	P.part(n, P.sph(0.03), Vector3(0.035, 0.48, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.035), Vector3(sx * 0.055, 0.24, 0.14), Color("fdfdf4"), Vector3(1, 1.4, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.018), Vector3(sx * 0.055, 0.24, 0.16), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.05), Vector3(sx * 0.08, 0.04, 0.03), Color("ffc81a"), Vector3(1, 0.6, 1.4))
	return n


## INCHY: a little green inchworm in round glasses, humped up in the middle.
static func worm_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for k in 5:
		var z := -0.24 + k * 0.1
		var y := 0.06 + sin(float(k) / 4.0 * PI) * 0.12
		P.part(n, P.sph(0.07), Vector3(0, y, z), Color("5ec04a" if k % 2 == 0 else "7ad05a"))
	P.part(n, P.sph(0.1), Vector3(0, 0.12, 0.24), Color("5ec04a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.035, 0.035, 0.01, 12), Vector3(sx * 0.045, 0.15, 0.33), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		P.part(n, P.cyl(0.026, 0.026, 0.012, 12), Vector3(sx * 0.045, 0.15, 0.333), Color("d8f0ff"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		P.part(n, P.sph(0.014), Vector3(sx * 0.045, 0.15, 0.34), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.cyl(0.006, 0.006, 0.08, 4), Vector3(sx * 0.04, 0.24, 0.24), Color("23233a"), Vector3.ONE, Vector3(0, 0, sx * -0.3), false)
	P.part(n, P.box(Vector3(0.06, 0.01, 0.01)), Vector3(0, 0.08, 0.33), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## NUTMEG: a round little golden hamster with a white tummy, pink ears and puffy cheeks.
static func hamster() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.15, 0), Color("e8b060"), Vector3(1.05, 0.9, 1.15))
	P.part(n, P.sph(0.1), Vector3(0, 0.12, 0.1), Color("fdfdf4"), Vector3(1.1, 0.9, 0.7))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.1, 0.29, 0.02), Color("ff8ac8"), Vector3(1, 1, 0.5))
		P.part(n, P.sph(0.022), Vector3(sx * 0.06, 0.22, 0.17), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.055), Vector3(sx * 0.09, 0.14, 0.13), Color("f8d89a"))
		P.part(n, P.sph(0.03), Vector3(sx * 0.07, 0.02, 0.1), Color("ff8ac8"), Vector3(1, 0.6, 1.3))
	P.part(n, P.sph(0.018), Vector3(0, 0.18, 0.2), Color("ff8ac8"), Vector3.ONE, Vector3.ZERO, false)
	return n


## CHIRPY: a fluffy little yellow chick with an orange beak and a bit of eggshell on its head.
static func fluffy_chick() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.15, 0), Color("ffd23a"), Vector3(1, 0.95, 1.05))
	P.part(n, P.sph(0.11), Vector3(0, 0.33, 0.04), Color("ffd23a"))
	P.part(n, P.cyl(0.0, 0.035, 0.07, 6), Vector3(0, 0.32, 0.17), Color("ff9a2e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.022), Vector3(sx * 0.05, 0.36, 0.13), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.07), Vector3(sx * 0.14, 0.17, -0.01), Color("ffc81a"), Vector3(0.4, 0.8, 1.1), Vector3(0, 0, sx * 0.4))
		P.part(n, P.cyl(0.008, 0.008, 0.07, 4), Vector3(sx * 0.05, 0.03, 0.02), Color("ff9a2e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.08), Vector3(0, 0.42, 0.0), Color("fdfdf4"), Vector3(1, 0.6, 1))
	for k in 4:
		var a := TAU * k / 4.0
		P.part(n, P.cyl(0.0, 0.03, 0.05, 3), Vector3(cos(a) * 0.05, 0.46, sin(a) * 0.05), Color("fdfdf4"))
	return n


## HOPSY: a little baby frog with big eyes on top, pink cheeks and a pale tummy.
static func baby_frog() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.15, 0), Color("5ec04a"), Vector3(1.15, 0.85, 1.05))
	P.part(n, P.sph(0.1), Vector3(0, 0.13, 0.08), Color("e8f4b8"), Vector3(1, 0.8, 0.8))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.06), Vector3(sx * 0.08, 0.28, 0.06), Color("5ec04a"))
		P.part(n, P.sph(0.04), Vector3(sx * 0.08, 0.3, 0.1), Color("fdfdf4"))
		P.part(n, P.sph(0.022), Vector3(sx * 0.08, 0.3, 0.135), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.11, 0.18, 0.13), Color("ff8ac8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.05), Vector3(sx * 0.12, 0.03, 0.1), Color("4aa83a"), Vector3(1, 0.5, 1.4))
	P.part(n, P.box(Vector3(0.1, 0.012, 0.01)), Vector3(0, 0.2, 0.155), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## CHEWY: a little green gumdrop with sugar sprinkles, big eyes and tiny feet.
static func gumdrop_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.1, 0.17, 0.22, 16), Vector3(0, 0.15, 0), Color("5ec04a"))
	P.part(n, P.sph(0.1), Vector3(0, 0.26, 0), Color("5ec04a"), Vector3(1, 0.6, 1))
	for k in 8:
		var a := k * 2.4
		P.part(n, P.box(Vector3(0.02, 0.02, 0.02)), Vector3(cos(a) * 0.13, 0.1 + (k % 3) * 0.06, sin(a) * 0.13 - 0.02), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.04), Vector3(sx * 0.05, 0.2, 0.13), Color("fdfdf4"))
		P.part(n, P.sph(0.022), Vector3(sx * 0.05, 0.2, 0.165), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.035), Vector3(sx * 0.08, 0.02, 0.04), Color("2a8a3a"), Vector3(1, 0.6, 1.3))
	P.part(n, P.box(Vector3(0.06, 0.012, 0.01)), Vector3(0, 0.13, 0.155), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## PIPER: a little round bluebird in a brown pilot cap with yellow goggles.
static func pilot_bird() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.22, 0), Color("3a8ae8"), Vector3(1, 0.95, 1.1))
	P.part(n, P.sph(0.1), Vector3(0, 0.18, 0.08), Color("fdfdf4"), Vector3(1, 1, 0.8))
	P.part(n, P.cyl(0.0, 0.04, 0.08, 6), Vector3(0, 0.25, 0.18), Color("ff9a2e"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.sph(0.12), Vector3(0, 0.33, -0.01), Color("8a5a3a"), Vector3(1.05, 0.55, 1.05))
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.04, 0.04, 0.03, 12), Vector3(sx * 0.055, 0.31, 0.13), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		P.part(n, P.cyl(0.026, 0.026, 0.035, 12), Vector3(sx * 0.055, 0.31, 0.135), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		P.part(n, P.sph(0.08), Vector3(sx * 0.15, 0.23, -0.02), Color("2a6ac8"), Vector3(0.35, 0.8, 1.2), Vector3(0, 0, sx * 0.5))
		P.part(n, P.cyl(0.006, 0.006, 0.08, 4), Vector3(sx * 0.04, 0.05, 0.02), Color("ff9a2e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.03, 0.07, 0.12, 6), Vector3(0, 0.22, -0.17), Color("2a6ac8"), Vector3(1, 0.4, 1), Vector3(-PI / 2 - 0.4, 0, 0))
	return n


## MITTENS: a little orange striped kitten with white paws and a curly tail.
static func kitten() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.13), Vector3(0, 0.15, -0.02), Color("ff9a2e"), Vector3(0.9, 0.9, 1.25))
	P.part(n, P.sph(0.12), Vector3(0, 0.32, 0.12), Color("ff9a2e"))
	P.part(n, P.sph(0.06), Vector3(0, 0.29, 0.2), Color("fdfdf4"), Vector3(1.3, 0.8, 0.8))
	P.part(n, P.sph(0.018), Vector3(0, 0.31, 0.24), Color("f48ab8"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		P.part(n, P.box(Vector3(0.2, 0.02, 0.03)), Vector3(0, 0.27, -0.12 + k * 0.08), Color("c86a1a"), Vector3(1.2, 1, 1), Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.0, 0.05, 0.1, 4), Vector3(sx * 0.07, 0.45, 0.1), Color("ff9a2e"), Vector3(1, 1, 0.6), Vector3(0, PI / 4, 0))
		P.part(n, P.sph(0.022), Vector3(sx * 0.045, 0.35, 0.22), Color("3a8a3a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(sx * 0.07, 0.03, 0.1), Color("fdfdf4"))
		P.part(n, P.sph(0.04), Vector3(sx * 0.07, 0.03, -0.12), Color("fdfdf4"))
		P.part(n, P.box(Vector3(0.08, 0.004, 0.004)), Vector3(sx * 0.08, 0.29, 0.22), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, sx * 0.15), false)
	P.part(n, P.cyl(0.025, 0.02, 0.22, 6), Vector3(0, 0.3, -0.2), Color("ff9a2e"), Vector3.ONE, Vector3(-0.3, 0, 0))
	return n


## GLIMMER: a chubby little firefly with a big glowing tail, see-through wings and a happy face.
static func firefly_bug() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.1), Vector3(0, 0.22, 0.04), Color("4a3a2a"), Vector3(1, 1, 1.2))
	P.part(n, P.sph(0.12), Vector3(0, 0.2, -0.14), Color("e8ff8a"), Vector3(1, 1, 1.2))
	P.part(n, P.sph(0.09), Vector3(0, 0.27, 0.16), Color("ffd23a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.022), Vector3(sx * 0.04, 0.3, 0.24), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(sx * 0.1, 0.33, -0.02), Color("e8f4ff"), Vector3(0.6, 0.15, 1.2), Vector3(0, sx * 0.3, sx * 0.4))
		P.part(n, P.cyl(0.006, 0.006, 0.12, 4), Vector3(sx * 0.03, 0.38, 0.2), Color("23233a"), Vector3.ONE, Vector3(0.5, 0, sx * -0.3), false)
		P.part(n, P.sph(0.02), Vector3(sx * 0.05, 0.43, 0.24), Color("e8ff8a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.015), Vector3(0, 0.25, 0.25), Color("e8413b"), Vector3(1.6, 0.6, 1), Vector3.ZERO, false)
	return n


## FLUTTERBY: a little butterfly with rainbow striped wings and curly feelers.
static func rainbow_fly() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.035, 0.03, 0.26, 8), Vector3(0, 0.2, 0), Color("4a3a5a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.sph(0.06), Vector3(0, 0.22, 0.15), Color("4a3a5a"))
	var wc := ["e8413b", "ffd23a", "5ec04a", "3a8ae8"]
	for sx in [-1.0, 1.0]:
		for k in 4:
			P.part(n, P.sph(0.12 - k * 0.025), Vector3(sx * (0.12 + k * 0.01), 0.24 + k * 0.012, 0.04), Color(wc[k]), Vector3(1.2, 0.15, 1), Vector3(0, 0, sx * 0.3))
		P.part(n, P.sph(0.08), Vector3(sx * 0.1, 0.18, -0.08), Color("c88aff"), Vector3(1.2, 0.15, 1), Vector3(0, 0, sx * 0.3))
		P.part(n, P.cyl(0.006, 0.006, 0.14, 4), Vector3(sx * 0.03, 0.3, 0.2), Color("23233a"), Vector3.ONE, Vector3(0.6, 0, sx * -0.4), false)
		P.part(n, P.sph(0.018), Vector3(sx * 0.06, 0.36, 0.24), Color("f48ab8"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.012), Vector3(sx * 0.025, 0.24, 0.2), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	return n


## MALLOW: a squishy little white marshmallow bear with a chocolate drizzle on its head.
static func marsh_bear() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.13, 0.13, 0.22, 16), Vector3(0, 0.13, 0), Color("fdfdf4"))
	P.part(n, P.cyl(0.12, 0.12, 0.18, 16), Vector3(0, 0.35, 0.02), Color("fdfdf4"))
	P.part(n, P.cyl(0.125, 0.125, 0.04, 16), Vector3(0, 0.43, 0.02), Color("6a3a1a"))
	for k in 3:
		P.part(n, P.sph(0.03), Vector3(-0.08 + k * 0.08, 0.4, 0.12), Color("6a3a1a"), Vector3(1, 1.6, 1))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.09, 0.46, 0.02), Color("fdfdf4"))
		P.part(n, P.sph(0.02), Vector3(sx * 0.045, 0.36, 0.13), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.08, 0.32, 0.12), Color("f8b8c8"), Vector3(1, 0.6, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.05), Vector3(sx * 0.07, 0.03, 0.06), Color("f4ece0"))
		P.part(n, P.sph(0.045), Vector3(sx * 0.14, 0.18, 0.04), Color("f4ece0"))
	P.part(n, P.sph(0.018), Vector3(0, 0.32, 0.135), Color("6a3a1a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## BYTE: a blocky little green pixel puppy made of cubes, with a wagging square tail.
static func pixel_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.22, 0.16, 0.3)), Vector3(0, 0.17, 0), Color("5ec04a"))
	P.part(n, P.box(Vector3(0.2, 0.18, 0.18)), Vector3(0, 0.33, 0.16), Color("5ec04a"))
	P.part(n, P.box(Vector3(0.1, 0.08, 0.08)), Vector3(0, 0.3, 0.28), Color("8ae87a"))
	P.part(n, P.box(Vector3(0.04, 0.04, 0.02)), Vector3(0, 0.33, 0.32), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.box(Vector3(0.04, 0.04, 0.02)), Vector3(sx * 0.05, 0.37, 0.255), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.06, 0.1, 0.06)), Vector3(sx * 0.11, 0.42, 0.13), Color("3a9a3a"))
		P.part(n, P.box(Vector3(0.06, 0.1, 0.06)), Vector3(sx * 0.07, 0.05, 0.1), Color("3a9a3a"))
		P.part(n, P.box(Vector3(0.06, 0.1, 0.06)), Vector3(sx * 0.07, 0.05, -0.1), Color("3a9a3a"))
	P.part(n, P.box(Vector3(0.05, 0.14, 0.05)), Vector3(0, 0.3, -0.17), Color("3a9a3a"), Vector3.ONE, Vector3(-0.5, 0, 0))
	P.part(n, P.box(Vector3(0.06, 0.02, 0.06)), Vector3(0, 0.25, 0.25), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	return n


## COSMO: a little purple space cat in a round glass helmet, with a tiny jet pack.
static func space_cat() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.13), Vector3(0, 0.15, 0), Color("c88aff"), Vector3(0.9, 1.0, 1.15))
	P.part(n, P.sph(0.11), Vector3(0, 0.33, 0.06), Color("c88aff"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.0, 0.045, 0.09, 4), Vector3(sx * 0.06, 0.44, 0.05), Color("c88aff"))
		P.part(n, P.sph(0.022), Vector3(sx * 0.04, 0.35, 0.16), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(sx * 0.07, 0.03, 0.08), Color("f4f4f8"))
		P.part(n, P.cyl(0.03, 0.03, 0.1, 8), Vector3(sx * 0.05, 0.16, -0.15), Color("b8c0c8"))
	P.part(n, P.sph(0.02), Vector3(0, 0.31, 0.17), Color("f48ab8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.13, 0.13, 0.04, 16), Vector3(0, 0.25, 0.05), Color("b8c0c8"))
	P.part(n, P.cyl(0.03, 0.015, 0.22, 8), Vector3(0, 0.24, -0.16), Color("8a5aff"), Vector3.ONE, Vector3(-0.6, 0, 0))
	P.part(n, P.sph(0.03), Vector3(0, 0.33, -0.25), Color("ffd23a"))
	return n


## OTTIE: a little brown sea otter with a pale face, whiskers and a shiny clam shell in its paws.
static func sea_otter() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.14), Vector3(0, 0.16, 0), Color("8a5a3a"), Vector3(0.95, 1.2, 1))
	P.part(n, P.sph(0.11), Vector3(0, 0.36, 0.03), Color("8a5a3a"))
	P.part(n, P.sph(0.08), Vector3(0, 0.33, 0.1), Color("e8d8c0"), Vector3(1.2, 0.9, 0.8))
	P.part(n, P.sph(0.025), Vector3(0, 0.36, 0.17), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.02), Vector3(sx * 0.045, 0.41, 0.12), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(sx * 0.09, 0.44, 0.0), Color("6a4a2a"))
		P.part(n, P.box(Vector3(0.07, 0.005, 0.005)), Vector3(sx * 0.07, 0.34, 0.15), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, sx * 0.2), false)
		P.part(n, P.sph(0.04), Vector3(sx * 0.07, 0.04, 0.04), Color("6a4a2a"))
		P.part(n, P.sph(0.035), Vector3(sx * 0.06, 0.22, 0.12), Color("6a4a2a"))
	P.part(n, P.cyl(0.05, 0.02, 0.2, 8), Vector3(0, 0.08, -0.15), Color("6a4a2a"), Vector3.ONE, Vector3(-1.0, 0, 0))
	P.part(n, P.sph(0.05), Vector3(0, 0.2, 0.14), Color("f4b8c8"), Vector3(1, 0.6, 0.6))
	return n


## SWIRLY: a little lamb with fluffy pink cotton candy wool and a tiny paper cone hat.
static func candy_lamb() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for k in 5:
		var a := TAU * k / 5.0
		P.part(n, P.sph(0.1), Vector3(cos(a) * 0.08, 0.2 + (k % 2) * 0.04, sin(a) * 0.1), Color("ffb8dc"))
	P.part(n, P.sph(0.13), Vector3(0, 0.24, 0), Color("ffb8dc"), Vector3(1.1, 1, 1.25))
	P.part(n, P.sph(0.08), Vector3(0, 0.3, 0.16), Color("f4e8dc"), Vector3(1, 1.1, 1))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.02), Vector3(sx * 0.035, 0.33, 0.23), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.08, 0.03, 0.04)), Vector3(sx * 0.09, 0.33, 0.14), Color("f4e8dc"), Vector3.ONE, Vector3(0, 0, -sx * 0.4))
		for sz in [-1.0, 1.0]:
			P.part(n, P.cyl(0.025, 0.025, 0.12, 6), Vector3(sx * 0.07, 0.06, sz * 0.08), Color("3a3f4f"))
	P.part(n, P.sph(0.015), Vector3(0, 0.28, 0.24), Color("ff8ac0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.0, 0.05, 0.12, 10), Vector3(0, 0.42, 0.12), Color("ffd23a"))
	P.part(n, P.sph(0.02), Vector3(0, 0.49, 0.12), Color("e8413b"))
	return n


## BINKY: a little white magic bunny with long pink ears and a tiny black top hat.
static func magic_bunny() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.16, 0), Color("fdfdf4"), Vector3(1, 0.95, 1.15))
	P.part(n, P.sph(0.11), Vector3(0, 0.32, 0.1), Color("fdfdf4"))
	P.part(n, P.sph(0.06), Vector3(0, 0.16, -0.17), Color("fdfdf4"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.box(Vector3(0.05, 0.2, 0.03)), Vector3(sx * 0.05, 0.5, 0.06), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, -sx * 0.2))
		P.part(n, P.box(Vector3(0.025, 0.14, 0.02)), Vector3(sx * 0.05, 0.5, 0.075), Color("ff9ac4"), Vector3.ONE, Vector3(0, 0, -sx * 0.2), false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.045, 0.35, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.045), Vector3(sx * 0.07, 0.03, 0.08), Color("fdfdf4"))
	P.part(n, P.sph(0.022), Vector3(0, 0.31, 0.21), Color("ff9ac4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.09, 0.09, 0.015, 14), Vector3(0, 0.42, 0.07), Color("23233a"))
	P.part(n, P.cyl(0.055, 0.055, 0.09, 14), Vector3(0, 0.47, 0.07), Color("23233a"))
	P.part(n, P.cyl(0.057, 0.057, 0.02, 14), Vector3(0, 0.44, 0.07), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	return n


## HOOTIE: a little round owl with big eyes, round glasses and a tiny book under its wing.
static func book_owl() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.2, 0), Color("a8845a"), Vector3(1, 1.15, 0.95))
	P.part(n, P.sph(0.11), Vector3(0, 0.17, 0.08), Color("f0dcb8"), Vector3(1, 1.2, 0.6))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.06), Vector3(sx * 0.065, 0.29, 0.12), Color("fdfdf4"))
		P.part(n, P.sph(0.03), Vector3(sx * 0.065, 0.29, 0.17), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.cyl(0.065, 0.065, 0.015, 12), Vector3(sx * 0.065, 0.29, 0.175), Color("3a3f4f"), Vector3.ONE, Vector3(PI / 2, 0, 0))
		P.part(n, P.box(Vector3(0.04, 0.07, 0.04)), Vector3(sx * 0.1, 0.4, 0), Color("8a6a4a"), Vector3.ONE, Vector3(0, 0, -sx * 0.3))
		P.part(n, P.sph(0.04), Vector3(sx * 0.06, 0.03, 0.05), Color("ffb02e"))
	P.part(n, P.box(Vector3(0.04, 0.05, 0.05)), Vector3(0, 0.23, 0.18), Color("ffb02e"))
	P.part(n, P.box(Vector3(0.12, 0.09, 0.03)), Vector3(0.15, 0.17, 0.04), Color("e8413b"), Vector3.ONE, Vector3(0, 0.6, 0))
	return n


## BLINKY: a little brown reindeer with antlers, a glowing red nose and a jingle bell collar.
static func baby_reindeer() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.16, 0.14, 0.26)), Vector3(0, 0.19, 0), Color("a8743a"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.box(Vector3(0.04, 0.14, 0.04)), Vector3(sx * 0.05, 0.07, sz * 0.09), Color("8a5a2a"))
	P.part(n, P.sph(0.09), Vector3(0, 0.33, 0.13), Color("a8743a"), Vector3(1, 1, 1.15))
	P.part(n, P.sph(0.035), Vector3(0, 0.31, 0.24), Color("ff3030"), Vector3.ONE, Vector3.ZERO, false, 0.8)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.018), Vector3(sx * 0.04, 0.36, 0.21), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.02, 0.12, 0.02)), Vector3(sx * 0.05, 0.47, 0.1), Color("6b3a1a"), Vector3.ONE, Vector3(0, 0, -sx * 0.3))
		P.part(n, P.box(Vector3(0.02, 0.06, 0.02)), Vector3(sx * 0.09, 0.5, 0.1), Color("6b3a1a"), Vector3.ONE, Vector3(0, 0, -sx * 1.0))
	P.part(n, P.cyl(0.07, 0.08, 0.03, 10), Vector3(0, 0.25, 0.12), Color("e8413b"))
	P.part(n, P.sph(0.025), Vector3(0, 0.22, 0.19), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.03), Vector3(0, 0.22, -0.14), Color("fdfdf4"))
	return n


## CUBBY: a little brown bear cub with round ears, a light muzzle and a tiny red scarf.
static func bear_cub() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.17, 0), Color("8a5a2a"), Vector3(1, 1.05, 1.1))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.sph(0.06), Vector3(sx * 0.09, 0.05, sz * 0.09), Color("7a4a1a"))
	P.part(n, P.sph(0.12), Vector3(0, 0.34, 0.06), Color("8a5a2a"))
	P.part(n, P.sph(0.055), Vector3(0, 0.31, 0.16), Color("e8c090"), Vector3(1.2, 0.9, 1))
	P.part(n, P.sph(0.022), Vector3(0, 0.33, 0.21), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.09, 0.44, 0.04), Color("8a5a2a"))
		P.part(n, P.sph(0.02), Vector3(sx * 0.045, 0.37, 0.16), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.11, 0.12, 0.04, 12), Vector3(0, 0.25, 0.04), Color("e8413b"))
	return n


## SHELBY: a little green turtle with a red racing helmet and a number 1 on its shell.
static func race_turtle() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.17), Vector3(0, 0.14, 0), Color("4a9a3a"), Vector3(1.1, 0.6, 1.3))
	P.part(n, P.cyl(0.19, 0.19, 0.03, 14), Vector3(0, 0.08, 0), Color("e8d08a"))
	P.part(n, P.cyl(0.06, 0.06, 0.02, 12), Vector3(0, 0.24, 0.02), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.02, 0.01, 0.07)), Vector3(0, 0.255, 0.02), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.sph(0.05), Vector3(sx * 0.14, 0.05, sz * 0.14), Color("8ad06a"))
	P.part(n, P.sph(0.08), Vector3(0, 0.15, 0.25), Color("8ad06a"))
	P.part(n, P.sph(0.075), Vector3(0, 0.19, 0.24), Color("e8413b"), Vector3(1, 0.8, 1))
	P.part(n, P.box(Vector3(0.1, 0.03, 0.02)), Vector3(0, 0.16, 0.32), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.016), Vector3(sx * 0.03, 0.135, 0.32), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.03), Vector3(0, 0.1, -0.24), Color("8ad06a"))
	return n


## SNIFFY: a little black and tan police pup in a blue police cap with a gold badge.
static func police_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.18, 0.14, 0.26)), Vector3(0, 0.17, 0), Color("3a2a1a"))
	P.part(n, P.box(Vector3(0.16, 0.06, 0.24)), Vector3(0, 0.11, 0), Color("c98a4a"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.box(Vector3(0.05, 0.1, 0.05)), Vector3(sx * 0.06, 0.05, sz * 0.09), Color("c98a4a"))
	P.part(n, P.sph(0.11), Vector3(0, 0.3, 0.13), Color("3a2a1a"))
	P.part(n, P.sph(0.05), Vector3(0, 0.27, 0.23), Color("c98a4a"), Vector3(1.2, 0.9, 1))
	P.part(n, P.sph(0.022), Vector3(0, 0.29, 0.27), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.box(Vector3(0.05, 0.09, 0.03)), Vector3(sx * 0.07, 0.42, 0.1), Color("3a2a1a"), Vector3.ONE, Vector3(0, 0, -sx * 0.3))
		P.part(n, P.sph(0.02), Vector3(sx * 0.045, 0.33, 0.22), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.09, 0.1, 0.06, 12), Vector3(0, 0.4, 0.13), Color("2a4fb8"))
	P.part(n, P.box(Vector3(0.14, 0.015, 0.06)), Vector3(0, 0.375, 0.21), Color("23233a"))
	P.part(n, P.sph(0.022), Vector3(0, 0.41, 0.22), Color("ffd23e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.02, 0.025, 0.14, 6), Vector3(0, 0.27, -0.15), Color("3a2a1a"), Vector3.ONE, Vector3(-0.6, 0, 0))
	return n


## WAGGY: a little golden puppy with floppy brown ears, a pink tongue and a wagging tail.
static func waggy_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.18, 0.14, 0.26)), Vector3(0, 0.17, 0), Color("e8b060"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.box(Vector3(0.05, 0.1, 0.05)), Vector3(sx * 0.06, 0.05, sz * 0.09), Color("e8b060"))
	P.part(n, P.sph(0.11), Vector3(0, 0.3, 0.13), Color("e8b060"))
	P.part(n, P.sph(0.05), Vector3(0, 0.27, 0.23), Color("f4d8a8"), Vector3(1.2, 0.9, 1))
	P.part(n, P.sph(0.022), Vector3(0, 0.29, 0.27), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.04, 0.01, 0.05)), Vector3(0, 0.23, 0.26), Color("ff8ac0"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.05), Vector3(sx * 0.11, 0.28, 0.11), Color("8a5a2a"), Vector3(0.5, 1.4, 0.8))
		P.part(n, P.sph(0.02), Vector3(sx * 0.045, 0.33, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.02, 0.025, 0.14, 6), Vector3(0, 0.27, -0.15), Color("e8b060"), Vector3.ONE, Vector3(-0.6, 0, 0))
	return n


## STARLA: a little white baby unicorn with a golden horn and a rainbow mane.
static func pony_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.16, 0.14, 0.26)), Vector3(0, 0.2, 0), Color("fdfdf4"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(n, P.box(Vector3(0.04, 0.14, 0.04)), Vector3(sx * 0.05, 0.07, sz * 0.09), Color("fdfdf4"))
	P.part(n, P.box(Vector3(0.14, 0.14, 0.14)), Vector3(0, 0.32, 0.14), Color("fdfdf4"))
	P.part(n, P.cyl(0.0, 0.025, 0.12, 6), Vector3(0, 0.44, 0.17), Color("ffd23a"), Vector3.ONE, Vector3(0.4, 0, 0))
	for k in 3:
		P.part(n, P.sph(0.04), Vector3(0, 0.36 - k * 0.06, 0.06 - k * 0.02), Color(["ff4a4a", "ffd23a", "3a8ae8"][k]))
	P.part(n, P.sph(0.05), Vector3(0, 0.22, -0.15), Color("c88aff"), Vector3(0.7, 1.3, 0.7))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.02), Vector3(sx * 0.072, 0.33, 0.17), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## MUFFIN: a little pink cupcake with frosting, sprinkles, a cherry and a happy face.
static func cupcake_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.16, 0.12, 0.2, 14), Vector3(0, 0.1, 0), Color("ff8ac0"))
	P.part(n, P.sph(0.19), Vector3(0, 0.24, 0), Color("fdfdf4"), Vector3(1, 0.65, 1))
	P.part(n, P.sph(0.12), Vector3(0, 0.33, 0), Color("fdfdf4"), Vector3(1, 0.7, 1))
	P.part(n, P.sph(0.05), Vector3(0, 0.42, 0), Color("e8413b"))
	for k in 5:
		var a := k * TAU / 5.0 + 0.3
		P.part(n, P.box(Vector3(0.04, 0.015, 0.015)), Vector3(cos(a) * 0.13, 0.3, sin(a) * 0.13), Color(["6ad8ff", "ffd23a", "5ec04a"][k % 3]), Vector3.ONE, Vector3(0, a, 0), false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.022), Vector3(sx * 0.05, 0.12, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.05, 0.012, 0.01)), Vector3(0, 0.07, 0.15), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## HAZEL: a little brown squirrel with a big fluffy tail curled up behind her, holding an acorn.
static func squirrel_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.13), Vector3(0, 0.14, 0), Color("c98a4a"), Vector3(1, 1.1, 0.9))
	P.part(n, P.sph(0.08), Vector3(0, 0.13, 0.09), Color("f0d8b0"), Vector3(0.9, 1.1, 0.5))
	P.part(n, P.sph(0.1), Vector3(0, 0.33, 0.02), Color("c98a4a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.04), Vector3(sx * 0.06, 0.43, 0.0), Color("a8692e"), Vector3(0.8, 1.5, 0.6))
		P.part(n, P.sph(0.022), Vector3(sx * 0.04, 0.35, 0.09), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.015), Vector3(0, 0.31, 0.11), Color("6a4a2a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.12), Vector3(0, 0.22, -0.17), Color("a8692e"), Vector3(0.8, 1.3, 0.7))
	P.part(n, P.sph(0.1), Vector3(0, 0.4, -0.2), Color("a8692e"), Vector3(0.8, 1.0, 0.7))
	P.part(n, P.sph(0.045), Vector3(0, 0.2, 0.13), Color("c98a4a"), Vector3(1, 1.2, 1))
	P.part(n, P.sph(0.045), Vector3(0, 0.235, 0.13), Color("6a4a2a"), Vector3(1.05, 0.5, 1.05))
	return n


## DOZER: a tiny yellow bulldozer with a big blade at the front and two happy headlight eyes.
static func mini_dozer() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for sx in [-1.0, 1.0]:
		P.part(n, P.box(Vector3(0.08, 0.12, 0.36)), Vector3(sx * 0.13, 0.06, 0), Color("23233a"))
	P.part(n, P.box(Vector3(0.24, 0.14, 0.3)), Vector3(0, 0.17, -0.02), Color("ffd23a"))
	P.part(n, P.box(Vector3(0.16, 0.14, 0.14)), Vector3(0, 0.3, -0.06), Color("ffd23a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.035), Vector3(sx * 0.05, 0.32, 0.015), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.018), Vector3(sx * 0.05, 0.32, 0.045), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.36, 0.14, 0.03)), Vector3(0, 0.1, 0.2), Color("8a90a8"), Vector3.ONE, Vector3(-0.2, 0, 0))
	P.part(n, P.cyl(0.02, 0.02, 0.1, 6), Vector3(0.06, 0.42, -0.1), Color("23233a"))
	return n


## FRECKLES: a little white spotty fire puppy with floppy black ears and a tiny red fire helmet.
static func dal_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.2, 0), Color("fdfdf4"), Vector3(0.9, 0.8, 1.3))
	P.part(n, P.sph(0.12), Vector3(0, 0.34, 0.18), Color("fdfdf4"))
	for v: Vector3 in [Vector3(0.1, 0.24, -0.05), Vector3(-0.08, 0.28, 0.06), Vector3(0.04, 0.2, -0.17), Vector3(0.07, 0.4, 0.22)]:
		P.part(n, P.sph(0.035), v + v.normalized() * 0.04, Color("23233a"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.05), Vector3(sx * 0.11, 0.32, 0.17), Color("23233a"), Vector3(0.6, 1.4, 0.6))
		P.part(n, P.sph(0.025), Vector3(sx * 0.045, 0.37, 0.29), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		for sz in [-1.0, 1.0]:
			P.part(n, P.cyl(0.035, 0.035, 0.12, 6), Vector3(sx * 0.08, 0.06, sz * 0.12), Color("fdfdf4"))
	P.part(n, P.sph(0.03), Vector3(0, 0.32, 0.3), Color("23233a"))
	P.part(n, P.sph(0.09), Vector3(0, 0.45, 0.16), Color("e8413b"), Vector3(1, 0.6, 1.2))
	P.part(n, P.box(Vector3(0.04, 0.04, 0.12)), Vector3(0, 0.22, -0.22), Color("fdfdf4"), Vector3.ONE, Vector3(-0.6, 0, 0))
	return n


## ROLLO: a little film reel rolling on its edge, with big eyes, tiny feet and a strip of film for a tail.
static func reel_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.2, 0.2, 0.1, 18), Vector3(0, 0.24, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(n, P.cyl(0.06, 0.06, 0.12, 8), Vector3(0, 0.24, 0), Color("d8dde8"), Vector3.ONE, Vector3(0, 0, PI / 2))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.05), Vector3(sx * 0.07, 0.3, 0.16), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.07, 0.3, 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.05), Vector3(sx * 0.07, 0.03, 0.04), Color("e8413b"), Vector3(1, 0.6, 1.4))
	P.part(n, P.box(Vector3(0.08, 0.02, 0.3)), Vector3(0, 0.08, -0.28), Color("6a6f80"), Vector3.ONE, Vector3(0.3, 0, 0))
	return n


## SQUISH: a little round see-through green slime with big eyes and a shiny spot.
static func slime_pal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.2), Vector3(0, 0.16, 0), Color("7ef04a"), Vector3(1.2, 0.85, 1.1), Vector3.ZERO, true, 0.5)
	P.part(n, P.sph(0.05), Vector3(-0.1, 0.26, 0.1), Color("e8ffd8"), Vector3(1, 0.7, 0.5), Vector3.ZERO, false, 0.7)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.045), Vector3(sx * 0.07, 0.2, 0.19), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.07, 0.2, 0.225), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.06), Vector3(0, 0.36, -0.02), Color("7ef04a"), Vector3(1, 1.4, 1), Vector3.ZERO, false, 0.5)
	return n


## TURBO: a little red wind-up toy car with big eyes on its windscreen and a key on its back.
static func toy_car() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.26, 0.12, 0.46)), Vector3(0, 0.12, 0), Color("e8413b"))
	P.part(n, P.box(Vector3(0.22, 0.1, 0.22)), Vector3(0, 0.23, -0.04), Color("e8413b"))
	P.part(n, P.box(Vector3(0.2, 0.08, 0.02)), Vector3(0, 0.24, 0.075), Color("fdfdf4"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.025), Vector3(sx * 0.05, 0.24, 0.088), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		for sz in [-1.0, 1.0]:
			P.part(n, P.cyl(0.06, 0.06, 0.05, 10), Vector3(sx * 0.14, 0.06, sz * 0.15), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(n, P.cyl(0.015, 0.015, 0.1, 5), Vector3(0, 0.2, -0.27), Color("ffd23a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.box(Vector3(0.14, 0.06, 0.02)), Vector3(0, 0.2, -0.33), Color("ffd23a"))
	return n


## OLLIE: a little green turtle riding a skateboard, with a backwards cap.
static func skate_turtle() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.24, 0.03, 0.5)), Vector3(0, 0.07, 0), Color("ff5ab4"))
	for sz in [-1.0, 1.0]:
		for sx in [-1.0, 1.0]:
			P.part(n, P.sph(0.035), Vector3(sx * 0.08, 0.035, sz * 0.17), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.15), Vector3(0, 0.2, -0.02), Color("4a8a3a"), Vector3(1, 0.7, 1.15))
	P.part(n, P.sph(0.1), Vector3(0, 0.14, -0.02), Color("c8e88a"), Vector3(1.3, 0.4, 1.4))
	P.part(n, P.sph(0.08), Vector3(0, 0.25, 0.18), Color("7ac85a"))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.022), Vector3(sx * 0.04, 0.28, 0.25), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.075, 0.08, 0.05, 10), Vector3(0, 0.32, 0.17), Color("6ad8ff"))
	P.part(n, P.box(Vector3(0.08, 0.015, 0.07)), Vector3(0, 0.31, 0.1), Color("6ad8ff"))
	return n


## BLEEP: a little round hover robot with a screen face, an antenna and a propeller.
static func hover_bot() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.17), Vector3(0, 0.22, 0), Color("d8dde8"), Vector3(1, 0.9, 1))
	P.part(n, P.box(Vector3(0.2, 0.12, 0.02)), Vector3(0, 0.24, 0.16), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.025), Vector3(sx * 0.05, 0.25, 0.175), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.8)
		P.part(n, P.sph(0.06), Vector3(sx * 0.18, 0.2, 0), Color("8a90a8"), Vector3(0.5, 1, 1))
	P.part(n, P.cyl(0.015, 0.015, 0.14, 5), Vector3(0, 0.44, 0), Color("6a6f80"))
	P.part(n, P.box(Vector3(0.28, 0.015, 0.05)), Vector3(0, 0.51, 0), Color("e8413b"))
	P.part(n, P.cyl(0.08, 0.02, 0.08, 8), Vector3(0, 0.04, 0), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	return n


## CAPEY: a little white puppy in a red cape and a black hero mask.
static func cape_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.14), Vector3(0, 0.18, 0), Color("fdf8f0"), Vector3(1, 0.9, 1.35))
	P.part(n, P.sph(0.12), Vector3(0, 0.33, 0.17), Color("fdf8f0"))
	P.part(n, P.sph(0.05), Vector3(0, 0.3, 0.29), Color("23233a"), Vector3(1, 0.8, 1), Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.2, 0.05, 0.03)), Vector3(0, 0.36, 0.27), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.06), Vector3(sx * 0.1, 0.38, 0.12), Color("c89a6a"), Vector3(0.6, 1.2, 0.5), Vector3(0, 0, sx * 0.4))
		for sz in [-1.0, 1.0]:
			P.part(n, P.cyl(0.035, 0.035, 0.1, 6), Vector3(sx * 0.07, 0.05, sz * 0.1), Color("fdf8f0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.24, 0.02, 0.3)), Vector3(0, 0.28, -0.08), Color("e8413b"), Vector3.ONE, Vector3(-0.25, 0, 0))
	P.part(n, P.sph(0.03), Vector3(0, 0.24, -0.22), Color("fdf8f0"), Vector3(1, 1, 1.6), Vector3(0.6, 0, 0), false)
	return n


## EMBER: a little orange baby dragon with flappy wings, who flies along beside you.
static func baby_dragon() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.15), Vector3(0, 0.2, 0), Color("ff8a2a"), Vector3(1, 1, 1.2))
	P.part(n, P.sph(0.1), Vector3(0, 0.18, 0.08), Color("ffe08a"), Vector3(0.9, 1, 0.6))
	P.part(n, P.sph(0.12), Vector3(0, 0.38, 0.12), Color("ff8a2a"))
	P.part(n, P.sph(0.07), Vector3(0, 0.35, 0.24), Color("ff8a2a"), Vector3(1, 0.8, 1))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.03), Vector3(sx * 0.05, 0.42, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.cyl(0.0, 0.025, 0.08, 5), Vector3(sx * 0.06, 0.5, 0.08), Color("ffd23a"), Vector3.ONE, Vector3(-0.3, 0, 0), false)
		P.part(n, P.sph(0.13), Vector3(sx * 0.17, 0.3, -0.06), Color("e8413b"), Vector3(1, 0.7, 0.1), Vector3(0, sx * 0.4, sx * 0.5))
	for k in 3:
		P.part(n, P.sph(0.05 - k * 0.01), Vector3(0, 0.15 - k * 0.02, -0.18 - k * 0.07), Color("ff8a2a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## SCARAB: a shiny blue beetle with a gold sun on its back and little wiggly legs.
static func scarab_beetle() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.2), Vector3(0, 0.16, -0.02), Color("3a6ae8"), Vector3(1, 0.6, 1.2), Vector3.ZERO, true, 0.15)
	P.part(n, P.box(Vector3(0.015, 0.04, 0.4)), Vector3(0, 0.27, -0.02), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.07), Vector3(0, 0.27, -0.04), Color("ffd23a"), Vector3(1, 0.3, 1), Vector3.ZERO, false, 0.5)
	P.part(n, P.sph(0.1), Vector3(0, 0.15, 0.22), Color("2a4ab8"), Vector3(1.1, 0.8, 0.9))
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.03), Vector3(sx * 0.05, 0.19, 0.3), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.016), Vector3(sx * 0.05, 0.19, 0.325), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.cyl(0.01, 0.01, 0.12, 4), Vector3(sx * 0.05, 0.25, 0.3), Color("23233a"), Vector3.ONE, Vector3(0.6, 0, -sx * 0.3), false)
		for k in 3:
			P.part(n, P.cyl(0.015, 0.015, 0.14, 4), Vector3(sx * 0.18, 0.05, -0.1 + k * 0.1), Color("23233a"), Vector3.ONE, Vector3(0, 0, sx * 1.1), false)
	return n


## PEPPER: a little grey mouse in a tiny red chef's scarf, holding a crumb of cheese.
static func pizza_mouse() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.16), Vector3(0, 0.16, -0.02), Color("b8bcc8"), Vector3(1, 0.9, 1.25))
	P.part(n, P.sph(0.11), Vector3(0, 0.25, 0.2), Color("b8bcc8"), Vector3(1, 0.95, 1.1))
	P.part(n, P.sph(0.03), Vector3(0, 0.24, 0.32), Color("ff9fc0"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.sph(0.075), Vector3(sx * 0.1, 0.36, 0.16), Color("b8bcc8"), Vector3(1, 1, 0.4))
		P.part(n, P.sph(0.05), Vector3(sx * 0.1, 0.36, 0.17), Color("ff9fc0"), Vector3(1, 1, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(sx * 0.045, 0.29, 0.29), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.035), Vector3(sx * 0.08, 0.03, 0.08), Color("ff9fc0"), Vector3(1, 0.6, 1.3), Vector3.ZERO, false)
	P.part(n, P.cyl(0.11, 0.11, 0.04, 12), Vector3(0, 0.19, 0.16), Color("e8413b"), Vector3.ONE, Vector3(0.3, 0, 0), false)
	P.part(n, P.cyl(0.015, 0.01, 0.3, 6), Vector3(0, 0.14, -0.3), Color("ff9fc0"), Vector3.ONE, Vector3(-1.1, 0, 0), false)
	P.part(n, P.box(Vector3(0.09, 0.07, 0.07)), Vector3(0.12, 0.12, 0.26), Color("ffd23a"), Vector3.ONE, Vector3(0, 0.4, 0), false)
	return n


## ZIP: a little green alien with a big head, three eyes and two antennae.
static func baby_alien() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.12), Vector3(0, 0.15, 0), Color("7dff8a"), Vector3(1, 1.2, 0.9))
	P.part(n, P.sph(0.19), Vector3(0, 0.4, 0), Color("7dff8a"), Vector3(1.15, 1, 1))
	for k in 3:
		var x := -0.08 + k * 0.08
		P.part(n, P.sph(0.045), Vector3(x, 0.43 + (0.02 if k == 1 else 0.0), 0.16), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.022), Vector3(x, 0.43 + (0.02 if k == 1 else 0.0), 0.2), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.08, 0.015, 0.02)), Vector3(0, 0.33, 0.18), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1.0, 1.0]:
		P.part(n, P.cyl(0.015, 0.015, 0.16, 6), Vector3(sx * 0.08, 0.62, 0), Color("4ac070"), Vector3.ONE, Vector3(0, 0, -sx * 0.4), false)
		P.part(n, P.sph(0.04), Vector3(sx * 0.12, 0.7, 0), Color("fff4a8"), Vector3.ONE, Vector3.ZERO, false, 0.9)
		P.part(n, P.cyl(0.03, 0.03, 0.1, 6), Vector3(sx * 0.06, 0.03, 0), Color("4ac070"))
		P.part(n, P.cyl(0.025, 0.025, 0.12, 6), Vector3(sx * 0.13, 0.17, 0), Color("7dff8a"), Vector3.ONE, Vector3(0, 0, sx * 0.6), false)
	return n


## DOODLE: a little rainbow chameleon with big round eyes and a curly tail.
static func rainbow_chameleon() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var cs := ["5ef08a", "5ab8ff", "b48cff", "ff5aa8"]
	for k in 4:   # a body of rainbow stripes
		P.part(n, P.sph(0.13), Vector3(0, 0.2, 0.14 - k * 0.1), Color(cs[k]), Vector3(1, 0.85, 0.8))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			P.part(n, P.cyl(0.03, 0.03, 0.14, 6), Vector3(sx * 0.09, 0.07, sz * 0.1 - 0.04), Color("4ac070"))
		P.part(n, P.sph(0.07), Vector3(sx * 0.1, 0.32, 0.26), Color("5ef08a"))
		P.part(n, P.sph(0.035), Vector3(sx * 0.13, 0.33, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.13), Vector3(0, 0.25, 0.26), Color("5ef08a"), Vector3(1, 0.85, 1.1))
	P.part(n, P.box(Vector3(0.1, 0.015, 0.02)), Vector3(0, 0.19, 0.39), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.03, 0.05, 0.2, 6), Vector3(0, 0.2, -0.32), Color("ff5aa8"), Vector3.ONE, Vector3(-1.2, 0, 0), false)
	P.part(n, P.cyl(0.08, 0.08, 0.03, 10), Vector3(0, 0.12, -0.42), Color("ff5aa8"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	return n


## SUNDAE: a round white baby seal with flippers, whiskers and a scoop of ice cream on her head.
static func baby_seal() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.22), Vector3(0, 0.2, -0.06), Color("f4f8ff"), Vector3(1.0, 0.85, 1.4))
	P.part(n, P.sph(0.17), Vector3(0, 0.36, 0.16), Color("f4f8ff"))
	for sx in [-1, 1]:
		P.part(n, P.sph(0.07), Vector3(sx * 0.2, 0.08, 0.1), Color("d8e4f0"), Vector3(1.4, 0.4, 0.8))
		P.part(n, P.sph(0.035), Vector3(sx * 0.07, 0.42, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		for k in 2:
			P.part(n, P.box(Vector3(0.12, 0.008, 0.008)), Vector3(sx * 0.1, 0.33 + k * 0.03, 0.31), Color("8a8a9a"), Vector3.ONE, Vector3(0, 0, sx * (0.15 - k * 0.3)), false)
	P.part(n, P.sph(0.04), Vector3(0, 0.36, 0.33), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.09), Vector3(0, 0.12, -0.36), Color("d8e4f0"), Vector3(1.6, 0.4, 0.8))
	P.part(n, P.sph(0.1), Vector3(0, 0.55, 0.14), Color("ff9fc0"))
	P.part(n, P.sph(0.035), Vector3(0, 0.66, 0.14), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	return n


## BUTTON: a tiny walking mushroom with a red spotted cap, a smiley face and little feet.
static func little_mushroom() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.13, 0.16, 0.32, 12), Vector3(0, 0.22, 0), Color("fdf4e0"))
	for sx in [-1, 1]:
		P.part(n, P.sph(0.07), Vector3(sx * 0.08, 0.04, 0.04), Color("8a5a35"), Vector3(1, 0.6, 1.4))
		P.part(n, P.sph(0.03), Vector3(sx * 0.06, 0.28, 0.14), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(sx * 0.1, 0.22, 0.13), Color("ff9fb0"), Vector3(1.2, 0.6, 0.6), Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.06, 0.015, 0.02)), Vector3(0, 0.22, 0.15), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.28), Vector3(0, 0.44, 0), Color("e8413b"), Vector3(1, 0.6, 1))
	for k in 5:
		var a := k * TAU / 5.0
		P.part(n, P.sph(0.05), Vector3(cos(a) * 0.18, 0.52, sin(a) * 0.18), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	P.part(n, P.sph(0.05), Vector3(0, 0.6, 0), Color("fdfdf4"), Vector3(1, 0.5, 1), Vector3.ZERO, false)
	return n


## SPRINKLES: a little cream puppy in a pointy party hat, with floppy ears and a wagging tail.
static func party_pup() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.2), Vector3(0, 0.26, -0.04), Color("f4dcb0"), Vector3(0.9, 0.85, 1.25))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			P.part(n, P.cyl(0.05, 0.05, 0.18, 6), Vector3(sx * 0.1, 0.09, sz * 0.13 - 0.04), Color("f4dcb0"))
		P.part(n, P.sph(0.08), Vector3(sx * 0.16, 0.48, 0.14), Color("c8945a"), Vector3(0.5, 1.2, 0.8))
		P.part(n, P.sph(0.03), Vector3(sx * 0.07, 0.54, 0.3), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.17), Vector3(0, 0.5, 0.16), Color("f4dcb0"))
	P.part(n, P.sph(0.08), Vector3(0, 0.45, 0.3), Color("fdf0dc"), Vector3(1.2, 0.9, 0.9))
	P.part(n, P.sph(0.035), Vector3(0, 0.49, 0.38), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.03, 0.03, 0.18, 6), Vector3(0, 0.36, -0.24), Color("f4dcb0"), Vector3.ONE, Vector3(-0.8, 0, 0), false)
	P.part(n, P.cyl(0.01, 0.1, 0.24, 10), Vector3(0, 0.76, 0.14), Color("5ab8ff"))
	P.part(n, P.cyl(0.07, 0.08, 0.03, 10), Vector3(0, 0.7, 0.14), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.04), Vector3(0, 0.89, 0.14), Color("ff5aa8"), Vector3.ONE, Vector3.ZERO, false)
	return n


## SNOOZY: a round sleepy owl in a little nightcap, with big eyes and folded wings.
static func sleepy_owl() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.24), Vector3(0, 0.3, 0), Color("a07ad0"), Vector3(1.0, 1.15, 0.9))
	P.part(n, P.sph(0.16), Vector3(0, 0.26, 0.12), Color("e8d8ff"), Vector3(1.0, 1.2, 0.6))
	for sx in [-1, 1]:
		P.part(n, P.sph(0.1), Vector3(sx * 0.22, 0.3, -0.02), Color("8a62b8"), Vector3(0.5, 1.2, 0.9))
		P.part(n, P.sph(0.08), Vector3(sx * 0.09, 0.44, 0.17), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.1, 0.02, 0.02)), Vector3(sx * 0.09, 0.43, 0.25), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.04, 0.06, 0.04)), Vector3(sx * 0.06, 0.03, 0.08), Color("ffb020"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.05, 0.06, 0.05)), Vector3(0, 0.36, 0.24), Color("ffb020"), Vector3.ONE, Vector3(0.6, 0, 0), false)
	P.part(n, P.cyl(0.02, 0.17, 0.26, 10), Vector3(0.04, 0.66, -0.04), Color("4a5ac8"), Vector3.ONE, Vector3(-0.3, 0, 0.6))
	P.part(n, P.sph(0.05), Vector3(0.14, 0.74, -0.08), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	return n


## SNIPPY: a little red crab with big claws and eyes on stalks.
static func little_crab() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.2), Vector3(0, 0.2, 0), Color("ff6a4a"), Vector3(1.3, 0.7, 1.0))
	for sx in [-1, 1]:
		for k in 3:
			P.part(n, P.box(Vector3(0.18, 0.04, 0.04)), Vector3(sx * 0.3, 0.1, -0.1 + k * 0.1), Color("e8483a"), Vector3.ONE, Vector3(0, 0, sx * 0.5), false)
		P.part(n, P.box(Vector3(0.05, 0.05, 0.16)), Vector3(sx * 0.2, 0.22, 0.2), Color("e8483a"), Vector3.ONE, Vector3(0, sx * 0.4, 0), false)
		P.part(n, P.sph(0.09), Vector3(sx * 0.26, 0.24, 0.3), Color("ff6a4a"), Vector3(1.0, 0.8, 1.3))
		P.part(n, P.box(Vector3(0.03, 0.08, 0.03)), Vector3(sx * 0.27, 0.26, 0.4), Color("e8483a"), Vector3.ONE, Vector3(0, 0, sx * 0.3), false)
		P.part(n, P.cyl(0.015, 0.015, 0.14, 6), Vector3(sx * 0.07, 0.36, 0.08), Color("e8483a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.045), Vector3(sx * 0.07, 0.44, 0.08), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.025), Vector3(sx * 0.07, 0.44, 0.12), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## ZIGGY: a baby zebra: white with black stripes, a black mane and a little tail.
static func baby_zebra() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.24, 0.22, 0.42)), Vector3(0, 0.38, 0), Color("fdfdf4"))
	for k in 3:
		P.part(n, P.box(Vector3(0.25, 0.05, 0.05)), Vector3(0, 0.42, -0.12 + k * 0.12), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			P.part(n, P.box(Vector3(0.06, 0.28, 0.06)), Vector3(sx * 0.08, 0.14, sz * 0.15), Color("fdfdf4"))
			P.part(n, P.box(Vector3(0.065, 0.05, 0.065)), Vector3(sx * 0.08, 0.02, sz * 0.15), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.1, 0.24, 0.1)), Vector3(0, 0.56, 0.2), Color("fdfdf4"), Vector3.ONE, Vector3(0.4, 0, 0))
	P.part(n, P.box(Vector3(0.14, 0.13, 0.24)), Vector3(0, 0.7, 0.3), Color("fdfdf4"))
	P.part(n, P.box(Vector3(0.12, 0.1, 0.08)), Vector3(0, 0.66, 0.44), Color("3a3f4f"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.04, 0.16, 0.26)), Vector3(0, 0.74, 0.16), Color("23233a"), Vector3.ONE, Vector3(0.4, 0, 0), false)
	for sx in [-1, 1]:
		P.part(n, P.sph(0.025), Vector3(sx * 0.07, 0.74, 0.38), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.03, 0.08, 0.03)), Vector3(sx * 0.05, 0.8, 0.24), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.03, 0.18, 0.03)), Vector3(0, 0.38, -0.24), Color("23233a"), Vector3.ONE, Vector3(-0.5, 0, 0), false)
	return n


## RIBBY: a little green frog with big eyes and a tiny purple wizard hat.
static func wiz_frog() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.22), Vector3(0, 0.2, 0), Color("6ab04a"), Vector3(1.1, 0.8, 1.1))
	P.part(n, P.sph(0.14), Vector3(0, 0.15, 0.14), Color("e8f0b0"), Vector3(1.3, 0.9, 0.6), Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.09), Vector3(s * 0.1, 0.36, 0.1), Color("6ab04a"))
		P.part(n, P.sph(0.06), Vector3(s * 0.1, 0.38, 0.16), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(s * 0.1, 0.39, 0.21), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.08), Vector3(s * 0.17, 0.05, 0.12), Color("6ab04a"), Vector3(1.0, 0.5, 1.4))
		P.part(n, P.sph(0.09), Vector3(s * 0.2, 0.08, -0.1), Color("6ab04a"), Vector3(1.0, 0.6, 1.3))
	P.part(n, P.cyl(0.13, 0.13, 0.02, 12), Vector3(0, 0.45, 0.0), Color("5a3aa0"))
	P.part(n, P.cyl(0.01, 0.08, 0.2, 10), Vector3(0, 0.56, -0.01), Color("5a3aa0"))
	P.part(n, P.sph(0.025), Vector3(0.03, 0.55, 0.07), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## PIGGLES: a little pink pig: a round body, floppy ears, a big snout and a curly tail.
static func farm_pig() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.24), Vector3(0, 0.27, -0.02), Color("ff9fc0"), Vector3(1.0, 0.9, 1.2))
	P.part(n, P.sph(0.17), Vector3(0, 0.38, 0.24), Color("ff9fc0"))
	P.part(n, P.cyl(0.08, 0.09, 0.08, 12), Vector3(0, 0.35, 0.41), Color("ff7aa8"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	for s in [-1, 1]:
		P.part(n, P.sph(0.018), Vector3(s * 0.03, 0.35, 0.455), Color("8a3a5a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(s * 0.08, 0.44, 0.38), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.box(Vector3(0.1, 0.03, 0.12)), Vector3(s * 0.11, 0.53, 0.22), Color("ff7aa8"), Vector3.ONE, Vector3(0.6, 0, s * 0.5))
		P.part(n, P.cyl(0.045, 0.045, 0.14, 8), Vector3(s * 0.1, 0.07, 0.12), Color("ff9fc0"))
		P.part(n, P.cyl(0.045, 0.045, 0.14, 8), Vector3(s * 0.1, 0.07, -0.18), Color("ff9fc0"))
	for k in 3:
		P.part(n, P.sph(0.03), Vector3(0.03 * sin(k * 2.0), 0.32 + k * 0.03, -0.3 - k * 0.02), Color("ff7aa8"), Vector3.ONE, Vector3.ZERO, false)
	return n


## BOLTS: a tiny junk robot dog: a tin-can body, a box head, a bolt nose and a spring tail.
static func junk_dog() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.cyl(0.15, 0.15, 0.4, 10), Vector3(0, 0.25, -0.03), Color("c8733a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(n, P.box(Vector3(0.26, 0.22, 0.24)), Vector3(0, 0.42, 0.2), Color("8a90a0"))
	for s in [-1, 1]:
		P.part(n, P.cyl(0.035, 0.035, 0.04, 8), Vector3(s * 0.07, 0.46, 0.33), Color("ffe36a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false, 1.0)
		P.part(n, P.box(Vector3(0.05, 0.12, 0.08)), Vector3(s * 0.15, 0.56, 0.18), Color("6a7080"), Vector3.ONE, Vector3(0, 0, s * 0.4))
		P.part(n, P.cyl(0.035, 0.035, 0.12, 6), Vector3(s * 0.08, 0.06, 0.1), Color("6a7080"))
		P.part(n, P.cyl(0.035, 0.035, 0.12, 6), Vector3(s * 0.08, 0.06, -0.16), Color("6a7080"))
	P.part(n, P.sph(0.035), Vector3(0, 0.4, 0.33), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		P.part(n, P.cyl(0.04, 0.04, 0.025, 8), Vector3(0, 0.34 + k * 0.05, -0.27 - k * 0.02), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	return n


## PUFF: a little white cloud with a sleepy smile and rosy cheeks, puffing out a breeze.
static func cloud_pet() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	for k in 5:
		var a := k * TAU / 5.0
		P.part(n, P.sph(0.17), Vector3(cos(a) * 0.17, 0.32 + 0.05 * (k % 2), sin(a) * 0.12), Color("f4fbff"))
	P.part(n, P.sph(0.22), Vector3(0, 0.42, 0), Color("fdfdff"))
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.08, 0.44, 0.2), Color("1e2a44"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(s * 0.15, 0.38, 0.18), Color("ffb0c8"), Vector3(1, 0.7, 0.5), Vector3.ZERO, false)
	P.part(n, P.sph(0.035), Vector3(0, 0.36, 0.22), Color("5a8ad8"), Vector3(1.3, 1, 0.5), Vector3.ZERO, false)
	for k in 3:
		P.part(n, P.box(Vector3(0.12, 0.02, 0.02)), Vector3(0.0, 0.34 + (k - 1) * 0.05, 0.3 + k * 0.03), Color("cfe8ff"), Vector3.ONE, Vector3.ZERO, false)
	return n


## MOCHI: a tiny ninja cat: a dark blue kitten with a red headband, white paws and a curly tail.
static func ninja_cat() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.2), Vector3(0, 0.26, -0.05), Color("3a3f5a"), Vector3(1, 0.9, 1.3))
	P.part(n, P.sph(0.19), Vector3(0, 0.52, 0.14), Color("3a3f5a"))
	for s in [-1, 1]:
		P.part(n, P.cyl(0.0, 0.07, 0.14, 4), Vector3(s * 0.11, 0.72, 0.12), Color("3a3f5a"))
		P.part(n, P.sph(0.035), Vector3(s * 0.075, 0.54, 0.3), Color("ffe36a"), Vector3(1, 1.2, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.065), Vector3(s * 0.1, 0.06, 0.1), Color("fdfdf4"), Vector3(1, 0.7, 1.3))
		P.part(n, P.sph(0.065), Vector3(s * 0.1, 0.06, -0.2), Color("fdfdf4"), Vector3(1, 0.7, 1.3))
	P.part(n, P.cyl(0.195, 0.195, 0.06, 12), Vector3(0, 0.61, 0.14), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.05, 0.04, 0.2)), Vector3(0.04, 0.61, -0.12), Color("e8413b"), Vector3.ONE, Vector3(0.4, 0.3, 0), false)
	P.part(n, P.sph(0.03), Vector3(0, 0.49, 0.33), Color("ff9fd0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.cyl(0.035, 0.045, 0.3, 6), Vector3(0, 0.42, -0.32), Color("3a3f5a"), Vector3.ONE, Vector3(-0.6, 0, 0))
	P.part(n, P.sph(0.05), Vector3(0, 0.56, -0.4), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	return n


## POPSY: a tiny jack-in-the-box: a green box on feet, a spring, a smiling head in a red pointed hat.
static func jack() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.4, 0.3, 0.4)), Vector3(0, 0.23, 0), Color("3fbf5f"))
	P.part(n, P.box(Vector3(0.41, 0.06, 0.41)), Vector3(0, 0.23, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 2:
		P.part(n, P.cyl(0.07, 0.07, 0.04, 8), Vector3(0, 0.41 + k * 0.06, 0), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.17), Vector3(0, 0.64, 0), Color("ffe9c8"))
	P.part(n, P.cyl(0.0, 0.13, 0.24, 8), Vector3(0, 0.88, 0), Color("e8413b"))
	P.part(n, P.sph(0.04), Vector3(0, 1.01, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.04), Vector3(0, 0.62, 0.17), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.07, 0.68, 0.15), Color("1e2a44"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.08), Vector3(s * 0.12, 0.05, 0.05), Color("e8413b"), Vector3(1, 0.6, 1.4))
	return n


## QUACKERS: a little rubber duck with a shower cap.
static func bath_duck() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.24), Vector3(0, 0.24, -0.02), Color("ffd23a"), Vector3(0.9, 0.8, 1.2))
	P.part(n, P.sph(0.09), Vector3(0, 0.34, -0.3), Color("ffd23a"), Vector3(0.8, 0.8, 1.2), Vector3.ZERO, false)
	P.part(n, P.sph(0.17), Vector3(0, 0.52, 0.14), Color("ffd23a"))
	P.part(n, P.box(Vector3(0.13, 0.045, 0.13)), Vector3(0, 0.5, 0.32), Color("ff7a2e"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.08, 0.57, 0.28), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.1), Vector3(s * 0.2, 0.25, -0.02), Color("f2b82a"), Vector3(0.4, 0.8, 1.4), Vector3.ZERO, false)
	P.part(n, P.sph(0.18), Vector3(0, 0.62, 0.1), Color("ff9fd0"), Vector3(1.05, 0.6, 1.05), Vector3.ZERO, false)   # the shower cap
	P.part(n, P.cyl(0.19, 0.19, 0.03, 12), Vector3(0, 0.6, 0.1), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
	return n


## BOUNCY: a little red playground ball with a white stripe, a happy face and yellow sneakers.
static func ball() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.27), Vector3(0, 0.36, 0), Color("ff5a4a"))
	P.part(n, P.cyl(0.273, 0.273, 0.07, 14), Vector3(0, 0.36, 0), Color("fdfdf4"), Vector3.ONE, Vector3(0, 0, 0.5), false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.045), Vector3(s * 0.1, 0.43, 0.25), Color("1e2a44"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(s * 0.17, 0.33, 0.23), Color("ffb0c8"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(s * 0.13, 0.06, 0.06), Color("ffd23a"), Vector3(1, 0.6, 1.4))
	P.part(n, P.sph(0.035), Vector3(0, 0.32, 0.265), Color("1e2a44"), Vector3(1.6, 0.6, 0.5), Vector3.ZERO, false)
	return n


## DOTTY: a little white die with a face on the front, dots on top and red feet.
static func die() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.box(Vector3(0.46, 0.46, 0.46)), Vector3(0, 0.34, 0), Color("fdfdf4"))
	for s in [-1, 1]:
		P.part(n, P.sph(0.045), Vector3(s * 0.1, 0.4, 0.235), Color("1e2a44"), Vector3(1, 1.3, 0.5), Vector3.ZERO, false)
		P.part(n, P.sph(0.04), Vector3(s * 0.16, 0.3, 0.235), Color("ff9fc0"), Vector3(1, 0.7, 0.4), Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(s * 0.13, 0.06, 0.06), Color("e8413b"), Vector3(1, 0.6, 1.4))
		P.part(n, P.cyl(0.045, 0.045, 0.02, 8), Vector3(0.235, 0.34 + s * 0.1, s * 0.1), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
		P.part(n, P.cyl(0.045, 0.045, 0.02, 8), Vector3(-0.235, 0.34, s * 0.12), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(n, P.sph(0.03), Vector3(0, 0.29, 0.235), Color("1e2a44"), Vector3(1.6, 0.6, 0.5), Vector3.ZERO, false)
	for d: Vector2 in [Vector2(-0.12, -0.12), Vector2(0.12, 0.12), Vector2(0, 0), Vector2(-0.12, 0.12), Vector2(0.12, -0.12)]:
		P.part(n, P.cyl(0.045, 0.045, 0.02, 8), Vector3(d.x, 0.575, d.y), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## WADDLES: a little penguin in a red hockey helmet, with a tiny stick.
static func penguin() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	P.part(n, P.sph(0.24), Vector3(0, 0.3, 0), Color("2a3350"), Vector3(1.0, 1.25, 0.95))
	P.part(n, P.sph(0.19), Vector3(0, 0.27, 0.1), Color("fdfdff"), Vector3(0.9, 1.25, 0.7), Vector3.ZERO, false)
	P.part(n, P.sph(0.18), Vector3(0, 0.66, 0), Color("2a3350"))
	P.part(n, P.sph(0.14), Vector3(0, 0.63, 0.08), Color("fdfdff"), Vector3(1.0, 0.9, 0.7), Vector3.ZERO, false)
	P.part(n, P.cyl(0.0, 0.05, 0.12, 6), Vector3(0, 0.62, 0.22), Color("ff9f2e"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.part(n, P.sph(0.19), Vector3(0, 0.72, -0.02), Color("e8413b"), Vector3(1.02, 0.7, 1.02))   # his helmet
	P.part(n, P.box(Vector3(0.05, 0.1, 0.3)), Vector3(0, 0.84, -0.02), Color("fdfdff"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1, 1]:
		P.part(n, P.sph(0.03), Vector3(s * 0.07, 0.66, 0.17), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(s * 0.25, 0.34, 0), Color("2a3350"), Vector3(0.4, 1.7, 0.9), Vector3(0, 0, s * 0.35), false)
		P.part(n, P.sph(0.08), Vector3(s * 0.1, 0.04, 0.08), Color("ff9f2e"), Vector3(1.1, 0.5, 1.6))
	P.part(n, P.box(Vector3(0.03, 0.5, 0.03)), Vector3(0.3, 0.26, 0.1), Color("c4925a"), Vector3.ONE, Vector3(0.5, 0, 0))   # his stick
	P.part(n, P.box(Vector3(0.14, 0.04, 0.04)), Vector3(0.24, 0.04, 0.22), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	return n


## TROT: a little cream pony with a red saddle blanket and a brown mane.
static func pony() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var C := Color("f0d9a8")
	var M := Color("8a5a35")
	P.part(n, P.sph(0.24), Vector3(0, 0.42, -0.04), C, Vector3(0.85, 0.8, 1.3))
	for s in [-1, 1]:
		for z in [-0.2, 0.16]:
			P.part(n, P.cyl(0.05, 0.045, 0.3, 6), Vector3(s * 0.11, 0.15, z), C)
			P.part(n, P.cyl(0.05, 0.05, 0.05, 6), Vector3(s * 0.11, 0.025, z), M, Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.03), Vector3(s * 0.08, 0.74, 0.36), Color("1e2a44"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.cyl(0.0, 0.04, 0.1, 4), Vector3(s * 0.07, 0.88, 0.24), C)
	P.part(n, P.cyl(0.09, 0.11, 0.3, 8), Vector3(0, 0.6, 0.2), C, Vector3.ONE, Vector3(0.5, 0, 0))
	P.part(n, P.sph(0.14), Vector3(0, 0.74, 0.3), C, Vector3(0.85, 0.85, 1.25))
	P.part(n, P.sph(0.08), Vector3(0, 0.7, 0.44), Color("ffe9d0"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.05, 0.3, 0.2)), Vector3(0, 0.72, 0.13), M, Vector3.ONE, Vector3(0.5, 0, 0), false)
	P.part(n, P.cyl(0.03, 0.01, 0.3, 5), Vector3(0, 0.4, -0.38), M, Vector3.ONE, Vector3(-0.9, 0, 0))
	P.part(n, P.box(Vector3(0.42, 0.04, 0.26)), Vector3(0, 0.6, -0.06), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.box(Vector3(0.43, 0.02, 0.06)), Vector3(0, 0.615, -0.06), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	return n


static func ghost() -> Node3D:
	var P := Toys
	var n := Node3D.new()
	var W := Color("f4f2ff")
	P.part(n, P.sph(0.32), Vector3(0, 0.45, 0), W, Vector3(1, 1.1, 1))
	P.part(n, P.cyl(0.3, 0.22, 0.3, 10), Vector3(0, 0.2, 0), W)
	for s in [-1, 1]:
		P.part(n, P.sph(0.06), Vector3(s * 0.12, 0.52, 0.28), Color("1e2a44"), Vector3(1, 1.4, 0.6), Vector3.ZERO, false)
		P.part(n, P.sph(0.09), Vector3(s * 0.32, 0.36, 0.08), W)
	P.part(n, P.sph(0.05), Vector3(0, 0.38, 0.3), Color("ff8fc0"), Vector3(1.3, 0.8, 0.6), Vector3.ZERO, false)
	return n


func setup(g, lv: Level, k := "pip", at_slot := 0) -> void:
	game = g
	level = lv
	kind = k
	slot = at_slot
	rng.randomize()
	dig_t = float(KINDS[kind].every)
	match kind:
		"polly":
			body = parrot()
		"wisp":
			body = ghost()
		"bolt":
			body = robot()
		"buzzy":
			body = bee()
		"tock":
			body = cuckoo()
		"fizz":
			body = sparkler()
		"splish":
			body = duck()
		"chuff":
			body = engine()
		"trot":
			body = pony()
		"ding":
			body = pinball()
		"waddles":
			body = penguin()
		"dotty":
			body = die()
		"bouncy":
			body = ball()
		"quackers":
			body = bath_duck()
		"popsy":
			body = jack()
		"mochi":
			body = ninja_cat()
		"puff":
			body = cloud_pet()
		"bolts":
			body = junk_dog()
		"piggles":
			body = farm_pig()
		"ribby":
			body = wiz_frog()
		"ziggy":
			body = baby_zebra()
		"snippy":
			body = little_crab()
		"snoozy":
			body = sleepy_owl()
		"sprinkles":
			body = party_pup()
		"button":
			body = little_mushroom()
		"sundae":
			body = baby_seal()
		"doodle":
			body = rainbow_chameleon()
		"zip":
			body = baby_alien()
		"pepper":
			body = pizza_mouse()
		"scarab":
			body = scarab_beetle()
		"ember":
			body = baby_dragon()
		"capey":
			body = cape_pup()
		"bleep":
			body = hover_bot()
		"ollie":
			body = skate_turtle()
		"turbo":
			body = toy_car()
		"squish":
			body = slime_pal()
		"rollo":
			body = reel_pal()
		"freckles":
			body = dal_pup()
		"dozer":
			body = mini_dozer()
		"hazel":
			body = squirrel_pal()
		"muffin":
			body = cupcake_pal()
		"starla":
			body = pony_pal()
		"waggy":
			body = waggy_pup()
		"sniffy":
			body = police_pup()
		"shelby":
			body = race_turtle()
		"cubby":
			body = bear_cub()
		"blinky":
			body = baby_reindeer()
		"hootie":
			body = book_owl()
		"binky":
			body = magic_bunny()
		"swirly":
			body = candy_lamb()
		"ottie":
			body = sea_otter()
		"cosmo":
			body = space_cat()
		"byte":
			body = pixel_pup()
		"mallow":
			body = marsh_bear()
		"flutterby":
			body = rainbow_fly()
		"glimmer":
			body = firefly_bug()
		"mittens":
			body = kitten()
		"piper":
			body = pilot_bird()
		"chewy":
			body = gumdrop_pal()
		"hopsy":
			body = baby_frog()
		"chirpy":
			body = fluffy_chick()
		"nutmeg":
			body = hamster()
		"inchy":
			body = worm_pal()
		"blippy":
			body = bomb_pal()
		"sprout":
			body = pipe_sprout()
		"socky":
			body = sock_pal()
		"drippy":
			body = raindrop_pal()
		"dimples":
			body = golfball_pal()
		"flakey":
			body = snowflake_pal()
		"speckle":
			body = ladybug_pal()
		"pino":
			body = pineapple_pal()
		"pickles":
			body = pickle_pal()
		"meaty":
			body = meatball_pal()
		"flushy":
			body = toilet_pal()
		"clawdy":
			body = hermitcrab_pal()
		"nacho":
			body = nacho_pal()
		"kernel":
			body = kernel_pal()
		"boingy":
			body = bouncyball_pal()
		_:
			body = Toys.baby_dino()
	add_child(body)
	tag = Label3D.new()
	tag.text = KINDS[kind].name
	tag.font_size = 40
	tag.outline_size = 12
	tag.pixel_size = 0.007
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.modulate = Color(KINDS[kind].color)
	tag.outline_modulate = Color(0.1, 0.08, 0.2)
	tag.position.y = 1.3
	add_child(tag)
	_beside(g.leader().position)


func _beside(p: Vector3) -> void:
	var offs := [Vector3(-1.5, 0, 1.0), Vector3(1.5, 0, 1.0), Vector3(0, 0, 2.0), Vector3(0, 0, -2.0), Vector3.ZERO]
	for i in offs.size():
		var off: Vector3 = offs[(i + slot) % offs.size()] if i < offs.size() - 1 else Vector3.ZERO
		var q := p + off
		var g := level.ground_below(q.x, q.z, p.y + 2.0)
		if g > -50 and absf(g - p.y) < 3.0:
			pos = Vector3(q.x, g, q.z)
			position = pos
			return
	pos = p
	position = pos


func step(dt: float) -> void:
	t += dt
	pet_cool = maxf(0, pet_cool - dt)
	var l = game.leader()
	var to: Vector3 = l.position - pos
	var flat := Vector3(to.x, 0, to.z)
	var d := flat.length()
	moving = false
	if d > FAR or absf(to.y) > 9.0:
		if l.on_floor:
			_beside(l.position)
	elif d > FOLLOW + slot * 1.3:
		var stp := flat.normalized() * minf(SPEED, d * 2.2) * dt
		var q := pos + stp
		var g := level.ground_below(q.x, q.z, pos.y + 1.6)
		if g > -50 and g - pos.y < 1.3 and level.get_cell(floori(q.x), floori(g - 0.5), floori(q.z)) != Level.LAVA:
			pos = Vector3(q.x, move_toward(pos.y, g, 14.0 * dt) if g < pos.y else g, q.z)
			moving = true
	if d > 0.3:
		rotation.y = lerp_angle(rotation.y, atan2(flat.x, flat.z), minf(1.0, dt * 8.0))
	position = pos
	var fly := float(KINDS[kind].fly)
	if fly > 0:   # POLLY and WISP hover and bob
		body.position.y = fly + sin(t * 3.0 + slot) * 0.15
		body.rotation.x = -0.2 if moving else 0.0
		var flap: bool = kind in ["polly", "buzzy", "tock", "fizz"]
		body.rotation.z = sin(t * (14.0 if flap else 2.0)) * (0.12 if flap else 0.08)
	else:
		body.position.y = absf(sin(t * 11.0)) * 0.22 if moving else 0.0
		body.rotation.x = -0.12 if moving else sin(t * 2.0) * 0.05
	tag.position.y = 1.3 + fly
	# come close: a heart
	if d < PET and absf(to.y) < 1.5 and pet_cool <= 0 and game.home.mode == "":
		pet_cool = PET_EVERY
		pets += 1
		game.fx.text(pos + Vector3(0, 1.6 + fly, 0), "%s loves you!" % KINDS[kind].name, Color("ff6fa8"), 48, 1.0)
		game.sfx("heart", -10)
	# now and then it finds something for you
	if not moving and d < 8.0 + slot * 1.3:
		dig_t -= dt
		if dig_t <= 0:
			var info: Dictionary = KINDS[kind]
			dig_t = float(info.every) * Workshop.pet_wait(game)
			if info.has("gem"):
				var gem: String = GEMS[rng.randi_range(0, GEMS.size() - 1)]
				game.ores[gem] = int(game.ores.get(gem, 0)) + 1 + Workshop.pet_more(game)
				gems_found += 1
			elif info.has("sapphire"):
				game.ores["sapphire"] = int(game.ores.get("sapphire", 0)) + 1 + Workshop.pet_more(game)
				gems_found += 1
			elif info.has("ore"):
				var ore: String = ORES[rng.randi_range(0, ORES.size() - 1)]
				game.ores[ore] = int(game.ores.get(ore, 0)) + 2 + Workshop.pet_more(game)
				ores_found += 1
			else:
				coins_dug += int(info.coins) + Workshop.pet_more(game)
				game.coins += int(info.coins) + Workshop.pet_more(game)
			game.fx.burst(pos + Vector3(0, 0.2 + fly, 0), Color("96663f") if fly == 0.0 else Color(info.color), 10, 3, 4)
			game.fx.text(pos + Vector3(0, 1.6 + fly, 0), info.found, Color("ffd23a"), 44, 1.2)
			game.sfx("coin", -4)
