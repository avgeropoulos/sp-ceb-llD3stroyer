extends Node3D
## Rocco & Blocky: Team Up! Paper 3D — one level, built like the real game:
## one hero out at a time (Rocco or Blocky) plus Sparky, SWAP between them,
## mine blocks for ores, bonk ? blocks, stomp bad guys and beat Krag Jr.

const MAX_HEARTS := 5          # before HEART CONTAINERS (see max_hearts())
const SUPER_TIME := 25.0
const SPRINT_SPEED := 1.55
const START_COINS := 30       # a new file starts with some coins to build with
const STATS := {
	"rocco": {"speed": 5.6, "jump": 12.6, "hw": 0.3, "h": 1.45, "size": 1.8, "feet": 28.0},
	"blocky": {"speed": 5.0, "jump": 10.8, "hw": 0.32, "h": 1.5, "size": 1.9, "feet": 30.0},
	"mon": {"speed": 6.6, "jump": 13.2, "hw": 0.32, "h": 0.9, "size": 1.95, "feet": 48.0},
}
const ORE_OF := {Level.STONE: "stone", Level.IRON: "iron", Level.GOLD: "gold", Level.DIAMOND: "diamond", Level.EMERALD: "emerald", Level.RUBY: "ruby", Level.AMETHYST: "amethyst", Level.SAPPHIRE: "sapphire"}
const GO_LINES := ["Here we go!", "Andiamo! Let's go!", "Okey dokey!"]
const OUCH_LINES := ["Mamma mia!", "Oh no!", "Ow ow ow!"]

var state := "loading"   # a short LOADING... screen first, then "title"
var level: Level
var fx: Fx
var hud: Hud
var cam: Camera3D
var heroes := {}
var human := "rocco"          # which human SLOT is out: "rocco" = slot 1, "blocky" = slot 2 (see team.gd)
var team := ["rocco", "blocky"]   # the two heroes in the slots (TEAM screen)
var heroes_seen := ["rocco", "blocky"]   # friends already announced as unlocked
var team_sel: Array = []      # TEAM screen: the heroes picked so far (in order)
var team_from := ""           # "home" or "clear": where the TEAM screen goes back to
var team_cur := 0             # TEAM screen: highlighted card (controller)
var control := "human"        # "human" or "mon" (Sparky)
var hearts := MAX_HEARTS
var coins := 0
var ores := {"stone": 0, "iron": 0, "gold": 0, "diamond": 0, "emerald": 0, "ruby": 0, "amethyst": 0, "sapphire": 0}
var gear := {}                # WORKSHOP gear: id -> level (workshop.gd)
var workshop_sel := 0
var fish := {}                # FISHING: fish id -> how many caught (fishing.gd)
var fishing := {}             # the fishing game going on now
var garden: Array = []        # the GARDEN's plots (garden.gd), saved
var garden_sel := 0
var garden_msg := ""
var garden_msg_t := 0.0
var bunny: Bunny              # NIBBLES THE GOLDEN BUNNY at home (bunny.gd)
var pet: HomePet               # the first PET at home (PIP, once REX KRAG is beaten; pet.gd)
var pets: Array = []           # ... and all of them (PIP, POLLY, WISP)
var sun_light: DirectionalLight3D   # (Smooth shortens its shadows on slow phones)
var wheel: PrizeWheel          # the PRIZE WHEEL at home (wheel.gd)
var home_cannon: CoursePlay    # the HOME CANNON: shoot yourself across your home (course.gd)
var race: Race                # ZIPPY THE SPEEDY TURTLE at home (race.gd)
var shield_left := 0          # BUBBLE SHIELD: hits the bubble still takes in this world
var ores_dug := 0             # (the ORE FINDER counts them)
var treasure: Treasure        # BURIED TREASURE at home (treasure.gd)
var treasure_dug := 0         # ... and how many chests you've dug up (saved)
var bowl_best := 0            # BOMB BOWLING: the most pins with one bomb (saved)
var goal_best := 0            # GOAL KICK: the most goals in a row (saved)
var goal_kick: GoalKick        # GOAL KICK at home (goalkick.gd)
var bop_best := 0             # BOP THE KRAGS: the most bops in one round (saved)
var bop: BopGame               # BOP THE KRAGS at home (bop.gd)
var home_dominoes: Dominoes    # the DOMINO RUN at home: a long row to knock over (domino.gd)
var home_seesaws: Seesaws      # the SEESAW TOSS at home: fling the ball into the basket (seesaw.gd)
var home_bubbler: Bubblers     # the BUBBLE POP at home: blow PRIZE BUBBLES and pop them (bubbler.gd)
var home_boingo: AirPumps   # the AIR PUMP at home: puff it for coins (airpump.gd)
var home_poppity: PopcornMachines   # the POPCORN MACHINE at home: pop it for coins (popcornmachine.gd)
var home_spicy: HotSauces   # the HOT SAUCE BOTTLE at home: whoosh it for coins (hotsauce.gd)
var home_lumo: Lighthouses   # the LIGHTHOUSE at home: light it up for coins (lamphouse.gd)
var home_ploop: BigPlungers   # the GIANT PLUNGER at home: ploop it for coins (bigplunger.gd)
var home_noodly: SpaghettiPots   # the SPAGHETTI POT at home: slurp it for coins (spaghettipot.gd)
var home_sizzle: Grills   # the BURGER GRILL at home: sizzle it for coins (grill.gd)
var home_coconut: CoconutPalms   # the COCONUT PALM at home: shake it for coins (coconutpalm.gd)
var home_achoo: SneezeFlowers   # the SNEEZE FLOWER at home: tickle it for coins (sneezeflower.gd)
var home_splat: SnowCannons   # the SNOWBALL CANNON at home: fire it for coins (snowcannon.gd)
var home_fore: GolfTees   # the GIANT GOLF BALL at home: tap it for coins (golftee.gd)
var home_drizzle: RainClouds   # the RAIN CLOUD at home: poke it for coins (raincloud.gd)
var home_wash: Washers   # the WASHING MACHINE at home: spin it for coins (washer.gd)
var home_warp: WarpPipes   # the WARP PIPE at home: bloop it for coins (warppipe.gd)
var home_kaboom: BombBarrels   # the BLUE BOMB BARREL at home: blow it up for coins (bombbarrel.gd)
var home_school: SchoolBells   # the SCHOOL BELL at home: ring it for coins (schoolbell.gd)
var home_till: CashRegs   # the CASH REGISTER at home: ching it for coins (cashreg.gd)
var home_toast: Toasters   # the TOASTER at home: pop it for coins (toaster.gd)
var home_frog: BigFrogs   # the BIG FROG at home: ribbit it for coins (bigfrog.gd)
var home_gum: Gumballs   # the GUMBALL MACHINE at home: pop it for coins (gumball.gd)
var home_prop: Propellers   # the PROPELLER at home: whirl it for coins (propeller.gd)
var home_yarn: YarnBalls   # the YARN BALL at home: tangle it for coins (yarnball.gd)
var home_ffly: FireflyJars   # the FIREFLY JAR at home: open it for coins (fireflyjar.gd)
var home_prism: Prisms   # the RAINBOW PRISM at home: gleam it for coins (prism.gd)
var home_choc: ChocoFountains   # the CHOCOLATE FOUNTAIN at home: splosh it for coins (chocofountain.gd)
var home_btn: GameButtons   # the GAME BUTTON at home: press it for coins (gamebutton.gd)
var home_tele: TelePads   # the TELEPORTER PAD at home: warp it for coins (telepad.gd)
var home_sonar: SonarBuoys   # the SONAR BUOY at home: ping it for coins (sonar.gd)
var home_cup: TeaCups   # the SPINNING TEACUP at home: spin it for coins (teacup.gd)
var home_hat: MagicHats   # the MAGIC HAT at home: tap it for coins (magichat.gd)
var home_book: StoryBooks   # the POP-UP BOOK at home: open it for coins (storybook.gd)
var home_bell: JingleBells   # the JINGLE BELL at home: ring it for coins (jinglebell.gd)
var home_camp: CampLanterns   # the CAMP LANTERN at home: shine it for coins (camplight.gd)
var home_zoom: RaceFlags   # the CHECKERED FLAG at home: wave it for coins (raceflag.gd)
var home_cop: PoliceSirens   # the POLICE SIREN at home: set it off for coins (siren.gd)
var home_pup: SqueakyBones   # the SQUEAKY BONE at home: squeak it for coins (squeaky.gd)
var home_glim: MagicHorns   # the MAGIC HORN at home: shimmer it for coins (magichorn.gd)
var home_flour: FlourPuffers   # the FLOUR PUFFER at home: puff it for coins (flourpuff.gd)
var home_nut: AcornPoppers   # the ACORN POPPER at home: pop it for coins (acornpop.gd)
var home_jack: Jackhammers   # the JACKHAMMER at home: start it for coins (jackhammer.gd)
var home_hose: FireHoses   # the FIRE HOSE at home: turn it on for coins (firehose.gd)
var home_flash: FlashCams   # the FLASH CAMERA at home: snap it for coins (flashcam.gd)
var home_goo: GooCannons   # the GOO CANNON at home: fire it for coins (goocannon.gd)
var home_horn: AirHorns   # the AIR HORN at home: honk it for coins (airhorn.gd)
var home_boombox: Boomboxes   # the BOOMBOX at home: jam it for coins (boombox.gd)
var home_coil: ZapCoils   # the ZAP COIL at home: zap it for coins (zapcoil.gd)
var home_beacon: HeroBeacons   # the HERO BEACON at home: flash it for coins (herobeacon.gd)
var home_egg: DragonEggs   # the DRAGON EGG at home: hatch it for coins (dragonegg.gd)
var home_jar: MummyJars   # the MUMMY JAR at home: open it for coins (mummyjar.gd)
var home_oven: PizzaOvens   # the PIZZA OVEN at home: bake a pizza for coins (pizzaoven.gd)
var home_ufo: UfoPads   # the UFO PAD at home: call the UFO for coins (ufopad.gd)
var home_bucket: PaintBuckets   # the PAINT EASEL at home: tip the bucket for coins (paintbucket.gd)
var home_cone: FrostCones   # the SUNDAE STAND at home: blast the cone for coins (frostcone.gd)
var home_shroom: ShrinkShrooms   # the SHROOM PATCH at home: puff the shroom for coins (shroom.gd)
var home_popper: PartyPoppers   # the PARTY CAKE at home: pull the popper for coins (popper.gd)
var home_lull: MusicBoxes   # the DREAM BOX at home: wind it for coins (musicbox.gd)
var home_clam: GiantClams   # the PEARL CLAM at home: open it for coins (giantclam.gd)
var home_drum: JungleDrums   # the BONGO DRUMS at home: bang them for coins (jungledrum.gd)
var home_orb: MagicOrbs   # the WISHING ORB at home: make a wish for coins (magicorb.gd)
var home_sprinkler: Sprinklers   # the FLOWER SPRINKLER at home: water the flowers for coins (sprinkler.gd)
var home_magnet: ScrapMagnets   # the COIN MAGNET at home: switch it on and coins fly in (scrapmag.gd)
var home_fan: Fans   # the KITE FAN at home: blow the kite up high for coins (fan.gd)
var home_gong: Gongs   # the LUCKY GONG at home: ring it for coins (gong.gd)
var home_puncher: PunchBoxes   # the PUNCH BAG at home: punch the bag for coins (punchbox.gd)
var home_pucks: Pucks          # the PUCK POND at home: two pucks and a hockey goal (puck.gd)
var home_bumpers: Bumpers      # the BUMPER PARK at home: three pinball bumpers in a triangle (bumper.gd)
var sky_train: SkyTrain        # the SKY TRAIN: a ride round a loop in the sky over your home (skytrain.gd)
var home_toys: HomeToys        # decorations that do something when you walk up to them (hometoys.gd)
var alley: BombAlley           # BOMB BOWLING at home (alley.gd)
var zippy_wins := 0           # ... and how many races you've won (saved)
var bunny_caught := 0         # ... and how many times you've caught him (saved)
var robot_t := 0.0             # MINING ROBOT (workshop.gd): seconds played in the worlds since it last handed over
var boss_wins := {}           # BOSS ARENA: boss kind -> rematches won (saved, bossgate.gd)
var bossgate_sel := 0
var rematch := false          # this visit is a BOSS ARENA rematch
var garden_picked := 0        # how many plants you've picked (saved)
var beaten := 0
var super_charge := 0.0
var foes: Array[Foe] = []
var shots: Array = []
var coin_nodes: Array = []
var hurt_t := 0.0
var safe_pos := Vector3(3, 5, 6.5)
var checkpoint := Vector3(3, 5, 6.5)
var checkpoint_hit := false
var boss: Foe
var boss_on := false
var wonder_i := 0             # WONDER KING KRAG: which WONDER EFFECT is next (`wonder_effect`)
var wonder_float_t := 0.0     # FLOATY: heroes float for a while
var wonder_rain_t := 0.0      # SPIKE RAIN: spiky balls fall around you
var wonder_rain_cool := 0.0
var wonder_grav := -1.0       # the world's gravity before FLOATY
var ambush_t := 0.0           # KRAG JR. AMBUSH: play time out in this world (`_ambush_step`)
var ambush_done := false      # once per visit
const AMBUSH_AT := 45.0       # seconds into a world visit when Krag Jr. swoops in
var boss_done := false
var clear_t := 0.0
var play_t := 0.0
## BLJ (backwards long jump): 3 LONG JUMPS in a row make it ready; the next one zooms Rocco
## BACKWARDS, and every ACTION press after that makes him faster. Walls bounce him, bad guys go flying,
## and the stick only steers a little.
const BLJ_CHAIN := 3
const BLJ_GAP := 1.2          # seconds between landing and the next long jump to keep the chain going
const BLJ_START := 14.0
const BLJ_PUSH := 4.0         # speed each ACTION press adds
const BLJ_MAX := 42.0         # (under one block a frame, so he never goes through walls)
const BLJ_TIME := 10.0
var blj_chain := 0
var blj_last := -10.0         # play_t of the last long jump
var blj_ready := false
var blj_on := false
var blj_speed := 0.0
var blj_dir := Vector3.FORWARD
var blj_t := 0.0
var blj_idle := 0.0
var blj_trail_t := 0.0
var cam_focus := Vector3.ZERO
var jump_buf := 0.0
var jump_hold_t := 0.0        # every jump goes at least this high, even on a quick tap
var cam_yaw := 0.0            # the home camera turns around the hero (drag the screen)
var cam_pitch := 0.42
var flying := false           # FLY at home, like Minecraft creative
var break_t := 0.0            # holding a finger on a block breaks it (then keeps breaking)
var last_ouch := -10.0
var dennis_done := false
var warm_t := 0
var warm_nodes: Array = []

# save files
var slot := 0                 # 1-3 while playing a save file (0 = not saving, e.g. tests)
var slot_sel := 0             # highlighted file on the save screen (controller)
var erase_armed := 0          # the file whose ERASE was tapped once (tap again to erase)
var erase_t := 0.0
var pause_sel := 0
var save_note := ""           # "SAVED!" under the pause buttons
var save_note_t := 0.0
var coins_taken: Array = []   # which coins (by number) are collected
var foes_gone: Array = []     # which bad guys (by spawn number) are beaten
var cleared := 0              # times this file finished the level

# home base
var home: HomeBase            # only at home
var bonus: Bonus             # only in a painting's BONUS COURSE
var open_play: OpenPlay       # only in the open worlds (stars, gate, flag)
var grab: Grab                # open worlds: GRAB / THROW / TAIL SWING (grab.gd)
var world_rocket: WorldRocket # open worlds: leave any time by rocket (world_rocket.gd)
var daynight: DayNight        # sky.gd: sun, moon, stars, sunsets, glowing lanterns (home + worlds)
var weather: Weather          # weather.gd: rain, snow, sand, embers, sparkles, star dust
var fireworks: Fireworks      # fireworks.gd: shows for stars, the gate, bosses and the home launcher
const LAUNCHER_SPOT := Vector3(Level.HOME_OX + 4.5, Level.HOME_GY, Level.HOME_OZ + 8.5)   # the FIREWORKS launcher at home
var gate_open := false        # Krag Jr.'s gold gate (5 stars)
var stars_w := {}             # world id -> star ids found there (kept for good, like Mario 64)
var powers: Powers            # power-ups (open worlds)
var identity: Identity        # TEAM CRYSTALS, TEAM meter, quests, daily chest, buddy book, TEAM HEART (identity.gd)
var team_power: TeamPower     # open worlds: TEAM POWER spots + TEAM SHRINE (teampower.gd)
var mega: Mega                # MEGA EVOLUTION (mega.gd)
var sky: SkyMap               # only on the sky map
var cleared_w := {}           # world id -> times cleared
var home_saved := {}          # the home from the save file (kept while you're in 1-1)
var paused_from := "play"     # "play" or "home": where RESUME goes back to
var partner_from := ""        # "new" (new file), "home" or "" (tests)
var taps := {}                # touch buttons pressed this frame (home buttons)

# cutscenes (scripts/cutscene.gd)
var cutscene: Cutscene
var scene_back := ""          # the state to go back to when the scene ends
var scenes_seen: Array = []   # scene ids seen on this file (MOVIES replays them)
var victory_t := -1.0         # counts down to the victory scene after Krag Jr. is beaten
var gate_scene_done := false
var movie_sel := 0
var grav := 1.0               # gravity for the heroes (the Moon is 0.6)
var minigames: MiniGames      # while a mini game from the ARCADE is on (state "minigame")
var arcade_sel := 0           # highlighted card in the ARCADE menu (state "arcade")
var kart: KartRace            # while the RAINBOW ROAD race is on (state "kart")
var kart_star := false        # won the RAINBOW CUP (1st place) at least once
var kart_best := 0            # best place in the race (0 = never raced)
var mecha: MechaKrag          # while MECHA KRAG attacks the home
var mecha_beaten := 0         # times Mecha Krag was beaten (unlocks the MECHA TROPHY)
var mecha_cool := 0           # home visits to wait before he can come again
var flood: Flood              # POSEIDON FLOOD while it's on
var flood_used := false       # once per world visit
var flood_armed_t := 0.0      # > 0 after the first tap on POSEIDON FLOOD (tap again to start)
const MOVIE_SPOT := Vector3(Level.HOME_OX + 1.5, Level.HOME_GY, Level.HOME_OZ + 8.5)   # the MOVIES TV at home

# partners
var mon_line := "spark"       # one of Mons.ORDER
var mon_xp := _new_mon_xp()   # XP for every partner line (Mons.ORDER)
var partner_sel := 0          # highlighted card on PICK YOUR PARTNER
var evolve_t := -1.0          # >= 0 while the evolution scene plays
var evolve_to := 0
var evolve_from := ""

# input for this frame
var move_vec := Vector2.ZERO
var jump_held := false
var jump_pressed := false
var action_pressed := false
var swap_pressed := false
var super_pressed := false
var pause_pressed := false
var sprinting := false        # full-tilt stick for a moment, Shift, or R1 / R2
var tilt_t := 0.0
var dust_t := 0.0

# testing helpers
var bot := false
var invincible := false

var updater: Updater
var original_cells := PackedByteArray()

# lag finder: remembers slow frames and what was happening (shown in the pause menu)
var doing := "starting"        # what's happening right now, e.g. "SUPER HYDRO WAVE"
var doing_t := 0.0
var slow: Array = []           # [ms, what] for the last few slow frames
var slow_count := 0
var sfx_players: Array[AudioStreamPlayer] = []
var sfx_cache := {}
var music: AudioStreamPlayer
var voice_it := ""   # (kept for old code: the first Italian / English voice)
var voice_en := ""
var voice_list: Array = []      # the phone's voices (VoiceCast.info)
var voice_cast := {}            # who -> {"id", "pitch", "rate"} (voices.gd)
static var voice_banned := {}   # voice ids that failed to talk (not downloaded, needs the internet...); kept across scene reloads
var voice_lines := {}           # utterance id -> [speaker, time asked, started?]
var voice_next := 1
var voice_queued := 0           # a line waiting behind the one being said (0 = none)
var voice_line_t := -10.0       # when the line being said began


func _ready() -> void:
	Boot.current = self
	CrashGuard.start()
	Hud.slim_font()
	Look.load_choice()
	_setup_input()
	_setup_world()
	level = Level.new()
	add_child(level)
	if Boot.place == "home":
		level.generate_home()
	elif Boot.place == "map":
		level.generate_empty()
	elif Boot.place == "level":
		level.generate(Boot.level)
	elif Boot.place == "bonus":   # a painting's bonus course
		level.generate_bonus(Boot.level, Level.paint_kinds(Boot.level)[clampi(Boot.painting - 1, 0, 2)])
	else:
		level.generate("meadow")
	fx = Fx.new()
	add_child(fx)
	identity = Identity.new()
	add_child(identity)
	identity.setup(self)
	for w in ["rocco", "blocky", "mon"]:
		var h := Hero.new()
		level.add_child(h)
		h.init(level, w, STATS[w])
		heroes[w] = h
	heroes.blocky.visible = false
	heroes.rocco.position = Vector3(4, 5, 6.8)
	heroes.blocky.position = heroes.rocco.position
	heroes.mon.position = Vector3(2.6, 5, 5.6)
	original_cells = level.cells.duplicate()
	if level.is_home:
		_ready_home()
		return
	if Boot.place == "map":
		_ready_map()
		return
	_ready_level()


func _ready_map() -> void:
	for h in heroes.values():
		h.visible = false
	_ready_common()
	sky = SkyMap.new()
	add_child(sky)
	sky.setup(self, level)
	play_music("theme")


## The parts of the scene every place has (HUD, sound, updater, camera).
func _ready_common() -> void:
	var hl := CanvasLayer.new()
	add_child(hl)
	hud = Hud.new()
	hud.game = self
	hl.add_child(hud)
	_setup_audio()
	updater = Updater.new()
	add_child(updater)
	mega = Mega.new()
	add_child(mega)
	mega.setup(self)
	cam_focus = heroes.rocco.position
	_update_camera(1.0)


func _ready_home() -> void:
	var o := Vector3(Level.HOME_OX, Level.HOME_GY, Level.HOME_OZ)
	heroes.rocco.position = o + Vector3(10, 0, 6.8)
	heroes.blocky.position = heroes.rocco.position
	heroes.mon.position = o + Vector3(8.4, 0, 5.6)
	home = HomeBase.new()
	level.add_child(home)
	home.setup(self, level)
	_make_launcher()
	identity.build_plaza(level)   # the TEAM PLAZA: quest board, daily chest, TEAM HEART, buddy book
	_ready_common()
	play_music("cozy")


func _ready_level() -> void:
	if level.open:   # start at the start of the open world
		heroes.rocco.position = level.start_pos
		heroes.blocky.position = level.start_pos
		heroes.mon.position = level.start_pos + Vector3(-1.4, 0.3, 0.6)
		safe_pos = level.start_pos
		checkpoint = level.start_pos
	for si in level.spawns.size():
		var s: Dictionary = level.spawns[si]
		var f := Foe.new()
		level.add_child(f)
		var kind: String = s.kind
		if kind == "kragjr" and level.open:   # each world's castle has its own boss (bosses.gd)
			kind = Bosses.for_world(level.world, Bosses.cleared_in_save(Boot.slot, level.world))
		f.init(level, kind, s.pos)
		if float(s.get("size", 1.0)) != 1.0:   # GIANT LAND: giants and tiny ones
			f.resize(float(s.size))
		f.set_meta("spawn", si)
		f.set_meta("camp", s.get("camp", false))
		foes.append(f)
		if Bosses.is_boss(kind):
			boss = f
			f.hp = int(world_info().boss_hp)
			f.max_hp = f.hp
	_make_coin_cloud()
	for ci in level.coin_spots.size():
		var c: Node3D
		if coin_cloud:   # all the coins are one drawing (see _make_coin_cloud): the node only says where it is
			c = Node3D.new()
			c.position = level.coin_spots[ci] - Vector3(0, 0.35, 0)
			level.add_child(c)
			_set_coin(coin_cloud, ci, c.transform)
			c.tree_exiting.connect(_coin_gone.bind(coin_cloud, ci))
		else:
			c = level.prop("coin", level.coin_spots[ci] - Vector3(0, 0.35, 0), 0.7)
		c.set_meta("i", ci)
		coin_nodes.append(c)
	if level.bonus:
		bonus = Bonus.new()
		level.add_child(bonus)
		bonus.setup(self, level)
		_setup_powers()
	elif level.open:
		open_play = OpenPlay.new()
		level.add_child(open_play)
		open_play.setup(self, level)
		_setup_powers()
		grab = Grab.new()
		level.add_child(grab)
		grab.setup(self, level)
		kick_bombs = KickBombs.new()
		level.add_child(kick_bombs)
		kick_bombs.setup(self, level)
		tnt = TntBarrels.new()
		level.add_child(tnt)
		tnt.setup(self, level)
		magnets = Magnets.new()
		level.add_child(magnets)
		magnets.setup(self, level)
		honey = Honey.new()
		level.add_child(honey)
		honey.setup(self, level)
		clocks = StopClocks.new()
		level.add_child(clocks)
		clocks.setup(self, level)
		crackers = Crackers.new()
		level.add_child(crackers)
		crackers.setup(self, level)
		geysers = Geysers.new()
		level.add_child(geysers)
		geysers.setup(self, level)
		trains = Trains.new()
		level.add_child(trains)
		trains.setup(self, level)
		catapults = Catapults.new()
		level.add_child(catapults)
		catapults.setup(self, level)
		bumpers = Bumpers.new()
		level.add_child(bumpers)
		bumpers.setup(self, level)
		pucks = Pucks.new()
		level.add_child(pucks)
		pucks.setup(self, level)
		dominoes = Dominoes.new()
		level.add_child(dominoes)
		dominoes.setup(self, level)
		seesaws = Seesaws.new()
		level.add_child(seesaws)
		seesaws.setup(self, level)
		bubblers = Bubblers.new()
		level.add_child(bubblers)
		bubblers.setup(self, level)
		punchers = PunchBoxes.new()
		level.add_child(punchers)
		punchers.setup(self, level)
		gongs = Gongs.new()
		level.add_child(gongs)
		gongs.setup(self, level)
		fans = Fans.new()
		level.add_child(fans)
		fans.setup(self, level)
		scrapmags = ScrapMagnets.new()
		level.add_child(scrapmags)
		scrapmags.setup(self, level)
		sprinklers = Sprinklers.new()
		level.add_child(sprinklers)
		sprinklers.setup(self, level)
		orbs = MagicOrbs.new()
		level.add_child(orbs)
		orbs.setup(self, level)
		drums = JungleDrums.new()
		level.add_child(drums)
		drums.setup(self, level)
		clams = GiantClams.new()
		level.add_child(clams)
		clams.setup(self, level)
		lulls = MusicBoxes.new()
		level.add_child(lulls)
		lulls.setup(self, level)
		poppers = PartyPoppers.new()
		level.add_child(poppers)
		poppers.setup(self, level)
		shrooms = ShrinkShrooms.new()
		level.add_child(shrooms)
		shrooms.setup(self, level)
		cones = FrostCones.new()
		level.add_child(cones)
		cones.setup(self, level)
		buckets = PaintBuckets.new()
		level.add_child(buckets)
		buckets.setup(self, level)
		ufos = UfoPads.new()
		level.add_child(ufos)
		ufos.setup(self, level)
		ovens = PizzaOvens.new()
		level.add_child(ovens)
		ovens.setup(self, level)
		jars = MummyJars.new()
		level.add_child(jars)
		jars.setup(self, level)
		eggs = DragonEggs.new()
		level.add_child(eggs)
		eggs.setup(self, level)
		beacons = HeroBeacons.new()
		level.add_child(beacons)
		beacons.setup(self, level)
		coils = ZapCoils.new()
		level.add_child(coils)
		coils.setup(self, level)
		boomboxes = Boomboxes.new()
		level.add_child(boomboxes)
		boomboxes.setup(self, level)
		horns = AirHorns.new()
		level.add_child(horns)
		horns.setup(self, level)
		goos = GooCannons.new()
		level.add_child(goos)
		goos.setup(self, level)
		flashcams = FlashCams.new()
		level.add_child(flashcams)
		flashcams.setup(self, level)
		hoses = FireHoses.new()
		level.add_child(hoses)
		hoses.setup(self, level)
		jacks = Jackhammers.new()
		level.add_child(jacks)
		jacks.setup(self, level)
		nuts = AcornPoppers.new()
		level.add_child(nuts)
		nuts.setup(self, level)
		flours = FlourPuffers.new()
		level.add_child(flours)
		flours.setup(self, level)
		glims = MagicHorns.new()
		level.add_child(glims)
		glims.setup(self, level)
		pups = SqueakyBones.new()
		level.add_child(pups)
		pups.setup(self, level)
		cops = PoliceSirens.new()
		level.add_child(cops)
		cops.setup(self, level)
		zooms = RaceFlags.new()
		level.add_child(zooms)
		zooms.setup(self, level)
		camps = CampLanterns.new()
		level.add_child(camps)
		camps.setup(self, level)
		bells = JingleBells.new()
		level.add_child(bells)
		bells.setup(self, level)
		books = StoryBooks.new()
		level.add_child(books)
		books.setup(self, level)
		hats = MagicHats.new()
		level.add_child(hats)
		hats.setup(self, level)
		cups = TeaCups.new()
		level.add_child(cups)
		cups.setup(self, level)
		sonars = SonarBuoys.new()
		level.add_child(sonars)
		sonars.setup(self, level)
		teles = TelePads.new()
		level.add_child(teles)
		teles.setup(self, level)
		btns = GameButtons.new()
		level.add_child(btns)
		btns.setup(self, level)
		chocs = ChocoFountains.new()
		level.add_child(chocs)
		chocs.setup(self, level)
		prisms = Prisms.new()
		level.add_child(prisms)
		prisms.setup(self, level)
		fflies = FireflyJars.new()
		level.add_child(fflies)
		fflies.setup(self, level)
		yarns = YarnBalls.new()
		level.add_child(yarns)
		yarns.setup(self, level)
		propellers = Propellers.new()
		level.add_child(propellers)
		propellers.setup(self, level)
		gumballs = Gumballs.new()
		level.add_child(gumballs)
		gumballs.setup(self, level)
		bigfrogs = BigFrogs.new()
		level.add_child(bigfrogs)
		bigfrogs.setup(self, level)
		toasters = Toasters.new()
		level.add_child(toasters)
		toasters.setup(self, level)
		cashregs = CashRegs.new()
		level.add_child(cashregs)
		cashregs.setup(self, level)
		schoolbells = SchoolBells.new()
		level.add_child(schoolbells)
		schoolbells.setup(self, level)
		bombbarrels = BombBarrels.new()
		level.add_child(bombbarrels)
		bombbarrels.setup(self, level)
		warppipes = WarpPipes.new()
		level.add_child(warppipes)
		warppipes.setup(self, level)
		washers = Washers.new()
		level.add_child(washers)
		washers.setup(self, level)
		rainclouds = RainClouds.new()
		level.add_child(rainclouds)
		rainclouds.setup(self, level)
		golftees = GolfTees.new()
		level.add_child(golftees)
		golftees.setup(self, level)
		snowcannons = SnowCannons.new()
		level.add_child(snowcannons)
		snowcannons.setup(self, level)
		sneezeflowers = SneezeFlowers.new()
		level.add_child(sneezeflowers)
		sneezeflowers.setup(self, level)
		coconutpalms = CoconutPalms.new()
		level.add_child(coconutpalms)
		coconutpalms.setup(self, level)
		grills = Grills.new()
		level.add_child(grills)
		grills.setup(self, level)
		spaghettipots = SpaghettiPots.new()
		level.add_child(spaghettipots)
		spaghettipots.setup(self, level)
		bigplungers = BigPlungers.new()
		level.add_child(bigplungers)
		bigplungers.setup(self, level)
		lighthouses = Lighthouses.new()
		level.add_child(lighthouses)
		lighthouses.setup(self, level)
		hotsauces = HotSauces.new()
		level.add_child(hotsauces)
		hotsauces.setup(self, level)
		popcornmachines = PopcornMachines.new()
		level.add_child(popcornmachines)
		popcornmachines.setup(self, level)
		airpumps = AirPumps.new()
		level.add_child(airpumps)
		airpumps.setup(self, level)
		blue_switch = BlueSwitch.new()
		level.add_child(blue_switch)
		blue_switch.setup(self, level)
		thumpers = Thumpers.new()
		level.add_child(thumpers)
		thumpers.setup(self, level)
		if Boot.place != "title":   # (the title screen is 1-1 in the background: no rocket there)
			world_rocket = WorldRocket.new()
			level.add_child(world_rocket)
			world_rocket.setup(self, level)
			team_power = TeamPower.new()
			level.add_child(team_power)
			team_power.setup(self, level)
	else:
		level.prop("flag", Vector3(Level.CHECKPOINT_X, 5, 3.9), 3.2)
		level.prop("flag", Vector3(Level.FLAG_X, 5, 3.9), 4.6)
	_ready_common()
	if Boot.place == "title":
		play_music("theme")
		if not bot:
			updater.check()


## Called when the LOADING screen is done: go where Boot says.
func _after_loading() -> void:
	match Boot.place:
		"home":
			enter_home()
		"map":
			slot = Boot.slot
			_apply_save(Saves.read(slot))
			sky.refresh()
			state = "map"
			note("sky map")
			hud.say("SKY MAP", "Tap an island and the rocket flies there!", 2.4)
		"level":
			var d := Saves.read(Boot.slot)
			start_game(Boot.slot)
			if not d.is_empty():
				_apply_save(d)
				if not d.get("in_level", false):
					hud.say(world_info().name, world_info().hello, 2.6)
			if Boot.rematch:
				BossGate.begin(self)   # BOSS ARENA: straight into the castle
			elif open_play and not d.get("in_level", false):
				open_play.open_select("start")   # Mario 64 style: pick a star first
		"bonus":
			_enter_bonus()
		_:
			state = "title"


var _going := false
var _look_ahead := Vector3.ZERO
var _cam_dist := -1.0
var hitstop := 0.0   # a tiny freeze when a hit lands (stomps, boss hits): it makes hits feel heavy


## Freezes the action for a moment (seconds, a few frames). Time runs at 5% meanwhile,
## so taps still get through.
func hit_stop(t: float) -> void:
	hitstop = maxf(hitstop, t)


## Switches to the home base, 1-1 or the title (a fresh scene, with a short LOADING screen).
func go(place: String, n: int = 0) -> void:
	Boot.place = place
	Boot.slot = n
	if get_tree().current_scene == self:
		if _going:
			return
		_going = true
		if hud and state != "loading":   # a star wipe closes the screen first, then the LOADING screen
			hud.closing = 0.0
			await get_tree().create_timer(Hud.WIPE_OUT + 0.02).timeout
		get_tree().reload_current_scene()
	else:   # tests run the game without a current scene
		var nm: Node = load("res://main.tscn").instantiate()
		nm.bot = bot
		nm.invincible = invincible
		get_parent().add_child(nm)
		queue_free()


