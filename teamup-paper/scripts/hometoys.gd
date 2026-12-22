class_name HomeToys
extends Node
## Decorations that DO something when you walk up to them at home:
##
##   FIRECRACKER BOX  3, 2, 1... BANG! and real fireworks (it never hurts, and it's still there after)
##   BIG ROCKET       WHOOSH! a firework goes up
##   GOLDEN BELL      DONG!        BIG DRUM       BOOM!
##   ALARM CLOCK      RIIING!      CUCKOO CLOCK   CUCKOO!
##   STOP CLOCK       TICK TOCK!   TOY ROBOT      BEEP BOOP!
##   BUZZY BEE        BZZZ!        LITTLE GEYSER  SPLASH!
##   BEACH BALL       BOING!       TOY TRAIN      TOOT TOOT!
##   RAILWAY SIGNAL   DING DING!   TRAIN LEVER    CLUNK!
##
## Each one wobbles and says its sound. It's ready again once you've stepped away from it.

const TOYS := {
	"cracker_box": {"say": "BANG!", "color": "ffd23a", "sfx": "slam", "fuse": 1.5, "rockets": 3},
	"toy_firework": {"say": "WHOOSH!", "color": "9fd0ff", "sfx": "jump2", "rockets": 1},
	"gold_bell": {"say": "DONG!", "color": "ffd23a", "sfx": "item"},
	"big_drum": {"say": "BOOM!", "color": "ff8a6a", "sfx": "stomp"},
	"alarm_clock": {"say": "RIIING!", "color": "ff6a5a", "sfx": "alert"},
	"cuckoo_clock": {"say": "CUCKOO!", "color": "7fd4ff", "sfx": "swap"},
	"toy_stopwatch": {"say": "TICK TOCK!", "color": "9fe8ff", "sfx": "mine"},
	"toy_robot": {"say": "BEEP BOOP!", "color": "7fd4ff", "sfx": "zap"},
	"toy_bee": {"say": "BZZZ!", "color": "ffd23e", "sfx": "coin"},
	"toy_geyser": {"say": "SPLASH!", "color": "7fd4ff", "sfx": "swap"},
	"beach_ball": {"say": "BOING!", "color": "ffd23a", "sfx": "jump2"},
	"toy_train": {"say": "TOOT TOOT!", "color": "ffd23a", "sfx": "alert"},
	"rail_signal": {"say": "DING DING!", "color": "ff6a5a", "sfx": "item"},
	"rail_lever": {"say": "CLUNK!", "color": "c4cede", "sfx": "mine"},
	"toy_catapult": {"say": "TWANG!", "color": "ffd23a", "sfx": "swap"},
	"knight_armor": {"say": "CLANK!", "color": "c4cede", "sfx": "mine"},
	"toy_bumper": {"say": "BOING!", "color": "ff5aa8", "sfx": "jump2"},
	"ball_plunger": {"say": "SPROING!", "color": "c4cede", "sfx": "swap"},
	"score_sign": {"say": "DING DING!", "color": "ffd23a", "sfx": "coin"},
	"toy_puck": {"say": "CLACK!", "color": "eaf6ff", "sfx": "bonk"},
	"big_die": {"say": "ROLL!", "color": "fdfdf4", "sfx": "swap"},
	"toy_seesaw": {"say": "BOING!", "color": "ffc21e", "sfx": "jump2"},
	"rubber_duck": {"say": "QUACK!", "color": "ffd23a", "sfx": "swap"},
	"toy_punchbox": {"say": "POW!", "color": "e8413b", "sfx": "bonk"},
	"jack_box": {"say": "SPROING!", "color": "3fbf5f", "sfx": "jump2"},
	"ball_pit": {"say": "PLOP PLOP!", "color": "5ec8ff", "sfx": "swap"},
	"mini_gong": {"say": "BONG!", "color": "ffc21e", "sfx": "slam"},
	"ninja_dummy": {"say": "HI-YA!", "color": "e8413b", "sfx": "bonk"},
	"desk_fan": {"say": "WHOOSH!", "color": "9fe0ff", "sfx": "swap"},
	"toy_windmill": {"say": "CREAK CREAK!", "color": "fdfdf4", "sfx": "swap"},
	"junk_magnet": {"say": "ZZZZT!", "color": "9fe0ff", "sfx": "zap"},
	"junk_robot": {"say": "BEEP BOOP CLANK!", "color": "c8733a", "sfx": "bonk"},
	"toy_tractor": {"say": "PUTT PUTT PUTT!", "color": "e8413b", "sfx": "bonk"},
	"chicken_coop": {"say": "BAWK BAWK!", "color": "fdfdf4", "sfx": "item"},
	"toy_cauldron": {"say": "BLUB BLUB BLUB!", "color": "5ef08a", "sfx": "item"},
	"frog_statue": {"say": "RIBBIT!", "color": "6ab04a", "sfx": "jump"},
	"toy_elephant": {"say": "TOOT TOOOOT!", "color": "9aa3b5", "sfx": "item"},
	"toy_octopus": {"say": "BLUB BLUB!", "color": "e86a9a", "sfx": "jump"},
	"teddy_bear": {"say": "BIG HUG!", "color": "b07a4a", "sfx": "item"},
	"birthday_cake": {"say": "HAPPY BIRTHDAY!", "color": "ff9fc0", "sfx": "coin"},
	"mushroom_house": {"say": "TINY FAIRIES SAY HI!", "color": "e8413b", "sfx": "item"},
	"ice_cream_truck": {"say": "DING DING! ICE CREAM!", "color": "ff9fc0", "sfx": "coin"},
	"artist_easel": {"say": "WHAT A PICTURE!", "color": "8ad0ff", "sfx": "item"},
	"twisty_sculpture": {"say": "OOOH, ART!", "color": "b48cff", "sfx": "jump2"},
	"flying_saucer": {"say": "BEEP BOOP!", "color": "7dff8a", "sfx": "zap"},
	"alien_statue": {"say": "HELLO, EARTHLING!", "color": "7dff8a", "sfx": "item"},
	"pizza_oven": {"say": "PIZZA'S READY!", "color": "ff8a2a", "sfx": "coin"},
	"spinning_pizza": {"say": "MAMMA MIA!", "color": "ffd23a", "sfx": "jump2"},
	"mummy_case": {"say": "MUMMY SAYS HI!", "color": "ffd23a", "sfx": "swap"},
	"camel_toy": {"say": "HUMPH HUMPH!", "color": "d8a868", "sfx": "jump2"},
	"dragon_statue": {"say": "ROAAAR!", "color": "4ac070", "sfx": "break"},
	"fire_bowl": {"say": "NICE AND WARM!", "color": "ff8a2a", "sfx": "item"},
	"hero_statue": {"say": "TO THE RESCUE!", "color": "3a6ae8", "sfx": "zap"},
	"phone_booth": {"say": "RING RING! HERO HOTLINE!", "color": "e8413b", "sfx": "item"},
	"robot_buddy": {"say": "BEEP BOOP! HELLO FRIEND!", "color": "8a90a8", "sfx": "swap"},
	"plasma_ball": {"say": "BZZZT! SPARKLY!", "color": "a83aa8", "sfx": "zap"},
	"skate_ramp": {"say": "WHEEE! KICKFLIP!", "color": "5ef08a", "sfx": "jump2"},
	"big_speaker": {"say": "BOOM BOOM! DANCE TIME!", "color": "ff5ab4", "sfx": "slam"},
	"monster_truck": {"say": "VROOM VROOM!", "color": "3a6ae8", "sfx": "stomp"},
	"traffic_light": {"say": "GREEN MEANS GO!", "color": "5ef08a", "sfx": "alert"},
	"slime_blob": {"say": "BLORP! HI FRIEND!", "color": "7ef04a", "sfx": "jump2"},
	"goo_fountain": {"say": "SPLOOSH!", "color": "7ef04a", "sfx": "slam"},
	"stage_light": {"say": "LIGHTS! CAMERA! ACTION!", "color": "fff4a8", "sfx": "zap"},
	"clapperboard": {"say": "TAKE ONE! ACTION!", "color": "fdfdf4", "sfx": "bonk"},
	"fire_truck": {"say": "WEE-OO WEE-OO!", "color": "e8413b", "sfx": "alert"},
	"fire_bell": {"say": "DING DING DING!", "color": "ffb02e", "sfx": "coin"},
	"toy_digger": {"say": "BEEP BEEP! DIG DIG DIG!", "color": "ffd23a", "sfx": "break"},
	"toy_treehouse": {"say": "TREEHOUSE CLUB! NO KRAGS ALLOWED!", "color": "5ec04a", "sfx": "coin"},
	"stand_mixer": {"say": "WHIRRRR! MIX MIX MIX!", "color": "ff8ac0", "sfx": "jump"},
	"rocking_unicorn": {"say": "NEIGH! GIDDY UP, UNICORN!", "color": "ff8ad8", "sfx": "jump2"},
	"toy_doghouse": {"say": "WOOF WOOF! COME ON IN!", "color": "e8413b", "sfx": "coin"},
	"toy_police_car": {"say": "WEE-OO WEE-OO! POLICE CAR!", "color": "3a8ae8", "sfx": "jump"},
	"toy_gokart": {"say": "VROOM VROOM! FIRST PLACE!", "color": "e8413b", "sfx": "jump"},
	"toy_canoe": {"say": "ROW, ROW, ROW YOUR BOAT!", "color": "c0603a", "sfx": "jump2"},
	"toy_sleigh": {"say": "JINGLE ALL THE WAY! WHEEE!", "color": "e8413b", "sfx": "jump"},
	"toy_bookworm": {"say": "HELLO! LET'S READ A STORY!", "color": "5ec04a", "sfx": "jump2"},
	"abc_blocks": {"say": "A, B, C! EASY AS 1, 2, 3!", "color": "3a8ae8", "sfx": "coin"},
	"hat_bunny": {"say": "TA-DA! I'M A MAGIC BUNNY!", "color": "a85ae8", "sfx": "jump2"},
	"trick_box": {"say": "ABRACADABRA!", "color": "ffd23a", "sfx": "coin"},
	"toy_carousel": {"say": "ROUND AND ROUND WE GO!", "color": "ff8ac0", "sfx": "jump2"},
	"toy_coaster": {"say": "WHOOSH! HANDS UP!", "color": "e8413b", "sfx": "jump"},
	"sonar_screen": {"say": "PING... PING... I FOUND YOU!", "color": "5ef08a", "sfx": "alert"},
	"diving_helmet": {"say": "BLUB BLUB BLUB!", "color": "3ab8e8", "sfx": "jump2"},
	"space_radio": {"say": "BEEP BOOP! HELLO, EARTH!", "color": "5ef08a", "sfx": "alert"},
	"toy_astronaut": {"say": "ONE SMALL HOP FOR ROCCO!", "color": "ffc83a", "sfx": "jump"},
	"arcade_cabinet": {"say": "PRESS START! GAME ON!", "color": "3a8ae8", "sfx": "item"},
	"pixel_heart": {"say": "EXTRA LIFE!", "color": "e8314b", "sfx": "coin"},
	"choco_bunny": {"say": "MUNCH MUNCH! YUM!", "color": "a86a3a", "sfx": "coin"},
	"toy_conveyor": {"say": "CLUNK CLUNK! MORE CHOCOLATE!", "color": "e8413b", "sfx": "item"},
	"sun_catcher": {"say": "SPARKLE SPARKLE! RAINBOWS!", "color": "8ad8ff", "sfx": "item"},
	"pot_of_gold": {"say": "CLINK CLINK! LUCKY ME!", "color": "ffd23a", "sfx": "coin"},
	"star_projector": {"say": "TWINKLE TWINKLE, LITTLE STAR!", "color": "ffe88a", "sfx": "item"},
	"hoot_owl": {"say": "HOO HOO! NIGHT NIGHT!", "color": "a86a3a", "sfx": "jump2"},
	"cat_tower": {"say": "MEOW MEOW! PURR!", "color": "f48ab8", "sfx": "jump"},
	"squeaky_mouse": {"say": "SQUEAK SQUEAK!", "color": "b8bcc8", "sfx": "item"},
	"toy_jet": {"say": "NEEEOW! ZOOM!", "color": "3a6ae8", "sfx": "jump2"},
	"tower_radio": {"say": "READY FOR TAKE OFF!", "color": "5ec04a", "sfx": "item"},
	"bubble_blower": {"say": "BLOW... POP!", "color": "ff6ab4", "sfx": "item"},
	"gum_dispenser": {"say": "CLICK CLACK! A GUMBALL!", "color": "3a6ae8", "sfx": "jump"},
	"frog_fountain": {"say": "RIBBIT! SPLASH!", "color": "5ec04a", "sfx": "jump"},
	"ringding_toy": {"say": "RING DING DING DING!", "color": "4a8ad8", "sfx": "item"},
	"pancake_tower": {"say": "FLIP FLIP! YUM!", "color": "e8b060", "sfx": "jump"},
	"egg_timer": {"say": "DING! BREAKFAST TIME!", "color": "ffd23a", "sfx": "item"},
	"toy_till": {"say": "BEEP BEEP! CHA-CHING!", "color": "ff8ac8", "sfx": "item"},
	"toy_cart": {"say": "SQUEAK SQUEAK! SHOPPING!", "color": "e8413b", "sfx": "jump"},
	"school_bus_toy": {"say": "BEEP BEEP! ALL ABOARD!", "color": "ffc81a", "sfx": "jump2"},
	"abc_toy": {"say": "A B C! 1 2 3!", "color": "3a6ae8", "sfx": "item"},
	"bomb_plush": {"say": "TICK TOCK... HUG! It's just a plushie!", "color": "3a6ae8", "sfx": "jump2"},
	"factory_whistle": {"say": "TOOT TOOOOT! Back to work!", "color": "e8b84a", "sfx": "item"},
	"toy_warp_pipe": {"say": "BLOOP BLOOP! Too tiny to warp in!", "color": "3ab84a", "sfx": "swap"},
	"coin_block_lamp": {"say": "DING! A shiny coin pops up!", "color": "ffd23a", "sfx": "coin"},
	"toy_washer": {"say": "SPLOOSH SPLOOSH! BEEP BEEP: ALL CLEAN!", "color": "2f9be8", "sfx": "swap"},
	"sock_puppet_show": {"say": "HELLO! Have you seen my other sock?", "color": "ff5a6e", "sfx": "jump2"},
	"squelchy_boots": {"say": "SQUELCH SQUELCH! SPLASH!", "color": "ffd23a", "sfx": "stomp"},
	"toy_raincloud": {"say": "PITTER-PAT, PITTER-PAT! Hello, sunshine!", "color": "3a8ae8", "sfx": "swap"},
	"golf_windmill": {"say": "WHIRR WHIRR! Putt it through the windmill!", "color": "e8413b", "sfx": "swap"},
	"golf_cart_toy": {"say": "BEEP BEEP! All aboard the golf cart!", "color": "3fb84a", "sfx": "jump2"},
	"wheee_sled": {"say": "WHEEE! Down the snowy hill we go!", "color": "e8413b", "sfx": "jump2"},
	"igloo_lamp": {"say": "BRRR! Snug and frosty in my igloo!", "color": "8ad0ff", "sfx": "item"},
	"sniffly_daisy": {"say": "AH... AH... ACHOO! Oops, BLESS ME!", "color": "ffd23a", "sfx": "bonk"},
	"splishy_can": {"say": "SPLISH SPLASH! The flowers say THANK YOU!", "color": "3a8ae8", "sfx": "swap"},
	"toy_ukulele": {"say": "STRUM STRUM! Strummy-strum-STRUM!", "color": "ffc23a", "sfx": "item"},
	"smiling_tiki": {"say": "ALOHA! Have a happy sunny day!", "color": "ff8a1e", "sfx": "heart"},
	"diner_jukebox": {"say": "DOO-WOP DOO-WOP! SHOO-BE-DOO-WAH!", "color": "ffb02e", "sfx": "item"},
	"ketchup_bottle": {"say": "SPLURT! Extra ketchup, please!", "color": "e8413b", "sfx": "bonk"},
	"pasta_pot": {"say": "BLUB BLUB BLUB! The noodles are ready!", "color": "ffd86a", "sfx": "jump2"},
	"cheese_grater": {"say": "SCRITCH SCRITCH! More cheese, please!", "color": "ffd23a", "sfx": "mine"},
	"toy_toilet": {"say": "FLUSH! WHOOOOSH! Sparkly clean!", "color": "3a8ae8", "sfx": "swap"},
	"rubber_plunger": {"say": "PLOOP! PLOOP! It's stuck!", "color": "e8413b", "sfx": "bonk"},
	"brass_foghorn": {"say": "BWAAAMP! BWAAAMP! Ships ahoy!", "color": "ffc21e", "sfx": "alert"},
	"ship_bell": {"say": "CLANG CLANG! All aboard!", "color": "ffd23a", "sfx": "item"},
	"shaka_maracas": {"say": "SHAKA-SHAKA! SHAKA-SHAKA! Fiesta time!", "color": "ffb02e", "sfx": "item"},
	"sizzle_sauce": {"say": "SIZZLE! Ooh, that's SPICY!", "color": "e8413b", "sfx": "zap"},
	"giant_popcorn_tub": {"say": "POP! POP! POPPITY-POP!", "color": "ffe27a", "sfx": "jump2"},
	"ticket_machine": {"say": "DING! One ticket for the snack bar, please!", "color": "ffb02e", "sfx": "coin"},
	"mini_bounce_house": {"say": "BOING! BOING! BOING! Wheee!", "color": "ff6aa8", "sfx": "jump"},
	"toy_air_horn": {"say": "PSSHH... HONK HONK!", "color": "ffd23a", "sfx": "alert"},
	"xmas_tree": {"say": "TWINKLE TWINKLE! MERRY CHRISTMAS!", "color": "5ec04a", "sfx": "coin"},
	"owl_post": {"say": "HOO HOO! GOODNIGHT, CAMPERS!", "color": "8a6a4a", "sfx": "coin"},
	"start_lights": {"say": "3... 2... 1... GO!", "color": "5ef08a", "sfx": "coin"},
	"jail_cell": {"say": "CLANK! YOU'RE IN TOY JAIL!", "color": "9aa0ad", "sfx": "coin"},
	"ball_launcher": {"say": "FETCH! GO GET THE BALL!", "color": "d8f04a", "sfx": "jump"},
	"rainbow_slide": {"say": "WHEEE! RAINBOW RIDE!", "color": "c88aff", "sfx": "coin"},
	"cupcake_tower": {"say": "SPRINKLES ON TOP! YUM!", "color": "6ad8ff", "sfx": "coin"},
	"tire_swing": {"say": "WHEEE! SWING HIGHER!", "color": "ffb02e", "sfx": "jump2"},
	"toy_crane": {"say": "LIFT IT UP HIGH!", "color": "ffd23a", "sfx": "jump2"},
	"milkshake": {"say": "SLUUURP!", "color": "ff9fc0", "sfx": "jump2"},
	"garden_gnome": {"say": "HELLO THERE!", "color": "3a7ad0", "sfx": "jump2"},
	"pinata": {"say": "WHACK! CANDY!", "color": "ff5aa8", "sfx": "stomp"},
	"toy_sheep": {"say": "BAAAA!", "color": "fdfdf4", "sfx": "jump"},
	"fish_tank": {"say": "BLOOP!", "color": "6ac8f0", "sfx": "coin"},
	"bongo_drum": {"say": "BONGO BONGO!", "color": "e8a030", "sfx": "stomp"},
	"bath_tub": {"say": "SPLASH!", "color": "9fe0ff", "sfx": "item"},
	"toy_shower": {"say": "SPLISH!", "color": "5ec8ff", "sfx": "item"},
	"spring_horse": {"say": "BOING BOING!", "color": "e8413b", "sfx": "jump2"},
	"merry_go": {"say": "WHEEE!", "color": "ffd23a", "sfx": "swap"},
	"big_domino": {"say": "CLACK!", "color": "fdfdf4", "sfx": "bonk"},
	"chip_stack": {"say": "CHING!", "color": "ffd23a", "sfx": "coin"},
	"cocoa_stand": {"say": "SLURP!", "color": "c08a5a", "sfx": "item"},
	"hockey_goal": {"say": "GOAL!", "color": "ffd23a", "sfx": "coin"},
}
const NEAR := 1.15             # walk this close to set it off
const AWAY := 1.9              # ... and this far away before it works again
const WOBBLE := 0.6