# ------------------------------------------------------------------ the home base
func enter_home() -> void:
	slot = Boot.slot
	Boot.rematch = false
	var d := Saves.read(slot)
	_apply_save(d)
	hearts = max_hearts()
	var hd: Dictionary = d.get("home", {})
	if hd.get("blocks", []).is_empty() and hd.get("decor", []).is_empty():
		home.starter()   # a brand-new home
	else:
		home.load_data(hd)
	state = "home"
	play_t = 0
	note("home")
	hud.say("HOME", "BUILD and DECOR your base. Walk to the ROCKET to fly to the worlds!", 2.8)
	if not Workshop.robot_collect(self).is_empty():   # the MINING ROBOT hands over what it dug
		save_game(false)
	if Bunny.waiting(self) > 0:   # NIBBLES is out on the grass again
		bunny = Bunny.new()
		level.add_child(bunny)
		bunny.setup(self, level)
	race = Race.new()
	level.add_child(race)
	race.setup(self, level)
	treasure = Treasure.new()
	level.add_child(treasure)
	treasure.setup(self, level)
	pets.clear()
	pet = null
	for k in HomePet.owned(self):
		var one := HomePet.new()
		level.add_child(one)
		one.setup(self, level, k, pets.size())
		pets.append(one)
	if not pets.is_empty():
		pet = pets[0]
	home_cannon = CoursePlay.new()
	level.add_child(home_cannon)
	home_cannon.setup_home(self, level, CoursePlay.home_spot(level), level.summit, CoursePlay.HOME_REACH)
	wheel = PrizeWheel.new()
	level.add_child(wheel)
	wheel.setup(self, level)
	alley = BombAlley.new()
	level.add_child(alley)
	alley.setup(self, level)
	goal_kick = GoalKick.new()
	level.add_child(goal_kick)
	goal_kick.setup(self, level)
	bop = BopGame.new()
	level.add_child(bop)
	bop.setup(self, level)
	home_toys = HomeToys.new()
	level.add_child(home_toys)
	home_toys.setup(self)
	sky_train = SkyTrain.new()
	level.add_child(sky_train)
	sky_train.setup(self, level, SkyTrain.home_spot(level, home_cannon.spot))
	home_bumpers = Bumpers.new()   # the BUMPER PARK: three bumpers to bounce between
	level.add_child(home_bumpers)
	home_bumpers.setup(self, level)
	var keep_off: Array = [home_cannon.spot, sky_train.spot, Bunny.spot(level), Race.start_spot(level)]
	keep_off.append(PrizeWheel.spot(level))   # ... and not on top of the other games
	for sp2 in [BombAlley.spot(level), GoalKick.spot(level), BopGame.spot(level)]:
		keep_off.append(sp2[0])
		if sp2.size() > 1 and sp2[1] is Vector3:   # ... all along their lanes
			for k in range(1, 4):
				keep_off.append(sp2[0] + sp2[1] * (k * 4.0))
	keep_off.append(Vector3(Level.HOME_OX + Level.PORTAL_X, Level.HOME_GY, Level.HOME_OZ + 6.5))   # the rocket pad
	for sg in level.signs:
		keep_off.append(sg[0])
	for bp: Vector3 in Bumpers.home_spots(level, keep_off):
		home_bumpers.add(bp)
		keep_off.append(bp)
	home_pucks = Pucks.new()   # the PUCK POND: slide a puck into the goal
	level.add_child(home_pucks)
	home_pucks.setup(self, level)
	var pond: Array = Pucks.home_spots(level, keep_off)
	for k in pond.size():
		if k < 2:
			home_pucks.add(pond[k])
		else:
			home_pucks.add_goal(pond[k])
		keep_off.append(pond[k])
	home_dominoes = Dominoes.new()   # the DOMINO RUN: knock the whole row over
	level.add_child(home_dominoes)
	home_dominoes.setup(self, level)
	home_dominoes.home_run = true
	var run: Array = Dominoes.home_spot(level, keep_off)
	if run.size() == 2:
		home_dominoes.add_row(run[0], run[1], Dominoes.HOME_N)
		for k in 4:
			keep_off.append(run[0] + run[1] * (k * 4.0))
	home_seesaws = Seesaws.new()   # the SEESAW TOSS: fling the ball into the basket
	level.add_child(home_seesaws)
	home_seesaws.setup(self, level)
	home_seesaws.home_toss = true
	var toss: Array = Seesaws.home_spot(level, keep_off)
	if toss.size() == 2:
		var saw: Dictionary = home_seesaws.add(toss[0], toss[1], Seesaws.THROW)
		home_seesaws.add_basket(home_seesaws.landing(saw))
		for k in 4:
			keep_off.append(toss[0] + toss[1] * (k * 3.0))
	home_bubbler = Bubblers.new()   # the BUBBLE POP: blow prize bubbles and pop them
	level.add_child(home_bubbler)
	home_bubbler.setup(self, level)
	home_bubbler.home_fun = true
	var pop: Array = Bubblers.home_spot(level, keep_off)
	if pop.size() == 2:
		home_bubbler.add(pop[0], pop[1], Bubblers.REACH)
		for k in 4:
			keep_off.append(pop[0] + pop[1] * (k * 3.0))
	home_puncher = PunchBoxes.new()   # the PUNCH BAG: punch the bag for coins
	level.add_child(home_puncher)
	home_puncher.setup(self, level)
	home_puncher.home_fun = true
	var pb: Array = PunchBoxes.home_spot(level, keep_off)
	if pb.size() == 2:
		var box: Dictionary = home_puncher.add(pb[0], pb[1], PunchBoxes.REACH)
		home_puncher.add_bag(pb[0] + pb[1] * (PunchBoxes.REACH - 0.2))
		for k in 4:
			keep_off.append(pb[0] + pb[1] * (k * 3.0))
	home_gong = Gongs.new()   # the LUCKY GONG: ring it for coins
	level.add_child(home_gong)
	home_gong.setup(self, level)
	home_gong.home_fun = true
	var gs: Array = Gongs.home_spot(level, keep_off)
	if gs.size() == 1:
		home_gong.add(gs[0], Gongs.RING)
		keep_off.append(gs[0])
	home_fan = Fans.new()   # the KITE FAN: blow the kite up high for coins
	level.add_child(home_fan)
	home_fan.setup(self, level)
	home_fan.home_fun = true
	var fs: Array = Fans.home_spot(level, keep_off)
	if fs.size() == 2:
		home_fan.add(fs[0], fs[1], Fans.REACH)
		home_fan.add_kite(fs[0] + fs[1] * (Fans.REACH - 1.0))
		for k in 4:
			keep_off.append(fs[0] + fs[1] * (k * 3.0))
	home_magnet = ScrapMagnets.new()   # the COIN MAGNET: switch it on and coins fly in
	level.add_child(home_magnet)
	home_magnet.setup(self, level)
	home_magnet.home_fun = true
	var ms: Array = ScrapMagnets.home_spot(level, keep_off)
	if ms.size() == 1:
		home_magnet.add(ms[0], ScrapMagnets.RANGE)
		keep_off.append(ms[0])
	home_sprinkler = Sprinklers.new()   # the FLOWER SPRINKLER: water the flowers for coins
	level.add_child(home_sprinkler)
	home_sprinkler.setup(self, level)
	home_sprinkler.home_fun = true
	var sp: Array = Sprinklers.home_spot(level, keep_off)
	if sp.size() == 1:
		home_sprinkler.add(sp[0], Sprinklers.RING)
		keep_off.append(sp[0])
	home_orb = MagicOrbs.new()   # the WISHING ORB: make a wish for coins
	level.add_child(home_orb)
	home_orb.setup(self, level)
	home_orb.home_fun = true
	var wo: Array = MagicOrbs.home_spot(level, keep_off)
	if wo.size() == 1:
		home_orb.add(wo[0], MagicOrbs.RING)
		keep_off.append(wo[0])
	home_drum = JungleDrums.new()   # the BONGO DRUMS: bang them for coins
	level.add_child(home_drum)
	home_drum.setup(self, level)
	home_drum.home_fun = true
	var bd: Array = JungleDrums.home_spot(level, keep_off)
	if bd.size() == 1:
		home_drum.add(bd[0], JungleDrums.RING)
		keep_off.append(bd[0])
	home_clam = GiantClams.new()   # the PEARL CLAM: open it for coins
	level.add_child(home_clam)
	home_clam.setup(self, level)
	home_clam.home_fun = true
	var pc: Array = GiantClams.home_spot(level, keep_off)
	if pc.size() == 1:
		home_clam.add(pc[0], GiantClams.RING)
		keep_off.append(pc[0])
	home_lull = MusicBoxes.new()   # the DREAM BOX: wind it for coins
	level.add_child(home_lull)
	home_lull.setup(self, level)
	home_lull.home_fun = true
	var db: Array = MusicBoxes.home_spot(level, keep_off)
	if db.size() == 1:
		home_lull.add(db[0], MusicBoxes.RING)
		keep_off.append(db[0])
	home_popper = PartyPoppers.new()   # the PARTY CAKE: pull the popper for coins
	level.add_child(home_popper)
	home_popper.setup(self, level)
	home_popper.home_fun = true
	var pp: Array = PartyPoppers.home_spot(level, keep_off)
	if pp.size() == 1:
		home_popper.add(pp[0], PartyPoppers.RING)
		keep_off.append(pp[0])
	home_shroom = ShrinkShrooms.new()   # the SHROOM PATCH: puff the shroom for coins
	level.add_child(home_shroom)
	home_shroom.setup(self, level)
	home_shroom.home_fun = true
	var hs: Array = ShrinkShrooms.home_spot(level, keep_off)
	if hs.size() == 1:
		home_shroom.add(hs[0], ShrinkShrooms.RING)
		keep_off.append(hs[0])
	home_cone = FrostCones.new()   # the SUNDAE STAND: blast the cone for coins
	level.add_child(home_cone)
	home_cone.setup(self, level)
	home_cone.home_fun = true
	var hc: Array = FrostCones.home_spot(level, keep_off)
	if hc.size() == 1:
		home_cone.add(hc[0], FrostCones.RING)
		keep_off.append(hc[0])
	home_bucket = PaintBuckets.new()   # the PAINT EASEL: tip the bucket for coins
	level.add_child(home_bucket)
	home_bucket.setup(self, level)
	home_bucket.home_fun = true
	var hb: Array = PaintBuckets.home_spot(level, keep_off)
	if hb.size() == 1:
		home_bucket.add(hb[0], PaintBuckets.RING)
		keep_off.append(hb[0])
	home_ufo = UfoPads.new()   # the UFO PAD: call the UFO for coins
	level.add_child(home_ufo)
	home_ufo.setup(self, level)
	home_ufo.home_fun = true
	var hu: Array = UfoPads.home_spot(level, keep_off)
	if hu.size() == 1:
		home_ufo.add(hu[0], UfoPads.RING)
		keep_off.append(hu[0])
	home_oven = PizzaOvens.new()   # the PIZZA OVEN: bake a pizza for coins
	level.add_child(home_oven)
	home_oven.setup(self, level)
	home_oven.home_fun = true
	var hz: Array = PizzaOvens.home_spot(level, keep_off)
	if hz.size() == 1:
		home_oven.add(hz[0], PizzaOvens.RING)
		keep_off.append(hz[0])
	home_jar = MummyJars.new()   # the MUMMY JAR: open it for coins
	level.add_child(home_jar)
	home_jar.setup(self, level)
	home_jar.home_fun = true
	var hj: Array = MummyJars.home_spot(level, keep_off)
	if hj.size() == 1:
		home_jar.add(hj[0], MummyJars.RING)
		keep_off.append(hj[0])
	home_egg = DragonEggs.new()   # the DRAGON EGG: hatch it for coins
	level.add_child(home_egg)
	home_egg.setup(self, level)
	home_egg.home_fun = true
	var he: Array = DragonEggs.home_spot(level, keep_off)
	if he.size() == 1:
		home_egg.add(he[0], DragonEggs.RING)
		keep_off.append(he[0])
	home_beacon = HeroBeacons.new()   # the HERO BEACON: flash it for coins
	level.add_child(home_beacon)
	home_beacon.setup(self, level)
	home_beacon.home_fun = true
	var hb2: Array = HeroBeacons.home_spot(level, keep_off)
	if hb2.size() == 1:
		home_beacon.add(hb2[0], HeroBeacons.RING)
		keep_off.append(hb2[0])
	home_coil = ZapCoils.new()   # the ZAP COIL: zap it for coins
	level.add_child(home_coil)
	home_coil.setup(self, level)
	home_coil.home_fun = true
	var zc2: Array = ZapCoils.home_spot(level, keep_off)
	if zc2.size() == 1:
		home_coil.add(zc2[0], ZapCoils.RING)
		keep_off.append(zc2[0])
	home_boombox = Boomboxes.new()   # the BOOMBOX: jam it for coins
	level.add_child(home_boombox)
	home_boombox.setup(self, level)
	home_boombox.home_fun = true
	var bb2: Array = Boomboxes.home_spot(level, keep_off)
	if bb2.size() == 1:
		home_boombox.add(bb2[0], Boomboxes.RING)
		keep_off.append(bb2[0])
	home_horn = AirHorns.new()   # the AIR HORN: honk it for coins
	level.add_child(home_horn)
	home_horn.setup(self, level)
	home_horn.home_fun = true
	var ah2: Array = AirHorns.home_spot(level, keep_off)
	if ah2.size() == 1:
		home_horn.add(ah2[0], AirHorns.RING)
		keep_off.append(ah2[0])
	home_goo = GooCannons.new()   # the GOO CANNON: fire it for coins
	level.add_child(home_goo)
	home_goo.setup(self, level)
	home_goo.home_fun = true
	var gc2: Array = GooCannons.home_spot(level, keep_off)
	if gc2.size() == 1:
		home_goo.add(gc2[0], GooCannons.RING)
		keep_off.append(gc2[0])
	home_flash = FlashCams.new()   # the FLASH CAMERA: snap it for coins
	level.add_child(home_flash)
	home_flash.setup(self, level)
	home_flash.home_fun = true
	var fc2: Array = FlashCams.home_spot(level, keep_off)
	if fc2.size() == 1:
		home_flash.add(fc2[0], FlashCams.RING)
		keep_off.append(fc2[0])
	home_hose = FireHoses.new()   # the FIRE HOSE: turn it on for coins
	level.add_child(home_hose)
	home_hose.setup(self, level)
	home_hose.home_fun = true
	var fh2: Array = FireHoses.home_spot(level, keep_off)
	if fh2.size() == 1:
		home_hose.add(fh2[0], FireHoses.RING)
		keep_off.append(fh2[0])
	home_jack = Jackhammers.new()   # the JACKHAMMER: start it for coins
	level.add_child(home_jack)
	home_jack.setup(self, level)
	home_jack.home_fun = true
	var jh2: Array = Jackhammers.home_spot(level, keep_off)
	if jh2.size() == 1:
		home_jack.add(jh2[0], Jackhammers.RING)
		keep_off.append(jh2[0])
	home_nut = AcornPoppers.new()   # the ACORN POPPER: pop it for coins
	level.add_child(home_nut)
	home_nut.setup(self, level)
	home_nut.home_fun = true
	var ap2: Array = AcornPoppers.home_spot(level, keep_off)
	if ap2.size() == 1:
		home_nut.add(ap2[0], AcornPoppers.RING)
		keep_off.append(ap2[0])
	home_flour = FlourPuffers.new()   # the FLOUR PUFFER: puff it for coins
	level.add_child(home_flour)
	home_flour.setup(self, level)
	home_flour.home_fun = true
	var fp2: Array = FlourPuffers.home_spot(level, keep_off)
	if fp2.size() == 1:
		home_flour.add(fp2[0], FlourPuffers.RING)
		keep_off.append(fp2[0])
	home_glim = MagicHorns.new()   # the MAGIC HORN: shimmer it for coins
	level.add_child(home_glim)
	home_glim.setup(self, level)
	home_glim.home_fun = true
	var mh2: Array = MagicHorns.home_spot(level, keep_off)
	if mh2.size() == 1:
		home_glim.add(mh2[0], MagicHorns.RING)
		keep_off.append(mh2[0])
	home_pup = SqueakyBones.new()   # the SQUEAKY BONE: squeak it for coins
	level.add_child(home_pup)
	home_pup.setup(self, level)
	home_pup.home_fun = true
	var sq2: Array = SqueakyBones.home_spot(level, keep_off)
	if sq2.size() == 1:
		home_pup.add(sq2[0], SqueakyBones.RING)
		keep_off.append(sq2[0])
	home_cop = PoliceSirens.new()   # the POLICE SIREN: set it off for coins
	level.add_child(home_cop)
	home_cop.setup(self, level)
	home_cop.home_fun = true
	var ps2: Array = PoliceSirens.home_spot(level, keep_off)
	if ps2.size() == 1:
		home_cop.add(ps2[0], PoliceSirens.RING)
		keep_off.append(ps2[0])
	home_zoom = RaceFlags.new()   # the CHECKERED FLAG: wave it for coins
	level.add_child(home_zoom)
	home_zoom.setup(self, level)
	home_zoom.home_fun = true
	var rf2: Array = RaceFlags.home_spot(level, keep_off)
	if rf2.size() == 1:
		home_zoom.add(rf2[0], RaceFlags.RING)
		keep_off.append(rf2[0])
	home_camp = CampLanterns.new()   # the CAMP LANTERN: shine it for coins
	level.add_child(home_camp)
	home_camp.setup(self, level)
	home_camp.home_fun = true
	var cl2: Array = CampLanterns.home_spot(level, keep_off)
	if cl2.size() == 1:
		home_camp.add(cl2[0], CampLanterns.RING)
		keep_off.append(cl2[0])
	home_bell = JingleBells.new()   # the JINGLE BELL: ring it for coins
	level.add_child(home_bell)
	home_bell.setup(self, level)
	home_bell.home_fun = true
	var jb2: Array = JingleBells.home_spot(level, keep_off)
	if jb2.size() == 1:
		home_bell.add(jb2[0], JingleBells.RING)
		keep_off.append(jb2[0])
	home_book = StoryBooks.new()   # the POP-UP BOOK: open it for coins
	level.add_child(home_book)
	home_book.setup(self, level)
	home_book.home_fun = true
	var sb2: Array = StoryBooks.home_spot(level, keep_off)
	if sb2.size() == 1:
		home_book.add(sb2[0], StoryBooks.RING)
		keep_off.append(sb2[0])
	home_hat = MagicHats.new()   # the MAGIC HAT: tap it for coins
	level.add_child(home_hat)
	home_hat.setup(self, level)
	home_hat.home_fun = true
	var mgh2: Array = MagicHats.home_spot(level, keep_off)
	if mgh2.size() == 1:
		home_hat.add(mgh2[0], MagicHats.RING)
		keep_off.append(mgh2[0])
	home_cup = TeaCups.new()   # the SPINNING TEACUP: spin it for coins
	level.add_child(home_cup)
	home_cup.setup(self, level)
	home_cup.home_fun = true
	var tc2: Array = TeaCups.home_spot(level, keep_off)
	if tc2.size() == 1:
		home_cup.add(tc2[0], TeaCups.RING)
		keep_off.append(tc2[0])
	home_sonar = SonarBuoys.new()   # the SONAR BUOY: ping it for coins
	level.add_child(home_sonar)
	home_sonar.setup(self, level)
	home_sonar.home_fun = true
	var sn2: Array = SonarBuoys.home_spot(level, keep_off)
	if sn2.size() == 1:
		home_sonar.add(sn2[0], SonarBuoys.RING)
		keep_off.append(sn2[0])
	home_tele = TelePads.new()   # the TELEPORTER PAD: warp it for coins
	level.add_child(home_tele)
	home_tele.setup(self, level)
	home_tele.home_fun = true
	var tp2: Array = TelePads.home_spot(level, keep_off)
	if tp2.size() == 1:
		home_tele.add(tp2[0], TelePads.RING)
		keep_off.append(tp2[0])
	home_btn = GameButtons.new()   # the GAME BUTTON: press it for coins
	level.add_child(home_btn)
	home_btn.setup(self, level)
	home_btn.home_fun = true
	var bt2: Array = GameButtons.home_spot(level, keep_off)
	if bt2.size() == 1:
		home_btn.add(bt2[0], GameButtons.RING)
		keep_off.append(bt2[0])
	home_choc = ChocoFountains.new()   # the CHOCOLATE FOUNTAIN: splosh it for coins
	level.add_child(home_choc)
	home_choc.setup(self, level)
	home_choc.home_fun = true
	var ch2: Array = ChocoFountains.home_spot(level, keep_off)
	if ch2.size() == 1:
		home_choc.add(ch2[0], ChocoFountains.RING)
		keep_off.append(ch2[0])
	home_prism = Prisms.new()   # the RAINBOW PRISM: gleam it for coins
	level.add_child(home_prism)
	home_prism.setup(self, level)
	home_prism.home_fun = true
	var pr2: Array = Prisms.home_spot(level, keep_off)
	if pr2.size() == 1:
		home_prism.add(pr2[0], Prisms.RING)
		keep_off.append(pr2[0])
	home_ffly = FireflyJars.new()   # the FIREFLY JAR: open it for coins
	level.add_child(home_ffly)
	home_ffly.setup(self, level)
	home_ffly.home_fun = true
	var ff2: Array = FireflyJars.home_spot(level, keep_off)
	if ff2.size() == 1:
		home_ffly.add(ff2[0], FireflyJars.RING)
		keep_off.append(ff2[0])
	home_yarn = YarnBalls.new()   # the YARN BALL: tangle it for coins
	level.add_child(home_yarn)
	home_yarn.setup(self, level)
	home_yarn.home_fun = true
	var yb2: Array = YarnBalls.home_spot(level, keep_off)
	if yb2.size() == 1:
		home_yarn.add(yb2[0], YarnBalls.RING)
		keep_off.append(yb2[0])
	home_prop = Propellers.new()   # the PROPELLER: whirl it for coins
	level.add_child(home_prop)
	home_prop.setup(self, level)
	home_prop.home_fun = true
	var pp2: Array = Propellers.home_spot(level, keep_off)
	if pp2.size() == 1:
		home_prop.add(pp2[0], Propellers.RING)
		keep_off.append(pp2[0])
	home_gum = Gumballs.new()   # the GUMBALL MACHINE: pop it for coins
	level.add_child(home_gum)
	home_gum.setup(self, level)
	home_gum.home_fun = true
	var gm2: Array = Gumballs.home_spot(level, keep_off)
	if gm2.size() == 1:
		home_gum.add(gm2[0], Gumballs.RING)
		keep_off.append(gm2[0])
	home_frog = BigFrogs.new()   # the BIG FROG: ribbit it for coins
	level.add_child(home_frog)
	home_frog.setup(self, level)
	home_frog.home_fun = true
	var fg2: Array = BigFrogs.home_spot(level, keep_off)
	if fg2.size() == 1:
		home_frog.add(fg2[0], BigFrogs.RING)
		keep_off.append(fg2[0])
	home_toast = Toasters.new()   # the TOASTER: pop it for coins
	level.add_child(home_toast)
	home_toast.setup(self, level)
	home_toast.home_fun = true
	var tt2: Array = Toasters.home_spot(level, keep_off)
	if tt2.size() == 1:
		home_toast.add(tt2[0], Toasters.RING)
		keep_off.append(tt2[0])
	home_till = CashRegs.new()   # the CASH REGISTER: ching it for coins
	level.add_child(home_till)
	home_till.setup(self, level)
	home_till.home_fun = true
	var cr2: Array = CashRegs.home_spot(level, keep_off)
	if cr2.size() == 1:
		home_till.add(cr2[0], CashRegs.RING)
		keep_off.append(cr2[0])
	home_school = SchoolBells.new()   # the SCHOOL BELL: ring it for coins
	level.add_child(home_school)
	home_school.setup(self, level)
	home_school.home_fun = true
	var sy2: Array = SchoolBells.home_spot(level, keep_off)
	if sy2.size() == 1:
		home_school.add(sy2[0], SchoolBells.RING)
		keep_off.append(sy2[0])
	home_kaboom = BombBarrels.new()   # the BLUE BOMB BARREL: blow it up for coins
	level.add_child(home_kaboom)
	home_kaboom.setup(self, level)
	home_kaboom.home_fun = true
	var bf2: Array = BombBarrels.home_spot(level, keep_off)
	if bf2.size() == 1:
		home_kaboom.add(bf2[0], BombBarrels.RING)
		keep_off.append(bf2[0])
	home_warp = WarpPipes.new()   # the WARP PIPE: bloop it for coins
	level.add_child(home_warp)
	home_warp.setup(self, level)
	home_warp.home_fun = true
	var pl2: Array = WarpPipes.home_spot(level, keep_off)
	if pl2.size() == 1:
		home_warp.add(pl2[0], WarpPipes.RING)
		keep_off.append(pl2[0])
	home_wash = Washers.new()   # the WASHING MACHINE: spin it for coins
	level.add_child(home_wash)
	home_wash.setup(self, level)
	home_wash.home_fun = true
	var ld2: Array = Washers.home_spot(level, keep_off)
	if ld2.size() == 1:
		home_wash.add(ld2[0], Washers.RING)
		keep_off.append(ld2[0])
	home_drizzle = RainClouds.new()   # the RAIN CLOUD: poke it for coins
	level.add_child(home_drizzle)
	home_drizzle.setup(self, level)
	home_drizzle.home_fun = true
	var rd2: Array = RainClouds.home_spot(level, keep_off)
	if rd2.size() == 1:
		home_drizzle.add(rd2[0], RainClouds.RING)
		keep_off.append(rd2[0])
	home_fore = GolfTees.new()   # the GIANT GOLF BALL: tap it for coins
	level.add_child(home_fore)
	home_fore.setup(self, level)
	home_fore.home_fun = true
	var mg2: Array = GolfTees.home_spot(level, keep_off)
	if mg2.size() == 1:
		home_fore.add(mg2[0], GolfTees.RING)
		keep_off.append(mg2[0])
	home_splat = SnowCannons.new()   # the SNOWBALL CANNON: fire it for coins
	level.add_child(home_splat)
	home_splat.setup(self, level)
	home_splat.home_fun = true
	var sf2: Array = SnowCannons.home_spot(level, keep_off)
	if sf2.size() == 1:
		home_splat.add(sf2[0], SnowCannons.RING)
		keep_off.append(sf2[0])
	home_achoo = SneezeFlowers.new()   # the SNEEZE FLOWER: tickle it for coins
	level.add_child(home_achoo)
	home_achoo.setup(self, level)
	home_achoo.home_fun = true
	var sg2: Array = SneezeFlowers.home_spot(level, keep_off)
	if sg2.size() == 1:
		home_achoo.add(sg2[0], SneezeFlowers.RING)
		keep_off.append(sg2[0])
	home_coconut = CoconutPalms.new()   # the COCONUT PALM: shake it for coins
	level.add_child(home_coconut)
	home_coconut.setup(self, level)
	home_coconut.home_fun = true
	var tk2: Array = CoconutPalms.home_spot(level, keep_off)
	if tk2.size() == 1:
		home_coconut.add(tk2[0], CoconutPalms.RING)
		keep_off.append(tk2[0])
	home_sizzle = Grills.new()   # the BURGER GRILL: sizzle it for coins
	level.add_child(home_sizzle)
	home_sizzle.setup(self, level)
	home_sizzle.home_fun = true
	var dn2: Array = Grills.home_spot(level, keep_off)
	if dn2.size() == 1:
		home_sizzle.add(dn2[0], Grills.RING)
		keep_off.append(dn2[0])
	home_noodly = SpaghettiPots.new()   # the SPAGHETTI POT: slurp it for coins
	level.add_child(home_noodly)
	home_noodly.setup(self, level)
	home_noodly.home_fun = true
	var nd2: Array = SpaghettiPots.home_spot(level, keep_off)
	if nd2.size() == 1:
		home_noodly.add(nd2[0], SpaghettiPots.RING)
		keep_off.append(nd2[0])
	home_ploop = BigPlungers.new()   # the GIANT PLUNGER: ploop it for coins
	level.add_child(home_ploop)
	home_ploop.setup(self, level)
	home_ploop.home_fun = true
	var pt2: Array = BigPlungers.home_spot(level, keep_off)
	if pt2.size() == 1:
		home_ploop.add(pt2[0], BigPlungers.RING)
		keep_off.append(pt2[0])
	home_lumo = Lighthouses.new()   # the LIGHTHOUSE: light it up for coins
	level.add_child(home_lumo)
	home_lumo.setup(self, level)
	home_lumo.home_fun = true
	var lh2: Array = Lighthouses.home_spot(level, keep_off)
	if lh2.size() == 1:
		home_lumo.add(lh2[0], Lighthouses.RING)
		keep_off.append(lh2[0])
	home_spicy = HotSauces.new()   # the HOT SAUCE BOTTLE: whoosh it for coins
	level.add_child(home_spicy)
	home_spicy.setup(self, level)
	home_spicy.home_fun = true
	var tf2: Array = HotSauces.home_spot(level, keep_off)
	if tf2.size() == 1:
		home_spicy.add(tf2[0], HotSauces.RING)
		keep_off.append(tf2[0])
	home_poppity = PopcornMachines.new()   # the POPCORN MACHINE: pop it for coins
	level.add_child(home_poppity)
	home_poppity.setup(self, level)
	home_poppity.home_fun = true
	var pc2: Array = PopcornMachines.home_spot(level, keep_off)
	if pc2.size() == 1:
		home_poppity.add(pc2[0], PopcornMachines.RING)
		keep_off.append(pc2[0])
	home_boingo = AirPumps.new()   # the AIR PUMP: puff it for coins
	level.add_child(home_boingo)
	home_boingo.setup(self, level)
	home_boingo.home_fun = true
	var bc2: Array = AirPumps.home_spot(level, keep_off)
	if bc2.size() == 1:
		home_boingo.add(bc2[0], AirPumps.RING)
		keep_off.append(bc2[0])
	_far_hide_home_games()
	_make_movie_tv()
	if not "intro" in scenes_seen:
		play_scene("intro")
	elif not new_friends().is_empty():
		announce_friends()
	elif mecha_ready():
		ask_mecha()
	else:
		maybe_funny()


# ------------------------------------------------------------------ cutscenes and MOVIES
## Plays a cutscene; when it ends the game goes back to `back` (default: the state now).
## Returns false (and plays nothing) when scenes are switched off (tests, the robot).
func play_scene(id: String, back := "") -> bool:
	if not Cutscene.enabled or bot or cutscene != null:
		return false
	scene_back = back if back != "" else state
	state = "scene"
	hud.message_t = 0
	cutscene = Cutscene.new()
	add_child(cutscene)
	cutscene.start(self, id)
	return true


func _scene_done(id: String) -> void:
	if not id in scenes_seen:
		scenes_seen.append(id)
	if cutscene:
		cutscene.queue_free()
		cutscene = null
	state = scene_back
	if id == "heart" and identity.heart_complete() and not identity.golden:   # the TEAM HEART finale
		identity.finish_heart()
	if state == "movies":
		return
	if level.open:
		cam_focus = leader().position + Vector3(0, 1.4, 0)
	if state == "home":
		save_game(false)
		play_music("cozy")
	elif state == "play":
		if id == "krag":
			if is_instance_valid(boss):
				hud.say(boss.boss_name() + "!", Bosses.INFO.get(boss.kind, {}).get("hint", "Stomp him!"), 2.8)
			play_music("boss")
		elif id == "victory":
			hud.say("HOORAY!", "Touch the flag to finish the world!", 2.8)
			play_music(world_info().song)
		elif id == "intro":
			play_music(world_info().song)


## Sometimes (not too often) a funny little scene plays: at home, or after a star.
func maybe_funny(chance := 0.3) -> void:
	if not Cutscene.enabled or bot or cutscene != null or not (state in ["home", "play"]):
		return
	if Time.get_ticks_msec() - Cutscene.last_funny_ms < 90000 or randf() > chance:
		return
	var l := leader()
	if not l.on_floor:
		return
	for d in [Vector2(-2.5, 0), Vector2(2.5, 0), Vector2(0, 1.5), Vector2(-4, 1), Vector2(3, -4)]:
		var g := level.ground_below(l.position.x + d.x, l.position.z + d.y, l.position.y + 3)
		if absf(g - l.position.y) > 0.6:
			return   # not flat enough here for a little show
	var pool := []
	for id in Cutscene.FUNNY:
		if id != Cutscene.last_funny:
			pool.append(id)
	var pick: String = pool.pick_random()
	Cutscene.last_funny = pick
	Cutscene.last_funny_ms = Time.get_ticks_msec()
	play_scene(pick)


## The MOVIES TV at home (any TV you place works too).
func _make_movie_tv() -> void:
	var tv: Node3D
	if Look.toy:
		tv = Decor.model("tv")
		tv.position = MOVIE_SPOT
		tv.rotation.y = 0
		level.add_child(tv)
	else:
		tv = level.paper("decor_tv", MOVIE_SPOT, 1.0)
	var label := Label3D.new()
	label.text = "MOVIES"
	label.font_size = 44
	label.outline_size = 12
	label.pixel_size = 0.008
	label.modulate = Color("ffd23a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = MOVIE_SPOT + Vector3(0, 2.1, 0)
	level.add_child(label)


func near_tv() -> bool:
	if home == null or home.mode != "":
		return false
	var p := leader().position
	if Vector2(p.x - MOVIE_SPOT.x, p.z - MOVIE_SPOT.z).length() < 2.6:
		return true
	for c in home.decor:
		if home.decor[c].id == "tv" and Vector3(c).distance_to(p) < 2.6:
			return true
	return false


func open_movies() -> void:
	state = "movies"
	movie_sel = 0
	sfx("swap", -6)


func movie_pick(i: int) -> void:
	var id: String = Cutscene.ORDER[i]
	if id in scenes_seen:
		play_scene(id, "movies")
	else:
		sfx("bonk", -6)


func scene_tap() -> void:
	if cutscene and cutscene.t > 1.0:
		cutscene.finish()


# ------------------------------------------------------------------ the WORKSHOP (gear, workshop.gd)
func max_hearts() -> int:
	return MAX_HEARTS + Workshop.level(self, "heart")


func open_workshop() -> void:
	state = "workshop"
	sfx("item", -4)
	note("workshop")


func close_workshop() -> void:
	state = "home"
	var l := leader()
	l.position = home.workshop_door()
	l.vel = Vector3.ZERO
	follower().position = l.position + Vector3(-1.2, 0.3, 0.8)


# ------------------------------------------------------------------ the BOSS ARENA (bossgate.gd)
func open_bossgate() -> void:
	state = "bossgate"
	sfx("item", -4)
	note("boss arena")


func close_bossgate() -> void:
	state = "home"
	var l := leader()
	l.position = home.bossgate_door()
	l.vel = Vector3.ZERO
	follower().position = l.position + Vector3(-1.2, 0.3, 0.8)


# ------------------------------------------------------------------ the GARDEN (garden.gd)
func open_garden() -> void:
	state = "garden"
	sfx("item", -4)
	note("garden")
	garden_msg_t = 0.0


func close_garden() -> void:
	state = "home"
	var l := leader()
	l.position = home.garden_door()
	l.vel = Vector3.ZERO
	follower().position = l.position + Vector3(1.2, 0.3, -0.6)
	home.garden_t = 0.0
	save_game(false)


# ------------------------------------------------------------------ FISHING at the lake (fishing.gd)
func open_fishing() -> void:
	state = "fishing"
	sfx("item", -4)
	note("fishing")
	Fishing.start(self)


func close_fishing() -> void:
	state = "home"
	var l := leader()
	l.position = home.dock_back()
	l.vel = Vector3.ZERO
	follower().position = l.position + Vector3(1.2, 0.3, 0.6)
	save_game(false)


# ------------------------------------------------------------------ the ARCADE (mini games)
func open_arcade() -> void:
	state = "arcade"
	sfx("item", -4)
	note("arcade")


func close_arcade() -> void:
	state = "home"
	var l := leader()
	l.position = home.arcade_door()
	l.vel = Vector3.ZERO
	follower().position = l.position + Vector3(-1.2, 0.3, 0.8)


func start_minigame(id: String) -> void:
	if id == "kart":
		start_kart("home")
		return
	if MiniGames.info(id).is_empty():
		return
	note("mini game " + id)
	follower().visible = false
	follower().shadow.visible = false
	minigames = MiniGames.new()
	add_child(minigames)
	state = "minigame"
	minigames.start(self, id)
	hud.say(minigames.title(), MiniGames.info(id).vs, 2.0)


# ------------------------------------------------------------------ MECHA KRAG ATTACKS (home)
## He can come once 3 worlds are cleared: the first time for sure, then now and then.
func mecha_ready() -> bool:
	if bot or not Cutscene.enabled or slot <= 0 or cleared_w.size() < 3:
		return false
	if mecha_beaten == 0:
		return true
	if mecha_cool > 0:
		mecha_cool -= 1
		return false
	return randf() < 0.35


## "MECHA KRAG IS COMING!" - FIGHT! or NOT NOW.
func ask_mecha() -> void:
	state = "mecha_ask"
	sfx("alert")
	note("mecha krag?")


func decline_mecha() -> void:
	state = "home"
	mecha_cool = 3
	hud.say("PHEW!", "Mecha Krag flew away... for now.", 2.0)
	save_game(false)


func start_mecha() -> void:
	note("mecha krag")
	state = "home"
	home.mode = ""
	flying = false
	mecha = MechaKrag.new()
	level.add_child(mecha)
	mecha.setup(self, level, leader().position)
	cam_yaw = atan2(leader().position.x - mecha.stop.x, leader().position.z - mecha.stop.z)
	cam_pitch = 0.3


## He's beaten: trophy unlocked, coins already paid; tidy up and save.
func mecha_done() -> void:
	mecha_cool = 4
	save_game(false)
	var m := mecha
	mecha = null
	if m:
		m.cleanup()


# ------------------------------------------------------------------ RAINBOW ROAD (kart race)
## Starts the kart race. It's built far away, so it works from the sky map or the home.
func start_kart(from: String) -> void:
	note("rainbow road")
	kart = KartRace.new()
	add_child(kart)
	state = "kart"
	kart.start(self, from)


## The race is over (or you quit with pause): prize, then back where you came from.
func kart_done(quit := false) -> void:
	if kart == null:
		return
	var from: String = kart.back
	var got := 0
	if not quit:
		got = kart.prize
		coins += got
		if kart.star_won:
			kart_star = true
		if kart.place > 0 and (kart_best == 0 or kart.place < kart_best):
			kart_best = kart.place
	kart.cleanup()
	kart = null
	if from == "home":
		close_arcade()
		cam_focus = leader().position + Vector3(0, 1.4, 0)
		play_music("cozy")
	elif from == "map":
		state = "map"
		if sky:
			sky.refresh()
		play_music("theme")
	else:
		state = from
	if got > 0:
		hud.say("+%d COINS!" % got, "RAINBOW CUP won! It's in DECOR now." if kart_star and not quit and got >= KartRace.PRIZES[0] else "Great race!", 2.4)
	save_game(false)


## A mini game is over: win the prize, back home outside the ARCADE door.
func minigame_done(prize: int) -> void:
	coins += prize
	if minigames:
		minigames.cleanup()
		minigames = null
	var f := follower()
	f.visible = true
	close_arcade()
	cam_focus = leader().position + Vector3(0, 1.4, 0)
	cam_yaw = 0.0
	play_music("cozy")
	if prize > 0:
		hud.say("+%d COINS!" % prize, "Thanks for playing!", 2.0)
	save_game(false)


func _step_home(dt: float) -> void:
	if pause_pressed:
		_pause("home")
		return
	play_t += dt
	hurt_t = maxf(0, hurt_t - dt)
	_turn_camera(dt)
	var attacked: bool = mecha != null and mecha.active
	if attacked:   # MECHA KRAG: no building now, ACTION grabs / throws his dud missiles
		taps.erase("build")
		taps.erase("decor")
		taps.erase("partner")
		home.mode = ""
		mecha.step(dt)
		if (action_pressed or taps.has("action")) and mecha.on_action():
			action_pressed = false
		elif taps.has("action"):
			action_pressed = true   # ACTION does the hero's own move (ground pound...)
	if taps.has("build"):
		home.mode = "" if home.mode == "build" else "build"
		sfx("swap", -6)
	if taps.has("decor"):
		home.mode = "" if home.mode == "decor" else "decor"
		sfx("swap", -6)
	if taps.has("done"):
		home.mode = ""
		save_game(false)
		sfx("heart", -6)
	if taps.has("fly") or Input.is_action_just_pressed("fly"):
		set_flying(not flying)
	if taps.has("movies"):
		open_movies()
		return
	if taps.has("fireworks"):
		launch_fireworks()
	if taps.has("sleep"):
		sleep_till_morning()
	if taps.has("partner"):   # the TEAM button (2 heroes + 1 partner)
		open_team("home")
		return
	if identity.home_taps(taps):   # the TEAM PLAZA: QUESTS / CHEST / HEART / BUDDIES
		return
	if swap_pressed:
		do_swap()
	# building: the middle of the screen aims; a quick tap places where you tapped,
	# holding a finger on a block breaks it. Controller: ACTION places, SUPER removes.
	if home.mode != "":
		var vs := get_viewport().get_visible_rect().size
		_aim_at(vs * 0.5)
		if taps.has("place") or action_pressed:
			home.place()
		if taps.has("remove") or super_pressed:
			home.remove()
		if taps.has("rotate"):
			home.rotate_front()
		if taps.has("paint"):
			home.paint_front()
		for p in hud.world_taps:
			_aim_at(p)
			home.place()
		if hud.hold_pos.x >= 0:
			break_t -= dt
			if break_t <= 0:
				break_t = 0.3
				_aim_at(hud.hold_pos)
				home.remove()
		else:
			break_t = 0.0
		if hud.world_taps.size() > 0 or hud.hold_pos.x >= 0:
			_aim_at(vs * 0.5)   # back to showing the middle of the screen
		action_pressed = false
	else:
		home.ghost.visible = false
		home.outline.visible = false
		if Input.is_action_just_pressed("action") and not attacked:
			home.mode = "build"
	hud.world_taps.clear()
	_update_leader(leader(), dt)
	_update_follower(follower(), dt)
	if home.mode == "" and not flying and not attacked and home.at_arcade(leader().position) and play_t > 0.8:
		open_arcade()
		return
	if home.mode == "" and not flying and not attacked and home.at_workshop(leader().position) and play_t > 0.8:
		open_workshop()
		return
	if home.mode == "" and not flying and not attacked and home.at_bossgate(leader().position) and play_t > 0.8:
		open_bossgate()
		return
	home.garden_step(self, dt)
	if bunny and is_instance_valid(bunny) and not attacked:
		bunny.step(dt)
	if race and is_instance_valid(race) and not attacked:
		race.step(dt)
	if not attacked:
		for one in pets:
			if is_instance_valid(one):
				one.step(dt)
	if home_cannon and is_instance_valid(home_cannon) and not attacked and not (race and race.racing()):
		home_cannon.step(dt)
	if treasure and is_instance_valid(treasure) and not attacked and not (race and race.racing()):
		treasure.step(dt)
	if wheel and is_instance_valid(wheel) and not attacked and not (race and race.racing()):
		wheel.step(dt)
	if alley and is_instance_valid(alley) and not attacked and not (race and race.racing()):
		alley.step(dt)
	if goal_kick and is_instance_valid(goal_kick) and not attacked and not (race and race.racing()):
		goal_kick.step(dt)
	if bop and is_instance_valid(bop) and not attacked and not (race and race.racing()):
		bop.step(dt)
	if home_toys and is_instance_valid(home_toys):
		home_toys.step(dt)
	if sky_train and is_instance_valid(sky_train) and not attacked and not (race and race.racing()) and not home_cannon.inside and home_cannon.fly_t < 0:
		sky_train.step(dt)
	if home_bumpers and is_instance_valid(home_bumpers) and home.mode == "" and not attacked and not (race and race.racing()) and not home_cannon.inside and home_cannon.fly_t < 0 and not (sky_train and sky_train.riding):
		home_bumpers.step(dt)
		if home_pucks and is_instance_valid(home_pucks):
			home_pucks.step(dt)
		if home_dominoes and is_instance_valid(home_dominoes):
			home_dominoes.step(dt)
		if home_seesaws and is_instance_valid(home_seesaws):
			home_seesaws.step(dt)
		if home_bubbler and is_instance_valid(home_bubbler):
			home_bubbler.step(dt)
		if home_puncher and is_instance_valid(home_puncher):
			home_puncher.step(dt)
		if home_gong and is_instance_valid(home_gong):
			home_gong.step(dt)
		if home_fan and is_instance_valid(home_fan):
			home_fan.step(dt)
		if home_magnet and is_instance_valid(home_magnet):
			home_magnet.step(dt)
		if home_sprinkler and is_instance_valid(home_sprinkler):
			home_sprinkler.step(dt)
		if home_orb and is_instance_valid(home_orb):
			home_orb.step(dt)
		if home_drum and is_instance_valid(home_drum):
			home_drum.step(dt)
		if home_clam and is_instance_valid(home_clam):
			home_clam.step(dt)
		if home_lull and is_instance_valid(home_lull):
			home_lull.step(dt)
		if home_popper and is_instance_valid(home_popper):
			home_popper.step(dt)
		if home_shroom and is_instance_valid(home_shroom):
			home_shroom.step(dt)
		if home_cone and is_instance_valid(home_cone):
			home_cone.step(dt)
		if home_bucket and is_instance_valid(home_bucket):
			home_bucket.step(dt)
		if home_ufo and is_instance_valid(home_ufo):
			home_ufo.step(dt)
		if home_oven and is_instance_valid(home_oven):
			home_oven.step(dt)
		if home_jar and is_instance_valid(home_jar):
			home_jar.step(dt)
		if home_egg and is_instance_valid(home_egg):
			home_egg.step(dt)
		if home_beacon and is_instance_valid(home_beacon):
			home_beacon.step(dt)
		if home_coil and is_instance_valid(home_coil):
			home_coil.step(dt)
		if home_boombox and is_instance_valid(home_boombox):
			home_boombox.step(dt)
		if home_horn and is_instance_valid(home_horn):
			home_horn.step(dt)
		if home_goo and is_instance_valid(home_goo):
			home_goo.step(dt)
		if home_flash and is_instance_valid(home_flash):
			home_flash.step(dt)
		if home_hose and is_instance_valid(home_hose):
			home_hose.step(dt)
		if home_jack and is_instance_valid(home_jack):
			home_jack.step(dt)
		if home_nut and is_instance_valid(home_nut):
			home_nut.step(dt)
		if home_flour and is_instance_valid(home_flour):
			home_flour.step(dt)
		if home_glim and is_instance_valid(home_glim):
			home_glim.step(dt)
		if home_pup and is_instance_valid(home_pup):
			home_pup.step(dt)
		if home_cop and is_instance_valid(home_cop):
			home_cop.step(dt)
		if home_zoom and is_instance_valid(home_zoom):
			home_zoom.step(dt)
		if home_camp and is_instance_valid(home_camp):
			home_camp.step(dt)
		if home_bell and is_instance_valid(home_bell):
			home_bell.step(dt)
		if home_book and is_instance_valid(home_book):
			home_book.step(dt)
		if home_hat and is_instance_valid(home_hat):
			home_hat.step(dt)
		if home_cup and is_instance_valid(home_cup):
			home_cup.step(dt)
		if home_sonar and is_instance_valid(home_sonar):
			home_sonar.step(dt)
		if home_tele and is_instance_valid(home_tele):
			home_tele.step(dt)
		if home_btn and is_instance_valid(home_btn):
			home_btn.step(dt)
		if home_choc and is_instance_valid(home_choc):
			home_choc.step(dt)
		if home_prism and is_instance_valid(home_prism):
			home_prism.step(dt)
		if home_ffly and is_instance_valid(home_ffly):
			home_ffly.step(dt)
		if home_yarn and is_instance_valid(home_yarn):
			home_yarn.step(dt)
		if home_prop and is_instance_valid(home_prop):
			home_prop.step(dt)
		if home_gum and is_instance_valid(home_gum):
			home_gum.step(dt)
		if home_frog and is_instance_valid(home_frog):
			home_frog.step(dt)
		if home_toast and is_instance_valid(home_toast):
			home_toast.step(dt)
		if home_till and is_instance_valid(home_till):
			home_till.step(dt)
		if home_school and is_instance_valid(home_school):
			home_school.step(dt)
		if home_kaboom and is_instance_valid(home_kaboom):
			home_kaboom.step(dt)
		if home_warp and is_instance_valid(home_warp):
			home_warp.step(dt)
		if home_wash and is_instance_valid(home_wash):
			home_wash.step(dt)
		if home_drizzle and is_instance_valid(home_drizzle):
			home_drizzle.step(dt)
		if home_fore and is_instance_valid(home_fore):
			home_fore.step(dt)
		if home_splat and is_instance_valid(home_splat):
			home_splat.step(dt)
		if home_achoo and is_instance_valid(home_achoo):
			home_achoo.step(dt)
		if home_coconut and is_instance_valid(home_coconut):
			home_coconut.step(dt)
		if home_sizzle and is_instance_valid(home_sizzle):
			home_sizzle.step(dt)
		if home_noodly and is_instance_valid(home_noodly):
			home_noodly.step(dt)
		if home_ploop and is_instance_valid(home_ploop):
			home_ploop.step(dt)
		if home_lumo and is_instance_valid(home_lumo):
			home_lumo.step(dt)
		if home_spicy and is_instance_valid(home_spicy):
			home_spicy.step(dt)
		if home_poppity and is_instance_valid(home_poppity):
			home_poppity.step(dt)
		if home_boingo and is_instance_valid(home_boingo):
			home_boingo.step(dt)
	if home.mode == "" and not flying and not attacked and home.at_garden(leader().position) and play_t > 0.8:
		open_garden()
		return
	if home.mode == "" and not flying and not attacked and home.at_dock(leader().position) and play_t > 0.8:
		open_fishing()
		return
	if home.mode == "" and not flying and home.at_portal(leader().position) and play_t > 0.8:
		note("taking off")
		sfx("item")
		save_game(false)
		Boot.from_level = "home"
		go("map", slot)
		return
	_update_home_camera(dt)


## Points the building aim through a spot on the screen.
func _aim_at(p: Vector2) -> void:
	home.aim_ray(cam.project_ray_origin(p), cam.project_ray_normal(p), leader())


func set_flying(on: bool) -> void:
	flying = on
	sfx("swap" if on else "heart", -6)
	if on:
		leader().vel.y = 6.0
		hud.say("FLYING!", "Hold UP to go higher, DOWN to go lower", 1.8)


## Drag on the right side of the screen (or the right stick) to turn the camera.
func _turn_camera(dt: float) -> void:
	var look: Vector2 = hud.look_delta * 0.0065
	hud.look_delta = Vector2.ZERO
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		var r := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(pads[0], JOY_AXIS_RIGHT_Y))
		if r.length() > 0.2:
			look += r * dt * 2.6
	cam_yaw -= look.x
	cam_pitch = clampf(cam_pitch + look.y, -0.25, 1.35)
	Actor.view_right = Vector3.RIGHT.rotated(Vector3.UP, cam_yaw)
	Actor.view_back = Vector3.BACK.rotated(Vector3.UP, cam_yaw)


## The home camera: behind the hero, turned by cam_yaw / cam_pitch, pulled in when
## a wall is in the way. While building it looks a little over the shoulder.
func _update_home_camera(dt: float) -> void:
	var l := leader()
	var building: bool = home != null and home.mode != ""
	var dist := 6.5 if building else 8.0
	var want := l.position + Vector3(0, 1.4, 0)
	if building:
		want += Actor.view_right * 0.9
	if state == "title" or state == "loading" or state == "slots" or state == "partner":   # a slow turn around the start
		cam_yaw += dt * 0.08
		cam_pitch = 0.32
		dist = 13.0
		want = level.start_pos + Vector3(0, 2.0, 0)
	if boss_on and not boss_done:
		dist = 10.0
		var b := boss.position if is_instance_valid(boss) else want
		want = want.lerp(Vector3(b.x, want.y, b.z), 0.3)
	if mecha and mecha.active and state == "home":   # pull back and look up so the giant robot fits
		var fr: Array = mecha.framing()
		dist = fr[0]
		want = want.lerp(mecha.focus(), fr[1])
		if hud.look_delta == Vector2.ZERO:
			cam_pitch = lerpf(cam_pitch, fr[2], 1 - exp(-dt * 2.0))
	if not building and state in ["play", "home"]:   # look a little ahead of where you run
		var hv := Vector3(l.vel.x, 0, l.vel.z) * 0.16
		_look_ahead = _look_ahead.lerp(hv.limit_length(1.6), 1 - exp(-dt * 2.5))
		want += _look_ahead
	cam_focus = cam_focus.lerp(want, 1 - exp(-dt * 10))
	# the distance eases in and out (a gentle zoom out when a boss shows up)
	_cam_dist = dist if _cam_dist < 0 or state in ["title", "loading", "slots", "partner"] else lerpf(_cam_dist, dist, 1 - exp(-dt * 2.5))
	dist = _cam_dist
	var back := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	var d := dist
	var step := 0.25
	var t := 0.6
	while t < dist:   # stop in front of a wall instead of going through it
		var q := cam_focus + back * t
		if level.solid(floori(q.x), floori(q.y), floori(q.z)) and q.y > 0:
			d = maxf(t - 0.35, 0.8)
			break
		t += step
	cam.position = cam_focus + back * d
	cam.look_at(cam_focus, Vector3.UP)


## The rocket landed on an island.
func land_on(id: String) -> void:
	save_game(false)
	if id == "rainbow":
		start_kart("map")
		return
	if id == "home":
		go("home", slot)
	else:
		Boot.level = id
		go("level", slot)


func _step_map(dt: float) -> void:
	if pause_pressed:
		_pause("map")
		return
	play_t += dt
	var land_tap: bool = taps.has("land") or jump_pressed or action_pressed
	if land_tap:
		sky.land()
	sky.step(dt, move_vec, sprinting)
	var r := sky.rocket.position
	cam_focus = cam_focus.lerp(r, 1 - exp(-dt * 4))
	cam.position = cam_focus + Vector3(0, 7.5, 12.5)
	cam.look_at(cam_focus + Vector3(0, -1.5, 0), Vector3.UP)


func _pause(from: String) -> void:
	paused_from = from
	state = "paused"
	pause_sel = 0
	save_note_t = 0


func _setup_input() -> void:
	var keys := {"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D], "up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
		"jump": [KEY_SPACE, KEY_K], "action": [KEY_X, KEY_J], "swap": [KEY_C, KEY_L], "super": [KEY_V, KEY_I], "pause": [KEY_ESCAPE, KEY_P],
		"sprint": [KEY_SHIFT, KEY_SEMICOLON], "fly": [KEY_F], "sink": [KEY_Q], "mega": [KEY_M]}
	var pads := {"jump": JOY_BUTTON_A, "action": JOY_BUTTON_B, "swap": JOY_BUTTON_X, "super": JOY_BUTTON_Y, "pause": JOY_BUTTON_START,
		"left": JOY_BUTTON_DPAD_LEFT, "right": JOY_BUTTON_DPAD_RIGHT, "up": JOY_BUTTON_DPAD_UP, "down": JOY_BUTTON_DPAD_DOWN,
		"sprint": JOY_BUTTON_RIGHT_SHOULDER, "fly": JOY_BUTTON_LEFT_SHOULDER, "mega": JOY_BUTTON_LEFT_SHOULDER}
	for a in keys:
		if not InputMap.has_action(a):
			InputMap.add_action(a)
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
		if pads.has(a):
			var j := InputEventJoypadButton.new()
			j.button_index = pads[a]
			InputMap.action_add_event(a, j)


func _setup_world() -> void:
	var wi: Dictionary = Worlds.info(Boot.level if Boot.place in ["level", "bonus"] else "meadow")
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(wi.sky[0])
	sm.sky_horizon_color = Color(wi.sky[1])
	sm.ground_horizon_color = Color(wi.sky[1])
	sm.ground_bottom_color = Color(wi.sky[2])
	sm.sun_angle_max = 20
	sky.sky_material = sm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(wi.ambient)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color(wi.fog)
	env.fog_depth_begin = 28.0
	env.fog_depth_end = 140.0
	env.fog_density = 0.55
	if Boot.place in ["level", "bonus"]:
		env.fog_depth_begin = float(wi.get("fog_begin", 28.0))
		env.fog_depth_end = float(wi.get("fog_end", 140.0))
		env.fog_density = float(wi.get("fog_density", 0.55))
		grav = float(wi.get("gravity", 1.0))
	if Boot.place == "home":   # the big home: see your whole city
		env.fog_depth_begin = 50.0
		env.fog_depth_end = 200.0
		env.fog_density = 0.35
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 152, 0)   # from above and behind the camera, a bit to the left
	sun.light_color = Color(wi.sun)
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 30
	add_child(sun)
	sun_light = sun
	if Smooth.enabled:
		Smooth.load_step()
		Smooth.apply(self)
	cam = Camera3D.new()
	cam.fov = 50
	cam.far = 200
	add_child(cam)
	cam.current = true
	_setup_sky(env, sun, sm, wi)


## Day and night, weather and fireworks (sky.gd, weather.gd, fireworks.gd).
func _setup_sky(env: Environment, sun: DirectionalLight3D, sm: ProceduralSkyMaterial, wi: Dictionary) -> void:
	fireworks = Fireworks.new()
	add_child(fireworks)
	fireworks.setup(self)
	if not Boot.place in ["home", "level", "bonus"]:
		return
	daynight = DayNight.new()
	add_child(daynight)
	daynight.setup(self, env, sun, sm, wi, Boot.place)
	weather = Weather.new()
	add_child(weather)
	weather.setup(self, daynight, Boot.place)


func _step_sky(dt: float) -> void:
	# the kart race (out in space) and the arcade games have their own look: no rain or moon there
	var away := state in ["kart", "minigame", "arcade", "workshop", "fishing", "garden", "bossgate"]
	if daynight:
		daynight.set_away(away)
		if not away:
			daynight.step(dt)
	if weather:
		weather.set_away(away)
		if not away:
			weather.step(dt)
	if fireworks:
		fireworks.step(dt)


## Standing by the fireworks launcher at home.
func near_launcher() -> bool:
	if home == null or home.mode != "" or state != "home":
		return false
	var p := leader().position
	return Vector2(p.x - LAUNCHER_SPOT.x, p.z - LAUNCHER_SPOT.z).length() < 2.4


func launch_fireworks() -> void:
	if fireworks.busy():
		return
	fireworks.play_show_ahead("home")
	hud.say("FIREWORKS!", "Ooooh! Aaaah!", 2.0)


## SLEEP (home, at night): good morning!
func sleep_till_morning() -> void:
	if daynight == null:
		return
	daynight.sleep()
	sfx("heart", -4)
	hud.say("GOOD MORNING!", "Zzz... the sun is up!", 2.4)


## A little toy cannon for the fireworks, by the MOVIES TV.
func _make_launcher() -> void:
	var n := Node3D.new()
	level.add_child(n)
	n.position = LAUNCHER_SPOT
	var base := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(1.0, 0.5, 1.0)
	base.mesh = bm
	base.material_override = Toys.mat(Color("8a5a35"))
	base.position.y = 0.25
	n.add_child(base)
	for i in 3:
		var tube := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.radial_segments = 20
		cm.rings = 1
		cm.top_radius = 0.13
		cm.bottom_radius = 0.15
		cm.height = 0.8
		tube.mesh = cm
		tube.material_override = Toys.mat([Color("ff4f6d"), Color("54c8ff"), Color("ffd23a")][i])
		tube.position = Vector3(-0.28 + i * 0.28, 0.85, 0)
		tube.rotation.z = (i - 1) * -0.25
		n.add_child(tube)
	var label := Label3D.new()
	label.text = "FIREWORKS"
	label.font_size = 40
	label.outline_size = 10
	label.pixel_size = 0.008
	label.modulate = Color("ffd23a")
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = 1.9
	n.add_child(label)


func _setup_audio() -> void:
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		sfx_players.append(p)
	music = AudioStreamPlayer.new()
	music.volume_db = -7
	add_child(music)
	for v in DisplayServer.tts_get_voices():
		voice_list.append(VoiceCast.info(v))
	if voice_list.is_empty():
		return   # no voices (or no speech at all on this computer): everybody stays quiet
	for v in voice_list:   # (the first Italian / English voice, as before)
		if voice_it == "" and v.lang == "it":
			voice_it = v.id
		if voice_en == "" and v.lang == "en":
			voice_en = v.id
	voice_cast = VoiceCast.cast(voice_list, voice_banned)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_STARTED, _voice_started)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_ENDED, _voice_done)
	DisplayServer.tts_set_utterance_callback(DisplayServer.TTS_UTTERANCE_CANCELED, _voice_canceled)


func sfx(name: String, vol: float = 0.0) -> void:
	if not sfx_cache.has(name):
		sfx_cache[name] = load("res://sfx/%s.wav" % name) if ResourceLoader.exists("res://sfx/%s.wav" % name) else null
	if sfx_cache[name] == null:   # no such sound: stay quiet, never an error
		return
	for p in sfx_players:
		if not p.playing:
			p.stream = sfx_cache[name]
			p.volume_db = vol
			p.play()
			return


func play_music(name: String, loop := true) -> void:
	var s: AudioStreamOggVorbis = load("res://music/%s.ogg" % name)
	s.loop = loop
	music.stream = s
	music.play()


## Says a line in who's own voice (voices.gd picks a real person for everybody). A new line waits
## for one that only just began (so nobody is cut off after a word); otherwise it cuts in, so the
## voices never fall behind the game.
func speak(text: String, who: String) -> void:
	if bot or voice_cast.is_empty():
		return
	var line := VoiceCast.tidy(text)
	if line == "":
		return
	var c: Dictionary = voice_cast.get(VoiceCast.part_of(who), voice_cast.get("", {}))
	var v: String = c.get("id", "")
	if v == "":
		v = voice_en
	if v == "":
		return
	var now := Time.get_ticks_msec() / 1000.0
	var wait := DisplayServer.tts_is_speaking() and now - voice_line_t < 1.2 and voice_queued == 0
	if not wait:
		voice_queued = 0
	var id := voice_next
	voice_next += 1
	voice_lines[id] = [_voice_speaker(v), now, false]
	if voice_lines.size() > 20:   # (forget old lines)
		voice_lines.erase(voice_lines.keys()[0])
	if wait:
		voice_queued = id
	else:
		voice_line_t = now
	DisplayServer.tts_speak(line, v, 90, float(c.get("pitch", 1.0)), float(c.get("rate", 1.0)), id, not wait)
	_voice_check.call_deferred(id)


func _voice_speaker(v: String) -> String:
	return v   # the exact voice: a failed -network voice must not take its working -local twin with it


func _voice_started(id: int) -> void:
	if voice_lines.has(id):
		voice_lines[id][2] = true
	if id == voice_queued:
		voice_queued = 0
	voice_line_t = Time.get_ticks_msec() / 1000.0


func _voice_done(id: int) -> void:
	voice_lines.erase(id)
	if id == voice_queued:
		voice_queued = 0


## A line that never started (and wasn't cut off by a newer one) means its voice can't talk here
## (not downloaded, or an internet voice while offline): drop that voice and cast everyone again.
func _voice_canceled(id: int) -> void:
	if voice_lines.has(id) and not voice_lines[id][2] and voice_queued != id:
		var cut := false
		for k in voice_lines.keys():
			if k > id:
				cut = true   # a newer line cut it off: that's fine
		if not cut:
			_voice_failed(voice_lines[id][0])
	voice_lines.erase(id)
	if id == voice_queued:
		voice_queued = 0


func _voice_check(id: int) -> void:
	await get_tree().create_timer(3.0).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if voice_lines.has(id) and not voice_lines[id][2] and not DisplayServer.tts_is_speaking():
		_voice_failed(voice_lines[id][0])
		voice_lines.erase(id)


func _voice_failed(sp: String) -> void:
	if voice_banned.has(sp):
		return
	voice_banned[sp] = true
	voice_cast = VoiceCast.cast(voice_list, voice_banned)


# ------------------------------------------------------------------ who's who
func leader() -> Hero:
	return heroes.mon if control == "mon" else heroes[human]


func follower() -> Hero:
	return heroes[human] if control == "mon" else heroes.mon


func leader_name() -> String:
	return leader().who


func next_swap_name() -> String:
	if control == "mon":
		return heroes.rocco.who
	return heroes.blocky.who if human == "rocco" else "mon"


func action_label() -> String:
	if state == "kart":
		return "ITEM"
	if mecha and mecha.active and state == "home":
		var ml: String = mecha.label()
		if ml != "":
			return ml
	if open_play and open_play.extras and open_play.extras.riding and state == "play":
		return "TONGUE"
	if grab and state == "play":
		var gl: String = grab.label()
		if gl != "":
			return gl
	match leader().who:
		"rocco":
			return {"long": "LONG JUMP", "backflip": "BACKFLIP", "dive": "DIVE", "pound": "POUND", "blj": "BLJ!", "bljgo": "BLJ", "": "ACTION"}[_rocco_action_kind(leader())]
		"blocky":
			return "MINE"
		"alix":
			return "BOW" if _foe_ahead(leader(), 10.0) != null else "MINE"
	if Team.INFO.has(leader().who):
		return String(Team.info(leader().who).action)
	return Mons.LINES[mon_line].action


## The picture for a hero on menus ("rocco", "blocky" or "mon").
func face(who: String) -> String:
	if who == "mon":
		return Mons.face(heroes.mon.line, heroes.mon.stage)
	return who + "_idle"


func display_name(who: String) -> String:
	if who == "mon":
		return Mons.name_of(heroes.mon.line, heroes.mon.stage)
	if Team.INFO.has(who):
		return Team.name_of(who)
	return who.to_upper()


func mon_level(l: String = "") -> int:
	return Mons.level_of(int(mon_xp[mon_line if l == "" else l]))


func do_swap() -> void:
	note("SWAP")
	var l := leader()
	var p := l.position
	if control == "human" and human == "rocco":
		human = "blocky"
		heroes.rocco.visible = false
		heroes.rocco.shadow.visible = false
		_pop_in(heroes.blocky, p, heroes.rocco.facing)
		speak(String(Team.info(heroes.blocky.who).go), heroes.blocky.who)
	elif control == "human":
		control = "mon"
		speak(display_name("mon").capitalize() + "!", "mon")
	else:
		control = "human"
		var was := human
		human = "rocco"
		heroes[was].visible = false
		heroes[was].shadow.visible = false
		var f: Vector3 = heroes.mon.position
		_pop_in(heroes.rocco, heroes[was].position, heroes[was].facing)
		heroes.mon.position = f
		speak(String(Team.info(heroes.rocco.who).go), heroes.rocco.who)
	sfx("swap")
	fx.burst(leader().position + Vector3(0, 0.8, 0), Color.WHITE, 14, 4, 4)
	hud.say(display_name(leader_name()) + "!", "", 0.8)
	identity.on_swap()


func _pop_in(h: Hero, p: Vector3, f: Vector3) -> void:
	h.position = p
	if level.box_hit(p, h.hw, h.height) != null:
		h.position.y = ceilf(p.y) + 0.01
	h.vel = Vector3.ZERO
	h.facing = f
	h.visible = true
	h.squash = Vector2(0.2, 0.2)
	h.spin()


# ------------------------------------------------------------------ main loop
func _gather_input() -> void:
	var mv := hud.stick
	var k := Input.get_vector("left", "right", "up", "down")
	if k.length() > 0.1:
		mv = k
	var pads := Input.get_connected_joypads()
	if pads.size() > 0:
		var a := Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y))
		if a.length() > 0.2:
			mv = a
	move_vec = mv.limit_length(1.0)
	# SPRINT: push the thumb stick all the way to the edge (keyboard: Shift; controller: R1 or R2)
	var stick_tilt := hud.stick.length()
	if pads.size() > 0:
		stick_tilt = maxf(stick_tilt, Vector2(Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_X), Input.get_joy_axis(pads[0], JOY_AXIS_LEFT_Y)).length())
	var held_button := Input.is_action_pressed("sprint") or (pads.size() > 0 and Input.get_joy_axis(pads[0], JOY_AXIS_TRIGGER_RIGHT) > 0.5)
	if stick_tilt > 0.93:
		tilt_t += get_process_delta_time()
	else:
		tilt_t = 0.0
	sprinting = move_vec.length() > 0.3 and (tilt_t > 0.2 or held_button)
	jump_held = hud.is_held("jump") or Input.is_action_pressed("jump")
	jump_pressed = hud.pressed_now.has("jump") or Input.is_action_just_pressed("jump")
	action_pressed = hud.pressed_now.has("action") or Input.is_action_just_pressed("action")
	swap_pressed = hud.pressed_now.has("swap") or Input.is_action_just_pressed("swap")
	super_pressed = hud.pressed_now.has("super") or Input.is_action_just_pressed("super")
	pause_pressed = hud.pressed_now.has("pause") or Input.is_action_just_pressed("pause")
	taps = hud.pressed_now.duplicate()
	hud.pressed_now.clear()
	if bot:
		_bot_input()


func on_tap() -> void:
	match state:
		"title":
			open_slots()
		"clear":
			if clear_t > 1.5:
				_after_clear()


# ------------------------------------------------------------------ save files
func _after_clear() -> void:
	if slot > 0 and Cutscene.enabled and not bot and team_from != "done" and Team.unlocked(cleared_w).size() > 2:
		open_team("clear")   # pick the team for the next world (new friends show up here)
		return
	if slot > 0:
		Boot.from_level = level.world
		go("map", slot)
	else:
		get_tree().reload_current_scene()


# ------------------------------------------------------------------ TEAM: 2 heroes + 1 partner
## Puts these two heroes in the human slots (heroes.rocco = slot 1, heroes.blocky = slot 2).
func set_team(t: Array) -> void:
	team = [String(t[0]), String(t[1])]
	for i in 2:
		var h: Hero = heroes["rocco" if i == 0 else "blocky"]
		if h.who != team[i]:
			h.become(team[i])


## Friends unlocked by worlds cleared but not announced yet.
func new_friends() -> Array:
	var out := []
	for id in Team.unlocked(cleared_w):
		if not id in heroes_seen:
			out.append(id)
	return out


func announce_friends() -> void:
	var nf := new_friends()
	if nf.is_empty():
		return
	for id in nf:
		heroes_seen.append(id)
	var names := ", ".join(nf.map(func(x): return Team.name_of(x)))
	hud.say("NEW FRIEND UNLOCKED!", names + " can join the team! Tap TEAM.", 3.4)
	sfx("clear")
	speak(String(Team.info(nf[0]).hi), nf[0])
	save_game(state == "play")


func open_team(from: String) -> void:
	team_from = from
	team_sel = team.duplicate()
	team_cur = Team.ORDER.find(team[0])
	state = "team"
	if from == "clear":
		announce_friends()


## Tap a hero card: pick it (up to 2, in order) or un-pick it.
func team_tap(id: String) -> void:
	if not id in Team.unlocked(cleared_w):
		sfx("bonk", -4)
		hud.say("LOCKED", "Clear %d world%s to unlock %s!" % [Team.need(id), "s" if Team.need(id) > 1 else "", Team.name_of(id)], 1.8)
		return
	if id in team_sel:
		team_sel.erase(id)
	else:
		if team_sel.size() >= 2:
			team_sel.remove_at(1)
		team_sel.append(id)
		speak(String(Team.info(id).hi), id)
	sfx("swap", -6)


func team_partner() -> void:
	partner_from = "team"
	partner_sel = maxi(0, Mons.ORDER.find(mon_line))
	state = "partner"


func team_go() -> void:
	if team_sel.size() < 2:
		sfx("bonk", -4)
		hud.say("PICK 2 HEROES", "Tap two heroes for the team", 1.6)
		return
	var p := leader().position
	set_team(team_sel)
	sfx("item")
	if team_from == "clear":
		save_game(false)
		team_from = "done"
		_after_clear()
		return
	control = "human"
	human = "rocco"
	heroes.blocky.visible = false
	heroes.blocky.shadow.visible = false
	heroes.rocco.visible = true
	heroes.rocco.position = p
	state = "home"
	save_game(false)
	hud.say("TEAM READY!", "%s, %s and %s" % [Team.name_of(team[0]), Team.name_of(team[1]), display_name("mon")], 2.2)