var game
var used := {}                 # Vector3i -> true: set off, waiting for you to step away
var live: Array = []           # {cell, node, t, fuse, info}: wobbling (or burning down) right now
var plays := 0                 # (for the test)
var bangs := 0


func setup(g) -> void:
	game = g


func step(dt: float) -> void:
	var home = game.home
	if home == null or not is_instance_valid(home):
		return
	var l = game.leader()
	var p: Vector3 = l.position
	# ones that are playing
	for a in live.duplicate():
		var n: Node3D = a.node
		if not is_instance_valid(n) or not home.decor.has(a.cell):
			live.erase(a)
			continue
		a.t += dt
		if a.fuse > 0:   # the firecracker box: its fuse burns down first
			a.fuse -= dt
			n.rotation.z = sin(a.t * 40.0) * 0.07
			var num := ceili(a.fuse / 0.5)
			if num != a.count and num >= 1:
				a.count = num
				game.fx.text(n.position + Vector3(0, 1.8, 0), str(num), Color("fff2a0"), 64, 0.5)
				game.sfx("mine", -6)
			if a.fuse <= 0:
				a.t = 0.0
				_go(a)
			continue
		var k: float = 1.0 - a.t / WOBBLE
		if k <= 0:
			n.rotation.z = 0
			n.scale = Vector3.ONE
			live.erase(a)
			continue
		n.rotation.z = sin(a.t * 30.0) * 0.14 * k
		n.scale = Vector3.ONE * (1.0 + 0.12 * k * absf(sin(a.t * 15.0)))
	# stepped away: ready again
	for c: Vector3i in used.keys():
		if Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() > AWAY or not home.decor.has(c):
			used.erase(c)
	if home.mode != "" or game.state != "home":
		return
	# walk up to one
	var base := Vector3i(floori(p.x), floori(p.y + 0.1), floori(p.z))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for dy in range(-1, 2):
				var c := base + Vector3i(dx, dy, dz)
				if used.has(c) or not home.decor.has(c):
					continue
				var d: Dictionary = home.decor[c]
				if not TOYS.has(d.id) or Vector2(c.x + 0.5 - p.x, c.z + 0.5 - p.z).length() > NEAR:
					continue
				play(c)