func _step_team() -> void:
	var n := Team.ORDER.size()
	if Input.is_action_just_pressed("left"):
		team_cur = (team_cur + n - 1) % n
	if Input.is_action_just_pressed("right"):
		team_cur = (team_cur + 1) % n
	var cols: int = hud._team_cols()
	if cols < n and (Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down")):
		team_cur = (team_cur + cols) % n if team_cur < cols else team_cur - cols   # the other row
	if action_pressed:
		team_tap(Team.ORDER[team_cur])
	if Input.is_action_just_pressed("swap"):
		team_partner()
	elif jump_pressed:
		team_go()
	elif pause_pressed and team_from == "home":
		state = "home"


func open_slots() -> void:
	state = "slots"
	erase_armed = 0
	sfx("swap", -6)


func slot_pick(n: int) -> void:
	erase_armed = 0
	var d := Saves.read(n)
	if d.get("in_level", false):   # in the middle of a level: carry on with the same partner
		var w := String(d.get("level", "meadow"))
		if not w in Worlds.ORDER:
			w = "meadow"
		if w != level.world:
			Boot.level = w
			go("level", n)
			return
		start_game(n)
		_apply_save(d)
		return
	if not d.is_empty():   # an old file: straight to the home base
		go("home", n)
		return
	slot = n   # a new file: pick a partner first
	_apply_save(d)
	partner_from = "new"
	partner_sel = maxi(0, Mons.ORDER.find(mon_line))
	state = "partner"
	sfx("swap", -6)


## PICK YOUR PARTNER: tap once to look, again (or GO!) to start with it.
func partner_tap(i: int) -> void:
	if partner_sel == i:
		choose_partner(Mons.ORDER[i])
	else:
		partner_sel = i
		sfx("bonk", -8)


func choose_partner(l: String) -> void:
	set_partner(l)
	match partner_from:
		"team":
			state = "team"
		"home":
			state = "home"
			save_game(false)
			hud.say(display_name("mon") + "!", display_name("mon") + " joins the team! Lv %d" % mon_level(), 2.2)
		"new":
			coins = START_COINS
			save_game(false)
			go("home", slot)
		_:
			start_game(slot)
			hud.say("1-1  MEADOW MINE", display_name("mon") + " joins the team! Lv %d" % mon_level(), 2.6)


## BACK on PICK YOUR PARTNER.
func partner_back() -> void:
	state = "team" if partner_from == "team" else ("home" if partner_from == "home" else "slots")


## Every partner line starts at 0 XP.
static func _new_mon_xp() -> Dictionary:
	var d := {}
	for l in Mons.ORDER:
		d[l] = 0
	return d


func set_partner(l: String) -> void:
	mon_line = l
	heroes.mon.set_form(l, Mons.stage_of(l, mon_level()))
	if identity:
		identity.befriend("mon_" + l, false)


## ERASE needs two taps; the file goes to a backup so UNDO ERASE can bring it back.
const PROTECTED_SLOT := 1     # file 1 can never be erased


func slot_erase(n: int) -> void:
	if not Saves.exists(n) or n == PROTECTED_SLOT:
		return
	if erase_armed == n:
		Saves.erase(n)
		erase_armed = 0
		sfx("break")
	else:
		erase_armed = n
		erase_t = 3.0
		sfx("alert")


func slot_undo(n: int) -> void:
	Saves.undo_erase(n)
	sfx("heart")


## Everything about this run, so SAVE & QUIT comes back to the same spot.
func save_data(in_level := true) -> Dictionary:
	var d := {"v": 2, "level": level.world if level else "meadow", "cleared_w": cleared_w.duplicate(), "time": Time.get_unix_time_from_system(),
		"hearts": hearts, "coins": coins, "ores": ores.duplicate(), "gear": gear.duplicate(), "fish": fish.duplicate(), "garden": garden.duplicate(true), "garden_picked": garden_picked, "boss_wins": boss_wins.duplicate(), "robot_t": robot_t, "bunny_caught": bunny_caught, "zippy_wins": zippy_wins, "bowl_best": bowl_best, "goal_best": goal_best, "bop_best": bop_best, "treasure_dug": treasure_dug, "beaten": beaten,
		"super": super_charge, "cleared": cleared, "human": human if in_level else "rocco", "in_level": in_level,
		"mon": mon_line, "mon_xp": mon_xp.duplicate(), "team": team.duplicate(), "heroes_seen": heroes_seen.duplicate(), "scenes_seen": scenes_seen.duplicate(),
		"home": home.data() if home else home_saved}
	if open_play:
		stars_w[level.world] = open_play.got.keys()
		d["quest"] = open_play.current
		if open_play.extras:
			d["visit_coins"] = open_play.extras.visit_coins()   # the 100 COIN STAR counts this visit
	d["stars_w"] = stars_w.duplicate(true)
	d["kart_star"] = kart_star
	d["kart_best"] = kart_best
	d["mecha_beaten"] = mecha_beaten
	d["mecha_cool"] = mecha_cool
	identity.save_into(d, slot)
	if in_level:
		var cells := []
		var lc := level.cells
		for i in lc.size():
			if lc[i] != original_cells[i]:
				var x := i % level.sx
				var y := (i / level.sx) % level.sy
				var z := i / (level.sx * level.sy)
				cells.append([x, y, z, lc[i]])
		d.merge({"control": control, "pos": _v2a(safe_pos), "checkpoint": _v2a(checkpoint),
			"checkpoint_hit": checkpoint_hit, "boss_done": boss_done, "cells": cells,
			"coins_taken": coins_taken.duplicate(), "foes_gone": foes_gone.duplicate(),
			"stars": open_play.got.keys() if open_play else []})
	return d


## The app goes to the background (e.g. Android closes it to install an UPDATE): save first, so nothing is lost.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		CrashGuard.hello(crash_where())
	if what == NOTIFICATION_APPLICATION_PAUSED and slot > 0 and level != null:
		if state == "play" or (state == "paused" and paused_from == "play"):
			save_game(true)
	# Going to the background or closing: not a crash (CrashGuard).
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_WM_GO_BACK_REQUEST and get_tree().quit_on_go_back:
		CrashGuard.goodbye()


## What's happening, for the OOPS card after a crash.
func crash_where() -> String:
	var w := state
	if level and state in ["play", "paused", "intro", "clear"]:
		w += " " + level.world
	return (w + " / " + doing).strip_edges()


func save_game(in_level := true) -> bool:
	if slot <= 0:
		return false
	if level and level.bonus:
		# Inside a painting: the file keeps the WORLD (saved when you jumped in: its blocks, coins,
		# stars and your spot by the painting); only coins, hearts and the like are updated here.
		var d := Saves.read(slot)
		if not d.is_empty():
			var now := save_data(false)
			for k in ["coins", "hearts", "ores", "gear", "robot_t", "bunny_caught", "zippy_wins", "treasure_dug", "fish", "garden", "garden_picked", "mon_xp", "mon", "team", "heroes_seen", "scenes_seen", "beaten", "super"]:
				d[k] = now[k]
			return Saves.write(slot, d)
	return Saves.write(slot, save_data(in_level))


## A save value that should be a Dictionary (a damaged file can have anything there).
static func _dict(v) -> Dictionary:
	return v if v is Dictionary else {}


func _apply_save(d: Dictionary) -> void:
	gear = {}
	var gd: Dictionary = _dict(d.get("gear", {}))
	for it in Workshop.ITEMS:
		if int(gd.get(it.id, 0)) > 0:
			gear[it.id] = clampi(int(gd[it.id]), 0, it.levels.size())
	shield_left = Workshop.shields(self)   # a fresh BUBBLE SHIELD every time you set off
	garden = []
	var gl = d.get("garden", [])
	for i in Garden.PLOTS:
		var pl: Dictionary = _dict(gl[i]) if gl is Array and i < gl.size() else {}
		if Garden.find(str(pl.get("crop", ""))).is_empty():
			garden.append({})
		else:
			garden.append({"crop": str(pl.crop), "at": float(pl.get("at", 0)), "wet": bool(pl.get("wet", false))})
	garden_picked = int(d.get("garden_picked", 0))
	boss_wins = {}
	robot_t = maxf(0.0, float(d.get("robot_t", 0.0)))
	bunny_caught = maxi(0, int(d.get("bunny_caught", 0)))
	zippy_wins = maxi(0, int(d.get("zippy_wins", 0)))
	bowl_best = clampi(int(d.get("bowl_best", 0)), 0, BombAlley.PINS)
	goal_best = clampi(int(d.get("goal_best", 0)), 0, 9999)
	bop_best = clampi(int(d.get("bop_best", 0)), 0, 9999)
	treasure_dug = maxi(0, int(d.get("treasure_dug", 0)))
	var bw: Dictionary = _dict(d.get("boss_wins", {}))
	for k in bw:
		if Bosses.is_boss(str(k)) and int(bw[k]) > 0:
			boss_wins[str(k)] = int(bw[k])
	fish = {}
	var fd: Dictionary = _dict(d.get("fish", {}))
	for k in fd:
		if (k == "_master" or not Fishing.find(str(k)).is_empty()) and int(fd[k]) > 0:
			fish[str(k)] = int(fd[k])
	hearts = clampi(int(d.get("hearts", max_hearts())), 1, max_hearts())
	coins = int(d.get("coins", 0))
	var o: Dictionary = _dict(d.get("ores", {}))
	for k in ores:
		ores[k] = int(o.get(k, 0))
	beaten = int(d.get("beaten", 0))
	kart_star = bool(d.get("kart_star", false))
	kart_best = int(d.get("kart_best", 0))
	mecha_beaten = int(d.get("mecha_beaten", 0))
	mecha_cool = int(d.get("mecha_cool", 0))
	super_charge = clampf(float(d.get("super", 0)), 0, 1)
	cleared = int(d.get("cleared", 0))
	cleared_w = {}
	var cw: Dictionary = _dict(d.get("cleared_w", {"meadow": cleared} if cleared > 0 else {}))
	for k in cw:
		cleared_w[k] = int(cw[k])
	home_saved = _dict(d.get("home", {}))
	var mx: Dictionary = _dict(d.get("mon_xp", {}))
	for k in mon_xp:
		mon_xp[k] = int(mx.get(k, 0))
	scenes_seen = []
	for sid in d.get("scenes_seen", []):
		if String(sid) in Cutscene.ORDER and not String(sid) in scenes_seen:
			scenes_seen.append(String(sid))
	mon_line = String(d.get("mon", "spark"))
	if not mon_line in Mons.ORDER:
		mon_line = "spark"
	set_partner(mon_line)
	heroes_seen = []
	for id in d.get("heroes_seen", ["rocco", "blocky"]):
		if String(id) in Team.INFO and not String(id) in heroes_seen:
			heroes_seen.append(String(id))
	var tm: Array = d.get("team", ["rocco", "blocky"])
	if tm.size() == 2 and String(tm[0]) in Team.INFO and String(tm[1]) in Team.INFO and tm[0] != tm[1]:
		set_team([String(tm[0]), String(tm[1])])
	else:
		set_team(["rocco", "blocky"])
	stars_w = {}
	var sw: Dictionary = d.get("stars_w", {})
	for k in sw:
		stars_w[String(k)] = OpenPlay.migrate(Array(sw[k]).map(func(x): return String(x)))
	if open_play:   # stars found on an earlier visit stay found
		open_play.restore(stars_w.get(level.world, []))
	identity.load_data(d.get("identity", {}))
	if home and level and level.is_home:
		Trophies.refresh(level, self)   # the TROPHY PLAZA shows this file's bosses
	if not d.get("in_level", false):
		return
	for c in d.get("cells", []):
		if c is Array and c.size() == 4:
			level.set_cell(int(c[0]), int(c[1]), int(c[2]), int(c[3]))
	coins_taken = []
	for i in d.get("coins_taken", []):
		coins_taken.append(int(i))
	for c in coin_nodes.duplicate():
		if int(c.get_meta("i")) in coins_taken:
			c.queue_free()
			coin_nodes.erase(c)
	foes_gone = []
	for i in d.get("foes_gone", []):
		foes_gone.append(int(i))
	for f in foes:
		if is_instance_valid(f) and int(f.get_meta("spawn")) in foes_gone:
			f.remove()
	boss_done = bool(d.get("boss_done", false))
	if open_play:
		open_play.restore(OpenPlay.migrate(Array(d.get("stars", []))))
		if open_play.extras:
			open_play.extras.started = true
			open_play.extras.coins0 = coins - int(d.get("visit_coins", 0))
		var q := String(d.get("quest", ""))
		if q == "painting":
			q = "painting1"
		if q == "" or open_play.ids().has(q):
			open_play.pick(q if q != "" and not open_play.got.has(q) else open_play.first_open(), false)
	checkpoint_hit = bool(d.get("checkpoint_hit", false))
	checkpoint = _a2v(d.get("checkpoint", [3, 5, 6.5]))
	# who's out
	var h := String(d.get("human", "rocco"))
	if h in Team.INFO and not h in ["rocco", "blocky"]:
		h = "rocco"
	if h != human and h in ["rocco", "blocky"]:
		heroes[human].visible = false
		heroes[human].shadow.visible = false
		human = h
		heroes[human].visible = true
	control = String(d.get("control", "human"))
	if control != "mon":
		control = "human"
	var p := _a2v(d.get("pos", [4, 5, 6.8]))
	if level.box_hit(p, 0.35, 1.5) != null:   # somehow inside a block: use the checkpoint
		p = checkpoint
	safe_pos = p
	leader().position = p
	follower().position = p + Vector3(-1.2, 0.3, -0.8)
	cam_focus = p
	dennis_done = true
	hud.say("WELCOME BACK!", "File %d" % slot, 2.2)


static func _v2a(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]


static func _a2v(a) -> Vector3:
	if a is Array and a.size() == 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return Vector3(3, 5, 6.5)


## How many pause buttons: RESUME, SAVE, SAVE & QUIT (+ STARS in an open world).
func pause_count() -> int:
	if paused_from in ["kart", "minigame"]:
		return 2   # RESUME / QUIT
	if paused_from == "play" and open_play != null and world_rocket != null:
		return 6   # + STARS, POSEIDON FLOOD and ROCKET: LEAVE
	return 3


## Back to the sky map by rocket (from the launch pad or the pause menu). Stars found are kept.
func leave_by_rocket() -> void:
	note("leaving by rocket")
	save_game(false)
	Boot.from_level = level.world
	go("map", slot)


## The pause menu's 5th button (POSEIDON FLOOD) changes as you tap it.
func pause_label(i: int) -> String:
	if paused_from in ["kart", "minigame"]:
		return ["RESUME", "QUIT RACE" if paused_from == "kart" else "QUIT GAME"][clampi(i, 0, 1)]
	if i == 4:
		if flood_used or flood != null:
			return "FLOOD USED"
		return "TAP AGAIN: FLOOD!" if flood_armed_t > 0 else "POSEIDON FLOOD"
	return ["RESUME", "SAVE", "SAVE & QUIT", "STARS", "", "ROCKET: LEAVE"][i]


## POSEIDON FLOOD from the pause menu: the first tap only asks "TAP AGAIN", so it can't
## happen by accident. Once per world visit; not at home, not in Krag Jr.'s fight.
func poseidon_tap() -> bool:
	if paused_from != "play" or not level.open or level.is_home or boss_on or open_play == null:
		sfx("bonk", -4)
		return false
	if flood_used or flood != null:
		save_note = "Poseidon already flooded this world!"
		save_note_t = 2.0
		sfx("bonk", -4)
		return false
	if flood_armed_t <= 0:
		flood_armed_t = 3.0
		save_note = "Tap POSEIDON FLOOD again to flood the world!"
		save_note_t = 3.0
		sfx("alert", -6)
		return false
	flood_armed_t = 0
	flood_used = true
	state = "play"
	flood = Flood.new()
	level.add_child(flood)
	flood.start(self)
	return true


## Pause menu: 0 RESUME, 1 SAVE, 2 SAVE & QUIT, 3 STARS (pick another quest).
func pause_choice(i: int) -> void:
	if paused_from in ["kart", "minigame"]:   # the race / mini game: RESUME or QUIT (no prize)
		state = paused_from
		if i == 1:
			if paused_from == "kart":
				kart_done(true)
			else:
				minigame_done(0)
		return
	match i:
		5:
			if pause_count() > 5:
				state = "play"
				world_rocket.call_down()
		4:
			if pause_count() > 4:
				poseidon_tap()
		3:
			if pause_count() > 3:
				if boss_on and not boss_done:
					save_note = "Not during the boss fight!"
					save_note_t = 2.0
					sfx("bonk", -4)
				else:
					open_play.open_select("pause")
		0:
			state = paused_from
		1:
			if save_game(paused_from == "play"):   # home / map saves don't keep a level
				save_note = "SAVED TO FILE %d!" % slot
				sfx("heart")
			else:
				save_note = "COULDN'T SAVE"
				sfx("bonk")
			save_note_t = 2.5
		2:
			save_game(paused_from == "play")
			go("title")


## Shows every effect, shot, prop and text size once (tiny, behind the title) so the
## tablet gets them ready before play. Otherwise the first sparkle / thunderbolt / "+1"
## would freeze the game for a moment while the graphics chip prepares it.
func _warm_up() -> void:
	warm_t += 1
	var at := cam.global_position + (-cam.global_basis.z) * 70.0   # far away = a few pixels big
	if warm_t == 2:
		fx.burst(at, Color.WHITE, 4, 0.1, 0.0, 0.2)
		fx.bolt(at + Vector3(0, -6, 0))
		fx.wave(at, null)
		fx.beam(at, 1.0, 2.0)
		fx.ring(at, 1.0)
		fx.vine(at, Vector3.RIGHT, 1.0)
		if fireworks:   # the fireworks / weather particle shaders, once
			fireworks.play_show("test", at)
		var sea := MeshInstance3D.new()   # the POSEIDON FLOOD sea (transparent)
		var sq := QuadMesh.new()
		sq.size = Vector2(0.2, 0.2)
		sea.mesh = sq
		sea.material_override = Flood.material()
		sea.position = at
		add_child(sea)
		warm_nodes.append(sea)

		if home:
			for it in Decor.ITEMS:
				home._put_decor(Vector3i(0, 17, 0), it.id, 0, 1 if it.get("paint", false) else 0)   # painted: warms the paint shader too
				var n: Node3D = home.decor[Vector3i(0, 17, 0)].node
				home.decor.erase(Vector3i(0, 17, 0))
				n.position = at
				n.scale = Vector3.ONE * 0.05
				warm_nodes.append(n)
		for k in ["spark", "arrow", "spikeball", "coin", "heart", "shot_water", "shot_fire"]:
			var n := level.prop(k, at, 0.3)
			n.scale = Vector3.ONE * 0.05
			warm_nodes.append(n)
		for k in Powers.KINDS:
			var n := Powers.item_model(k)
			n.position = at
			n.scale = Vector3.ONE * 0.05
			level.add_child(n)
			warm_nodes.append(n)
		for k in NEW_SHOT_PICS.values():
			var n := _shot_node(k, at, 0.3)
			n.scale = Vector3.ONE * 0.05
			warm_nodes.append(n)
		var seen := {}
		for sp in level.spawns:   # one of each of this world's newer bad guys (their models / pictures)
			if (sp.kind in Foe.FOES2 or sp.kind == "bluebomb") and not seen.has(sp.kind):
				seen[sp.kind] = true
				var wf := Foe.new()
				level.add_child(wf)
				wf.init(level, sp.kind, at)
				wf.process_mode = Node.PROCESS_MODE_DISABLED
				wf.shadow.queue_free()
				if wf.chain_root:
					wf.chain_root.queue_free()
					wf.chain_root = null
				wf.scale = Vector3.ONE * 0.05
				warm_nodes.append(wf)
		for h in heroes.values():
			h.show_health()
			h.bar.visible = true
		for name in ["jump", "jump2", "coin", "stomp", "break", "mine", "bonk", "hurt", "zap", "swap", "slam",
				"thunder", "boss_hit", "arrow", "item", "heart", "woof", "alert", "clear", "boss_down"]:
			if not sfx_cache.has(name):
				sfx_cache[name] = load("res://sfx/%s.wav" % name)
	elif warm_t >= 4 and warm_t < 10:   # one text size per frame, so the title never stutters
		var sz: int = [36, 40, 48, 52, 56, 60][warm_t - 4]
		fx.text(at, "+0123456789/ABCDEFGHIJKLMNOPQRSTUVWXYZ!→", Color.WHITE, sz, 0.3)
	elif warm_t == 12:
		for n in warm_nodes:
			n.queue_free()
		warm_nodes.clear()
		for h in heroes.values():
			h.bar.visible = false
	elif warm_t > 12 and (hud.warm_sizes.is_empty() or state not in ["loading", "title"] or warm_t > 90):
		warm_t = -1
		if state == "loading":
			_after_loading()


## The partner earns XP. Level ups pop up; at Lv 4 and Lv 8 it evolves (the evolution scene).
func gain_xp(n: int) -> void:
	var before := mon_level()
	n = int(round(n * Workshop.xp_mult(self)))   # PARTNER TREATS
	mon_xp[mon_line] = int(mon_xp[mon_line]) + n
	var after := mon_level()
	var m: Hero = heroes.mon
	fx.text(m.position + Vector3(0, m.sprite_h * 0.6 + 0.3, 0.3), "+%d XP" % n, Color("9fe8ff"), 40, 0.8)
	if after > before:
		sfx("heart")
		fx.text(m.position + Vector3(0, m.sprite_h * 0.6 + 1.0, 0.3), "LEVEL UP! Lv %d" % after, Color("fff2a8"), 56, 1.4)
		var st := Mons.stage_of(mon_line, after)
		if st > m.stage and state == "play":
			start_evolve(st)


func start_evolve(st: int) -> void:
	note("evolving")
	evolve_from = display_name("mon")
	evolve_to = st
	evolve_t = 0.0
	state = "evolve"
	hud.say("WHAT?", evolve_from + " is evolving!", 1.6)
	speak("Whoa! " + evolve_from.capitalize() + " is evolving!", "rocco")
	sfx("alert")


func _step_evolve(dt: float) -> void:
	var m: Hero = heroes.mon
	var was := evolve_t
	evolve_t += dt
	var pulse := 1.0 + sin(evolve_t * (8 + evolve_t * 10)) * 0.25
	m.squash = Vector2(pulse, pulse)
	if m.sprite.visible:
		m.sprite.modulate = Color(3, 3, 3) if int(evolve_t * 12) % 2 == 0 else Color.WHITE
	m.animate(dt)
	if was < 1.8 and evolve_t >= 1.8:
		m.set_form(mon_line, evolve_to)
		m.squash = Vector2(1.4, 1.4)
		fx.shake = 0.6
		sfx("clear")
		for i in 5:
			fx.burst(m.position + Vector3(randf_range(-0.6, 0.6), randf_range(0.3, 1.6), 0.4), Color.from_hsv(randf(), 0.4, 1), 12, 5, 4)
		hud.say(display_name("mon") + "!", evolve_from + " evolved into " + display_name("mon") + "!", 2.4)
		speak(display_name("mon").capitalize() + "!", "mon")
		save_game()
	if evolve_t > 3.4:
		evolve_t = -1
		m.sprite.modulate = Color.WHITE
		state = "play"
	_update_camera(dt)


## Remembers a frame that took longer than 50 ms (a visible hitch) and what was happening.
func _watch_lag(delta: float) -> void:
	doing_t -= delta
	if doing_t <= 0:
		doing = state.to_upper() if state != "play" else "playing"
	if delta > 0.05 and state in ["title", "play", "evolve"] and not bot:
		slow_count += 1
		slow.push_front([int(delta * 1000), doing])
		if slow.size() > 5:
			slow.pop_back()


## Marks what's happening for the next second (for the lag finder).
func note(what: String) -> void:
	doing = what
	doing_t = 1.0


## PAPER <-> 3D TOYS (title screen). Rebuilds everything in the other look.
func toggle_look() -> void:
	Look.toy = not Look.toy
	Look.save_choice()
	get_tree().reload_current_scene()


func world_info() -> Dictionary:
	return Worlds.info(level.world)


func start_game(n: int = 0) -> void:
	note("starting " + level.world)
	slot = n
	state = "play"
	play_t = 0
	play_music(world_info().song)
	hud.say(world_info().name, world_info().hello, 2.6)
	speak(GO_LINES.pick_random(), "rocco")


## Runs once per screen refresh (60, 90 or 120 times a second, whatever the tablet does),
## so movement is smooth on fast screens. Long frames are split into small steps so
## nothing can fly through a block; taps only count in the first step.
func _process(delta: float) -> void:
	_watch_lag(delta)
	Smooth.watch(self, delta)
	if CrashGuard.due(delta):
		CrashGuard.alive(crash_where())
	_gather_input()
	var dt := minf(delta, 0.1)
	if hitstop > 0:
		hitstop -= dt
		dt *= 0.05
	var steps := maxi(1, ceili(dt * 60.0 - 0.01))
	for i in steps:
		_step(dt / steps)
		jump_pressed = false
		action_pressed = false
		swap_pressed = false
		super_pressed = false
		pause_pressed = false
	_step_sky(dt)
	if warm_t >= 0:
		_warm_up()


func _step(dt: float) -> void:
	if state == "loading":
		_update_camera(dt)
		return
	if open_play and open_play.visible != (state != "title"):   # a clean title screen (no star beacons)
		open_play.visible = state != "title"
	identity.step(dt)
	if state == "teamup":   # the TEAM UP! attack (teamup_attack.gd)
		identity.teamup.step(dt)
		return
	if state == "teampanel":   # a TEAM PLAZA screen (identity.gd)
		identity.panel_step(dt, jump_pressed, action_pressed, pause_pressed)
		return
	if state == "title":
		for h in heroes.values():
			h.vel = Vector3.ZERO
			h.play("idle")
			h.animate(dt)
			h.update_shadow()
		if Input.is_key_pressed(KEY_U):
			updater.download()
		elif Input.is_action_just_pressed("swap"):
			toggle_look()
		elif jump_pressed or action_pressed:
			open_slots()
		_update_camera(dt)
		return
	if state == "evolve":
		_step_evolve(dt)
		return
	if state == "mega":   # the MEGA EVOLUTION scene (everything else waits)
		mega.scene_step(dt)
		return
	if state == "starselect":
		var n: int = open_play.ids().size()
		if Input.is_action_just_pressed("left"):
			open_play.select_move(-1)
		if Input.is_action_just_pressed("right"):
			open_play.select_move(1)
		if jump_pressed or action_pressed:
			open_play.choose(open_play.sel)
		elif pause_pressed and open_play.select_from == "pause":
			state = "play"
		return
	if state == "stargot":
		if (jump_pressed or action_pressed) and open_play.cel_t > 0.8:
			open_play.end_celebrate()
		else:
			open_play.step_celebrate(dt)
		return
	if state == "scene":
		if cutscene:
			if (jump_pressed or action_pressed or pause_pressed) and cutscene.t > 1.0:
				cutscene.finish()
			else:
				cutscene.step(dt)
		return
	if state == "workshop":
		Workshop.step(self)
		return
	if state == "bossgate":
		BossGate.step(self)
		return
	if state == "fishing":
		Fishing.step(self, dt)
		return
	if state == "garden":
		Garden.step(self, dt)
		return
	if state == "arcade":
		var na := MiniGames.GAMES.size()
		if Input.is_action_just_pressed("left"):
			arcade_sel = (arcade_sel + na - 1) % na
		if Input.is_action_just_pressed("right"):
			arcade_sel = (arcade_sel + 1) % na
		var cols := Hud.arcade_cols()
		if Input.is_action_just_pressed("down") and arcade_sel + cols < na:
			arcade_sel += cols
		if Input.is_action_just_pressed("up") and arcade_sel - cols >= 0:
			arcade_sel -= cols
		if jump_pressed or action_pressed:
			start_minigame(MiniGames.GAMES[arcade_sel].id)
		elif pause_pressed:
			close_arcade()
		return
	if state == "mecha_ask":
		if jump_pressed or action_pressed:
			start_mecha()
		elif pause_pressed:
			decline_mecha()
		return
	if state == "kart":
		if pause_pressed:
			_pause("kart")   # a real pause (RESUME / QUIT RACE): one stray tap never throws the race away
		elif kart:
			kart.step(dt)
			if kart and kart.can_leave() and (jump_pressed or action_pressed):
				kart_done()
		return
	if state == "minigame":
		if pause_pressed:
			_pause("minigame")   # RESUME / QUIT GAME
		elif minigames:
			minigames.step(dt)
		return
	if state == "movies":
		var n := Cutscene.ORDER.size()
		if Input.is_action_just_pressed("left"):
			movie_sel = (movie_sel + n - 1) % n
		if Input.is_action_just_pressed("right"):
			movie_sel = (movie_sel + 1) % n
		if jump_pressed or action_pressed:
			movie_pick(movie_sel)
		elif pause_pressed:
			state = "home"
		return
	if state == "team":
		_step_team()
		for h in heroes.values():
			h.animate(dt)
		_update_camera(dt)
		return
	if state == "partner":
		var n := Mons.ORDER.size()
		if Input.is_action_just_pressed("left"):
			partner_sel = (partner_sel + n - 1) % n
		if Input.is_action_just_pressed("right"):
			partner_sel = (partner_sel + 1) % n
		if Input.is_action_just_pressed("up") or Input.is_action_just_pressed("down"):
			partner_sel = (partner_sel + Hud.PARTNER_COLS) % (Hud.PARTNER_COLS * 2)
			partner_sel = mini(partner_sel, n - 1)
		if jump_pressed or action_pressed:
			choose_partner(Mons.ORDER[partner_sel])
		elif pause_pressed:
			partner_back()
		for h in heroes.values():
			h.animate(dt)
		_update_camera(dt)
		return
	if state == "slots":
		erase_t -= dt
		if erase_t <= 0:
			erase_armed = 0
		if Input.is_action_just_pressed("left"):
			slot_sel = (slot_sel + 2) % 3
		if Input.is_action_just_pressed("right"):
			slot_sel = (slot_sel + 1) % 3
		if jump_pressed or action_pressed:
			slot_pick(slot_sel + 1)
		elif pause_pressed:
			state = "title"
		_update_camera(dt)
		return
	if state == "paused":
		save_note_t -= dt
		if Input.is_action_just_pressed("up"):
			pause_sel = (pause_sel + pause_count() - 1) % pause_count()
		if Input.is_action_just_pressed("down"):
			pause_sel = (pause_sel + 1) % pause_count()
		if jump_pressed or action_pressed:
			pause_choice(pause_sel)
		elif pause_pressed:
			state = paused_from
		return
	if state == "clear":
		clear_t += dt
		for h in heroes.values():
			if h.visible:
				h.vel.x = 0
				h.vel.z = 0
				h.vel.y -= Actor.GRAVITY * dt
				h.move(dt)
				h.play("win")
				h.animate(dt)
				h.update_shadow()
		if clear_t > 1.5 and (jump_pressed or action_pressed):
			_after_clear()
		_update_camera(dt)
		return
	if state == "home":
		_step_home(dt)
		return
	if state == "map":
		_step_map(dt)
		return
	if world_rocket and world_rocket.busy():   # blasting off: nothing else happens
		world_rocket.step(dt)
		_update_camera(dt)
		return
	if pause_pressed:
		_pause("play")
		return
	if world_rocket:
		world_rocket.step(dt)
		var l := leader()
		# on the pad: a big BLAST OFF! button shows (so you never leave by accident)
		world_rocket.near = l.on_floor and world_rocket.at_pad(l.position) and not (grab and grab.holding)
		if world_rocket.near and taps.has("blastoff"):
			world_rocket.take_off()
			return
	flood_armed_t = maxf(0, flood_armed_t - dt)
	play_t += dt
	hurt_t = maxf(0, hurt_t - dt)
	if level.open:
		_turn_camera(dt)
		hud.world_taps.clear()
	super_charge = minf(1.0, super_charge + dt / SUPER_TIME * Workshop.super_mult(self))
	Workshop.robot_tick(self, dt)
	if swap_pressed and not (open_play and open_play.extras and open_play.extras.on_swap()):   # SWAP gets off DASH first
		do_swap()
	if (taps.has("mega") or Input.is_action_just_pressed("mega")) and mega.start():
		return
	if taps.has("teamup") and identity.teamup.start():
		return
	if team_power:
		team_power.step(dt)
	mega.step(dt)
	if super_pressed and super_charge >= 1.0:
		_thunderbolt()
	_update_leader(leader(), dt)
	if grab:
		grab.step(dt)
	if kick_bombs and is_instance_valid(kick_bombs):
		kick_bombs.step(dt)
	if tnt and is_instance_valid(tnt):
		tnt.step(dt)
	if magnets and is_instance_valid(magnets):
		magnets.step(dt)
	if blue_switch and is_instance_valid(blue_switch):
		blue_switch.step(dt)
	if honey and is_instance_valid(honey):
		honey.step(dt)
	if clocks and is_instance_valid(clocks):
		clocks.step(dt)
	if crackers and is_instance_valid(crackers):
		crackers.step(dt)
	if geysers and is_instance_valid(geysers):
		geysers.step(dt)
	if trains and is_instance_valid(trains):
		trains.step(dt)
	if catapults and is_instance_valid(catapults):
		catapults.step(dt)
	if bumpers and is_instance_valid(bumpers):
		bumpers.step(dt)
	if pucks and is_instance_valid(pucks):
		pucks.step(dt)
	if dominoes and is_instance_valid(dominoes):
		dominoes.step(dt)
	if seesaws and is_instance_valid(seesaws):
		seesaws.step(dt)
	if bubblers and is_instance_valid(bubblers):
		bubblers.step(dt)
	if punchers and is_instance_valid(punchers):
		punchers.step(dt)
	if gongs and is_instance_valid(gongs):
		gongs.step(dt)
	if fans and is_instance_valid(fans):
		fans.step(dt)
	if scrapmags and is_instance_valid(scrapmags):
		scrapmags.step(dt)
	if sprinklers and is_instance_valid(sprinklers):
		sprinklers.step(dt)
	if orbs and is_instance_valid(orbs):
		orbs.step(dt)
	if drums and is_instance_valid(drums):
		drums.step(dt)
	if clams and is_instance_valid(clams):
		clams.step(dt)
	if lulls and is_instance_valid(lulls):
		lulls.step(dt)
	if poppers and is_instance_valid(poppers):
		poppers.step(dt)
	if shrooms and is_instance_valid(shrooms):
		shrooms.step(dt)
	if cones and is_instance_valid(cones):
		cones.step(dt)
	if buckets and is_instance_valid(buckets):
		buckets.step(dt)
	if ufos and is_instance_valid(ufos):
		ufos.step(dt)
	if ovens and is_instance_valid(ovens):
		ovens.step(dt)
	if jars and is_instance_valid(jars):
		jars.step(dt)
	if eggs and is_instance_valid(eggs):
		eggs.step(dt)
	if beacons and is_instance_valid(beacons):
		beacons.step(dt)
	if coils and is_instance_valid(coils):
		coils.step(dt)
	if boomboxes and is_instance_valid(boomboxes):
		boomboxes.step(dt)
	if horns and is_instance_valid(horns):
		horns.step(dt)
	if goos and is_instance_valid(goos):
		goos.step(dt)
	if flashcams and is_instance_valid(flashcams):
		flashcams.step(dt)
	if hoses and is_instance_valid(hoses):
		hoses.step(dt)
	if jacks and is_instance_valid(jacks):
		jacks.step(dt)
	if nuts and is_instance_valid(nuts):
		nuts.step(dt)
	if flours and is_instance_valid(flours):
		flours.step(dt)
	if glims and is_instance_valid(glims):
		glims.step(dt)
	if pups and is_instance_valid(pups):
		pups.step(dt)
	if cops and is_instance_valid(cops):
		cops.step(dt)
	if zooms and is_instance_valid(zooms):
		zooms.step(dt)
	if camps and is_instance_valid(camps):
		camps.step(dt)
	if bells and is_instance_valid(bells):
		bells.step(dt)
	if books and is_instance_valid(books):
		books.step(dt)
	if hats and is_instance_valid(hats):
		hats.step(dt)
	if cups and is_instance_valid(cups):
		cups.step(dt)
	if sonars and is_instance_valid(sonars):
		sonars.step(dt)
	if teles and is_instance_valid(teles):
		teles.step(dt)
	if btns and is_instance_valid(btns):
		btns.step(dt)
	if chocs and is_instance_valid(chocs):
		chocs.step(dt)
	if prisms and is_instance_valid(prisms):
		prisms.step(dt)
	if fflies and is_instance_valid(fflies):
		fflies.step(dt)
	if yarns and is_instance_valid(yarns):
		yarns.step(dt)
	if propellers and is_instance_valid(propellers):
		propellers.step(dt)
	if gumballs and is_instance_valid(gumballs):
		gumballs.step(dt)
	if bigfrogs and is_instance_valid(bigfrogs):
		bigfrogs.step(dt)
	if toasters and is_instance_valid(toasters):
		toasters.step(dt)
	if cashregs and is_instance_valid(cashregs):
		cashregs.step(dt)
	if schoolbells and is_instance_valid(schoolbells):
		schoolbells.step(dt)
	if bombbarrels and is_instance_valid(bombbarrels):
		bombbarrels.step(dt)
	if warppipes and is_instance_valid(warppipes):
		warppipes.step(dt)
	if washers and is_instance_valid(washers):
		washers.step(dt)
	if rainclouds and is_instance_valid(rainclouds):
		rainclouds.step(dt)
	if golftees and is_instance_valid(golftees):
		golftees.step(dt)
	if snowcannons and is_instance_valid(snowcannons):
		snowcannons.step(dt)
	if sneezeflowers and is_instance_valid(sneezeflowers):
		sneezeflowers.step(dt)
	if coconutpalms and is_instance_valid(coconutpalms):
		coconutpalms.step(dt)
	if grills and is_instance_valid(grills):
		grills.step(dt)
	if spaghettipots and is_instance_valid(spaghettipots):
		spaghettipots.step(dt)
	if bigplungers and is_instance_valid(bigplungers):
		bigplungers.step(dt)
	if lighthouses and is_instance_valid(lighthouses):
		lighthouses.step(dt)
	if hotsauces and is_instance_valid(hotsauces):
		hotsauces.step(dt)
	if popcornmachines and is_instance_valid(popcornmachines):
		popcornmachines.step(dt)
	if airpumps and is_instance_valid(airpumps):
		airpumps.step(dt)
	if thumpers and is_instance_valid(thumpers):
		thumpers.step(dt)
	_update_follower(follower(), dt)
	_ground_effects(dt)
	_update_foes(dt)
	_update_shots(dt)
	_update_coins(dt)
	if powers:
		powers.step(dt)
	if flood:
		flood.step(dt)
		if flood.done:
			flood = null
	_update_progress(dt)
	_update_camera(dt)


# ------------------------------------------------------------------ the hero you steer
## THUMPERS, the grumpy stone blocks that slam down (castle, lava, spooky, factory): see thumper.gd.
var thumpers: Thumpers


## The BLUE SWITCH and its blue coins (every open world): see blueswitch.gd.
var blue_switch: BlueSwitch


## The home games are spread all round the yard. One that's far away is only a few dots in the
## mist, but it still cost the phone a draw for every part: so they aren't drawn past HOME_GAME_FAR.
const HOME_GAME_FAR := 60.0
const HOME_LABEL_FAR := 40.0

func _far_hide_home_games() -> void:
	for h in [home_boingo, home_poppity, home_spicy, home_lumo, home_ploop, home_noodly, home_sizzle, home_coconut, home_achoo, home_splat, home_fore, home_drizzle, home_wash, home_warp, home_kaboom, home_school, home_till, home_toast, home_frog, home_gum, home_prop, home_yarn, home_ffly, home_prism, home_choc, home_btn, home_tele, home_sonar, home_cup, home_hat, home_book, home_bell, home_camp, home_zoom, home_cop, home_pup, home_glim, home_flour, home_nut, home_jack, home_hose, home_flash, home_goo, home_horn, home_boombox, home_coil, home_beacon, home_egg, home_jar, home_oven, home_ufo, home_bucket, home_cone, home_shroom, home_popper, home_lull, home_clam, home_drum, home_orb, home_sprinkler, home_magnet, home_fan, home_gong, home_puncher,
			home_pucks, home_bumpers, home_dominoes, home_seesaws, home_bubbler]:
		if h == null or not is_instance_valid(h):
			continue
		var stack: Array = [h]
		while not stack.is_empty():
			var nd: Node = stack.pop_back()
			stack.append_array(nd.get_children())
			if nd is GeometryInstance3D and (nd as GeometryInstance3D).visibility_range_end == 0.0:
				(nd as GeometryInstance3D).visibility_range_end = HOME_GAME_FAR
				(nd as GeometryInstance3D).visibility_range_end_margin = 4.0
	# name signs over things: from far away they're too small to read anyway
	var stack2: Array = [level]
	while not stack2.is_empty():
		var nd: Node = stack2.pop_back()
		stack2.append_array(nd.get_children())
		if nd is Label3D and (nd as Label3D).visibility_range_end == 0.0:
			(nd as Label3D).visibility_range_end = HOME_LABEL_FAR
			(nd as Label3D).visibility_range_end_margin = 4.0


## AIR PUMPS (BOUNCY CASTLE, BOUNCE KRAG's bouncy castle): see airpump.gd.
var airpumps: AirPumps

func airpumps_now() -> AirPumps:
	if airpumps == null or not is_instance_valid(airpumps):
		airpumps = AirPumps.new()
		level.add_child(airpumps)
		airpumps.setup(self, level)
	return airpumps


## POPCORN MACHINES (POPCORN PALACE, POPCORN KRAG's palace): see popcornmachine.gd.
var popcornmachines: PopcornMachines

func popcornmachines_now() -> PopcornMachines:
	if popcornmachines == null or not is_instance_valid(popcornmachines):
		popcornmachines = PopcornMachines.new()
		level.add_child(popcornmachines)
		popcornmachines.setup(self, level)
	return popcornmachines


## HOT SAUCE BOTTLES (TACO FIESTA, TACO KRAG's fiesta plaza): see hotsauce.gd.
var hotsauces: HotSauces

func hotsauces_now() -> HotSauces:
	if hotsauces == null or not is_instance_valid(hotsauces):
		hotsauces = HotSauces.new()
		level.add_child(hotsauces)
		hotsauces.setup(self, level)
	return hotsauces


## LIGHTHOUSES (LIGHTHOUSE COVE, FOGHORN KRAG's rocky cove): see lamphouse.gd.
var lighthouses: Lighthouses

func lighthouses_now() -> Lighthouses:
	if lighthouses == null or not is_instance_valid(lighthouses):
		lighthouses = Lighthouses.new()
		level.add_child(lighthouses)
		lighthouses.setup(self, level)
	return lighthouses


## GIANT PLUNGERS (POTTY PARK, PLUNGER KRAG's potty park): see bigplunger.gd.
var bigplungers: BigPlungers

func bigplungers_now() -> BigPlungers:
	if bigplungers == null or not is_instance_valid(bigplungers):
		bigplungers = BigPlungers.new()
		level.add_child(bigplungers)
		bigplungers.setup(self, level)
	return bigplungers


## SPAGHETTI POTS (NOODLE TOWN, NOODLE KRAG's pasta palace): see spaghettipot.gd.
var spaghettipots: SpaghettiPots

func spaghettipots_now() -> SpaghettiPots:
	if spaghettipots == null or not is_instance_valid(spaghettipots):
		spaghettipots = SpaghettiPots.new()
		level.add_child(spaghettipots)
		spaghettipots.setup(self, level)
	return spaghettipots


## BURGER GRILLS (BURGER DINER, BURGER KRAG's diner): see grill.gd.
var grills: Grills

func grills_now() -> Grills:
	if grills == null or not is_instance_valid(grills):
		grills = Grills.new()
		level.add_child(grills)
		grills.setup(self, level)
	return grills


## COCONUT PALMS (TIKI ISLAND, TIKI KRAG's tiki beach): see coconutpalm.gd.
var coconutpalms: CoconutPalms

func coconutpalms_now() -> CoconutPalms:
	if coconutpalms == null or not is_instance_valid(coconutpalms):
		coconutpalms = CoconutPalms.new()
		level.add_child(coconutpalms)
		coconutpalms.setup(self, level)
	return coconutpalms


## SNEEZE FLOWERS (SNEEZY GARDEN, BLOSSOM KRAG's flower garden): see sneezeflower.gd.
var sneezeflowers: SneezeFlowers

func sneezeflowers_now() -> SneezeFlowers:
	if sneezeflowers == null or not is_instance_valid(sneezeflowers):
		sneezeflowers = SneezeFlowers.new()
		level.add_child(sneezeflowers)
		sneezeflowers.setup(self, level)
	return sneezeflowers


## SNOWBALL CANNONS (SNOWBALL FORT, SNOWBALL KRAG's snow fort): see snowcannon.gd.
var snowcannons: SnowCannons

func snowcannons_now() -> SnowCannons:
	if snowcannons == null or not is_instance_valid(snowcannons):
		snowcannons = SnowCannons.new()
		level.add_child(snowcannons)
		snowcannons.setup(self, level)
	return snowcannons


## GIANT GOLF BALLS (MINI GOLF, GOLFER KRAG's mini golf course): see golftee.gd.
var golftees: GolfTees

func golftees_now() -> GolfTees:
	if golftees == null or not is_instance_valid(golftees):
		golftees = GolfTees.new()
		level.add_child(golftees)
		golftees.setup(self, level)
	return golftees


## RAIN CLOUDS (RAINY DAY TOWN, STORM KRAG's rainy street): see raincloud.gd.
var rainclouds: RainClouds

func rainclouds_now() -> RainClouds:
	if rainclouds == null or not is_instance_valid(rainclouds):
		rainclouds = RainClouds.new()
		level.add_child(rainclouds)
		rainclouds.setup(self, level)
	return rainclouds


## WASHING MACHINES (LAUNDRY LAND, SOCK KRAG's laundry room): see washer.gd.
var washers: Washers

func washers_now() -> Washers:
	if washers == null or not is_instance_valid(washers):
		washers = Washers.new()
		level.add_child(washers)
		washers.setup(self, level)
	return washers


## WARP PIPES (PIPE LAND, CHOMPER KRAG's pipe garden): see warppipe.gd.
var warppipes: WarpPipes

func warppipes_now() -> WarpPipes:
	if warppipes == null or not is_instance_valid(warppipes):
		warppipes = WarpPipes.new()
		level.add_child(warppipes)
		warppipes.setup(self, level)
	return warppipes


## BLUE BOMB BARRELS (BLUE BOMB FACTORY, MEGA BOMB KRAG's blue bomb factory): see bombbarrel.gd.
var bombbarrels: BombBarrels

func bombbarrels_now() -> BombBarrels:
	if bombbarrels == null or not is_instance_valid(bombbarrels):
		bombbarrels = BombBarrels.new()
		level.add_child(bombbarrels)
		bombbarrels.setup(self, level)
	return bombbarrels


## SCHOOL BELLS (SCHOOL YARD, TEACHER KRAG's school yard): see schoolbell.gd.
var schoolbells: SchoolBells

func schoolbells_now() -> SchoolBells:
	if schoolbells == null or not is_instance_valid(schoolbells):
		schoolbells = SchoolBells.new()
		level.add_child(schoolbells)
		schoolbells.setup(self, level)
	return schoolbells


## CASH REGISTERS (SUPER MARKET, SHOPPER KRAG's super market): see cashreg.gd.
var cashregs: CashRegs

func cashregs_now() -> CashRegs:
	if cashregs == null or not is_instance_valid(cashregs):
		cashregs = CashRegs.new()
		level.add_child(cashregs)
		cashregs.setup(self, level)
	return cashregs


## TOASTERS (BREAKFAST TOWN, WAFFLE KRAG's breakfast town): see toaster.gd.
var toasters: Toasters

func toasters_now() -> Toasters:
	if toasters == null or not is_instance_valid(toasters):
		toasters = Toasters.new()
		level.add_child(toasters)
		toasters.setup(self, level)
	return toasters


## BIG FROGS (FROGGY POND, FROG KRAG's froggy pond): see bigfrog.gd.
var bigfrogs: BigFrogs

func bigfrogs_now() -> BigFrogs:
	if bigfrogs == null or not is_instance_valid(bigfrogs):
		bigfrogs = BigFrogs.new()
		level.add_child(bigfrogs)
		bigfrogs.setup(self, level)
	return bigfrogs


## GUMBALL MACHINES (GUMBALL LAND, GUMBALL KRAG's gumball land): see gumball.gd.
var gumballs: Gumballs

func gumballs_now() -> Gumballs:
	if gumballs == null or not is_instance_valid(gumballs):
		gumballs = Gumballs.new()
		level.add_child(gumballs)
		gumballs.setup(self, level)
	return gumballs


## PROPELLERS (SKY AIRPORT, PILOT KRAG's sky airport): see propeller.gd.
var propellers: Propellers

func propellers_now() -> Propellers:
	if propellers == null or not is_instance_valid(propellers):
		propellers = Propellers.new()
		level.add_child(propellers)
		propellers.setup(self, level)
	return propellers


## YARN BALLS (KITTY TOWN, KITTY KRAG's kitty town): see yarnball.gd.
var yarns: YarnBalls

func yarns_now() -> YarnBalls:
	if yarns == null or not is_instance_valid(yarns):
		yarns = YarnBalls.new()
		level.add_child(yarns)
		yarns.setup(self, level)
	return yarns


## FIREFLY JARS (NIGHT FOREST, OWL KRAG's night forest): see fireflyjar.gd.
var fflies: FireflyJars

func fflies_now() -> FireflyJars:
	if fflies == null or not is_instance_valid(fflies):
		fflies = FireflyJars.new()
		level.add_child(fflies)
		fflies.setup(self, level)
	return fflies


## RAINBOW PRISMS (RAINBOW HILLS, RAINBOW KRAG's rainbow hills): see prism.gd.
var prisms: Prisms

func prisms_now() -> Prisms:
	if prisms == null or not is_instance_valid(prisms):
		prisms = Prisms.new()
		level.add_child(prisms)
		prisms.setup(self, level)
	return prisms


## CHOCOLATE FOUNTAINS (CHOCOLATE FACTORY, CHOCO KRAG's chocolate factory): see chocofountain.gd.
var chocs: ChocoFountains

func chocs_now() -> ChocoFountains:
	if chocs == null or not is_instance_valid(chocs):
		chocs = ChocoFountains.new()
		level.add_child(chocs)
		chocs.setup(self, level)
	return chocs


## GAME BUTTONS (PIXEL PARK, PIXEL KRAG's pixel park): see gamebutton.gd.
var btns: GameButtons

func btns_now() -> GameButtons:
	if btns == null or not is_instance_valid(btns):
		btns = GameButtons.new()
		level.add_child(btns)
		btns.setup(self, level)
	return btns


## TELEPORTER PADS (SPACE STATION, ASTRO KRAG's space station): see telepad.gd.
var teles: TelePads

func teles_now() -> TelePads:
	if teles == null or not is_instance_valid(teles):
		teles = TelePads.new()
		level.add_child(teles)
		teles.setup(self, level)
	return teles


## SONAR BUOYS (SUBMARINE BAY, SUB KRAG's submarine bay): see sonar.gd.
var sonars: SonarBuoys

func sonars_now() -> SonarBuoys:
	if sonars == null or not is_instance_valid(sonars):
		sonars = SonarBuoys.new()
		level.add_child(sonars)
		sonars.setup(self, level)
	return sonars


## SPINNING TEACUPS (THEME PARK, COASTER KRAG's theme park): see teacup.gd.
var cups: TeaCups

func cups_now() -> TeaCups:
	if cups == null or not is_instance_valid(cups):
		cups = TeaCups.new()
		level.add_child(cups)
		cups.setup(self, level)
	return cups


## MAGIC HATS (MAGIC SHOW, MAGICIAN KRAG's magic show): see magichat.gd.
var hats: MagicHats

func hats_now() -> MagicHats:
	if hats == null or not is_instance_valid(hats):
		hats = MagicHats.new()
		level.add_child(hats)
		hats.setup(self, level)
	return hats


## POP-UP BOOKS (STORYBOOK LIBRARY, BOOKWORM KRAG's library): see storybook.gd.
var books: StoryBooks

func books_now() -> StoryBooks:
	if books == null or not is_instance_valid(books):
		books = StoryBooks.new()
		level.add_child(books)
		books.setup(self, level)
	return books


## JINGLE BELLS (NORTH POLE, ELF KRAG's toy workshop): see jinglebell.gd.
var bells: JingleBells

func bells_now() -> JingleBells:
	if bells == null or not is_instance_valid(bells):
		bells = JingleBells.new()
		level.add_child(bells)
		bells.setup(self, level)
	return bells


## CAMP LANTERNS (CAMPSITE, BEAR KRAG's campsite): see camplight.gd.
var camps: CampLanterns

func camps_now() -> CampLanterns:
	if camps == null or not is_instance_valid(camps):
		camps = CampLanterns.new()
		level.add_child(camps)
		camps.setup(self, level)
	return camps


## CHECKERED FLAGS (GO-KART RACEWAY, SPEEDY KRAG's race track): see raceflag.gd.
var zooms: RaceFlags

func zooms_now() -> RaceFlags:
	if zooms == null or not is_instance_valid(zooms):
		zooms = RaceFlags.new()
		level.add_child(zooms)
		zooms.setup(self, level)
	return zooms


## POLICE SIRENS (POLICE STATION, ROBBER KRAG's police yard): see siren.gd.
var cops: PoliceSirens

func cops_now() -> PoliceSirens:
	if cops == null or not is_instance_valid(cops):
		cops = PoliceSirens.new()
		level.add_child(cops)
		cops.setup(self, level)
	return cops


## SQUEAKY BONES (PUPPY PARK, PUPPY KRAG's dog park): see squeaky.gd.
var pups: SqueakyBones

func pups_now() -> SqueakyBones:
	if pups == null or not is_instance_valid(pups):
		pups = SqueakyBones.new()
		level.add_child(pups)
		pups.setup(self, level)
	return pups


## MAGIC HORNS (UNICORN MEADOW, UNICORN KRAG's rainbow field): see magichorn.gd.
var glims: MagicHorns

func glims_now() -> MagicHorns:
	if glims == null or not is_instance_valid(glims):
		glims = MagicHorns.new()
		level.add_child(glims)
		glims.setup(self, level)
	return glims


## FLOUR PUFFERS (BAKERY, BAKER KRAG's kitchen): see flourpuff.gd.
var flours: FlourPuffers

func flours_now() -> FlourPuffers:
	if flours == null or not is_instance_valid(flours):
		flours = FlourPuffers.new()
		level.add_child(flours)
		flours.setup(self, level)
	return flours


## ACORN POPPERS (TREEHOUSE FOREST, SQUIRREL KRAG's treetop): see acornpop.gd.
var nuts: AcornPoppers

func nuts_now() -> AcornPoppers:
	if nuts == null or not is_instance_valid(nuts):
		nuts = AcornPoppers.new()
		level.add_child(nuts)
		nuts.setup(self, level)
	return nuts


## JACKHAMMERS (CONSTRUCTION SITE, DIGGER KRAG's dig site): see jackhammer.gd.
var jacks: Jackhammers

func jacks_now() -> Jackhammers:
	if jacks == null or not is_instance_valid(jacks):
		jacks = Jackhammers.new()
		level.add_child(jacks)
		jacks.setup(self, level)
	return jacks


## FIRE HOSES (FIRE STATION, SMOKY KRAG's fire yard): see firehose.gd.
var hoses: FireHoses

func hoses_now() -> FireHoses:
	if hoses == null or not is_instance_valid(hoses):
		hoses = FireHoses.new()
		level.add_child(hoses)
		hoses.setup(self, level)
	return hoses


## FLASH CAMERAS (MOVIE STUDIO, MOVIE KRAG's film set): see flashcam.gd.
var flashcams: FlashCams

func flashcams_now() -> FlashCams:
	if flashcams == null or not is_instance_valid(flashcams):
		flashcams = FlashCams.new()
		level.add_child(flashcams)
		flashcams.setup(self, level)
	return flashcams


## GOO CANNONS (GOOEY GULCH, GOOP KRAG's slime pit): see goocannon.gd.
var goos: GooCannons

func goos_now() -> GooCannons:
	if goos == null or not is_instance_valid(goos):
		goos = GooCannons.new()
		level.add_child(goos)
		goos.setup(self, level)
	return goos


## AIR HORNS (MONSTER TRUCK RALLY, TRUCK KRAG's rally ring): see airhorn.gd.
var horns: AirHorns

func horns_now() -> AirHorns:
	if horns == null or not is_instance_valid(horns):
		horns = AirHorns.new()
		level.add_child(horns)
		horns.setup(self, level)
	return horns


## BOOMBOXES (SKATE PARK, SKATER KRAG's skate bowl): see boombox.gd.
var boomboxes: Boomboxes

func boomboxes_now() -> Boomboxes:
	if boomboxes == null or not is_instance_valid(boomboxes):
		boomboxes = Boomboxes.new()
		level.add_child(boomboxes)
		boomboxes.setup(self, level)
	return boomboxes


## ZAP COILS (ROBOT LAB, BOLT KRAG's lab): see zapcoil.gd.
var coils: ZapCoils

func coils_now() -> ZapCoils:
	if coils == null or not is_instance_valid(coils):
		coils = ZapCoils.new()
		level.add_child(coils)
		coils.setup(self, level)
	return coils


## HERO BEACONS (HERO CITY, CAPE KRAG's hideout): see herobeacon.gd.
var beacons: HeroBeacons

func beacons_now() -> HeroBeacons:
	if beacons == null or not is_instance_valid(beacons):
		beacons = HeroBeacons.new()
		level.add_child(beacons)
		beacons.setup(self, level)
	return beacons


## DRAGON EGGS (DRAGON PEAKS, DRAGON KRAG's lair): see dragonegg.gd.
var eggs: DragonEggs

func eggs_now() -> DragonEggs:
	if eggs == null or not is_instance_valid(eggs):
		eggs = DragonEggs.new()
		level.add_child(eggs)
		eggs.setup(self, level)
	return eggs


## MUMMY JARS (PYRAMID SANDS, PHARAOH KRAG's tomb): see mummyjar.gd.
var jars: MummyJars

func jars_now() -> MummyJars:
	if jars == null or not is_instance_valid(jars):
		jars = MummyJars.new()
		level.add_child(jars)
		jars.setup(self, level)
	return jars


## PIZZA OVENS (PIZZA PLAZA, PIZZA KRAG's kitchen): see pizzaoven.gd.
var ovens: PizzaOvens

func ovens_now() -> PizzaOvens:
	if ovens == null or not is_instance_valid(ovens):
		ovens = PizzaOvens.new()
		level.add_child(ovens)
		ovens.setup(self, level)
	return ovens


## UFO BEAMS (ALIEN PLANET, ZORP KRAG's space base): see ufopad.gd.
var ufos: UfoPads

func ufos_now() -> UfoPads:
	if ufos == null or not is_instance_valid(ufos):
		ufos = UfoPads.new()
		level.add_child(ufos)
		ufos.setup(self, level)
	return ufos


## PAINT BUCKETS (ART PARK, PAINT KRAG's art studio): see paintbucket.gd.
var buckets: PaintBuckets

func buckets_now() -> PaintBuckets:
	if buckets == null or not is_instance_valid(buckets):
		buckets = PaintBuckets.new()
		level.add_child(buckets)
		buckets.setup(self, level)
	return buckets


## FROST CONES (ICE CREAM ISLAND, SCOOP KRAG's ice cream parlour): see frostcone.gd.
var cones: FrostCones

func cones_now() -> FrostCones:
	if cones == null or not is_instance_valid(cones):
		cones = FrostCones.new()
		level.add_child(cones)
		cones.setup(self, level)
	return cones


## SHRINK SHROOMS (MUSHROOM FOREST, SHROOM KRAG's mushroom grove): see shroom.gd.
var shrooms: ShrinkShrooms

func shrooms_now() -> ShrinkShrooms:
	if shrooms == null or not is_instance_valid(shrooms):
		shrooms = ShrinkShrooms.new()
		level.add_child(shrooms)
		shrooms.setup(self, level)
	return shrooms


## PARTY POPPERS (PARTY TOWN, PARTY KRAG's party hall): see popper.gd.
var poppers: PartyPoppers

func poppers_now() -> PartyPoppers:
	if poppers == null or not is_instance_valid(poppers):
		poppers = PartyPoppers.new()
		level.add_child(poppers)
		poppers.setup(self, level)
	return poppers


## MUSIC BOXES (DREAMLAND, PAJAMA KRAG's bedroom): see musicbox.gd.
var lulls: MusicBoxes

func lulls_now() -> MusicBoxes:
	if lulls == null or not is_instance_valid(lulls):
		lulls = MusicBoxes.new()
		level.add_child(lulls)
		lulls.setup(self, level)
	return lulls


## GIANT CLAMS (CORAL REEF, OCTO KRAG's grotto): see giantclam.gd.
var clams: GiantClams

func clams_now() -> GiantClams:
	if clams == null or not is_instance_valid(clams):
		clams = GiantClams.new()
		level.add_child(clams)
		clams.setup(self, level)
	return clams


## JUNGLE DRUMS (SAFARI SAVANNA, LION KRAG's den): see jungledrum.gd.
var drums: JungleDrums

func drums_now() -> JungleDrums:
	if drums == null or not is_instance_valid(drums):
		drums = JungleDrums.new()
		level.add_child(drums)
		drums.setup(self, level)
	return drums


## MAGIC ORBS (WIZARD WOODS, WIZARD KRAG's tower): see magicorb.gd.
var orbs: MagicOrbs

func orbs_now() -> MagicOrbs:
	if orbs == null or not is_instance_valid(orbs):
		orbs = MagicOrbs.new()
		level.add_child(orbs)
		orbs.setup(self, level)
	return orbs


## SPRINKLERS (SUNNY FARM, FARMER KRAG's farmyard): see sprinkler.gd.
var sprinklers: Sprinklers

func sprinklers_now() -> Sprinklers:
	if sprinklers == null or not is_instance_valid(sprinklers):
		sprinklers = Sprinklers.new()
		level.add_child(sprinklers)
		sprinklers.setup(self, level)
	return sprinklers


## BIG MAGNETS (JUNKYARD, JUNK KRAG's scrapyard): see scrapmag.gd.
var scrapmags: ScrapMagnets

func scrapmags_now() -> ScrapMagnets:
	if scrapmags == null or not is_instance_valid(scrapmags):
		scrapmags = ScrapMagnets.new()
		level.add_child(scrapmags)
		scrapmags.setup(self, level)
	return scrapmags


## BIG FANS (WINDY HILL, BALLOON KRAG's yard): see fan.gd.
var fans: Fans

func fans_now() -> Fans:
	if fans == null or not is_instance_valid(fans):
		fans = Fans.new()
		level.add_child(fans)
		fans.setup(self, level)
	return fans


## GONGS (NINJA GARDEN, NINJA KRAG's dojo): see gong.gd.
var gongs: Gongs

func gongs_now() -> Gongs:
	if gongs == null or not is_instance_valid(gongs):
		gongs = Gongs.new()
		level.add_child(gongs)
		gongs.setup(self, level)
	return gongs


## PUNCH BOXES (FUN HOUSE, GIGGLE KRAG's fun house): see punchbox.gd.
var punchers: PunchBoxes

func punchers_now() -> PunchBoxes:
	if punchers == null or not is_instance_valid(punchers):
		punchers = PunchBoxes.new()
		level.add_child(punchers)
		punchers.setup(self, level)
	return punchers


## BUBBLE BLOWERS (BUBBLE BATH, MUCKY KRAG's bathroom): see bubbler.gd.
var bubblers: Bubblers

func bubblers_now() -> Bubblers:
	if bubblers == null or not is_instance_valid(bubblers):
		bubblers = Bubblers.new()
		level.add_child(bubblers)
		bubblers.setup(self, level)
	return bubblers


## SEESAWS (PLAYGROUND, TEETER KRAG's yard): see seesaw.gd.
var seesaws: Seesaws

func seesaws_now() -> Seesaws:
	if seesaws == null or not is_instance_valid(seesaws):
		seesaws = Seesaws.new()
		level.add_child(seesaws)
		seesaws.setup(self, level)
	return seesaws


## DOMINOES (GAME NIGHT, DOMINO KRAG's table): see domino.gd.
var dominoes: Dominoes

func dominoes_now() -> Dominoes:
	if dominoes == null or not is_instance_valid(dominoes):
		dominoes = Dominoes.new()
		level.add_child(dominoes)
		dominoes.setup(self, level)
	return dominoes


## PUCKS (FROSTY RINK, HOCKEY KRAG's rink): see puck.gd.
var pucks: Pucks

func pucks_now() -> Pucks:
	if pucks == null or not is_instance_valid(pucks):
		pucks = Pucks.new()
		level.add_child(pucks)
		pucks.setup(self, level)
	return pucks


## BUMPERS (PINBALL PALACE, PINBALL KRAG's table): see bumper.gd.
var bumpers: Bumpers

func bumpers_now() -> Bumpers:
	if bumpers == null or not is_instance_valid(bumpers):
		bumpers = Bumpers.new()
		level.add_child(bumpers)
		bumpers.setup(self, level)
	return bumpers


## CATAPULTS (KNIGHTS' FAIR, KNIGHT KRAG's yard): see catapult.gd.
var catapults: Catapults

func catapults_now() -> Catapults:
	if catapults == null or not is_instance_valid(catapults):
		catapults = Catapults.new()
		level.add_child(catapults)
		catapults.setup(self, level)
	return catapults


## TRAIN LEVERS (TRAIN TOWN, STEAM KRAG's yard): see train.gd.
var trains: Trains

func trains_now() -> Trains:
	if trains == null or not is_instance_valid(trains):
		trains = Trains.new()
		level.add_child(trains)
		trains.setup(self, level)
	return trains


## GEYSERS (SPLASH PARK, BLAZE KRAG's pool): see geyser.gd.
var geysers: Geysers

func geysers_now() -> Geysers:
	if geysers == null or not is_instance_valid(geysers):
		geysers = Geysers.new()
		level.add_child(geysers)
		geysers.setup(self, level)
	return geysers


## FIRECRACKER BOXES (FIREWORK FESTIVAL, ROCKET KRAG's stage): see cracker.gd.
var crackers: Crackers

func crackers_now() -> Crackers:
	if crackers == null or not is_instance_valid(crackers):
		crackers = Crackers.new()
		level.add_child(crackers)
		crackers.setup(self, level)
	return crackers


## STOP CLOCKS (TICK TOCK TOWN, CLOCK KRAG's tower): see stopclock.gd.
var clocks: StopClocks

func clocks_now() -> StopClocks:
	if clocks == null or not is_instance_valid(clocks):
		clocks = StopClocks.new()
		level.add_child(clocks)
		clocks.setup(self, level)
	return clocks


## Sticky HONEY PUDDLES (HONEY HIVE HILLS, BUZZ KRAG's hive): see honey.gd.
var honey: Honey

func honey_now() -> Honey:
	if honey == null or not is_instance_valid(honey):
		honey = Honey.new()
		level.add_child(honey)
		honey.setup(self, level)
	return honey


## GIANT MAGNETS with BUTTONS (ROBOT FACTORY, ROBO KRAG's workshop): see magnet.gd.
var magnets: Magnets

func magnets_now() -> Magnets:
	if magnets == null or not is_instance_valid(magnets):
		magnets = Magnets.new()
		level.add_child(magnets)
		magnets.setup(self, level)
	return magnets


## TNT barrels with PLUNGERS (WILD WEST CANYON, BANDIT KRAG's hideout): see tnt.gd.
var tnt: TntBarrels

func tnt_now() -> TntBarrels:
	if tnt == null or not is_instance_valid(tnt):
		tnt = TntBarrels.new()
		level.add_child(tnt)
		tnt.setup(self, level)
	return tnt


## BOMB BALLS to kick (SPORTS PARK, CHAMP KRAG's castle): see kickbomb.gd.
var kick_bombs: KickBombs

func kick_bombs_now() -> KickBombs:
	if kick_bombs == null or not is_instance_valid(kick_bombs):
		kick_bombs = KickBombs.new()
		level.add_child(kick_bombs)
		kick_bombs.setup(self, level)
	return kick_bombs


## TRAMPOLINES (BIG TOP CIRCUS): standing on one sends you flying up. `tramp_air` stays
## true until you land (STILT KRAG can only be knocked off his stilts by such a bounce).
var tramp_air := false
const HOME_TRAMP_V := 17.0     # the TRAMPOLINE decoration at home: about 5 blocks up

func tramp_check(h: Hero) -> bool:
	if not h.on_floor:
		return false
	var v := 0.0
	if not level.trampolines.is_empty() and level.tramp_at(h.position) >= 0:
		v = Level.TRAMP_V
	elif state == "home" and home and home.mode == "":   # the TRAMPOLINE decoration really bounces
		var d: Dictionary = home.decor.get(Vector3i(floori(h.position.x), floori(h.position.y + 0.1), floori(h.position.z)), {})
		if d.get("id", "") == "trampoline":
			v = HOME_TRAMP_V
	if v <= 0.0:
		tramp_air = false
		return false
	h.vel.y = v * Workshop.spring_mult(self)
	h.on_floor = false
	h.slam = ""
	tramp_air = true
	sfx("jump", -2)
	fx.text(h.position + Vector3(0, 2.0, 0), "BOING!", Color("9fd0ff"), 56, 0.6)
	fx.burst(h.position + Vector3(0, 0.1, 0), Color("fdfdff"), 8, 4, 6)
	return true


func _update_leader(h: Hero, dt: float) -> void:
	var dir := Vector3(move_vec.x, 0, move_vec.y)
	if level.open:   # the stick goes where the camera looks
		dir = dir.rotated(Vector3.UP, cam_yaw)
	if flying:
		_fly(h, dir, dt)
		return
	h.action_t = maxf(0, h.action_t - dt)
	if h.slam == "wind":
		h.slam_t += dt
		h.vel = Vector3.ZERO
		h.play("slam")
		h.squash = Vector2(1.1, 0.9)
		if h.slam_t > 0.15:
			h.slam = "fall"
			h.vel.y = -24
		h.animate(dt)
		h.update_shadow()
		return
	var rocco := h.who == "rocco"
	if rocco:
		_rocco_timers(h, dir, dt)
	if h.long_t > 0 and not h.on_floor:
		h.long_t -= dt
	elif rocco and _rocco_steer(h, dir, dt):
		pass   # long jump / dive / belly slide / wall kick steer their own way
	else:
		var target := dir * h.speed * (SPRINT_SPEED if sprinting else 1.0) * _power_speed()
		var accel := 45.0 if h.on_floor else 25.0
		if h.on_floor and level.get_cell(floori(h.position.x), floori(h.position.y - 0.1), floori(h.position.z)) == Level.ICE:
			accel = 7.0   # ice: slow to start, slow to stop
		h.vel.x = move_toward(h.vel.x, target.x, accel * dt)
		h.vel.z = move_toward(h.vel.z, target.z, accel * dt)
	if rocco and h.trick == "blj":
		h.facing = -blj_dir   # facing forwards, zooming backwards
	elif rocco and h.trick in ["long", "dive", "slide"] and Vector2(h.vel.x, h.vel.z).length() > 0.5:
		h.facing = Vector3(h.vel.x, 0, h.vel.z).normalized()   # face the way he's flying
	elif dir.length() > 0.15:
		h.facing = dir.normalized()
	elif level.is_home and home and home.mode != "":
		h.facing = -Actor.view_back   # building: look where the camera looks
	# jumping (with a little forgiveness: buffer + coyote time)
	if h.on_floor:
		h.coyote = 0.1
		h.jumps_left = Workshop.air_jumps(self, h.who)
		h.long_t = 0
		h.float_t = 0
	else:
		h.coyote -= dt
	jump_buf -= dt
	jump_hold_t -= dt
	if jump_pressed:
		jump_buf = 0.14
	if jump_buf > 0 and h.slam == "":
		if h.coyote > 0:
			h.vel.y = h.jump_v * _power_jump()
			h.coyote = 0
			jump_buf = 0
			jump_hold_t = 0.12
			h.squash = Vector2(0.85, 1.18)
			if rocco:
				_rocco_ground_jump(h, dir)   # TRIPLE JUMP / SIDE FLIP / roll out of a slide
			sfx("jump")
		elif rocco and h.wall_t > 0 and not h.on_floor:
			jump_buf = 0
			_wall_kick(h)
		elif h.jumps_left > 0 and h.vel.y < h.jump_v * 0.75 and h.trick != "dive":
			# DOUBLE JUMP: a full, snappy second jump with a flip. You can change
			# direction with the stick, and it always goes up a good amount.
			h.jumps_left -= 1
			h.vel.y = h.jump_v * 0.98
			jump_buf = 0
			jump_hold_t = 0.2
			var want := dir * h.speed * (SPRINT_SPEED if sprinting else 1.0)
			if dir.length() > 0.15:
				h.vel.x = lerpf(h.vel.x, want.x, 0.7)
				h.vel.z = lerpf(h.vel.z, want.z, 0.7)
			h.long_t = 0
			h.squash = Vector2(0.8, 1.22)
			h.spin()
			fx.burst(h.position + Vector3(0, 0.05, 0), Color(1, 1, 1), 8, 2.6, 1.5, 0.7)
			sfx("jump2")
	if h.who == "mon" and ((h.line == "fire" and h.stage == 2) or h.line == "bird") and jump_held and h.vel.y < -2.5:
		h.vel.y = -2.5   # BLAZE and the bird line glide while you hold JUMP
	if h.who == "mon" and h.line == "ghost" and h.vel.y < -6.0:
		h.vel.y = -6.0   # ghosts float down slowly
	_friend_air(h, dt)
	if not jump_held and h.vel.y > 0 and h.long_t <= 0 and jump_hold_t <= 0:
		h.vel.y -= Actor.GRAVITY * grav * 1.4 * dt   # let go of JUMP early = smaller jump
	h.vel.y = maxf(h.vel.y - Actor.GRAVITY * grav * (0.72 if h.trick in ["long", "blj"] else 1.0) * dt, -26)
	if action_pressed:
		_action(h)
	var pre_vel := h.vel
	h.move(dt)
	tramp_check(h)
	if rocco:
		_rocco_after_move(h, pre_vel)
	if bot or invincible:
		pass
	if boss_on and not boss_done:
		_keep_in_arena(h)
	if h.ceiling_hit != null:
		hit_block(h.ceiling_hit, powers.block_power() if powers else 1, h)
		sfx("bonk")
	if h.landed and h.land_v < -9.0 and h.slam == "":   # a puff of dust when landing from high up
		fx.burst(h.position + Vector3(0, 0.05, 0), Color(0.92, 0.88, 0.8), 6, 2.2, 2, 0.6)
	if h.landed and h.slam == "fall":
		_slam_land(h)
	if h.on_floor:
		if level.ground_below(h.position.x - 0.5, h.position.z, h.position.y + 0.1) > -50 and level.ground_below(h.position.x + 0.5, h.position.z, h.position.y + 0.1) > -50:
			safe_pos = h.position
	if h.position.y < -4:
		_fell(h)
	# pick the picture
	if hurt_t > 1.0:
		h.play("hurt")
	elif h.action_t > 0 and h.who in Team.MINERS:
		h.play("mine")
	elif h.action_t > 0 and h.who == "mon":
		h.play("zap")
	elif h.slam == "fall":
		h.play("slam")
	elif rocco and h.trick == "blj":
		h.play("long")
	elif rocco and h.trick in ["long", "dive", "slide", "wallkick"]:
		h.play(h.trick)
	elif rocco and h.trick in ["triple", "backflip", "sideflip"] and h.spin_t > 0:
		h.play({"triple": "flip", "backflip": "backflip", "sideflip": "sideflip"}[h.trick])
	elif not h.on_floor:
		h.play("jump" if h.vel.y > 0 else "fall")
	elif Vector2(h.vel.x, h.vel.z).length() > 0.5:
		h.play("run")
		if sprinting:   # little dust puffs behind the feet
			dust_t -= dt
			if dust_t <= 0:
				dust_t = 0.09
				fx.burst(h.position + Vector3(-h.facing.x * 0.3, 0.1, -h.facing.z * 0.3), Color(0.92, 0.88, 0.8), 3, 1.5, 3, 0.8)
	else:
		h.blink_t -= dt
		if h.blink_t < 0:
			h.play("blink" if h.frames.has("blink") else "idle")
			if h.blink_t < -0.12:
				h.blink_t = randf_range(2, 4)
		else:
			h.play("idle")
	h.squash = Vector2.ONE.lerp(h.squash, exp(-dt * 12))
	h.animate(dt * (1.45 if sprinting and h.anim == "run" else 1.0), 10 if not h.who in Team.MINERS or h.action_t <= 0 else 7)
	h.update_shadow()


# ------------------------------------------------------------------ paintings (see bonus.gd)
## Jumped into one of a world's GIANT PAINTINGS (1-3): save the world as it is, then into
## that painting's bonus course.
func enter_painting(idx: int = 1) -> void:
	note("into painting %d" % idx)
	Boot.painting = idx
	# come back out in front of the picture (never where the pull through the wall left you)
	if level.world_paintings.size() >= idx and idx >= 1:
		var st: Vector3 = level.world_paintings[idx - 1].stand
		if level.box_hit(st, 0.35, 1.5) == null and leader().position.distance_to(st) < 8.0:
			safe_pos = st
	save_game(true)
	Boot.level = level.world
	go("bonus", slot)


func _enter_bonus() -> void:
	var d := Saves.read(Boot.slot)
	start_game(Boot.slot)
	if not d.is_empty():
		var d2 := d.duplicate()
		d2["in_level"] = false   # the world's blocks / coins belong to the world, not the painting
		_apply_save(d2)
	hearts = maxi(hearts, 1)
	bonus.begin()


## Out of the painting (star or not): back into the world, next to the painting.
func leave_bonus(got_star: bool) -> void:
	var w := level.world
	var sid := "painting%d" % clampi(Boot.painting, 1, 3)
	if slot > 0:
		var d := Saves.read(slot)
		d["coins"] = coins
		d["hearts"] = maxi(hearts, 1)
		d["ores"] = ores.duplicate()
		d["gear"] = gear.duplicate()
		d["fish"] = fish.duplicate()
		d["garden"] = garden.duplicate(true)
		d["garden_picked"] = garden_picked
		d["mon_xp"] = mon_xp.duplicate()
		if got_star:
			var sw: Dictionary = d.get("stars_w", {})
			var l: Array = sw.get(w, [])
			if not sid in l:
				l.append(sid)
			sw[w] = l
			d["stars_w"] = sw
			if d.get("in_level", false):
				var st: Array = d.get("stars", [])
				if not sid in st:
					st.append(sid)
				d["stars"] = st
				if String(d.get("quest", "")) == sid:
					d["quest"] = ""
		Saves.write(slot, d)
	Boot.level = w
	go("level", slot)


## How much a friendly shot hurts: a FIRE FLOWER fireball beats any normal bad guy in one hit.
func _shot_damage(sh: Dictionary, f: Foe) -> int:
	if sh.get("flower", false) and not f.is_boss:
		return 99
	return int(sh.dmg) + (1 if sh.owner == leader() else 0)


## A FIRE FLOWER fireball sets leaves on fire (poof!).
func _burn(c: Vector3i) -> void:
	if level.is_home or level.locked.has(c):
		return
	if level.get_cell(c.x, c.y, c.z) == Level.LEAVES:
		level.set_cell(c.x, c.y, c.z, Level.AIR)
		fx.burst(Vector3(c) + Vector3(0.5, 0.5, 0.5), Color("ff7a2a"), 10, 3, 4)


# ------------------------------------------------------------------ power-ups (see powers.gd)
func _setup_powers() -> void:
	powers = Powers.new()
	level.add_child(powers)
	powers.setup(self, level)
	powers.place_items()


func _power_speed() -> float:
	return (powers.speed_mult() if powers and leader() == powers.worn_by else 1.0) * _ride(true) * Workshop.speed_mult(self)


func _power_jump() -> float:
	return (powers.jump_mult() if powers and leader() == powers.worn_by else 1.0) * _ride(false) * Workshop.jump_mult(self)


## Riding DASH THE DINO (extras.gd): faster and a little higher.
func _ride(speed: bool) -> float:
	if open_play and open_play.extras:
		return open_play.extras.ride_speed() if speed else open_play.extras.ride_jump()
	return 1.0


## LAVA LAND and BEACH BAY: lava burns and bounces you up high (OUCH! like Mario 64),
## shallow water slows you down a little.
func _ground_effects(dt: float) -> void:
	if not level.open:
		return
	var surfer: Hero = leader() if open_play and open_play.extras and open_play.extras.surfing else null
	for h in [leader(), follower()]:
		if not h.visible or h == surfer:   # (the SURF SHELL floats over lava and water)
			continue
		var below := level.get_cell(floori(h.position.x), floori(h.position.y - 0.1), floori(h.position.z))
		if below == Level.LAVA and h.on_floor:
			h.vel.y = 17.0
			h.on_floor = false
			h.jumps_left = 0
			fx.burst(h.position, Color("ff8a2a"), 14, 5, 8)
			if h == leader():
				fx.text(h.position + Vector3(0, 2.2, 0), "OUCH! HOT!", Color("ff8a2a"), 56, 1.0)
				hurt_hero(h.position + Vector3(0, -1, 0))
				sfx("hurt")
		elif below == Level.WATER and h.on_floor:
			var flat := Vector2(h.vel.x, h.vel.z)   # wading: about 2/3 speed
			if flat.length() > h.speed * 0.65:
				flat = flat.normalized() * h.speed * 0.65
				h.vel.x = flat.x
				h.vel.z = flat.y


func _keep_in_arena(h: Hero) -> void:
	if level.open:
		var ar := level.arena
		h.position.x = clampf(h.position.x, ar.position.x + 1.4, ar.end.x - 0.4)
		h.position.z = clampf(h.position.z, ar.position.y + 1.4, ar.end.y - 0.4)
	else:
		h.position.x = clampf(h.position.x, Level.BOSS_X0 + 0.6, Level.BOSS_X1 + 0.4)


## Flying at home: no gravity, UP (JUMP) to rise, DOWN to sink, faster sideways.
func _fly(h: Hero, dir: Vector3, dt: float) -> void:
	var target := dir * h.speed * 1.7
	h.vel.x = move_toward(h.vel.x, target.x, 40 * dt)
	h.vel.z = move_toward(h.vel.z, target.z, 40 * dt)
	var down: bool = hud.is_held("down") or Input.is_action_pressed("sink") or Input.is_action_pressed("sprint")
	var up := 7.0 if jump_held else (-7.0 if down else 0.0)
	h.vel.y = move_toward(h.vel.y, up, 30 * dt)
	if dir.length() > 0.15:
		h.facing = dir.normalized()
	h.move(dt)
	h.position.y = minf(h.position.y, level.sy + 4)
	if h.on_floor and down:
		set_flying(false)
	h.play("jump")
	h.squash = Vector2.ONE.lerp(h.squash, exp(-dt * 12))
	h.animate(dt)
	h.update_shadow()


# ------------------------------------------------------------------ Rocco's Mario-64 moves
## Where the stick points in the world (the camera turns in open worlds).
func _stick_dir() -> Vector3:
	var d := Vector3(move_vec.x, 0, move_vec.y)
	return d.rotated(Vector3.UP, cam_yaw) if level.open else d


## What ACTION does for Rocco right now: "long", "backflip", "dive", "pound" or "".
## On the ground: moving = LONG JUMP, standing still = BACKFLIP.
## In the air: pushing the stick while going fast = DIVE, otherwise = GROUND POUND.
func _rocco_action_kind(h: Hero) -> String:
	if blj_on and h.trick == "blj":
		return "blj"
	var d := _stick_dir()
	var flat := Vector2(h.vel.x, h.vel.z).length()
	if h.on_floor and blj_ready and h.trick != "slide":
		return "bljgo"
	if h.on_floor:
		if h.trick == "slide":
			return ""
		return "long" if d.length() > 0.25 or flat > 2.0 else "backflip"
	if h.slam != "" or h.trick == "dive":
		return ""
	return "dive" if d.length() > 0.6 and (flat > 4.0 or h.trick == "long") else "pound"


func _rocco_action(h: Hero) -> void:
	var d := _stick_dir()
	var flat := Vector2(h.vel.x, h.vel.z).length()
	match _rocco_action_kind(h):
		"bljgo":
			_blj_start(h)
		"blj":
			_blj_push(h)
		"long":   # LONG JUMP: low, fast and far (~10 blocks from a sprint)
			blj_chain = blj_chain + 1 if play_t - blj_last < BLJ_GAP + 1.2 else 1
			blj_last = play_t
			if blj_chain >= BLJ_CHAIN and not blj_ready:
				blj_ready = true
				hud.say("BLJ READY!", "Tap ACTION again to zoom BACKWARDS, then keep tapping it!", 2.4)
				sfx("item")
			var f := Vector3(h.vel.x, 0, h.vel.z)
			if f.length() < 0.5:
				f = d if d.length() > 0.1 else h.facing
			f = f.normalized()
			var sp := clampf(flat * 1.55, 10.0, 13.5) * _power_speed()
			h.vel = Vector3(f.x * sp, 9.0, f.z * sp)
			h.facing = f
			_rocco_leave_ground(h, "long", 1.0)
			h.squash = Vector2(1.2, 0.85)
			sfx("jump")
			fx.burst(h.position, Color(1, 1, 1), 8, 3.0, 4, 0.7)
		"backflip":   # BACKFLIP: straight up, very high, flipping backwards
			h.vel = Vector3(-h.facing.x * 2.5, h.jump_v * 1.45 * _power_jump(), -h.facing.z * 2.5)
			_rocco_leave_ground(h, "backflip", 1.0)
			h.spin(0.75, "back")
			h.squash = Vector2(0.8, 1.25)
			sfx("jump2")
		"dive":   # DIVE: throw yourself forward, then belly slide on landing
			var f2 := Vector3(h.vel.x, 0, h.vel.z)
			if f2.length() < 0.5:
				f2 = d
			f2 = f2.normalized()
			var sp2 := maxf(flat, 8.5) + 1.5
			h.vel = Vector3(f2.x * sp2, maxf(h.vel.y, 0.0) + 3.5, f2.z * sp2)
			h.trick = "dive"
			h.spin_t = 0
			sfx("jump")
		"pound":   # GROUND POUND: spin, then drop like a rock
			h.trick = ""
			h.slam = "wind"
			h.slam_t = 0
			h.spin()


## BLJ: start zooming backwards.
func _blj_start(h: Hero) -> void:
	blj_ready = false
	blj_chain = 0
	blj_on = true
	blj_t = 0.0
	blj_idle = 0.0
	blj_speed = BLJ_START
	var back := -h.facing
	back.y = 0
	blj_dir = back.normalized() if back.length() > 0.1 else Vector3.BACK
	h.vel = Vector3(blj_dir.x * blj_speed, 8.0, blj_dir.z * blj_speed)
	_rocco_leave_ground(h, "blj", 0.5)
	h.squash = Vector2(1.25, 0.8)
	hud.say("BLJ!!!", "Keep tapping ACTION: faster, FASTER!", 1.6)
	sfx("jump2")
	fx.shake = 0.2
	fx.burst(h.position, Color(0.4, 0.85, 1), 12, 4.0, 4, 0.7)


## BLJ: every ACTION press = faster, and a little hop so he skims over gaps.
func _blj_push(h: Hero) -> void:
	var was := blj_speed
	blj_speed = minf(blj_speed + BLJ_PUSH, BLJ_MAX)
	blj_idle = 0.0
	if h.vel.y < 3.0:
		h.vel.y = 6.5
	h.squash = Vector2(1.15, 0.88)
	sfx("jump")
	if blj_speed >= BLJ_MAX and was < BLJ_MAX:
		hud.say("TOO FAST!", "", 1.0)


func _blj_step(h: Hero, d: Vector3, dt: float) -> void:
	blj_t += dt
	blj_idle += dt
	# The stick steers, but only kind of: a slow turn toward it.
	if d.length() > 0.3:
		var want := Vector2(d.x, d.z).angle()
		var now := Vector2(blj_dir.x, blj_dir.z).angle()
		var turn := clampf(wrapf(want - now, -PI, PI), -0.9 * dt, 0.9 * dt)
		var v := Vector2(blj_dir.x, blj_dir.z).rotated(turn)
		blj_dir = Vector3(v.x, 0, v.y)
	blj_speed = maxf(blj_speed - 3.0 * dt, 0.0)
	h.vel.x = blj_dir.x * blj_speed
	h.vel.z = blj_dir.z * blj_speed
	blj_trail_t -= dt
	if blj_trail_t <= 0 and blj_speed > 16:
		blj_trail_t = 0.05
		fx.burst(h.position + Vector3(0, 0.6, 0), Color.from_hsv(fmod(blj_t * 1.5, 1.0), 0.75, 1), 3, 1.0, 1, 0.5)
	if blj_t > BLJ_TIME or blj_speed < 4.0 or (h.on_floor and blj_idle > 0.8):
		blj_end()
		h.trick = ""
		h.vel.x *= 0.3
		h.vel.z *= 0.3


## Off a wall or a boss: turn round and keep zooming.
func _blj_bounce(h: Hero, n: Vector3) -> void:
	n.y = 0
	if n.length() < 0.01:
		n = -blj_dir
	n = n.normalized()
	blj_dir = blj_dir.bounce(n).normalized() if blj_dir.dot(n) < 0 else blj_dir
	blj_speed *= 0.8
	h.vel.x = blj_dir.x * blj_speed
	h.vel.z = blj_dir.z * blj_speed
	if h.vel.y < 3.0:
		h.vel.y = 5.0
	sfx("bonk")
	fx.shake = 0.15


func blj_end() -> void:
	blj_on = false


func _rocco_leave_ground(h: Hero, m: String, hold: float) -> void:
	h.trick = m
	h.on_floor = false
	h.coyote = 0
	h.chain = 0
	jump_hold_t = hold   # these go full height even if you're not holding JUMP
	jump_buf = 0


func _rocco_timers(h: Hero, d: Vector3, dt: float) -> void:
	if blj_on and h.trick != "blj":   # a jump, a hit, a swap...: the BLJ is over
		blj_end()
	h.wall_t = maxf(0, h.wall_t - dt)
	h.lock_t -= dt
	h.rev_t += dt
	var flat := Vector3(h.vel.x, 0, h.vel.z)
	if h.on_floor:
		h.land_t += dt
		if h.land_t > 0.3:
			h.chain = 0   # waited too long: the triple jump starts over
		if d.length() > 0.5 and flat.length() > 1.0 and d.normalized().dot(flat.normalized()) < -0.5:
			h.rev_t = 0.0   # pulled the stick back the other way: SIDE FLIP is ready


## Steering during the special moves. Returns true when it handled the sideways speed.
func _rocco_steer(h: Hero, d: Vector3, dt: float) -> bool:
	if blj_on and h.trick == "blj":
		_blj_step(h, d, dt)
		return true
	if not h.on_floor and h.trick in ["long", "dive"]:
		var v := Vector2(h.vel.x, h.vel.z)
		if d.length() > 0.2 and v.length() > 0.5:   # turn a little toward the stick, keep the speed
			var want := Vector2(d.x, d.z).angle()
			var turn := clampf(wrapf(want - v.angle(), -PI, PI), -1.6 * dt, 1.6 * dt)
			v = v.rotated(turn)
		v = v.move_toward(Vector2.ZERO, 0.6 * dt)
		h.vel.x = v.x
		h.vel.z = v.y
		return true
	if h.on_floor and h.trick == "slide":   # belly slide: no steering, slows down, then stands up
		var v2 := Vector2(h.vel.x, h.vel.z).move_toward(Vector2.ZERO, 9.0 * dt)
		h.vel.x = v2.x
		h.vel.z = v2.y
		if v2.length() < 0.6:
			h.trick = ""
			h.squash = Vector2(0.9, 1.1)
		return true
	if not h.on_floor and h.lock_t > 0:
		return true   # flying off a wall: no steering for a moment
	return false


## JUMP on the ground: TRIPLE JUMP (jump again right as you land while running),
## SIDE FLIP (jump while pulling the stick back the other way), or roll out of a slide.
func _rocco_ground_jump(h: Hero, d: Vector3) -> void:
	var flat := Vector2(h.vel.x, h.vel.z).length()
	var pj := _power_jump()
	if h.trick == "slide":   # roll out of the belly slide
		h.vel.y = h.jump_v * 0.8 * pj
		h.vel.x *= 0.6
		h.vel.z *= 0.6
		h.trick = ""
		h.chain = 0
		h.spin(0.45, "front")
		return
	if h.rev_t < 0.2 and d.length() > 0.5:   # SIDE FLIP
		var nd := d.normalized()
		h.vel = Vector3(nd.x * 3.5, h.jump_v * 1.3 * pj, nd.z * 3.5)
		h.facing = nd
		h.spin(0.6, "side")
		h.trick = "sideflip"
		h.chain = 0
		h.rev_t = 1.0
		jump_hold_t = 0.5
		return
	if h.chain >= 1 and h.land_t < 0.22 and flat > 3.5:   # TRIPLE JUMP
		h.chain += 1
		if h.chain == 2:
			h.vel.y = h.jump_v * 1.15 * pj
			h.trick = "jump2"
			jump_hold_t = 0.2
		else:
			h.vel.y = h.jump_v * 1.38 * pj
			h.trick = "triple"
			h.chain = 0
			h.spin(0.7, "front")
			jump_hold_t = 0.35
			fx.burst(h.position + Vector3(0, 0.05, 0), Color(1, 0.95, 0.6), 10, 3.0, 2, 0.8)
			if not bot:
				speak("Yahoo!", "rocco")
		return
	h.chain = 1 if flat > 3.5 else 0
	h.trick = ""


func _wall_kick(h: Hero) -> void:
	var n := h.wall_n
	h.vel = Vector3(n.x * 6.5, h.jump_v * 1.12 * _power_jump(), n.z * 6.5)
	h.facing = n
	h.wall_t = 0
	h.lock_t = 0.22
	h.trick = "wallkick"
	h.jumps_left = 1
	h.chain = 0
	jump_hold_t = 0.25
	h.squash = Vector2(0.85, 1.15)
	sfx("jump2")
	fx.burst(h.position + Vector3(0, 0.8, 0) - n * 0.3, Color(1, 1, 1), 8, 2.5, 3, 0.6)


## After moving: remember walls touched in the air (WALL KICK), bonk on walls during a
## long jump / dive, and land (a dive turns into a belly slide).
func _rocco_after_move(h: Hero, pre: Vector3) -> void:
	if blj_on and h.trick == "blj" and h.walls_hit:
		var nb := Vector3.ZERO
		if pre.x != 0 and h.vel.x == 0:
			nb.x = -signf(pre.x)
		if pre.z != 0 and h.vel.z == 0:
			nb.z = -signf(pre.z)
		if nb != Vector3.ZERO:
			_blj_bounce(h, nb)
	if h.walls_hit and not h.on_floor:
		var n := Vector3.ZERO
		if pre.x != 0 and h.vel.x == 0:
			n.x = -signf(pre.x)
		if pre.z != 0 and h.vel.z == 0:
			n.z = -signf(pre.z)
		if n != Vector3.ZERO:
			h.wall_n = n.normalized()
			h.wall_t = 0.15
			if h.trick == "blj":
				pass   # (the BLJ bounces off walls by itself, in _blj_bounce)
			elif h.trick in ["long", "dive"] and Vector2(pre.x, pre.z).length() > 7.0:   # BONK!
				h.trick = ""
				h.vel.x = h.wall_n.x * 2.5
				h.vel.z = h.wall_n.z * 2.5
				sfx("bonk")
	if h.landed:
		h.land_t = 0.0
		if h.trick == "dive":
			h.trick = "slide"
			h.squash = Vector2(1.2, 0.85)
			fx.burst(h.position + Vector3(0, 0.05, 0), Color(0.92, 0.88, 0.8), 8, 2.5, 2, 0.6)
		elif h.trick != "slide" and h.trick != "blj":
			h.trick = ""


func _action(h: Hero) -> void:
	if team_power and team_power.try_use(h):   # a TEAM POWER spot / the TEAM SHRINE
		return
	if open_play and open_play.extras and open_play.extras.on_action(h):   # riding DASH: the tongue
		return
	if grab and grab.on_action(h):   # GRAB / THROW / tail swing first (only when something's there)
		return
	if powers and powers.on_action(h):   # FIRE / ICE FLOWER throw instead
		return
	match h.who:
		"rocco":
			_rocco_action(h)
		"blocky":
			if h.action_t <= 0:
				h.action_t = 0.3
				h.anim_t = 0
				_mine(h)
		"lucky", "alix", "petal", "spotty", "brawlo", "kiko", "bolt", "twinkle", "poopy", "boomer", "rexy", "snowy", "ginger", "rudy":
			_friend_action(h)
		"mon":
			if h.action_t <= 0:
				h.action_t = 0.28
				h.anim_t = 0
				_mon_attack(h, null)


# ------------------------------------------------------------------ friends you unlock (team.gd)
## The nearest bad guy roughly in front of h (or null).
func _foe_ahead(h: Hero, reach: float) -> Foe:
	var best: Foe = null
	var bd := reach
	var f2 := Vector2(h.facing.x, h.facing.z).normalized()
	for f in foes:
		if is_instance_valid(f) and f.dying < 0:
			var d := f.position - h.position
			var dd := Vector2(d.x, d.z)
			if absf(d.y) < 3.0 and dd.length() < bd and (dd.length() < 0.5 or dd.normalized().dot(f2) > 0.55):
				bd = dd.length()
				best = f
	return best


func _friend_action(h: Hero) -> void:
	if h.action_t > 0:
		return
	match h.who:
		"lucky":   # SPIN JUMP: a spinning super jump (on the ground), or a flutter in the air
			h.action_t = 0.45
			if h.on_floor:
				h.vel.y = h.jump_v * 1.12
				h.on_floor = false
				h.coyote = 0
				h.spin(0.6, "side")
				fx.burst(h.position, Color("8ff0a0"), 10, 3, 4)
				sfx("jump2")
			elif h.float_t < 0.8:
				h.vel.y = maxf(h.vel.y, 5.0)
				h.float_t += 0.4
				h.spin(0.4, "side")
				sfx("jump", -6)
		"alix":   # BOW at a bad guy in front, otherwise MINE like Blocky
			var f := _foe_ahead(h, 10.0)
			h.action_t = 0.3
			h.anim_t = 0
			if f != null:
				var from := h.position + Vector3(0, h.height * 0.65, 0)
				var to := f.position + Vector3(0, f.height * 0.5, 0)
				spawn_shot("harrow", from, (to - from).normalized() * 16.0, h, 2)
				sfx("arrow")
			else:
				_mine(h)
		"petal":   # TWIRL: bonks every bad guy close around her
			h.action_t = 0.45
			h.spin(0.45, "side")
			if not h.on_floor:
				h.vel.y = maxf(h.vel.y, 3.0)
			fx.burst(h.position + Vector3(0, 0.6, 0), Color("ff8fc0"), 14, 4, 3)
			fx.ring(h.position + Vector3(0, 0.3, 0), 2.4)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(h.position) < 2.4:
					f.hurt(2, self)
			sfx("swap")
		"kiko":   # NINJA STARS: three spinning stars in a fan (aimed at a bad guy in front if there is one)
			h.action_t = 0.4
			h.anim_t = 0
			var from := h.position + Vector3(0, h.height * 0.6, 0)
			var aim := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if aim.length() < 0.1:
				aim = Vector3.RIGHT
			var f := _foe_ahead(h, 12.0)
			if f != null:
				aim = (f.position + Vector3(0, f.height * 0.5, 0) - from).normalized()
			for a in [-0.22, 0.0, 0.22]:
				spawn_shot("sparkle", from, aim.rotated(Vector3.UP, a) * 15.0, h, 2)
			sfx("arrow")
		"bolt":   # ROCKET: blasts up (once more in the air), knocking over bad guys right below
			if h.on_floor or h.rocket_left > 0:
				h.action_t = 0.5
				if not h.on_floor:
					h.rocket_left -= 1
				else:
					h.rocket_left = 1
				h.vel.y = h.jump_v * 1.35
				h.on_floor = false
				h.coyote = 0
				fx.burst(h.position, Color("ffb020"), 16, 4, 6)
				fx.burst(h.position, Color("ff4f2a"), 8, 3, 4)
				for f in foes:
					if is_instance_valid(f) and f.dying < 0 and not f.is_boss and f.position.distance_to(h.position) < 1.8:
						f.hurt(3, self)
				sfx("jump2")
		"twinkle":   # ORNAMENTS: six shiny ornaments fly out all round her
			h.action_t = 0.5
			h.anim_t = 0
			h.spin(0.4, "side")
			var from := h.position + Vector3(0, h.height * 0.55, 0)
			for k in 6:
				var a := TAU * k / 6.0
				spawn_shot("sparkle", from, Vector3(cos(a), 0.15, sin(a)) * 12.0, h, 2)
			fx.burst(h.position + Vector3(0, h.height, 0), Color("ffe14a"), 12, 4, 3)
			fx.burst(h.position + Vector3(0, h.height * 0.5, 0), Color("ff4f6d"), 8, 3, 3)
			fx.text(h.position + Vector3(0, h.height + 0.8, 0), "HO HO HO!", Color("ffe14a"), 56)
			sfx("item", -4)
		"poopy":   # TOOT BOOST: a stinky toot zooms him forward; the stink cloud makes bad guys dizzy
			h.action_t = 0.7
			h.dash_t = 0.3
			var fw := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if fw.length() < 0.1:
				fw = Vector3.RIGHT
			h.vel.x = fw.x * 14.0
			h.vel.z = fw.z * 14.0
			if not h.on_floor:
				h.vel.y = maxf(h.vel.y, 3.0)
			h.long_t = 0.0
			var cloud := h.position - fw * 0.6 + Vector3(0, 0.5, 0)
			fx.burst(cloud, Color("9ccf3a"), 16, 2.5, -1.0, 1.6)
			fx.burst(cloud, Color("6f8f2a"), 8, 1.5, -0.5, 2.0)
			fx.text(cloud + Vector3(0, 0.8, 0), "TOOT!", Color("b8e05a"), 60)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(h.position) < 3.2:
					if not f.is_boss:
						f.stuck_t = maxf(f.stuck_t, 2.5)   # P-U! too stinky to move
					f.hurt(1, self)
			sfx("toot")
		"boomer":   # KA-BOOM: blows up every bad guy around him (never hurts him), and hops him up
			h.action_t = 1.0
			h.anim_t = 0
			var at := h.position + Vector3(0, 0.6, 0)
			fx.burst(at, Color("4fa0ff"), 24, 7, 6, 1.4)
			fx.burst(at, Color("ffffff"), 12, 5, 4)
			fx.burst(at, Color("ffb020"), 10, 4, 5)
			fx.ring(h.position + Vector3(0, 0.3, 0), 3.4)
			fx.text(at + Vector3(0, 1.2, 0), "KA-BOOM!", Color("7fc0ff"), 72)
			if h.on_floor:
				h.vel.y = h.jump_v * 0.7
				h.on_floor = false
				h.coyote = 0
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(h.position) < 3.4:
					f.hurt(3, self)
			hud.buzz(40)
			sfx("slam")
		"rexy":   # CHOMP: a big bite at the bad guy in front
			h.action_t = 0.4
			h.anim_t = 0
			var fw := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if fw.length() < 0.1:
				fw = Vector3.RIGHT
			var f := _foe_ahead(h, 2.6)
			var mouth := h.position + fw * 0.9 + Vector3(0, 0.6, 0)
			fx.text(mouth + Vector3(0, 0.9, 0), "CHOMP!", Color("8ff0a0"), 56)
			if f != null:
				f.hurt(4, self)
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color.WHITE, 10, 4, 4)
				sfx("stomp")
			else:
				fx.burst(mouth, Color("8ff0a0"), 6, 2, 2)
				sfx("roar")
		"snowy":   # SNOWBALL: a big snowball that freezes the bad guy it hits
			h.action_t = 0.45
			h.anim_t = 0
			var fw := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if fw.length() < 0.1:
				fw = Vector3.RIGHT
			var f := _foe_ahead(h, 14.0)
			var aim := fw
			if f != null:
				aim = (f.position + Vector3(0, f.height * 0.5, 0) - (h.position + Vector3(0, h.height * 0.6, 0))).normalized()
			spawn_shot("snowball", h.position + Vector3(0, h.height * 0.6, 0) + fw * 0.4, aim * 15.0, h, 2)
			fx.burst(h.position + Vector3(0, h.height * 0.6, 0) + fw * 0.5, Color("e8f4ff"), 6, 2, 2)
			fx.text(h.position + Vector3(0, h.height + 0.8, 0), "BRRR!", Color("bfe6ff"), 52)
			sfx("throw" if ResourceLoader.exists("res://sfx/throw.wav") else "jump", -2)
		"ginger":   # CATCH ME!: zooms far ahead, knocking over every bad guy he runs through
			h.action_t = 0.75
			h.dash_t = 0.45
			var fw := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if fw.length() < 0.1:
				fw = Vector3.RIGHT
			h.vel.x = fw.x * 18.0
			h.vel.z = fw.z * 18.0
			h.long_t = 0.0
			fx.burst(h.position + Vector3(0, 0.3, 0), Color("ffe6c8"), 10, 3, 2)
			fx.text(h.position + Vector3(0, h.height + 0.8, 0), "CATCH ME!", Color("ffcf8a"), 52)
			sfx("jump")
		"rudy":   # NOSE GLOW: a red flash from his nose; bad guys near him get dizzy
			h.action_t = 0.6
			h.anim_t = 0
			var nose := h.position + Vector3(0, h.height * 0.75, 0)
			fx.burst(nose, Color("ff3a3a"), 20, 6, 3, 1.2)
			fx.burst(nose, Color("ffd0d0"), 8, 3, 2)
			fx.ring(h.position + Vector3(0, 0.3, 0), 4.0)
			fx.text(nose + Vector3(0, 1.0, 0), "JINGLE!", Color("ff6a6a"), 56)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(h.position) < 4.0:
					if not f.is_boss:
						f.stuck_t = maxf(f.stuck_t, 2.5)   # dazzled!
					f.hurt(1, self)
			sfx("item", -2)
		"spotty", "brawlo":   # DASH / BASH: a burst forward that knocks bad guys over (BRAWLO also smashes blocks)
			h.action_t = 0.6 if h.who == "spotty" else 0.75
			h.dash_t = 0.35 if h.who == "spotty" else 0.4
			var fw := Vector3(h.facing.x, 0, h.facing.z).normalized()
			if fw.length() < 0.1:
				fw = Vector3.RIGHT
			h.vel.x = fw.x * (16.0 if h.who == "spotty" else 12.0)
			h.vel.z = fw.z * (16.0 if h.who == "spotty" else 12.0)
			h.long_t = 0.0
			fx.burst(h.position + Vector3(0, 0.3, 0), Color(0.95, 0.9, 0.8), 10, 3, 2)
			sfx("jump" if h.who == "spotty" else "stomp")


## Every frame for the hero you steer: PETAL floats while you hold JUMP, LUCKY falls
## slowly, and a DASH / BASH keeps going and hits whatever it runs into.
func _friend_air(h: Hero, dt: float) -> void:
	if h.who == "bolt" and h.on_floor and h.action_t <= 0:
		h.rocket_left = 1
	if h.who == "bolt" and not h.on_floor and h.vel.y > 4.0 and h.action_t > 0.2 and int(h.action_t * 30) % 2 == 0:
		fx.burst(h.position + Vector3(0, 0.3, 0), Color("ffb020"), 1, 1.0, -2.0, 0.35)   # rocket flames
	if h.who == "ginger" and h.dash_t > 0 and int(h.dash_t * 40) % 2 == 0:   # CATCH ME!: cookie crumbs fly
		fx.burst(h.position + Vector3(0, 0.3, 0), Color("c8803f"), 1, 1.0, 1.0, 0.8)
	if h.who == "poopy" and h.dash_t > 0 and int(h.dash_t * 40) % 2 == 0:
		fx.burst(h.position + Vector3(0, 0.4, 0), Color("9ccf3a"), 1, 1.0, -1.0, 1.2)   # a stinky trail
	if h.who == "twinkle" and h.on_floor and Vector2(h.vel.x, h.vel.z).length() > 3.0 and int(h.anim_t * 8) % 6 == 0:
		fx.burst(h.position + Vector3(0, h.height * 0.6, 0), [Color("ff4f6d"), Color("ffe14a"), Color("4fa0ff")][int(h.anim_t * 3) % 3], 1, 1.5, 2, 0.6)   # twinkly lights
	match h.who:
		"petal":
			if jump_held and not h.on_floor and h.vel.y < 0 and h.float_t < 1.6:
				h.float_t += dt
				h.vel.y = maxf(h.vel.y, -0.4)   # float!
				if int(h.float_t * 20) % 4 == 0:
					fx.burst(h.position + Vector3(0, 0.1, 0), Color("ffd6ea"), 1, 1.0, 1, 0.5)
		"lucky":
			if jump_held and h.vel.y < 0:
				h.vel.y += Actor.GRAVITY * grav * 0.35 * dt   # floaty
	if h.dash_t > 0:
		h.dash_t -= dt
		var fw := Vector3(h.vel.x, 0, h.vel.z)
		if fw.length() > 1.0:
			fw = fw.normalized()
			var keep: float = {"spotty": 16.0, "ginger": 18.0}.get(h.who, 12.0)
			h.vel.x = fw.x * keep
			h.vel.z = fw.z * keep
		for f in foes:
			if is_instance_valid(f) and f.dying < 0 and not f.is_boss and h.overlaps(f, 0.35):
				f.hurt(3, self)
				sfx("stomp")
			elif is_instance_valid(f) and f.dying < 0 and f.is_boss and h.overlaps(f, 0.2) and h.who == "brawlo":
				f.hurt(1, self)
		if h.who == "brawlo" and fw.length() > 0.1:   # smash the block in front
			var c := Vector3i(floori(h.position.x + fw.x * (h.hw + 0.4)), floori(h.position.y + 0.5), floori(h.position.z + fw.z * (h.hw + 0.4)))
			if level.get_cell(c.x, c.y, c.z) != Level.AIR:
				hit_block(c, 3, h)