## Set one off (the decoration in this cell).
func play(c: Vector3i) -> void:
	var d: Dictionary = game.home.decor.get(c, {})
	if d.is_empty() or not TOYS.has(d.id):
		return
	used[c] = true
	plays += 1
	var pay: int = Workshop.toy_coins(game)
	if pay > 0:   # TOY BOX
		game.coins += pay
		game.fx.text(Vector3(c.x + 0.5, c.y + 2.4, c.z + 0.5), "+%d" % pay, Color("ffd23a"), 44, 0.9)
	var info: Dictionary = TOYS[d.id]
	var a := {"cell": c, "node": d.node, "t": 0.0, "fuse": float(info.get("fuse", 0.0)), "info": info, "count": 0}
	live.append(a)
	if a.fuse <= 0:
		_go(a)
	else:
		game.sfx("alert", -8)


func _go(a: Dictionary) -> void:
	var info: Dictionary = a.info
	var at: Vector3 = Vector3(a.cell) + Vector3(0.5, 0, 0.5)
	game.sfx(info.sfx, -4)
	game.fx.text(at + Vector3(0, 2.0, 0), info.say, Color(info.color), 60, 0.9)
	game.fx.burst(at + Vector3(0, 0.8, 0), Color(info.color), 10, 4, 6)
	var rockets := int(info.get("rockets", 0))
	if rockets > 0:
		bangs += 1
		if game.fireworks and is_instance_valid(game.fireworks) and game.fireworks.live_nodes() < Fireworks.MAX_LIVE - 6:
			for k in rockets:
				game.fireworks._launch(at + Vector3(-0.3 + k * 0.3, 0.8, 0), "star")