## The partner's attack: as the hero you steer (target = null: aim in front) or as the helper.
func _mon_attack(h: Hero, target: Foe) -> void:
	var dmg := 1 + h.stage + mega.bonus()
	var from := h.position + Vector3(0, h.height * 0.6, 0)
	var aim := Vector3(h.facing.x, 0, h.facing.z).normalized()
	if aim.length() < 0.1:
		aim = Vector3.RIGHT
	if target == null:   # auto-aim at a bad guy roughly in front
		var best := 9.0
		for f in foes:
			if is_instance_valid(f) and f.dying < 0:
				var d := f.position + Vector3(0, f.height * 0.5, 0) - from
				if d.length() < best and Vector3(d.x, 0, d.z).normalized().dot(aim) > 0.5:
					best = d.length()
					target = f
	if target:
		aim = (target.position + Vector3(0, target.height * 0.5, 0) - from).normalized()
	match h.line:
		"water":
			spawn_shot("water", from, aim * 14.0, h, dmg)
			sfx("zap", -6)
		"fire":
			var flat := Vector3(aim.x, 0, aim.z).normalized()
			spawn_shot("fireball", from, flat * 8.0 + Vector3(0, 2, 0), h, dmg)
			sfx("jump2", -6)
		"grass":
			_vine_whip(h, aim, dmg + 1)
		"rock":   # a boulder that bounces along and smashes blocks
			var flat := Vector3(aim.x, 0, aim.z).normalized()
			spawn_shot("rock", from, flat * 7.5 + Vector3(0, 3, 0), h, dmg + 1)
			sfx("break", -8)
		"ghost":   # flies straight through walls
			spawn_shot("shadow", from, aim * 11.0, h, dmg)
			sfx("zap", -8)
		"bird":
			_gust(h, aim, dmg)
		"mind":   # an orb that chases the nearest bad guy
			spawn_shot("orb", from, aim * 9.0, h, dmg)
			sfx("zap", -6)
		"ice":   # a fast beam that goes through a whole line of bad guys
			spawn_shot("ice", from, aim * 18.0, h, dmg)
			sfx("zap", -2)
		"bug":
			_string_shot(h, aim, dmg)
		"dragon":
			_dragon_breath(h, aim, dmg + 1)
		"fairy":   # three sparkles in a fan
			for a in [-0.3, 0.0, 0.3]:
				spawn_shot("sparkle", from, aim.rotated(Vector3.UP, a) * 12.0, h, dmg)
			sfx("coin", -8)
		"poison":   # a goo ball that bounces along
			spawn_shot("goo", from, Vector3(aim.x, 0, aim.z).normalized() * 9.0 + Vector3(0, 4, 0), h, dmg)
			sfx("stomp", -10)
		"steel":   # a steel spike through a whole line of bad guys
			spawn_shot("spike", from, aim * 17.0, h, dmg)
			sfx("arrow", -4)
		"fight":   # a short, super strong punch
			spawn_shot("punch", from, aim * 14.0, h, dmg + 2)
			sfx("bonk", -4)
		"sound":   # a music note that waves through walls
			spawn_shot("note", from, aim * 10.0, h, dmg)
			sfx("coin", -10)
		"bomb":   # a blue bomb in an arc: BOOM where it lands, on everyone near (stronger as it evolves)
			spawn_shot("pbomb", from, Vector3(aim.x, 0, aim.z).normalized() * 7.5 + Vector3(0, 6.5, 0), h, 2 + dmg)
			sfx("jump", -8)
		"star":   # two quick stars side by side
			for a in [-0.1, 0.1]:
				spawn_shot("sparkle", from, aim.rotated(Vector3.UP, a) * 17.0, h, dmg)
			sfx("coin", -6)
		"cactus":   # five needles in a wide fan
			for a in [-0.5, -0.25, 0.0, 0.25, 0.5]:
				spawn_shot("spike", from, aim.rotated(Vector3.UP, a) * 14.0, h, dmg)
			sfx("arrow", -6)
		"kicker":   # one hard, fast ball
			spawn_shot("rock", from, aim * 18.0, h, dmg + 1)
			sfx("bonk", -4)
		"bee":   # a blob of honey: the bad guy it's aimed at is STUCK for a moment
			spawn_shot("sparkle", from, aim * 15.0, h, dmg)
			if target and not target.is_boss and target.stuck_t <= 0 and target.unstick_t <= 0:
				target.stuck_t = BEE_STICK
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "STUCK!", Color("ffe14a"), 44, 0.7)
			sfx("coin", -8)
		"robot":   # a magnet bolt: it also tugs the bad guy a little way towards you
			spawn_shot("spark", from, aim * 16.0, h, dmg)
			if target and not target.is_boss:
				var tug := Vector3(h.position.x - target.position.x, 0, h.position.z - target.position.z)
				if tug.length() > 2.5:
					target.position += tug.normalized() * ROBOT_TUG
			sfx("zap", -5)
		"clock":   # a tick shot: the bad guy it's aimed at is FROZEN in time for a moment
			spawn_shot("sparkle", from, aim * 16.0, h, dmg)
			if target and not target.is_boss and target.stuck_t <= 0:
				target.stuck_t = CLOCK_FREEZE
				target.time_stop = true
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "TICK!", Color("9fe8ff"), 44, 0.7)
			sfx("mine", -6)
		"rocket":   # a pop shot: it also hurts the bad guys standing next to the one it's aimed at
			spawn_shot("sparkle", from, aim * 17.0, h, dmg)
			if target:
				for f2 in foes:
					if is_instance_valid(f2) and f2 != target and f2.dying < 0 and not f2.is_boss and f2.position.distance_to(target.position) < POP_R:
						f2.hurt(POP_DMG, self)
						fx.burst(f2.position + Vector3(0, f2.height * 0.5, 0), Color("ffd23a"), 6, 5)
				fx.burst(target.position + Vector3(0, target.height * 0.6, 0), Color("ff6ad0"), 10, 6)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "POP!", Color("ff6ad0"), 44, 0.6)
			sfx("jump2", -6)
		"train":   # a whistle blast: the bad guy it's aimed at is blown back
			spawn_shot("sparkle", from, aim * 16.0, h, dmg)
			if target and not target.is_boss:
				var back: Vector3 = target.position - h.position
				back.y = 0
				target.vel += back.normalized() * TOOT_PUSH + Vector3(0, 4, 0)
				fx.burst(target.position + Vector3(0, target.height * 0.6, 0), Color("f4f6ff"), 10, 5)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "TOOT!", Color("ff8a6a"), 44, 0.6)
			sfx("alert", -8)
		"knight":   # a lance: it goes through every bad guy in its way
			spawn_shot("spike", from, aim * 18.0, h, dmg)
			sfx("swap", -6)
		"pinball":   # a ping: the bad guy it's aimed at is bounced up in the air
			spawn_shot("rock", from, aim * 17.0, h, dmg)
			if target and not target.is_boss:
				target.vel += Vector3(0, PING_UP + Workshop.ping_up(self), 0)
				fx.burst(target.position + Vector3(0, target.height * 0.6, 0), Color("ff5aa8"), 10, 5)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "PING!", Color("ffd23a"), 44, 0.6)
			sfx("jump2", -8)
		"puck":   # a slap shot: fast, and the bad guy it's aimed at slides away
			spawn_shot("rock", from, aim * 24.0, h, dmg)
			if target and not target.is_boss:
				var back2: Vector3 = target.position - h.position
				back2.y = 0
				target.vel += back2.normalized() * (SLAP_PUSH + Workshop.slap_push(self))
				fx.burst(target.position + Vector3(0, 0.3, 0), Color("eaf6ff"), 10, 5)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "CLACK!", Color("bfe6ff"), 44, 0.6)
			sfx("bonk", -8)
		"bubble":   # a bubble: the bad guy it's aimed at is stuck in it for a moment
			spawn_shot("rock", from, aim * 15.0, h, dmg)
			if target and not target.is_boss:
				target.stuck_t = maxf(target.stuck_t, BUBBLE_STICK + Workshop.bubbly_stick(self))
				fx.burst(target.position + Vector3(0, target.height * 0.6, 0), Color("dff4ff"), 10, 4)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "BUBBLED!", Color("9fe0ff"), 44, 0.6)
			sfx("item", -8)
		"domino":   # a topple: it knocks the bad guy it's aimed at into the next one along
			spawn_shot("rock", from, aim * 18.0, h, dmg)
			if target and not target.is_boss:
				for f2 in foes:
					if is_instance_valid(f2) and f2 != target and f2.dying < 0 and not f2.is_boss and f2.position.distance_to(target.position) < TOPPLE_R + Workshop.topple_far(self):
						f2.hurt(dmg, self)
						fx.text(f2.position + Vector3(0, f2.height + 0.8, 0), "CLACK!", Color("fdfdf4"), 44, 0.6)
						break
			sfx("bonk", -8)
		"whale":   # a spout: the bad guy it's aimed at is shot up in the air
			spawn_shot("water", from, aim * 15.0, h, dmg)
			if target and not target.is_boss:
				target.vel.y = maxf(target.vel.y, SPOUT_UP)
				fx.burst(target.position + Vector3(0, 0.2, 0), Color("7fd4ff"), 10, 6)
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "SPLASH!", Color("7fd4ff"), 44, 0.6)
			sfx("swap", -6)
		"dino":   # a chomp: a short, hard bite (more damage the closer the bad guy is)
			var near: bool = target != null and target.position.distance_to(h.position) < DINO_BITE
			spawn_shot("rock", from, aim * 17.0, h, dmg + (DINO_EXTRA if near else 0))
			if near:
				fx.text(target.position + Vector3(0, target.height + 0.8, 0), "CHOMP!", Color("8fe07a"), 48, 0.7)
				fx.burst(target.position + Vector3(0, target.height * 0.5, 0), Color("fdfdff"), 8, 5)
			sfx("bonk", -4)
		_:
			spawn_shot("spark", from, aim * 13.0, h, dmg)
			sfx("zap", -4)
	_crown_spit(h, aim, dmg)


## MEGA crowns: the red crown (fire line) spits fire, the blue crown (water line) spits water and
## the green crown (grass line) spits leaves, from up on the crown, with every attack.
func _crown_spit(h: Hero, aim: Vector3, dmg: int) -> void:
	if not h.mega or not mega.active() or not Mega.CROWNS.has(h.line):
		return
	var top := h.position + Vector3(0, h.height * 1.15, 0)
	var kind: String = {"fire": "fireball", "water": "water", "grass": "sparkle"}[h.line]
	var v := aim * 13.0
	if kind == "fireball":
		v = Vector3(aim.x, 0, aim.z).normalized() * 9.0 + Vector3(0, 3, 0)
	spawn_shot(kind, top, v, h, dmg + 1)
	shots.back()["crown"] = true
	fx.burst(top, Mega.CROWNS[h.line], 6, 2.5, 2, 0.5)


## Bad guys in front of a partner (within reach, inside a cone), for the close-up moves.
func _foes_in_front(h: Hero, flat: Vector3, reach: float, cone: float) -> Array:
	var out := []
	for f in foes:
		if is_instance_valid(f) and f.dying < 0:
			var d := f.position - h.position
			var fl := Vector2(d.x, d.z)
			if absf(d.y) < 1.8 and fl.length() < reach + f.hw and (fl.length() < 0.6 or fl.normalized().dot(Vector2(flat.x, flat.z)) > cone):
				out.append(f)
	return out


## Bird: a gust of wind that knocks bad guys back.
func _gust(h: Hero, aim: Vector3, dmg: int) -> void:
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	var reach := 3.5 + h.stage * 0.6
	for i in 3:
		fx.burst(h.position + Vector3(0, h.height * 0.6, 0) + flat * (0.8 + i * 1.0), Color(1, 1, 1), 4, 3, 0, 0.8)
	sfx("swap", -4)
	for f in _foes_in_front(h, flat, reach, 0.4):
		f.hurt(dmg, self)
		if not f.is_boss:
			f.vel += flat * 9.0 + Vector3(0, 5, 0)


## Bug: a long sticky string (longer than a vine) that pulls bad guys in.
func _string_shot(h: Hero, aim: Vector3, dmg: int) -> void:
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	var reach := 4.0 + h.stage * 0.6
	fx.vine(h.position + Vector3(0, h.height * 0.55, 0), flat, reach)
	sfx("arrow", -6)
	for f in _foes_in_front(h, flat, reach, 0.6):
		f.hurt(dmg, self)
		if not f.is_boss:
			f.vel -= flat * 6.0


## Dragon: a short blast of fire breath that hits everything in front.
func _dragon_breath(h: Hero, aim: Vector3, dmg: int) -> void:
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	var reach := 2.6 + h.stage * 0.5
	for i in 4:
		fx.burst(h.position + Vector3(0, h.height * 0.6, 0) + flat * (0.5 + i * reach / 4.0), [Color("ffb02e"), Color("ff6a2a")][i % 2], 5, 2.5, 0, 0.9)
	sfx("jump2", -4)
	for f in _foes_in_front(h, flat, reach, 0.35):
		f.hurt(dmg, self)


## Grass: a vine lashes out in front. It hits bad guys and digs one block.
func _vine_whip(h: Hero, aim: Vector3, dmg: int) -> void:
	var reach := 2.2 + h.stage * 0.4
	var flat := Vector3(aim.x, 0, aim.z).normalized()
	fx.vine(h.position + Vector3(0, h.height * 0.55, 0), flat, reach)
	sfx("mine", -4)
	var hit := false
	for f in foes:
		if is_instance_valid(f) and f.dying < 0:
			var d := f.position - h.position
			if absf(d.y) < 1.8 and Vector2(d.x, d.z).length() < reach + f.hw and Vector2(d.x, d.z).normalized().dot(Vector2(flat.x, flat.z)) > 0.3:
				f.hurt(dmg, self)
				hit = true
	if not hit and h == leader():
		var c := Vector3i(floori(h.position.x + flat.x * (h.hw + 0.6)), floori(h.position.y + 0.3), floori(h.position.z + flat.z * (h.hw + 0.6)))
		if level.get_cell(c.x, c.y, c.z) != Level.AIR:
			hit_block(c, 1, h)


func _slam_land(h: Hero) -> void:
	note("butt slam")
	h.slam = ""
	h.vel.y = 5
	h.squash = Vector2(1.35, 0.7)
	fx.shake = 0.5
	sfx("slam")
	fx.burst(h.position + Vector3(0, 0.1, 0), Color(0.95, 0.9, 0.8), 16, 5, 14)
	if treasure and is_instance_valid(treasure) and level.is_home and treasure.pound(h.position):
		return   # dug up a chest (the grass stays)
	var c := Vector3i(floori(h.position.x), floori(h.position.y) - 1, floori(h.position.z))
	hit_block(c, 3, h)
	for f in foes:
		if is_instance_valid(f) and f.dying < 0 and not f.is_boss and absf(f.position.x - h.position.x) < 2.8 and absf(f.position.z - h.position.z) < 2.2 and absf(f.position.y - h.position.y) < 1.2:
			f.hurt(2, self)


func _mine(h: Hero) -> void:
	# hit a bad guy in front first
	for f in foes:
		if is_instance_valid(f) and f.dying < 0:
			var d := f.position - h.position
			if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < 1.5 + f.hw and Vector2(d.x, d.z).normalized().dot(Vector2(h.facing.x, h.facing.z).normalized()) > 0.2:
				f.hurt(2, self)
				sfx("stomp")
				return
	var f := h.facing
	var cx := floori(h.position.x)
	var cz := floori(h.position.z)
	if absf(f.x) >= absf(f.z):
		cx = floori(h.position.x + signf(f.x) * (h.hw + 0.45))
	else:
		cz = floori(h.position.z + signf(f.z) * (h.hw + 0.45))
	for y in [floori(h.position.y + 0.3), floori(h.position.y + 1.2)]:
		if level.get_cell(cx, y, cz) != Level.AIR:
			hit_block(Vector3i(cx, y, cz), Workshop.pick_power(self), h)
			return
	var below := Vector3i(floori(h.position.x), floori(h.position.y) - 1, floori(h.position.z))
	if level.get_cell(below.x, below.y, below.z) != Level.AIR:
		hit_block(below, Workshop.pick_power(self), h)
	else:
		sfx("mine", -8)


## Hits a block with this much power. Returns true if something was there.
func hit_block(c: Vector3i, power: int, by: Hero) -> bool:
	var t := level.get_cell(c.x, c.y, c.z)
	if t == Level.AIR:
		return false
	var center := Vector3(c) + Vector3(0.5, 0.5, 0.5)
	if t == Level.MYSTERY:
		_open_mystery(c)
		return true
	if t == Level.BEDROCK or t == Level.USED or (c.z < 3 and not level.open) or level.locked.has(c):
		sfx("bonk", -4)
		fx.burst(center, Color(0.8, 0.8, 0.8), 4, 2)
		return true
	var dmg: int = level.damage.get(c, 0) + power
	if dmg >= Level.HITS[t]:
		level.set_cell(c.x, c.y, c.z, Level.AIR)
		sfx("break")
		fx.burst(center, Level.COLORS[t], 16, 5)
		if ORE_OF.has(t):
			var o: String = ORE_OF[t]
			ores_dug += 1
			var got := 2 if Workshop.bonus_ore(self, ores_dug) else 1   # ORE FINDER
			ores[o] += got
			var col: Color = Color(1, 1, 1) if o == "stone" else Level.COLORS[t].lightened(0.2)
			fx.text(center + Vector3(0, 0.4, 0.6), "+%d %s" % [got, o.to_upper()], col, 52 if got == 1 else 64)
		elif t == Level.BRICK:
			coins += 1
			fx.text(center + Vector3(0, 0.4, 0.6), "+1", Color("ffd23a"), 52)
	else:
		level.damage[c] = dmg
		sfx("mine")
		fx.burst(center, Level.COLORS[t], 6, 3)
		fx.text(center + Vector3(0, 0.6, 0.6), "%d/%d" % [dmg, Level.HITS[t]], Color(1, 1, 1, 0.9), 36, 0.5)
	return true


func _open_mystery(c: Vector3i) -> void:
	note("? block")
	level.set_cell(c.x, c.y, c.z, Level.USED)
	var top := Vector3(c) + Vector3(0.5, 1.1, 0.5)
	if powers and powers.from_block(top):   # a power-up comes out
		return
	if hearts < max_hearts() and randf() < 0.4:
		hearts += 1
		sfx("heart")
		var h := level.prop("heart", top, 0.8)
		_pop_away(h)
		fx.text(top + Vector3(0, 0.6, 0.6), "+1 HEART", Color("ff8fa6"), 52)
	else:
		coins += 3
		sfx("item")
		var cn := level.prop("coin", top, 0.8)
		_pop_away(cn)
		fx.text(top + Vector3(0, 0.6, 0.6), "+3", Color("ffd23a"), 56)


func _pop_away(s: Node3D) -> void:
	var tw := create_tween()
	tw.tween_property(s, "position", s.position + Vector3(0, 1.4, 0), 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if s is Sprite3D:
		tw.tween_property(s, "modulate:a", 0.0, 0.25)
	else:
		tw.parallel().tween_property(s, "rotation:y", TAU * 2, 0.35)
		tw.tween_property(s, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(s.queue_free)


func _thunderbolt() -> void:
	super_charge = 0
	var m: Hero = heroes.mon
	note("SUPER " + Mons.LINES[m.line].super)
	var info: Dictionary = Mons.LINES[m.line]
	var power := 4 + m.stage + mega.bonus() * 2
	fx.shake = 0.9
	hud.say(info.super + "!", display_name("mon") + "'s SUPER", 1.6)
	speak(display_name("mon").capitalize() + "!", "mon")
	var at := m.position if m.visible else leader().position
	var lx := at.x
	match m.line:
		"water":
			sfx("slam")
			fx.wave(at, level)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and absf(f.position.x - lx) < 14 and f.position.y < at.y + 4:
					f.hurt(power - (1 if f.is_boss else 0), self)
		"grass":
			sfx("thunder")
			var dir := 1.0 if leader().facing.x >= 0 else -1.0
			fx.beam(at + Vector3(0, 0.8, 0), dir, 18.0)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and (f.position.x - lx) * dir > -1 and absf(f.position.x - lx) < 18 and absf(f.position.y - at.y) < 6:
					f.hurt(power - (1 if f.is_boss else 0), self)
		"fire":
			sfx("boss_down")
			fx.ring(at, 7.0)
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(at) < 7.5:
					f.hurt(power - (1 if f.is_boss else 0), self)
		"rock", "ghost", "bird", "mind", "ice", "bug", "dragon", "fairy", "poison", "steel", "fight", "sound", "bomb", "star", "cactus", "kicker", "bee", "robot", "clock", "dino", "rocket", "whale", "train", "knight", "pinball", "puck", "bubble", "domino":
			_new_super(m.line, at, power)
		_:
			sfx("thunder")
			var hit := 0
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and absf(f.position.x - lx) < 15:
					fx.bolt(f.position)
					f.hurt(power - (1 if f.is_boss else 0), self)
					hit += 1
			for i in maxi(0, 4 - hit):
				var x := lx + randf_range(-8, 8)
				fx.bolt(Vector3(x, level.ground_below(x, 6, 16), randf_range(4, 9)))
	super_charge = 0   # bad guys beaten by the SUPER don't refill it


const STARFALL_COINS := 2      # STARFALL (the star partner's SUPER): coins for every bad guy it hits

const BEE_STICK := 2.0         # the bee partner's honey: a bad guy is stuck this long (its SUPER: twice that)
const CLOCK_FREEZE := 1.5      # the clock partner's tick shot: a bad guy is frozen this long (its SUPER: 3 times that)
const DINO_BITE := 5.0         # the dino partner's CHOMP bites DINO_EXTRA harder on a bad guy this close
const DINO_EXTRA := 2
const PING_UP := 9.0           # the pinball partner's PING bounces a bad guy up this fast
const SLAP_PUSH := 10.0        # the puck partner's SLAP SHOT slides a bad guy away this fast
const BUBBLE_STICK := 2.0      # the bubble partner's BUBBLE holds a bad guy this long (its SUPER: 1 s longer)
const TOPPLE_R := 3.5          # the domino partner's TOPPLE also hits one bad guy this close to its target
const TOOT_PUSH := 9.0         # the train partner's WHISTLE blows a bad guy back this fast
const POP_R := 3.5             # the firework partner's POP also hits bad guys this close to its target ...
const POP_DMG := 2             # ... this hard
const SPOUT_UP := 11.0         # the whale partner's SPOUT shoots a bad guy up this fast
const ROBOT_TUG := 1.5         # the robot partner's magnet bolt pulls a bad guy this far (its SUPER: all the way in)

## The SUPERs of the newer partners (they reach all round, not just left and right).
func _new_super(line: String, at: Vector3, power: int) -> void:
	var reach := {"rock": 12.0, "ghost": 14.0, "bird": 9.0, "mind": 18.0, "ice": 12.0, "bug": 14.0, "dragon": 15.0, "fairy": 8.0,
		"poison": 12.0, "steel": 13.0, "fight": 7.0, "sound": 16.0, "bomb": 9.0, "star": 16.0, "cactus": 13.0, "kicker": 11.0, "bee": 12.0, "robot": 13.0, "clock": 14.0, "dino": 10.0, "rocket": 15.0, "whale": 12.0, "train": 13.0, "knight": 11.0, "pinball": 12.0, "puck": 12.0, "bubble": 12.0, "domino": 14.0}[line] as float
	match line:
		"rock":
			sfx("slam")
			fx.shake = 1.6
			fx.wave(at, level)
		"ghost":
			sfx("alert")
			fx.text(at + Vector3(0, 2.4, 0.4), "BOO!", Color("b98cff"), 88, 1.4)
		"bird":
			sfx("swap")
			fx.ring(at, reach)
			fx.ring(at + Vector3(0, 1.5, 0), reach * 0.7)
		"mind":
			sfx("thunder")
			fx.ring(at, 4.0)
		"ice":
			sfx("thunder")
			for i in 24:
				fx.burst(at + Vector3(randf_range(-reach, reach) * 0.7, randf_range(1, 5), randf_range(-reach, reach) * 0.7), Color("e8faff"), 4, 1.5, 6, 1.2)
		"bug":
			sfx("arrow")
		"dragon":
			sfx("boss_down")
			for i in 4:   # meteors where there's no one to hit
				var p := at + Vector3(randf_range(-9, 9), 0, randf_range(-4, 4))
				fx.bolt(p)
				fx.burst(p + Vector3(0, 0.5, 0), Color("ff7a2a"), 10, 4)
		"poison":
			sfx("zap")
			for i in 18:   # a big purple-green cloud
				fx.burst(at + Vector3(randf_range(-reach, reach) * 0.6, randf_range(0.5, 3), randf_range(-reach, reach) * 0.6), Color("a45bd6") if i % 2 == 0 else Color("9cff4a"), 5, 1.5, 2, 1.6)
		"steel":
			sfx("arrow")
			fx.ring(at, reach)
			for i in 10:
				fx.bolt(at + Vector3(randf_range(-reach, reach) * 0.6, 0, randf_range(-reach, reach) * 0.6))
		"fight":
			sfx("boss_hit")
			fx.shake = 0.8
			fx.text(at + Vector3(0, 2.6, 0.4), "POW! POW! POW!", Color("ffd23a"), 80, 1.4)
		"sound":
			sfx("heart")
			fx.ring(at, reach * 0.5)
			fx.text(at + Vector3(0, 2.6, 0.4), "LA LA LAAA...", Color("ffb84a"), 70, 1.6)
		"bomb":
			sfx("boss_down")
			fx.shake = 1.4
			fx.ring(at, reach)
			fx.burst(at + Vector3(0, 0.8, 0), Color("5aa8ff"), 40, 10, 8)
			fx.burst(at + Vector3(0, 0.8, 0), Color.WHITE, 16, 6, 5)
			fx.text(at + Vector3(0, 2.6, 0.4), "KA-BOOM!", Color("7fb8ff"), 88, 1.4)
		"star":
			sfx("item")
			for i in 8:   # stars fall all around
				var sp := at + Vector3(randf_range(-reach, reach) * 0.6, randf_range(3, 7), randf_range(-reach, reach) * 0.6)
				fx.burst(sp, Color("ffe14a"), 5, 2, 14, 1.3)
			fx.text(at + Vector3(0, 2.6, 0.4), "STARFALL!", Color("ffe14a"), 80, 1.4)
		"cactus":
			sfx("arrow")
			fx.ring(at, reach * 0.6)
			for i in 16:   # needles fly out all round
				var a := i * TAU / 16
				fx.burst(at + Vector3(cos(a) * 1.2, 0.8, sin(a) * 1.2), Color("d8ffd0"), 3, 9, 2, 0.6)
			fx.text(at + Vector3(0, 2.6, 0.4), "NEEDLE STORM!", Color("8fe89a"), 80, 1.4)
		"bee":
			sfx("coin")
			fx.ring(at, reach)
			for i in 14:   # honey splashes all round
				var a := i * TAU / 14
				fx.burst(at + Vector3(cos(a) * reach * 0.5, 0.3, sin(a) * reach * 0.5), Color("ffc21e"), 4, 3, 8, 1.2)
			fx.text(at + Vector3(0, 2.6, 0.4), "HONEY FLOOD!", Color("ffc21e"), 80, 1.4)
		"robot":
			sfx("zap")
			fx.shake = 0.6
			fx.ring(at, reach)
			fx.ring(at, reach * 0.4)
			fx.text(at + Vector3(0, 2.6, 0.4), "MEGA MAGNET!", Color("7fd4ff"), 80, 1.4)
		"clock":
			sfx("item")
			fx.ring(at, reach)
			fx.ring(at, reach * 0.66)
			fx.ring(at, reach * 0.33)
			fx.text(at + Vector3(0, 2.6, 0.4), "TIME STOP!", Color("9fe8ff"), 80, 1.4)
		"rocket":
			sfx("slam")
			fx.ring(at, reach)
			for i in 8:   # fireworks all round
				var a := i * TAU / 8
				fx.burst(at + Vector3(cos(a) * reach * 0.55, 3.0 + (i % 3) * 1.5, sin(a) * reach * 0.55), [Color("ff6ad0"), Color("ffd23a"), Color("7fd4ff"), Color("8fe07a")][i % 4], 14, 8, 3, 1.0)
			fx.text(at + Vector3(0, 2.6, 0.4), "GRAND FINALE!", Color("ff6ad0"), 80, 1.4)
		"train":
			sfx("alert")
			fx.shake = 0.7
			fx.ring(at, reach)
			for i in 10:   # puffs of steam all round
				var a2 := i * TAU / 10
				fx.burst(at + Vector3(cos(a2) * reach * 0.5, 0.8, sin(a2) * reach * 0.5), Color("f4f6ff"), 10, 5, -2, 1.2)
			fx.text(at + Vector3(0, 2.6, 0.4), "FULL STEAM!", Color("ff8a6a"), 80, 1.4)
		"knight":
			sfx("slam")
			fx.shake = 0.6
			fx.ring(at, reach)
			fx.text(at + Vector3(0, 2.6, 0.4), "ROYAL CHARGE!", Color("ffd23a"), 80, 1.4)
		"pinball":
			sfx("jump2")
			fx.shake = 0.6
			fx.ring(at, reach)
			for i in 8:   # silver balls pinging out all round
				var a3 := i * TAU / 8
				fx.burst(at + Vector3(cos(a3) * reach * 0.5, 0.8, sin(a3) * reach * 0.5), Color("dfe6f4"), 8, 6, 4, 1.0)
			fx.text(at + Vector3(0, 2.6, 0.4), "MULTIBALL!", Color("ff5aa8"), 80, 1.4)
		"puck":
			sfx("slam")
			fx.shake = 0.6
			fx.ring(at, reach)
			fx.burst(at + Vector3(0, 0.4, 0), Color("eaf6ff"), 30, 9, 2, 1.2)
			fx.text(at + Vector3(0, 2.6, 0.4), "POWER PLAY!", Color("bfe6ff"), 80, 1.4)
		"bubble":
			sfx("item")
			fx.shake = 0.4
			fx.ring(at, reach)
			for i in 10:   # bubbles floating up all round
				var a4 := i * TAU / 10
				fx.burst(at + Vector3(cos(a4) * reach * 0.55, 1.0, sin(a4) * reach * 0.55), Color("dff4ff"), 6, 3, 5, 1.2)
			fx.text(at + Vector3(0, 2.6, 0.4), "BUBBLE BATH!", Color("9fe0ff"), 80, 1.4)
		"domino":
			sfx("slam")
			fx.shake = 1.0
			fx.ring(at, reach)
			fx.burst(at + Vector3(0, 0.4, 0), Color("fdfdf4"), 30, 9, 2, 1.2)
			fx.text(at + Vector3(0, 2.6, 0.4), "CHAIN REACTION!", Color("fdfdf4"), 80, 1.4)
		"whale":
			sfx("swap")
			fx.shake = 0.6
			fx.ring(at, reach)
			fx.ring(at, reach * 0.5)
			fx.text(at + Vector3(0, 2.6, 0.4), "BIG SPLASH!", Color("7fd4ff"), 80, 1.4)
		"dino":
			sfx("slam")
			fx.shake = 1.0
			fx.ring(at, reach)
			for i in 10:   # rocks jump out of the ground
				var a := i * TAU / 10
				fx.burst(at + Vector3(cos(a) * reach * 0.6, 0.2, sin(a) * reach * 0.6), Color("b08a60"), 5, 7, 3, 0.8)
			fx.text(at + Vector3(0, 2.6, 0.4), "DINO STOMP!", Color("8fe07a"), 80, 1.4)
		"kicker":
			sfx("boss_hit")
			fx.shake = 0.9
			fx.ring(at, reach * 0.5)
			fx.ring(at, reach)
			fx.text(at + Vector3(0, 2.6, 0.4), "GOAL! GOAL! GOAL!", Color("ffe14a"), 80, 1.4)
		"fairy":
			sfx("heart")
			fx.ring(at, reach)
			if hearts < max_hearts():
				hearts = max_hearts()
				fx.text(at + Vector3(0, 2.2, 0.4), "HEARTS FULL!", Color("ff8fc8"), 56, 1.4)
	for f in foes:
		if not is_instance_valid(f) or f.dying >= 0 or f.position.distance_to(at) > reach:
			continue
		if line == "rock" and f.position.y > at.y + 3:
			continue   # the quake only gets bad guys on the ground
		match line:
			"ghost":
				fx.burst(f.position + Vector3(0, f.height, 0), Color("8a6fd6"), 10, 3)
			"mind":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("e05fb0"), 12, 4)
			"bug":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("7cb342"), 14, 3, 2)
			"dragon":
				fx.bolt(f.position)
				fx.burst(f.position + Vector3(0, 0.5, 0), Color("ff7a2a"), 10, 4)
			"bird":
				if not f.is_boss:
					f.vel += Vector3(0, 10, 0)
			"poison":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("9cff4a"), 10, 3, 2)
			"steel":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("dfe8ff"), 12, 5)
			"fight":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("ffd23a"), 14, 6)
				if not f.is_boss:
					f.vel += Vector3(0, 7, 0)
			"sound":
				fx.text(f.position + Vector3(0, f.height + 0.6, 0), "Zzz", Color("cfe8ff"), 48, 1.6)
			"bomb":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("5aa8ff"), 14, 6)
				if not f.is_boss:
					f.vel += Vector3(0, 8, 0)
			"cactus":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("8fe89a"), 12, 5)
			"bee":   # everybody's stuck in honey
				fx.burst(f.position + Vector3(0, 0.3, 0), Color("ffc21e"), 10, 4, 8)
				if not f.is_boss:
					f.stuck_t = BEE_STICK * 2.0
			"clock":   # everybody's frozen in time
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("9fe8ff"), 10, 4)
				if not f.is_boss:
					f.stuck_t = CLOCK_FREEZE * 3.0
					f.time_stop = true
			"rocket":   # a firework each
				fx.burst(f.position + Vector3(0, f.height + 0.5, 0), Color("ffd23a"), 12, 7)
			"train":   # blown away from the middle
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("f4f6ff"), 10, 5)
				if not f.is_boss:
					var away2: Vector3 = f.position - at
					away2.y = 0
					f.vel += away2.normalized() * 11.0 + Vector3(0, 5, 0)
			"pinball":   # every one is pinged up in the air
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("ff5aa8"), 10, 5)
				if not f.is_boss:
					f.vel += Vector3(0, PING_UP + 2.0, 0)
			"bubble":   # every one is stuck in a bubble
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("dff4ff"), 10, 4)
				if not f.is_boss:
					f.stuck_t = maxf(f.stuck_t, BUBBLE_STICK + 1.0)
			"domino":   # CLACK CLACK CLACK: a puff of white on each
				fx.burst(f.position + Vector3(0, f.height + 0.3, 0), Color("fdfdf4"), 10, 5)
			"puck":   # every one slides away over the ice
				fx.burst(f.position + Vector3(0, 0.3, 0), Color("eaf6ff"), 10, 5)
				if not f.is_boss:
					var away3: Vector3 = f.position - at
					away3.y = 0
					f.vel += away3.normalized() * 12.0
			"knight":   # a clang of gold stars each
				fx.burst(f.position + Vector3(0, f.height + 0.4, 0), Color("ffd23a"), 12, 6)
				fx.text(f.position + Vector3(0, f.height + 0.9, 0), "CLANG!", Color("c4cede"), 40, 0.6)
			"whale":   # washed away from the middle, and up
				fx.burst(f.position + Vector3(0, 0.3, 0), Color("7fd4ff"), 12, 6)
				if not f.is_boss:
					var away: Vector3 = f.position - at
					away.y = 0
					f.vel += away.normalized() * 9.0 + Vector3(0, 8, 0)
			"dino":   # thrown up in the air
				fx.burst(f.position + Vector3(0, 0.3, 0), Color("b08a60"), 12, 6)
				if not f.is_boss:
					f.vel += Vector3(0, 10, 0)
			"robot":   # dragged right in to the middle
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("7fd4ff"), 12, 6)
				if not f.is_boss:
					var pull := Vector3(at.x - f.position.x, 0, at.z - f.position.z)
					if pull.length() > 2.0:
						f.position += pull.normalized() * (pull.length() - 2.0)
			"kicker":
				fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color.WHITE, 14, 6)
				if not f.is_boss:
					f.vel += Vector3(0, 9, 0)
			"star":   # a star lands on it, and it drops coins
				fx.burst(f.position + Vector3(0, f.height + 0.4, 0), Color("ffe14a"), 12, 5, 12)
				coins += STARFALL_COINS
				fx.text(f.position + Vector3(0, f.height + 0.9, 0), "+%d" % STARFALL_COINS, Color("ffe14a"), 44, 0.9)
		f.hurt(power + (1 if line in ["fight", "bomb", "kicker"] else 0) - (1 if f.is_boss else 0), self)


# ------------------------------------------------------------------ the friend who follows
func _update_follower(h: Hero, dt: float) -> void:
	var l := leader()
	var side := 1.0 if l.position.z < 6.5 else -1.0
	var want := l.position + Vector3(-signf(l.facing.x if absf(l.facing.x) > 0.1 else 1.0) * 1.4, 0, 0.9 * side)
	if level.open:   # in the open world: just behind and beside you
		var f := Vector3(l.facing.x, 0, l.facing.z).normalized()
		want = l.position - f * 1.4 + Vector3(-f.z, 0, f.x) * 0.9
		want.y = h.position.y
	var d := want - h.position
	var flat := Vector2(d.x, d.z)
	var hd := Vector2(h.position.x - l.position.x, h.position.z - l.position.z).length()
	var far := hd > 10 or (not flying and h.position.distance_to(l.position) > 10) or h.position.y < -3
	if far:
		h.position = l.position + Vector3(0, 0.5, 0)
		h.vel = Vector3.ZERO
		fx.burst(h.position + Vector3(0, 0.5, 0), Color.WHITE, 8, 3, 4)
	if flat.length() > 0.35:
		var sp := h.speed * clampf(flat.length() / 1.5, 0.3, 1.15) * (SPRINT_SPEED if sprinting else 1.0)
		var v := flat.normalized() * sp
		h.vel.x = move_toward(h.vel.x, v.x, 40 * dt)
		h.vel.z = move_toward(h.vel.z, v.y, 40 * dt)
		if level.open:
			h.facing = Vector3(v.x, 0, v.y).normalized()
		elif absf(v.x) > 0.3:
			h.facing = Vector3(signf(v.x), 0, 0)
	else:
		h.vel.x = move_toward(h.vel.x, 0, 30 * dt)
		h.vel.z = move_toward(h.vel.z, 0, 30 * dt)
	var ahead := h.position.x + signf(h.vel.x) * 0.9
	var pit_ahead := absf(h.vel.x) > 0.5 and level.ground_below(ahead, h.position.z, h.position.y + 0.2) < h.position.y - 1.5
	if h.on_floor and (h.walls_hit or d.y > 0.8 or pit_ahead):
		h.vel.y = h.jump_v
	h.vel.y = maxf(h.vel.y - Actor.GRAVITY * grav * dt, -26)
	h.move(dt)
	if boss_on and not boss_done:
		_keep_in_arena(h)
	h.action_t = maxf(0, h.action_t - dt)
	# the partner attacks a nearby bad guy every few seconds when it's the helper
	if h.who == "mon":
		h.zap_t -= dt
		if h.zap_t <= 0:
			var best: Foe = null
			var bd := 7.0
			for f in foes:
				if is_instance_valid(f) and f.dying < 0:
					var dd := f.position.distance_to(h.position)
					if dd < bd:
						bd = dd
						best = f
			if best:
				h.facing = Vector3(signf(best.position.x - h.position.x), 0, 0)
				_mon_attack(h, best)
				h.action_t = 0.3
				h.zap_t = 3.0
			else:
				h.zap_t = 0.5
	if h.action_t > 0:
		h.play("zap" if h.who == "mon" else "mine")
	elif not h.on_floor:
		h.play("jump")
	elif Vector2(h.vel.x, h.vel.z).length() > 0.5:
		h.play("run")
	else:
		h.play("idle")
	h.squash = Vector2.ONE.lerp(h.squash, exp(-dt * 12))
	h.animate(dt, 10)
	h.update_shadow()


# ------------------------------------------------------------------ bad guys, shots, coins
func _update_foes(dt: float) -> void:
	var l := leader()
	var keep: Array[Foe] = []
	for f in foes:
		if is_instance_valid(f) and f.alive:
			keep.append(f)
	foes = keep
	for f in foes.duplicate():
		if not is_instance_valid(f) or not f.alive:
			continue
		if powers and powers.is_frozen(f):   # an ice block for now
			continue
		f.tick(dt, self)
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if f.grabbed or f.kind == "kingbombo":   # held / thrown / swung, or KING BOMBO (he grabs instead of bumping)
			continue
		if f.asleep or not l.overlaps(f):   # (everything below is about touching it)
			continue
		if powers and powers.on_touch(f):   # SUPER STAR / METAL CAP
			continue
		if open_play and open_play.extras and open_play.extras.on_touch(f):   # the SURF SHELL
			continue
		if l.who == "rocco" and blj_on and l.trick == "blj":   # zooming backwards: they go flying
			if f.is_boss:
				_blj_bounce(l, (l.position - f.position) * Vector3(1, 0, 1))
			else:
				f.hurt(99, self)
				sfx("stomp")
				fx.burst(f.position + Vector3(0, 0.6, 0), Color.from_hsv(randf(), 0.7, 1), 10, 4, 6)
			continue
		if l.who == "rocco" and l.trick in ["dive", "slide"] and Vector2(l.vel.x, l.vel.z).length() > 4.0 and not f.is_boss:
			f.hurt(2, self)   # a DIVE / belly slide knocks bad guys over
			hit_stop(0.04)
			sfx("stomp")
			continue
		var falling: bool = l.vel.y < -1.0 and l.position.y > f.position.y + f.height * 0.45
		if falling and f.stompable:
			var dmg := 3 if l.slam == "fall" else 2
			if l.who == "mon" and l.line == "water":
				dmg += l.stage   # heavy turtle stomps
			if not f.is_boss:
				dmg = 3 if f.kind == "grumbler" else dmg
			f.hurt(dmg, self)
			hit_stop(0.07 if f.is_boss else 0.045)
			hud.buzz(25)
			l.vel.y = 12.0 if jump_held else 8.5
			l.slam = ""
			l.jumps_left = Workshop.air_jumps(self, l.who)
			l.squash = Vector2(1.25, 0.8)
			sfx("stomp")
			fx.burst(l.position, Color(1, 1, 1), 8, 3, 8)
		elif not f.harmless:
			hurt_hero(f.position)


const FRIENDLY_SHOTS := ["spark", "water", "fireball", "rock", "shadow", "orb", "ice", "sparkle", "harrow", "goo", "spike", "punch", "note", "pbomb", "goldball", "bolt", "boomer", "snowball"]
## Bosses' shots (they hurt you): fire breath, blue fire, magic and bones.
const BOSS_SHOT_PICS := {"flame": "shot_fire", "blueflame": "shot_ice", "magic": "shot_orb", "bone": "shot_rock", "boulder": "shot_rock"}
const NEW_SHOT_PICS := {"rock": "shot_rock", "shadow": "shot_shadow", "orb": "shot_orb", "ice": "shot_ice", "sparkle": "shot_sparkle",
	"goo": "shot_goo", "spike": "shot_spike", "punch": "shot_punch", "note": "shot_note", "pbomb": "shot_bomb", "goldball": "shot_gold", "bolt": "shot_sparkle", "boomer": "shot_boomer", "snowball": "shot_snow"}


## A shot for the newer partners: a 3D toy in the toy look, else a paper picture.
func _shot_node(pic: String, pos: Vector3, size: float) -> Node3D:
	if Look.toy:
		var t := Toys.prop(pic, size)
		t.position = pos
		level.add_child(t)
		return t
	return level.paper(pic, pos, size)


func spawn_shot(kind: String, pos: Vector3, v: Vector3, owner: Node3D, dmg: int = 1) -> void:
	var size := {"spark": 0.55, "arrow": 0.32, "spikeball": 0.8, "water": 0.5, "fireball": 0.55,
		"rock": 0.6, "shadow": 0.55, "orb": 0.55, "ice": 0.5, "sparkle": 0.5, "harrow": 0.32,
		"flame": 0.7, "blueflame": 0.7, "magic": 0.6, "bone": 0.5, "goo": 0.55, "spike": 0.5, "punch": 0.7, "note": 0.55, "boulder": 1.3, "pbomb": 0.6, "goldball": 0.55, "bolt": 0.6, "boomer": 0.7, "snowball": 0.6}[kind] as float
	var s: Node3D
	if BOSS_SHOT_PICS.has(kind):
		var pic: String = BOSS_SHOT_PICS[kind]
		if pic == "shot_fire":
			s = level.prop(pic, pos - Vector3(0, size * 0.5, 0), size)
		else:
			s = _shot_node(pic, pos - Vector3(0, size * 0.5, 0), size)
	elif NEW_SHOT_PICS.has(kind):
		s = _shot_node(NEW_SHOT_PICS[kind], pos - Vector3(0, size * 0.5, 0), size)
	else:
		var pic: String = {"spark": "spark", "arrow": "arrow", "spikeball": "spikeball", "water": "shot_water", "fireball": "shot_fire", "harrow": "arrow"}[kind]
		s = level.prop(pic, pos - Vector3(0, size * 0.5, 0), size)
	if not (s is Sprite3D):   # 3D shots: put the node's origin at the shot's middle, like the paper ones
		s.position = pos
		for ch in s.get_children():
			ch.position.y -= size * 0.5
	if kind == "arrow" or kind == "harrow":
		if s is Sprite3D:
			s.flip_h = v.x < 0
		else:
			s.look_at(s.global_position - v, Vector3.UP)
	var life := {"spikeball": 5.0, "fireball": 2.4, "rock": 2.6, "shadow": 1.6, "orb": 2.6, "ice": 1.0, "sparkle": 1.2,
		"flame": 1.1, "blueflame": 1.1, "magic": 3.0, "bone": 2.4, "goo": 2.4, "spike": 1.1, "punch": 0.3, "note": 1.6, "boulder": 5.0, "pbomb": 3.0, "goldball": 2.4}.get(kind, 2.0) as float
	shots.append({"node": s, "vel": v, "kind": kind, "owner": owner, "life": life,
		"bounces": 0, "dmg": dmg, "hit": []})


func _update_shots(dt: float) -> void:
	var l := leader()
	for sh in shots.duplicate():
		var s: Node3D = sh.node
		sh.life -= dt
		var gone: bool = sh.life <= 0
		var v: Vector3 = sh.vel
		var center := s.position
		if sh.kind == "spikeball":
			v.y -= 22 * dt
			var nxt: Vector3 = center + v * dt
			var g := level.ground_below(nxt.x, nxt.z, center.y + 0.5)
			if nxt.y - 0.4 < g and g > -50:
				nxt.y = g + 0.4
				v.y = 6.0 if sh.bounces == 0 else 0.0
				sh.bounces += 1
				v.x = signf(l.position.x - nxt.x) * 3.5
				if level.open:
					var to := Vector3(l.position.x - nxt.x, 0, l.position.z - nxt.z).normalized() * 3.5
					v.x = to.x
					v.z = to.z
			if level.solid(floori(nxt.x + signf(v.x) * 0.4), floori(nxt.y), floori(nxt.z)):
				v.x = -v.x
			s.position = nxt
			s.rotation.z -= v.x * dt * 2
			if nxt.y < -4:
				gone = true
		elif sh.kind == "pbomb":   # a BOOM FLOWER bomb: flies in an arc, blows up where it lands (or when its fuse runs out)
			v.y -= 18 * dt
			var nxt: Vector3 = center + v * dt
			var g := level.ground_below(nxt.x, nxt.z, center.y + 0.5)
			var wall := level.solid(floori(nxt.x), floori(nxt.y), floori(nxt.z))
			if gone or wall or (nxt.y - 0.3 < g and g > -50) or nxt.y < -4:
				gone = true
				if nxt.y >= -4:
					powers.boom(center, maxi(0, int(sh.dmg) - 3))
			s.position = nxt
			s.rotation.x += dt * 9
		elif sh.kind == "boulder":   # STONE KRAG's rockfall: drops straight down and breaks on the floor
			v.y -= 20 * dt
			var nxt: Vector3 = center + v * dt
			var g := level.ground_below(nxt.x, nxt.z, center.y + 0.5)
			if nxt.y - 0.6 < g and g > -50:
				gone = true
				fx.burst(Vector3(nxt.x, g + 0.3, nxt.z), Color("8a8a90"), 12, 4, 5)
				fx.shake = maxf(fx.shake, 0.2)
				sfx("bonk", -8)
			s.position = nxt
			s.rotation.x += dt * 5
			if nxt.y < -4:
				gone = true
		elif sh.kind == "rock":   # a boulder: bounces along, smashes the block it runs into
			v.y -= 24 * dt
			var nxt: Vector3 = center + v * dt
			var g := level.ground_below(nxt.x, nxt.z, center.y + 0.4)
			if nxt.y - 0.3 < g and g > -50:
				nxt.y = g + 0.3
				v.y = 5.0
			var c := Vector3i(floori(nxt.x + signf(v.x) * 0.3), floori(nxt.y), floori(nxt.z + signf(v.z) * 0.3))
			if level.solid(c.x, c.y, c.z):
				gone = true
				if not level.is_home and sh.owner is Hero:
					hit_block(c, 2, sh.owner)
				fx.burst(nxt, Color("8a7a6a"), 8, 3)
			s.position = nxt
			s.rotation.x += dt * 8
			if nxt.y < -4:
				gone = true
		elif sh.kind == "boomer":   # a BOOMERANG FLOWER boomerang (powers.gd)
			if powers.boomer_step(sh, dt):
				gone = true
			v = sh.vel
		elif sh.kind == "shadow":   # ghost shots fly straight through walls
			s.position += v * dt
			s.scale = Vector3.ONE * (1.0 + sin(sh.life * 30) * 0.12)
		elif sh.kind == "orb":   # chases the nearest bad guy
			var best: Foe = null
			var bd := 10.0
			for f in foes:
				if is_instance_valid(f) and f.dying < 0 and f.position.distance_to(center) < bd:
					bd = f.position.distance_to(center)
					best = f
			if best:
				var want := (best.position + Vector3(0, best.height * 0.5, 0) - center).normalized() * 10.0
				v = v.lerp(want, 1 - exp(-dt * 5))
			s.position += v * dt
			if level.solid(floori(s.position.x), floori(s.position.y), floori(s.position.z)):
				gone = true
				fx.burst(s.position, Color("e05fb0"), 6, 2)
		elif sh.kind == "note":   # music notes wave up and down and float through walls
			s.position += v * dt
			s.position.y += cos(sh.life * 12.0) * 2.2 * dt
		elif sh.kind == "punch":   # a quick punch: grows, then it's gone
			s.position += v * dt
			s.scale = Vector3.ONE * (0.8 + (0.3 - sh.life) * 2.0)
			if level.solid(floori(s.position.x), floori(s.position.y), floori(s.position.z)):
				gone = true
				fx.burst(s.position, Color("ffd23a"), 6, 3)
		elif sh.kind == "fireball" or sh.kind == "goo" or sh.kind == "goldball":   # bounces along the ground
			v.y -= 24 * dt
			var nxt: Vector3 = center + v * dt
			var g := level.ground_below(nxt.x, nxt.z, center.y + 0.4)
			if nxt.y - 0.25 < g and g > -50:
				nxt.y = g + 0.25
				v.y = 6.5
			if level.solid(floori(nxt.x + signf(v.x) * 0.3), floori(nxt.y), floori(nxt.z)):
				gone = true
				fx.burst(nxt, Color("ffb02e") if sh.kind == "fireball" else (Color("ffe14a") if sh.kind == "goldball" else Color("9cff4a")), 6, 3)
				if sh.kind == "goldball":
					powers.gold_wall(Vector3i(floori(nxt.x + signf(v.x) * 0.3), floori(nxt.y), floori(nxt.z)))
				elif sh.get("flower", false):
					_burn(Vector3i(floori(nxt.x + signf(v.x) * 0.3), floori(nxt.y), floori(nxt.z)))
			s.position = nxt
			if nxt.y < -4:
				gone = true
		else:
			s.position += v * dt
			if sh.kind == "spark":
				s.scale = Vector3.ONE * (1.0 + sin(sh.life * 40) * 0.15)
			if level.solid(floori(s.position.x), floori(s.position.y), floori(s.position.z)):
				gone = true
				fx.burst(s.position, Color(0.85, 0.85, 0.85), 4, 2)
		sh.vel = v
		if not gone:
			if sh.kind in FRIENDLY_SHOTS:
				for f in foes:
					if is_instance_valid(f) and f.dying < 0 and absf(f.position.x - s.position.x) < f.hw + 0.35 \
							and absf(f.position.z - s.position.z) < f.hw + 0.7 and s.position.y > f.position.y - 0.2 and s.position.y < f.position.y + f.height + 0.3:
						if sh.kind == "boomer":   # a boomerang goes through: once on the way out, once on the way back
							if f in sh.hit:
								continue
							sh.hit.append(f)
							f.hurt(int(sh.dmg), self)
							powers.boomer_hits += 1
							if Workshop.boomer_coins(self) > 0:
								coins += Workshop.boomer_coins(self)
							fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("9cff9a"), 8, 3)
							continue
						if sh.kind == "snowball":   # SNOWY's snowball: SPLAT! and the bad guy is frozen for a bit
							f.hurt(int(sh.dmg), self)
							if is_instance_valid(f) and f.dying < 0 and not f.is_boss:
								f.stuck_t = maxf(f.stuck_t, 3.0)
							fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("ffffff"), 12, 4, 3)
							fx.text(f.position + Vector3(0, f.height + 0.6, 0), "SPLAT!", Color("bfe6ff"), 48)
							gone = true
							break
						if sh.kind == "ice" or sh.kind == "spike":   # ice and steel spikes go through: each bad guy is hit once
							if f in sh.hit:
								continue
							sh.hit.append(f)
							f.hurt(int(sh.dmg) + (1 if sh.owner == leader() else 0), self)
							fx.burst(f.position + Vector3(0, f.height * 0.5, 0), Color("bff4ff") if sh.kind == "ice" else Color("dfe8ff"), 8, 3)
							continue
						if sh.kind == "pbomb":   # BOOM! (the blast hurts it, and everything near it)
							powers.boom(s.position, maxi(0, int(sh.dmg) - 3))
						else:
							var hp_was: int = f.hp
							f.hurt(_shot_damage(sh, f), self)
							if sh.kind == "goldball" and (f.hp < hp_was or f.dying >= 0):
								powers.gold_hit(f)
							if sh.kind == "bolt":
								powers.bolt_hit(f)
						gone = true
						break
			else:
				var c := l.position + Vector3(0, l.height * 0.5, 0)
				if absf(c.x - s.position.x) < l.hw + 0.3 and absf(c.z - s.position.z) < 0.8 and absf(c.y - s.position.y) < l.height * 0.5 + 0.3:
					hurt_hero(s.position)
					gone = true
		if gone:
			s.queue_free()
			shots.erase(sh)


const COIN_SPIN_FAR := 80.0    # coins farther than this aren't drawn, so they don't spin or get checked

## The toy look draws every coin of a level as ONE MultiMesh (2 draw calls) instead of one
## mesh per coin (it was about 90 draw calls a frame). Each coin still has a plain Node3D in
## `coin_nodes` for where it is; _update_coins copies its spin into the MultiMesh, and when
## the node goes (collected, or taken in a save) its picture shrinks to nothing.
var coin_cloud: MultiMeshInstance3D
static var coin_cloud_on := true

func _make_coin_cloud() -> void:
	coin_cloud = null
	if not Look.toy or not coin_cloud_on or level.coin_spots.is_empty():
		return
	var tpl := Toys.prop("coin", 0.7)
	var meshes: Array = []
	for ch in tpl.get_children():
		if ch is MeshInstance3D:
			meshes.append(ch)
	if meshes.size() != 1 or not (meshes[0] as MeshInstance3D).transform.is_equal_approx(Transform3D.IDENTITY) or (meshes[0] as MeshInstance3D).material_override != null:
		tpl.free()   # (not one glued mesh: draw the coins the plain way)
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (meshes[0] as MeshInstance3D).mesh
	mm.instance_count = level.coin_spots.size()
	coin_xf.resize(mm.instance_count)
	coin_xf.fill(Transform3D.IDENTITY)
	coin_cloud = MultiMeshInstance3D.new()
	coin_cloud.multimesh = mm
	coin_cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coin_cloud.custom_aabb = AABB(Vector3(-8, -8, -8), Vector3(level.sx + 16, level.sy + 24, level.sz + 16))
	level.add_child(coin_cloud)
	tpl.free()


var coin_xf: Array = []        # what each coin's picture is set to (a headless run can't read it back from the MultiMesh)

func _set_coin(cloud: MultiMeshInstance3D, ci: int, xf: Transform3D) -> void:
	if is_instance_valid(cloud) and cloud.multimesh and ci < cloud.multimesh.instance_count:
		cloud.multimesh.set_instance_transform(ci, xf)
		if cloud == coin_cloud and ci < coin_xf.size():
			coin_xf[ci] = xf


func _coin_gone(cloud: MultiMeshInstance3D, ci: int) -> void:
	_set_coin(cloud, ci, Transform3D(Basis.from_scale(Vector3(0.0001, 0.0001, 0.0001)), Vector3(0, -500, 0)))


func _update_coins(dt: float) -> void:
	var t := play_t
	var cloud: MultiMesh = coin_cloud.multimesh if coin_cloud and is_instance_valid(coin_cloud) else null
	var people := [leader(), follower()]
	var reach := Workshop.coin_reach(self)   # COIN MAGNET: coins fly to you from farther away
	var lead_at := leader().position + Vector3(0, leader().height * 0.5, 0)
	var foll_at: Vector3 = people[1].position
	var near2: float = maxf(15.0, reach + 2.0) ** 2
	for i in range(coin_nodes.size() - 1, -1, -1):
		var c: Node3D = coin_nodes[i]
		var d2: float = c.position.distance_squared_to(lead_at)
		if d2 > COIN_SPIN_FAR * COIN_SPIN_FAR:   # too far to see (toys.gd hides coins past 75): leave it alone
			continue
		if c is Sprite3D:
			c.scale.x = cos(t * 3.5 + i * 0.7)
		else:
			c.rotation.y = t * 3.0 + i * 0.7
			if cloud:
				_set_coin(coin_cloud, int(c.get_meta("i")), c.transform)
		if d2 > near2 and c.position.distance_squared_to(foll_at) > 9.0:   # nobody is near it
			continue
		for p in people:
			var cc: Vector3 = c.position if c is Sprite3D else c.position + Vector3(0, 0.35, 0)
			var cd := cc.distance_to(p.position + Vector3(0, p.height * 0.5, 0))
			if cd >= 0.9 and cd < reach and p == people[0]:
				c.position += (lead_at - cc).normalized() * minf(cd, 14.0 * dt)
				if cloud:
					_set_coin(coin_cloud, int(c.get_meta("i")), c.transform)
			if cd < 0.9:
				coins += 1
				coins_taken.append(int(c.get_meta("i")))
				identity.on_coin()
				sfx("coin", -3)
				fx.burst(c.position, Color("ffd23a"), 5, 2.5, 6)
				c.queue_free()
				coin_nodes.remove_at(i)
				break


# ------------------------------------------------------------------ getting hurt
func hurt_hero(from: Vector3) -> void:
	if hurt_t > 0 or invincible or state != "play":
		return
	if blj_on and leader().who == "rocco":   # nothing can catch him
		return
	if powers and powers.on_hurt():   # STAR / METAL: nothing; MUSHROOM / FLOWER: the power takes the hit
		return
	if open_play and open_play.extras and open_play.extras.on_hurt():   # riding DASH: he runs off instead
		return
	var l := leader()
	if shield_left > 0:   # BUBBLE SHIELD: the bubble pops instead
		shield_left -= 1
		hurt_t = Workshop.safe_time(self)
		l.flash_t = hurt_t
		l.vel.y = 6.0
		fx.burst(l.position + Vector3(0, 0.6, 0), Color("9fe8ff"), 18, 5, 4)
		fx.text(l.position + Vector3(0, 1.6, 0.3), "SHIELD!", Color("9fe8ff"), 60, 0.9)
		sfx("swap")
		return
	hearts -= 1
	hurt_t = Workshop.safe_time(self)   # ARMOR: safe for longer
	l.flash_t = hurt_t
	var push := Vector3(l.position.x - from.x, 0, 0)
	l.vel = Vector3(signf(push.x if push.x != 0 else -l.facing.x) * 6, 7, 0)
	if level.open:   # pushed straight away from what hit you
		var away := Vector3(l.position.x - from.x, 0, l.position.z - from.z)
		if away.length() < 0.05:
			away = -l.facing
		away = away.normalized() * 6
		l.vel = Vector3(away.x, 7, away.z)
	l.slam = ""
	l.long_t = 0
	l.trick = ""
	blj_end()
	sfx("hurt")
	fx.shake = 0.3
	if play_t - last_ouch > 5 and l.who == "rocco":
		last_ouch = play_t
		speak(OUCH_LINES.pick_random(), "rocco")
	if hearts <= 0:
		_knocked_out()


## A BUMPO ran into you: no heart lost, but you go flying. False if nothing can push you now.
func shove_hero(from: Vector3, power: float) -> bool:
	if hurt_t > 0 or invincible or state != "play":
		return false
	if powers and powers.on_touch_shove():   # SUPER STAR / METAL CAP / BLUE CAP: he can't move you
		return false
	var l := leader()
	var away := Vector3(l.position.x - from.x, 0, l.position.z - from.z)
	away = (away.normalized() if away.length() > 0.05 else -l.facing) * power
	l.vel = Vector3(away.x, 6.5, away.z)
	l.slam = ""
	l.long_t = 0
	l.trick = ""
	blj_end()
	hurt_t = 0.5   # (a moment before the next shove)
	sfx("bonk")
	fx.shake = 0.25
	fx.burst(l.position + Vector3(0, 0.6, 0), Color.WHITE, 8, 4, 5)
	return true


func _fell(h: Hero) -> void:
	if level.bonus and h == leader():   # fell off a painting's course: it counts falls itself
		bonus.fell()
		return
	if not invincible:
		hearts -= 1
	sfx("hurt")
	if hearts <= 0:
		_knocked_out()
		return
	h.position = safe_pos + Vector3(0, 0.2, 0)
	h.vel = Vector3.ZERO
	hurt_t = 1.2
	h.flash_t = 1.2
	follower().position = safe_pos + Vector3(-1, 0.5, 0.5)


func _knocked_out() -> void:
	hud.say("OOPS!", "Back to the checkpoint. You can do it!", 2.4)
	hearts = max_hearts()
	var l := leader()
	l.position = checkpoint
	l.vel = Vector3.ZERO
	l.slam = ""
	follower().position = checkpoint + Vector3(-1.2, 0.3, -0.8)
	safe_pos = checkpoint
	hurt_t = 2.0
	l.flash_t = 2.0


func on_foe_beaten(f: Foe) -> void:
	gain_xp(Mons.XP_BOSS if f.is_boss else Mons.XP_FOE)
	beaten += 1
	foes_gone.append(int(f.get_meta("spawn")))
	var drop := 2 + Workshop.extra_coins(self)   # LUCKY CHARM: more coins
	coins += drop
	super_charge = minf(1.0, super_charge + 0.06)
	identity.on_foe_beaten(f)
	fx.text(f.position + Vector3(0, f.height + 0.4, 0.4), "+%d" % drop, Color("ffd23a"), 48)
	if f.is_boss:
		boss_done = true
		fx.shake = 1.2
		if rematch:
			BossGate.won(self, f)   # BOSS ARENA: coins and gems
		else:
			hud.say(f.boss_name() + " BEATEN!", "Run to the flag!", 3.0)
		victory_t = 1.8
		if fireworks:   # a HUGE fireworks show
			fireworks.play_show_ahead("boss")
		play_music(world_info().song)
		speak("We did it! Woo hoo!", "rocco")
		save_game()
		for i in 6:
			fx.burst(f.position + Vector3(randf_range(-1, 1), randf_range(0, 2), 0), Color.from_hsv(randf(), 0.6, 1), 14, 6, 8)


## KRAG JR. AMBUSH: on a visit to any world (not home), after a while out exploring, Krag Jr.
## swoops in to grab your stars. Stomp him 3 times: +20 coins and a full SUPER bar.
## Not in the castle, not during a boss fight, once per visit.
## WONDER KING KRAG's WONDER EFFECTS, in turn: GIANT KRAG, FLOATY, SPIKE RAIN, BOMB PARTY.
const WONDERS := [["GIANT KRAG!", "He's HUGE! Run, then stomp his big head!"], ["FLOATY!", "Everyone floats like a balloon!"],
	["SPIKE RAIN!", "Spiky balls from the sky! Keep moving!"], ["BOMB PARTY!", "Walking bombs everywhere! Stomp them or run!"]]


func wonder_effect(boss: Foe) -> void:
	var w: Array = WONDERS[wonder_i % WONDERS.size()]
	var which := wonder_i % WONDERS.size()
	wonder_i += 1
	hud.say("WONDER! " + String(w[0]), String(w[1]), 2.4)
	sfx("alert")
	fx.shake = 0.5
	for i in 10:
		fx.burst(boss.position + Vector3(randf_range(-3, 3), randf_range(0.5, 4), randf_range(-3, 3)), Color.from_hsv(i / 10.0, 0.7, 1.0), 6, 4, 5)
	match which:
		0:
			if boss.base_box == Vector2.ZERO:
				boss.base_box = Vector2(boss.hw, boss.height)
			boss.giant_t = 7.0
		1:
			if wonder_grav < 0:
				wonder_grav = grav
			grav = wonder_grav * 0.45
			wonder_float_t = 7.0
		2:
			wonder_rain_t = 6.0
		3:
			var ar: Rect2 = level.arena
			for i in 3:
				var b := Foe.new()
				level.add_child(b)
				var p := Vector3(randf_range(ar.position.x + 3, ar.end.x - 2), level.arena_y + 0.05, randf_range(ar.position.y + 3, ar.end.y - 2))
				b.init(level, "bomber", p)
				b.set_meta("spawn", -1)
				foes.append(b)
				fx.burst(p + Vector3(0, 0.5, 0), Color("ffd23a"), 10, 3, 4)


func _wonder_step(dt: float) -> void:
	if wonder_float_t > 0:
		wonder_float_t -= dt
		if wonder_float_t <= 0 or boss_done:
			wonder_float_t = 0.0
			if wonder_grav >= 0:
				grav = wonder_grav
				wonder_grav = -1.0
	if wonder_rain_t > 0:
		wonder_rain_t -= dt
		wonder_rain_cool -= dt
		if boss_done:
			wonder_rain_t = 0.0
		elif wonder_rain_cool <= 0:
			wonder_rain_cool = 0.8
			var l := leader()
			var p := l.position + Vector3(randf_range(-5, 5), 9.0, randf_range(-5, 5))
			spawn_shot("spikeball", p, Vector3(0, -6, 0), self)
			shots.back().life = 2.2   # they don't roll after you for long


func _ambush_step(dt: float) -> void:
	if ambush_done or boss_on or level.is_home or level.bonus or not level.open:
		return
	var l := leader()
	ambush_t += dt
	if ambush_t < AMBUSH_AT or not l.on_floor or flying:
		return
	if level.arena.size.x > 0 and level.arena.grow(4).has_point(Vector2(l.position.x, l.position.z)):
		return   # not right by his castle
	ambush_done = true
	var k := Foe.new()
	level.add_child(k)
	var ahead := Vector3(l.facing.x, 0, l.facing.z).normalized()
	if ahead.length() < 0.1:
		ahead = Vector3.RIGHT
	k.init(level, "kragjr", l.position + ahead * 7.0 + Vector3(0, 7, 0))
	k.set_meta("spawn", -1)
	k.ambush = true
	k.is_boss = false   # not the castle boss: the level goes on as usual
	k.hp = 6
	k.max_hp = 6
	k.home = l.position
	k.state = "hover"
	k.show_health()
	foes.append(k)
	sfx("alert")
	note("krag jr ambush")
	hud.say("KRAG JR. AMBUSH!", "Stomp him when he swoops down!", 2.8)
	speak("Hee hee! Surprise! Those stars are MINE!", "krag jr.")


func start_boss(f: Foe) -> void:
	note(f.boss_name() + " arrives")
	boss_on = true
	checkpoint = Vector3(Level.BOSS_X0 + 2, 5, 6.5)
	if level.open:   # just inside the castle gate
		checkpoint = Vector3(level.arena.get_center().x + 0.5, level.arena_y, level.arena.end.y - 2.5)
	play_music("boss")
	sfx("alert")
	if not play_scene("krag"):
		hud.say(f.boss_name() + "!", Bosses.INFO.get(f.kind, {}).get("hint", "Stomp him!"), 2.8)


# ------------------------------------------------------------------ checkpoint, flag, camera
func _update_progress(dt: float) -> void:
	var l := leader()
	if level.bonus:
		bonus.step(dt)
		return
	if level.open:
		if victory_t > 0:
			victory_t -= dt
			if victory_t <= 0:
				play_scene("victory")
				return
		if not gate_scene_done and not gate_open and level.gate.size() > 0 \
				and Vector3(level.gate[0]).distance_to(l.position) < 8:
			gate_scene_done = true
			if not "gate" in scenes_seen:
				play_scene("gate")
				return
		_ambush_step(dt)
		_wonder_step(dt)
		open_play.step(dt)
		return
	if not checkpoint_hit and l.position.x > Level.CHECKPOINT_X:
		checkpoint_hit = true
		checkpoint = Vector3(Level.CHECKPOINT_X + 0.5, 5, 6.5)
		hud.say("CHECKPOINT!", "Saved" if slot > 0 else "", 1.4)
		sfx("heart")
		safe_pos = checkpoint
		save_game()
	if boss_done and l.position.x > Level.FLAG_X - 0.4:
		clear_world()
	if not dennis_done and play_t > 1.2 and not level.open:
		dennis_done = true
		_dennis()


## Touched the flag: the world is done.
func clear_world() -> void:
	if state == "clear":
		return
	state = "clear"
	clear_t = 0
	cleared += 1
	cleared_w[level.world] = int(cleared_w.get(level.world, 0)) + 1
	gain_xp(Mons.XP_CLEAR)
	save_game(false)   # keeps coins and ores; the level starts fresh next time
	play_music("fanfare", false)
	sfx("clear")
	speak("Wahoo! Team up!", "rocco")
	var at := leader().position
	for i in 8:
		fx.burst(at + Vector3(randf_range(-2, 2), 3 + randf_range(0, 3), randf_range(-2, 2)), Color.from_hsv(randf(), 0.6, 1), 16, 6, 6)


func _dennis() -> void:
	var d := level.prop("dennis", Vector3(-1, 5, 8.8), 1.0)
	var tw := create_tween()
	tw.tween_property(d, "position:x", 10.0, 1.4)
	tw.tween_callback(func():
		sfx("woof")
		fx.text(d.position + Vector3(0, 1.0, 0), "WOOF! WOOF! →", Color("ffe08a"), 60, 1.4))
	tw.tween_interval(1.2)
	tw.tween_property(d, "position:x", 40.0, 3.0)
	tw.tween_callback(d.queue_free)


func _update_camera(dt: float) -> void:
	if sky:
		return
	if level.open:
		_update_home_camera(dt)
		return
	var l := leader()
	var want := l.position + Vector3(clampf(l.facing.x, -1, 1) * 1.6, 0, 0)
	if state == "title":
		want = Vector3(7, 5, 6.5)
	if boss_on and not boss_done:
		want.x = clampf(want.x, Level.BOSS_X0 + 7.5, Level.BOSS_X1 - 6.5)
	cam_focus.x = lerpf(cam_focus.x, want.x, 1 - exp(-dt * 4))
	var wy := want.y
	if not l.on_floor and l.position.y > cam_focus.y - 1.5 and l.position.y < cam_focus.y + 2.5:
		wy = cam_focus.y
	cam_focus.y = lerpf(cam_focus.y, wy, 1 - exp(-dt * 2.5))
	var shake := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * fx.shake * 0.25
	cam.position = Vector3(cam_focus.x, cam_focus.y + 3.4, 16.2) + shake
	cam.look_at(Vector3(cam_focus.x, cam_focus.y + 1.0, 6.2) + shake, Vector3.UP)


# ------------------------------------------------------------------ test bot
func _bot_input() -> void:
	var l := leader()
	if level.open and not level.bonus:   # head for the nearest challenge, jumping over anything in the way
		var to: Vector3 = level.objectives[int(play_t / 12) % 4].pos   # camp, tower, cave, sky in turn
		var d := Vector3(to.x - l.position.x, 0, to.z - l.position.z)
		cam_yaw = 0
		move_vec = Vector2(d.x, d.z).normalized() if d.length() > 1 else Vector2(sin(play_t), cos(play_t))
		jump_held = true
		var ahead := l.position + Vector3(move_vec.x, 0, move_vec.y) * 0.8
		if l.on_floor and (level.solid(floori(ahead.x), floori(l.position.y + 0.4), floori(ahead.z)) or l.walls_hit):
			jump_pressed = true
		elif not l.on_floor and l.vel.y < 1.0 and l.walls_hit and l.jumps_left > 0:
			jump_pressed = true
		if super_charge >= 1.0:
			super_pressed = true
		return
	move_vec = Vector2(1, clampf((6.5 - l.position.z), -1, 1))
	jump_held = true
	var ahead_x := l.position.x + 0.9
	var wall := level.solid(floori(ahead_x), floori(l.position.y + 0.4), floori(l.position.z)) \
		or level.solid(floori(ahead_x), floori(l.position.y + 1.2), floori(l.position.z))
	var pit := level.ground_below(l.position.x + 1.1, l.position.z, l.position.y + 0.1) < l.position.y - 0.5
	if l.on_floor and (wall or pit):
		jump_pressed = true
	elif not l.on_floor and l.vel.y < 1.0 and (wall or pit) and l.jumps_left > 0:
		jump_pressed = true
	if super_charge >= 1.0:
		super_pressed = true
