extends SceneTree
## The WORKSHOP at home and the new gems: walking in opens the menu, gear costs ores, every
## piece does what it says (pickaxe power, +1 heart, higher jumps, coin magnet, armor, lucky
## charm), it's saved with the file, and EMERALD / RUBY blocks give their gem when mined.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/workshop_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	OpenPlay.select_enabled = false
	Saves.prefix = "user://test_workshop"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func _process(_dt: float) -> bool:
	f += 1
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("water")
				step = 1
		1:
			if ready_in("home"):
				var h = g.home
				check(h.workshop_at != Vector3.ZERO, "the workshop should be built at home")
				check(h.workshop_at.distance_to(h.arcade_at) > 10.0, "not on top of the arcade")
				var wall := Vector3i(floori(h.workshop_at.x) + 3, int(h.workshop_at.y) + 1, floori(h.workshop_at.z))
				check(g.level.locked.has(wall) and g.level.get_cell(wall.x, wall.y, wall.z) != Level.AIR, "its walls are locked blocks")
				g.play_t = 5.0
				g.leader().position = h.workshop_door()
				g._step_home(1.0 / 60)
				check(g.state == "home", "standing outside doesn't open it")
				g.leader().position = h.workshop_at + Vector3(0, 0.02, 0.2)
				g._step_home(1.0 / 60)
				check(g.state == "workshop", "walking in opens the WORKSHOP (state %s)" % g.state)
				# nothing to spend: nothing is made
				check(not Workshop.make(g, "pick"), "no ores: no pickaxe")
				check(Workshop.level(g, "pick") == 0, "still level 0")
				# every piece, every level
				for k in g.ores:
					g.ores[k] = 9000
				var sp0: float = g._power_speed()
				check(Workshop.super_mult(g) == 1.0 and Workshop.more_bombs(g) == 0, "no battery or bomb bag yet")
				g.robot_t = 0.0
				Workshop.robot_tick(g, 500.0)
				check(g.robot_t == 0.0 and Workshop.robot_collect(g).is_empty(), "no MINING ROBOT: nothing is dug")
				check(g.max_hearts() == 5 and Workshop.pick_power(g) == 1 and Workshop.extra_coins(g) == 0, "plain to start with")
				var j0: float = Workshop.jump_mult(g)
				var r0: float = Workshop.coin_reach(g)
				var s0: float = Workshop.safe_time(g)
				for it in Workshop.ITEMS:
					for i in it.levels.size():
						var c: Dictionary = Workshop.cost(g, it.id)
						var k0: String = c.keys()[0]
						var had: int = g.ores[k0]
						check(Workshop.make(g, it.id), "%s level %d should be made" % [it.id, i + 1])
						check(g.ores[k0] == had - int(c[k0]), "%s costs %d %s" % [it.id, int(c[k0]), k0])
					check(Workshop.maxed(g, it.id) and not Workshop.make(g, it.id), "%s can't go past its top level" % it.id)
				check(g.max_hearts() == 8 and g.hearts == 8, "3 heart containers: 8 hearts (%d)" % g.hearts)
				check(Workshop.pick_power(g) == 4, "diamond pickaxe hits 4 times as hard")
				check(Workshop.jump_mult(g) > j0 and Workshop.coin_reach(g) > r0 and Workshop.safe_time(g) > s0, "boots, magnet and armor do something")
				check(Workshop.extra_coins(g) == 2, "lucky charm: 2 extra coins")
				check(Workshop.title(g, "pick") == "DIAMOND PICKAXE", "the pickaxe has names")
				check(g._power_speed() > sp0 * 1.1, "running shoes: faster (%.2f)" % g._power_speed())
				check(Workshop.super_mult(g) > 1.5 and Workshop.more_bombs(g) == 2, "battery and bomb bag do something")
				# the MINING ROBOT: an ore every ROBOT_SECS in the worlds, handed over at home
				Workshop.robot_tick(g, Workshop.ROBOT_SECS * 6 + 1.0)
				var ores0: Dictionary = g.ores.duplicate()
				var dug: Dictionary = Workshop.robot_collect(g)
				var n_dug := 0
				for k in dug:
					n_dug += int(dug[k])
					check(g.ores[k] == ores0[k] + int(dug[k]), "the robot's %s goes in your bag" % k)
				check(n_dug == 6 and dug.has("diamond") and dug.has("ruby"), "6 ores, gems too at level 3 (%s)" % str(dug))
				check(g.robot_t < Workshop.ROBOT_SECS and Workshop.robot_collect(g).is_empty(), "and only once")
				Workshop.robot_tick(g, 1.0e6)
				check(g.robot_t <= Workshop.ROBOT_SECS * Workshop.ROBOT_MAX * 3 + 0.1, "it stops when it's full")
				g.robot_t = 0.0
				# MORE: the second page of cards
				check(Workshop.pages() == 77 and Workshop.page(g) == 0, "seventy-seven pages of gear")
				check(Workshop.ITEMS.size() % Workshop.PAGE == 0, "... all full")
				check(Workshop.ITEMS.size() == 616, "616 pieces of gear")
				# the newest four
				var gear0: Dictionary = g.gear.duplicate()
				g.gear = {}
				var L = g.leader()
				check(Workshop.air_jumps(g, "rocco") == 1 and Workshop.air_jumps(g, "blocky") == 0, "no feather: only double jumpers jump in the air")
				g.gear["feather"] = 1
				check(Workshop.air_jumps(g, "rocco") == 2 and Workshop.air_jumps(g, "blocky") == 1, "CLOUD FEATHER: one more jump for everybody")
				check(not Workshop.bonus_ore(g, 4), "no finder: no bonus ore")
				g.gear["finder"] = 1
				check(Workshop.bonus_ore(g, 4) and not Workshop.bonus_ore(g, 3), "ORE FINDER: every 4th ore")
				g.gear["finder"] = 2
				check(Workshop.bonus_ore(g, 2) and not Workshop.bonus_ore(g, 3), "level 2: every 2nd")
				g.ores_dug = 1
				var bc := Vector3i(floori(L.position.x) + 4, floori(L.position.y) + 7, floori(L.position.z))
				g.level.set_cell(bc.x, bc.y, bc.z, Level.EMERALD)
				var em0: int = g.ores.emerald
				g.hit_block(bc, 99, L)
				check(g.ores.emerald == em0 + 2, "a lucky dig gives two")
				g.level.set_cell(bc.x, bc.y, bc.z, Level.EMERALD)
				g.hit_block(bc, 99, L)
				check(g.ores.emerald == em0 + 3, "the next one gives one")
				g.ores.emerald = em0
				var xp0 := int(g.mon_xp[g.mon_line])
				g.gain_xp(10)
				check(int(g.mon_xp[g.mon_line]) == xp0 + 10, "no treats: plain XP")
				g.gear["treats"] = 2
				g.gain_xp(10)
				check(int(g.mon_xp[g.mon_line]) == xp0 + 30, "PARTNER TREATS: double XP at level 2")
				g.mon_xp[g.mon_line] = xp0
				g.gear["shield"] = 2
				g.shield_left = Workshop.shields(g)
				var st: String = g.state
				g.state = "play"
				g.hurt_t = 0.0
				var h0: int = g.hearts
				g.hurt_hero(L.position + Vector3(1, 0, 0))
				check(g.hearts == h0 and g.shield_left == 1 and g.hurt_t > 0, "BUBBLE SHIELD takes the hit")
				g.hurt_t = 0.0
				g.hurt_hero(L.position + Vector3(1, 0, 0))
				g.hurt_t = 0.0
				g.hurt_hero(L.position + Vector3(1, 0, 0))
				check(g.hearts == h0 - 1 and g.shield_left == 0, "two bubbles, then it's a heart")
				g.hearts = h0
				g.hurt_t = 0.0
				g.state = st
				L.vel = Vector3.ZERO
				g.gear = gear0
				var me := InputEventScreenTouch.new()
				me.pressed = true
				me.position = Workshop.more_rect(g.hud).get_center()
				g.hud._input(me)
				check(Workshop.page(g) == 1 and g.state == "workshop", "MORE shows the next page")
				g.hud._input(me)
				check(Workshop.page(g) == 2, "then the third (the TREASURE MAP)")
				g.hud._input(me)
				check(Workshop.page(g) == 3, "then the fourth (KICKING BOOTS)")
				g.hud._input(me)
				check(Workshop.page(g) == 4, "then the fifth (SUPER MAGNET)")
				g.hud._input(me)
				check(Workshop.page(g) == 5, "then the sixth (LONG FREEZE)")
				g.hud._input(me)
				check(Workshop.page(g) == 6, "then the seventh (BIG SPOUT)")
				g.hud._input(me)
				check(Workshop.page(g) == 7, "then the eighth (FAST CRANK)")
				g.hud._input(me)
				check(Workshop.page(g) == 8, "then the ninth (SUPER SPRINGS)")
				g.hud._input(me)
				check(Workshop.page(g) == 9, "then the tenth (WAXED PUCKS)")
				g.hud._input(me)
				check(Workshop.page(g) == 10, "then the eleventh (HEAVY DOMINOES)")
				g.hud._input(me)
				check(Workshop.page(g) == 11, "then the twelfth (HEAVY BALL)")
				g.hud._input(me)
				check(Workshop.page(g) == 12, "then the thirteenth (LONG BUBBLES)")
				g.hud._input(me)
				check(Workshop.page(g) == 13, "then the fourteenth (LONG SPRING)")
				g.hud._input(me)
				check(Workshop.page(g) == 14, "then the fifteenth (BIG GONG)")
				g.hud._input(me)
				check(Workshop.page(g) == 15, "then the sixteenth (BIGGER FAN)")
				g.hud._input(me)
				check(Workshop.page(g) == 16, "then the seventeenth (BIGGER MAGNET)")
				g.hud._input(me)
				check(Workshop.page(g) == 17, "then the eighteenth (BIG SPRAY)")
				g.hud._input(me)
				check(Workshop.page(g) == 18, "then the nineteenth (BIG ORB)")
				g.hud._input(me)
				check(Workshop.page(g) == 19, "then the twentieth (BIG DRUM)")
				g.hud._input(me)
				check(Workshop.page(g) == 20, "then the twenty-first (BIG CLAM)")
				g.hud._input(me)
				check(Workshop.page(g) == 21, "then the twenty-second (BIG LULLABY)")
				g.hud._input(me)
				check(Workshop.page(g) == 22, "then the twenty-third (BIG POP)")
				g.hud._input(me)
				check(Workshop.page(g) == 23, "then the twenty-fourth (BIG SPORES)")
				g.hud._input(me)
				check(Workshop.page(g) == 24, "then the twenty-fifth (BIG FROST)")
				g.hud._input(me)
				check(Workshop.page(g) == 25, "then the twenty-sixth (BIG SPLASH)")
				g.hud._input(me)
				check(Workshop.page(g) == 26, "then the twenty-seventh (BIG BEAM)")
				g.hud._input(me)
				check(Workshop.page(g) == 27, "then the twenty-eighth (BIG BAKE)")
				g.hud._input(me)
				check(Workshop.page(g) == 28, "then the twenty-ninth (BIG WRAP)")
				g.hud._input(me)
				check(Workshop.page(g) == 29, "then the thirtieth (BIG PUFF)")
				g.hud._input(me)
				check(Workshop.page(g) == 30, "then the thirty-first (BIG FLASH)")
				g.hud._input(me)
				check(Workshop.page(g) == 31, "then the thirty-second (BIG ZAP)")
				g.hud._input(me)
				check(Workshop.page(g) == 32, "then the thirty-third (BIG BEAT)")
				g.hud._input(me)
				check(Workshop.page(g) == 33, "then the thirty-fourth (BIG HONK)")
				g.hud._input(me)
				check(Workshop.page(g) == 34, "then the thirty-fifth (BIG BLORP)")
				g.hud._input(me)
				check(Workshop.page(g) == 35, "then the thirty-sixth (MEGA FLASH)")
				g.hud._input(me)
				check(Workshop.page(g) == 36, "then the thirty-seventh (BIG HOSE)")
				g.hud._input(me)
				check(Workshop.page(g) == 37, "then the thirty-eighth (BIG JACK)")
				g.hud._input(me)
				check(Workshop.page(g) == 38, "then the thirty-ninth (BIG ACORN)")
				g.hud._input(me)
				check(Workshop.page(g) == 39, "then the fortieth (BIG SACK)")
				g.hud._input(me)
				check(Workshop.page(g) == 40, "then the forty-first (BIG HORN)")
				g.hud._input(me)
				check(Workshop.page(g) == 41, "then the forty-second (BIG BONE)")
				g.hud._input(me)
				check(Workshop.page(g) == 42, "then the forty-third (BIG SIREN)")
				g.hud._input(me)
				check(Workshop.page(g) == 43, "then the forty-fourth (BIG FLAG)")
				g.hud._input(me)
				check(Workshop.page(g) == 44, "then the forty-fifth (BIG LANTERN)")
				g.hud._input(me)
				check(Workshop.page(g) == 45, "then the forty-sixth (BIG BELL)")
				g.hud._input(me)
				check(Workshop.page(g) == 46, "then the forty-seventh (BIG BOOK)")
				g.hud._input(me)
				check(Workshop.page(g) == 47, "then the forty-eighth (BIG HAT)")
				g.hud._input(me)
				check(Workshop.page(g) == 48, "then the forty-ninth (BIG CUP)")
				g.hud._input(me)
				check(Workshop.page(g) == 49, "then the fiftieth (BIG SONAR)")
				g.hud._input(me)
				check(Workshop.page(g) == 50, "then the fifty-first (BIG TELE)")
				g.hud._input(me)
				check(Workshop.page(g) == 51, "then the fifty-second (BIG BUTTON)")
				g.hud._input(me)
				check(Workshop.page(g) == 52, "then the fifty-third (BIG CHOC)")
				g.hud._input(me)
				check(Workshop.page(g) == 53, "then the fifty-fourth (BIG PRISM)")
				g.hud._input(me)
				check(Workshop.page(g) == 54, "then the fifty-fifth (BIG JAR)")
				g.hud._input(me)
				check(Workshop.page(g) == 55, "then the fifty-sixth (BIG YARN)")
				g.hud._input(me)
				check(Workshop.page(g) == 56, "then the fifty-seventh (BIG PROPELLER)")
				g.hud._input(me)
				check(Workshop.page(g) == 57, "then the fifty-eighth (BIG GUM)")
				g.hud._input(me)
				check(Workshop.page(g) == 58, "then the fifty-ninth (BIG FROG)")
				g.hud._input(me)
				check(Workshop.page(g) == 59, "then the sixtieth (BIG TOASTER)")
				g.hud._input(me)
				check(Workshop.page(g) == 60, "then the sixty-first (BIG REGISTER)")
				g.hud._input(me)
				check(Workshop.page(g) == 61, "then the sixty-second (BIG BELL)")
				g.hud._input(me)
				check(Workshop.page(g) == 62, "then the sixty-third (BIG BARREL)")
				g.hud._input(me)
				check(Workshop.page(g) == 63, "then the sixty-fourth (BIG PIPE)")
				g.hud._input(me)
				check(Workshop.page(g) == 64, "then the sixty-fifth (BIG WASHER)")
				g.hud._input(me)
				check(Workshop.page(g) == 65, "then the sixty-sixth (BIG CLOUD)")
				g.hud._input(me)
				check(Workshop.page(g) == 66, "then the sixty-seventh (BIG TEE)")
				g.hud._input(me)
				check(Workshop.page(g) == 67, "then the sixty-eighth (BIG CANNON)")
				g.hud._input(me)
				check(Workshop.page(g) == 68, "then the sixty-ninth (BIG BLOOM)")
				g.hud._input(me)
				check(Workshop.page(g) == 69, "then the seventieth (BIG PALM)")
				g.hud._input(me)
				check(Workshop.page(g) == 70, "then the seventy-first (BIG GRILL)")
				g.hud._input(me)
				check(Workshop.page(g) == 71, "then the seventy-second (BIG POT)")
				g.hud._input(me)
				check(Workshop.page(g) == 72, "then the seventy-third (BIG PLUNGER)")
				g.hud._input(me)
				check(Workshop.page(g) == 73, "then the seventy-fourth (BIG LAMP)")
				g.hud._input(me)
				check(Workshop.page(g) == 74, "then the seventy-fifth (BIG SAUCE)")
				g.hud._input(me)
				check(Workshop.page(g) == 75, "then the seventy-sixth (BIG POPPER)")
				g.hud._input(me)
				check(Workshop.page(g) == 76, "then the seventy-seventh (WIDE PUMP)")
				g.hud._input(me)
				check(Workshop.page(g) == 0, "and back to the first")
				g.hud.queue_redraw()
				step = 2
		2:
			# the menu draws, a tap on BACK closes it and you stand outside the door
			var e := InputEventScreenTouch.new()
			e.pressed = true
			e.position = Workshop.back_rect().get_center()
			g.hud._input(e)
			check(g.state == "home", "BACK closes the workshop")
			check(g.leader().position.distance_to(g.home.workshop_door()) < 0.5, "you come out of the door")
			g.save_game(false)
			var d := Saves.read(1)
			check(int(d.get("gear", {}).get("heart", 0)) == 3, "gear is saved with the file")
			g.gear = {}
			g._apply_save(d)
			check(Workshop.level(g, "pick") == 3 and g.max_hearts() == 8, "and loaded again")
			# gems: a natural EMERALD block gives an emerald, and the pickaxe breaks it in one hit
			var l = g.leader()
			var c := Vector3i(floori(l.position.x) + 3, floori(l.position.y) + 6, floori(l.position.z))
			g.level.set_cell(c.x, c.y, c.z, Level.EMERALD)
			var had: int = g.ores.emerald
			g.ores_dug = 0
			g.hit_block(c, Workshop.pick_power(g), l)
			check(g.level.get_cell(c.x, c.y, c.z) == Level.AIR and g.ores.emerald == had + 1, "mining EMERALD gives an emerald")
			g.level.set_cell(c.x, c.y, c.z, Level.RUBY)
			g.gear = {}
			g.hit_block(c, Workshop.pick_power(g), l)
			check(g.level.get_cell(c.x, c.y, c.z) == Level.RUBY, "without a pickaxe upgrade a gem takes more than one hit")
			# the home's caves have gems
			var em := 0
			var ru := 0
			for i in g.level.cells.size():
				if g.level.cells[i] == Level.EMERALD:
					em += 1
				elif g.level.cells[i] == Level.RUBY:
					ru += 1
			check(em > 20 and ru > 20, "emeralds and rubies in the home's caves (%d, %d)" % [em, ru])
			# AMETHYST: a purple gem deep at home, a shiny block to build with, and the TREASURE MAP
			var am := 0
			for i in g.level.cells.size():
				if g.level.cells[i] == Level.AMETHYST:
					am += 1
			check(am > 20, "amethysts in the home's caves (%d)" % am)
			check(Hud.ORES.has("amethyst") and ResourceLoader.exists("res://art/t_amethyst.png") and ResourceLoader.exists("res://art/t_amethyst_block.png"), "amethyst is in your bag, with its pictures")
			check(Level.NAMES.size() == Level.BLOCK_TYPES and Level.HITS.size() == Level.BLOCK_TYPES and Level.FACES.size() == Level.BLOCK_TYPES and Level.COLORS.size() == Level.BLOCK_TYPES, "every block table has all %d kinds" % Level.BLOCK_TYPES)
			g.level.set_cell(c.x, c.y, c.z, Level.AMETHYST)
			g.gear = {"pick": 3}
			var had_a: int = g.ores.amethyst
			g.ores_dug = 0
			g.hit_block(c, Workshop.pick_power(g), l)
			check(g.level.get_cell(c.x, c.y, c.z) == Level.AIR and g.ores.amethyst == had_a + 1, "mining AMETHYST gives an amethyst")
			check(HomeBase.block_cost(Level.AMETHYST_BLOCK) == {"amethyst": 1}, "an AMETHYST BLOCK costs 1 amethyst")
			g.gear = {}
			var w0: int = Treasure.waiting(g)
			g.gear = {"map": 2}
			check(Treasure.waiting(g) == w0 + 2 * Treasure.MAP_MORE, "the TREASURE MAP buries more treasure (%d -> %d)" % [w0, Treasure.waiting(g)])
			g.gear = {}
			# SAPPHIRE: a blue gem, deeper still, with its own shiny block; and blocks from the newer worlds
			var saph := 0
			for i in g.level.cells.size():
				if g.level.cells[i] == Level.SAPPHIRE:
					saph += 1
			check(saph >= 10, "there's SAPPHIRE deep in the home's caves (%d)" % saph)
			check(Hud.ORES.has("sapphire") and g.ores.has("sapphire"), "sapphire is in your bag")
			check(HomeBase.block_cost(Level.SAPPHIRE_BLOCK) == {"sapphire": 1}, "a SAPPHIRE BLOCK costs 1 sapphire")
			for t in [Level.SAPPHIRE, Level.SAPPHIRE_BLOCK, Level.HONEY_BLOCK, Level.COPPER, Level.NEON, Level.HAY, Level.BONE, Level.FIREWORK_BLOCK]:
				check(ResourceLoader.exists("res://art/t_%s.png" % Hud._tex_name(t)), "a picture for %s" % Level.NAMES[t])
			for t in [Level.POOL_TILE, Level.RAIL, Level.STEEL, Level.CLOCK_BLOCK, Level.STRIPES, Level.TURF, Level.CASTLE_WALL, Level.BANNER_BLOCK, Level.FELT, Level.STAR_BLOCK]:
				check(ResourceLoader.exists("res://art/t_%s.png" % Hud._tex_name(t)), "a picture for %s" % Level.NAMES[t])
			check(Level.NAMES.size() == Level.BLOCK_TYPES and Level.HITS.size() == Level.BLOCK_TYPES and Level.FACES.size() == Level.BLOCK_TYPES and Level.COLORS.size() == Level.BLOCK_TYPES, "every block has a name, hits, faces and a colour")
			for fc: Array in Level.FACES:
				for ti: int in fc:
					check(ti < Level.ATLAS_TILES, "every face is in the atlas")
			var atl: Texture2D = load("res://art/atlas.png")
			check(atl.get_width() == 72 * Level.ATLAS_COLS and atl.get_width() <= 2048, "the atlas is %d tiles wide (%d px)" % [Level.ATLAS_COLS, atl.get_width()])
			check(atl.get_height() == 72 * ceili(float(Level.ATLAS_TILES) / Level.ATLAS_COLS), "... and tall enough for %d tiles (%d px)" % [Level.ATLAS_TILES, atl.get_height()])
			var needs := {}
			for b in HomeBase.BLOCKS:
				if b.has("need"):
					needs[b.t] = b.need
			check(needs.get(Level.HONEY_BLOCK, "") == "hive" and needs.get(Level.COPPER, "") == "factory" and needs.get(Level.NEON, "") == "disco" and needs.get(Level.HAY, "") == "west" and needs.get(Level.BONE, "") == "dino" and needs.get(Level.FIREWORK_BLOCK, "") == "festival", "the newer worlds' blocks unlock when you beat that world")
			# the three AMETHYST pieces
			check(Workshop.boom_mult(g) == 1.0 and Workshop.time_mult(g) == 1.0 and Workshop.free_spins(g) == 0, "no gear: nothing changes")
			g.gear = {"bigbomb": 2, "clock": 2, "ticket": 2}
			check(Workshop.boom_mult(g) > 1.6 and Workshop.time_mult(g) == 1.5 and Workshop.free_spins(g) == 2, "MEGA BOMBS, STAR CLOCK and LUCKY TICKET")
			if g.powers != null:
				g.powers.give("star")
				check(absf(g.powers.power_t - Powers.TIME["star"] * 1.5) < 0.01, "STAR CLOCK: the SUPER STAR lasts half as long again (%.1f s)" % g.powers.power_t)
				g.powers.power_t = 0.01
			g.gear = {}
			# the four newest: BOWLING GLOVE, GOLD PINS, SUPER SPRINGS, PET SNACKS
			check(Workshop.bowl_blast(g) == 0.0 and Workshop.pin_coins(g) == 0 and Workshop.spring_mult(g) == 1.0 and Workshop.pet_wait(g) == 1.0, "no gear: bowling, trampolines and pets as usual")
			g.gear = {"glove": 2, "goldpins": 2, "springs": 2, "snacks": 2}
			check(Workshop.bowl_blast(g) > 0.6 and Workshop.pin_coins(g) == 4 and Workshop.spring_mult(g) > 1.2 and Workshop.pet_wait(g) == 0.5, "the four newest pieces work")
			check(g.alley != null, "BOMB BOWLING is there for the gear test")
			if g.alley != null:
				var al: BombAlley = g.alley
				al.set_up_pins()
				g.coins = 0
				# a slanted kick that misses the far corner pin without the glove gets them all with it
				var side := Vector3(-al.dir.z, 0, al.dir.x)
				al.kick((al.dir * BombAlley.LANE + side * 0.9).normalized())
				for i in 200:
					al.step(1.0 / 60)
				check(al.last_down == 6, "BOWLING GLOVE: a slightly crooked kick is still a STRIKE (%d pins)" % al.last_down)
				check(g.coins == 6 * (BombAlley.PIN_COINS + 4) + BombAlley.STRIKE_COINS, "GOLD PINS: 4 more coins a pin (%d)" % g.coins)
				g.gear = {}
				g.leader().position = al.pos - al.dir * 8.0
				for i in 200:
					al.step(1.0 / 60)
				al.kick((al.dir * BombAlley.LANE + side * 0.9).normalized())
				for i in 200:
					al.step(1.0 / 60)
				check(al.last_down < 6 and al.last_down >= 3, "... and without the glove it isn't (%d pins)" % al.last_down)
			# the 8 newest: boots, big TNT, quick delivery, boom bank, lasso, whistle, golden ball, lucky gem
			check(Workshop.kick_blast(g) == 0.0 and Workshop.tnt_blast(g) == 0.0 and Workshop.back_mult(g) == 1.0 and Workshop.boom_coins(g) == 0 and Workshop.dizzy_more(g) == 0.0 \
				and Workshop.keeper_mult(g) == 1.0 and Workshop.goal_coins(g) == 0 and Workshop.bonus_gems(g) == 0, "no gear: booms, bosses and GOAL KICK as usual")
			g.gear = {"kickboots": 2, "bigtnt": 2, "quick": 2, "boombank": 2, "lasso": 2, "whistle": 2, "goldball": 2, "luckygem": 2}
			check(Workshop.kick_blast(g) == 1.0 and Workshop.tnt_blast(g) == 1.2 and absf(Workshop.back_mult(g) - 0.4) < 0.001 and Workshop.boom_coins(g) == 6 and Workshop.dizzy_more(g) == 2.0 \
				and absf(Workshop.keeper_mult(g) - 0.7) < 0.001 and Workshop.goal_coins(g) == 6 and Workshop.bonus_gems(g) == 2, "the eight newest pieces work")
			check(g.goal_kick != null, "GOAL KICK is there for the gear test")
			if g.goal_kick != null:
				var gk: GoalKick = g.goal_kick
				check(absf(gk.keeper_speed() - GoalKick.KEEP_SPEED * 0.7) < 0.001, "REF'S WHISTLE: the keeper is slower (%.2f)" % gk.keeper_speed())
				g.coins = 0
				gk.new_ball()
				gk.row = GoalKick.GEM_EVERY - 1
				gk.keep_a = -PI / 2
				var gems1: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				gk.kick((gk.dir * GoalKick.DIST + gk.side() * 1.2).normalized())
				for i in 200:
					gk.keep_a = -PI / 2
					gk.step(1.0 / 60)
					if gk.last != "":
						break
				check(gk.last == "goal" and g.coins == GoalKick.GOAL_COINS + GoalKick.ROW_COINS * (GoalKick.GEM_EVERY - 1) + 6, "GOLDEN BALL: 6 more coins a goal (%d)" % g.coins)
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems1 + 3, "LUCKY GEM: 3 gems for 5 in a row")
			# the 8 after those: super magnet, sticky honey, blue clock, blue purse, hard hat, squash cup, bop glove, long round
			g.gear = {}
			check(Workshop.magnet_pull(g) == 0.0 and Workshop.honey_more(g) == 0.0 and Workshop.blue_time(g) == 0.0 and Workshop.blue_worth(g) == 0 and not Workshop.hard_hat(g) \
				and Workshop.squash_coins(g) == 0 and Workshop.bop_coins(g) == 0 and Workshop.bop_time(g) == 0.0, "no gear: magnets, honey, blue coins, thumpers and BOP as usual")
			g.gear = {"bigmagnet": 2, "stickyhoney": 2, "blueclock": 2, "bluepurse": 2, "hardhat": 1, "squashcup": 2, "bopglove": 2, "boptimer": 2}
			check(Workshop.magnet_pull(g) == 4.0 and Workshop.honey_more(g) == 3.0 and Workshop.blue_time(g) == 6.0 and Workshop.blue_worth(g) == 4 and Workshop.hard_hat(g) \
				and Workshop.squash_coins(g) == 6 and Workshop.bop_coins(g) == 2 and Workshop.bop_time(g) == 10.0, "those eight work")
			for it: Dictionary in Workshop.ITEMS:
				if it.id == "hardhat":
					check((it.levels as Array).size() == 1, "the HARD HAT has one level")
			check(g.bop != null, "BOP THE KRAGS is there for the gear test")
			if g.bop != null:
				var bp: BopGame = g.bop
				var Lb = g.leader()
				var keep: Vector3 = Lb.position
				g.coins = 0
				Lb.position = bp.pos + Vector3(0.1, 0.05, 0)
				bp.armed = true
				bp.step(1.0 / 60)
				check(bp.t >= 0, "a round of BOP starts")
				bp.next_t = 999.0
				for hh: Dictionary in bp.holes:
					bp._hide(hh)
				bp.pop(1, "krag")
				for i in 12:
					bp.step(1.0 / 60)
				Lb.position = bp.holes[1].pos + Vector3(0.3, 0.05, 0)
				bp.step(1.0 / 60)
				check(g.coins == BopGame.BOP_COINS + 2, "BOP GLOVE: 2 more coins a bop (%d)" % g.coins)
				Lb.position = bp.pos
				bp.t = BopGame.TIME + 1.0
				bp.next_t = 999.0
				bp.step(1.0 / 60)
				check(bp.t >= 0, "LONG ROUND: still going after the usual time")
				bp.t = BopGame.TIME + 10.0
				bp.step(1.0 / 60)
				check(bp.t < 0, "... and over 10 s later")
				Lb.position = keep
			# the sixth page: STOP CLOCKS, FIRECRACKERS, pets and DASH
			g.gear = {"longfreeze": 2, "quickwind": 2, "tickpurse": 1}
			var sc := StopClocks.new()
			g.level.add_child(sc)
			sc.setup(g, g.level)
			var Lc = g.leader()
			var c1: Dictionary = sc.add(Lc.position + Vector3(30, 0, 0))
			var fz := Foe.new()
			g.level.add_child(fz)
			fz.init(g.level, "grumbler", Lc.position + Vector3(3, 0, 0))
			fz.position = Lc.position + Vector3(3, 0, 0)
			fz.set_meta("spawn", -1)
			g.foes.append(fz)
			g.coins = 0
			sc.stop(c1)
			check(absf(fz.stuck_t - (StopClocks.FREEZE + 4.0)) < 0.01, "LONG FREEZE: frozen 4 s longer (%.1f)" % fz.stuck_t)
			check(absf(c1.wait - StopClocks.REST * 0.5) < 0.01, "QUICK WIND: the clock is ready in half the time (%.1f)" % c1.wait)
			check(g.coins == 2 * sc.frozen and sc.frozen >= 1, "TICK TOCK PURSE: 2 coins for every frozen bad guy (%d for %d)" % [g.coins, sc.frozen])
			sc.queue_free()
			g.gear = {"bigbang": 2, "shortfuse": 2, "partybox": 1}
			var ck := Crackers.new()
			g.level.add_child(ck)
			ck.setup(g, g.level)
			var b1: Dictionary = ck.add(Lc.position + Vector3(0, 0, 30))
			fz.stuck_t = 0
			fz.time_stop = false
			fz.position = b1.pos + Vector3(Crackers.BLAST + 1.5, 0, 0)
			var fhp: int = fz.hp
			g.coins = 0
			ck.light(b1)
			check(absf(b1.t - (Crackers.FUSE - 1.0)) < 0.01, "SHORT FUSE: 1 s shorter (%.1f)" % b1.t)
			for i in int((Crackers.FUSE - 1.0) * 60) + 3:
				ck.step(1.0 / 60)
			check(ck.booms == 1 and ck.blasted == 1 and (fz.hp < fhp or fz.dying >= 0), "BIG BANG: the blast reaches 2 blocks farther")
			check(g.coins >= 3, "PARTY BOX: 3 coins for a bad guy in the BANG (%d)" % g.coins)
			ck.queue_free()
			g.gear = {"petbag": 2, "saddle": 2}
			g.cleared_w["dino"] = 1
			var pp := HomePet.new()
			g.level.add_child(pp)
			pp.setup(g, g.level)
			g.coins = 0
			pp.dig_t = 0.01
			Lc.position = pp.pos + Vector3(2.0, 0, 0)
			for i in 5:
				pp.step(1.0 / 60)
			check(g.coins == 3, "PET BACKPACK: PIP digs up 3 coins, not 1 (%d)" % g.coins)
			pp.queue_free()
			check(absf(Workshop.dash_mult(g) - 1.2) < 0.001, "DINO SADDLE: DASH runs faster")
			# the seventh page: GEYSERS, TRAINS and the TOY BOX
			g.gear = {"bigspout": 2, "busygeyser": 2, "splashpurse": 1}
			var gy := Geysers.new()
			g.level.add_child(gy)
			gy.setup(g, g.level)
			var g1: Dictionary = gy.add(Lc.position + Vector3(-30, 0, 0))
			fz.stuck_t = 0
			fz.time_stop = false
			fz.dying = -1.0
			fz.hp = 99
			fz.position = g1.pos + Vector3(0.3, 0, 0)
			g.coins = 0
			var keep7: Vector3 = Lc.position
			Lc.position = g1.pos + Vector3(0.2, 0.05, 0.1)
			Lc.vel = Vector3.ZERO
			gy.erupt(g1)
			gy.step(1.0 / 60)
			check(absf(Lc.vel.y - (Geysers.BOUNCE + 6.0)) < 0.01, "BIG SPOUT: thrown higher (%.1f)" % Lc.vel.y)
			check(gy.tossed == 1 and g.coins == 3, "SPLASH PURSE: 3 coins for a bad guy on a geyser (%d)" % g.coins)
			for i in int(Geysers.UP * 60) + 3:
				gy.step(1.0 / 60)
			check(g1.state == "rest" and absf(g1.t - Geysers.REST * 0.5) < 0.1, "BUSY GEYSERS: half the rest (%.1f)" % g1.t)
			gy.queue_free()
			Lc.position = keep7
			Lc.vel = Vector3.ZERO
			g.gear = {"express": 2, "cowcatcher": 2, "heavytrain": 1, "goldticket": 1}
			var tr := Trains.new()
			g.level.add_child(tr)
			tr.setup(g, g.level)
			var t1: Dictionary = tr.add(Lc.position + Vector3(0, 0, -30), Vector3(1, 0, 0), 10.0)
			fz.hp = 99
			fz.safe_t = 0
			fz.vel = Vector3.ZERO
			fz.position = t1.pos + Vector3(5, 0, Trains.HALF_W + 1.0)
			g.coins = 0
			tr.pull(t1)
			for i in int(Trains.RUN * 60) + 3:
				tr.step(1.0 / 60)
			check(tr.run_over == 1, "COWCATCHER: a bad guy just beside the track is bonked too")
			check(fz.hp == 99 - Trains.DMG - 3, "HEAVY TRAIN: 3 harder (%d)" % fz.hp)
			check(g.coins == 3, "GOLDEN TICKET: 3 coins (%d)" % g.coins)
			check(t1.state == "rest" and absf(t1.t - Trains.REST * 0.4) < 0.1, "EXPRESS TRAIN: ready sooner (%.1f)" % t1.t)
			tr.queue_free()
			g.gear = {"fastcrank": 2, "bigrock": 2, "heavyrock": 1, "knightpurse": 1}
			var ct := Catapults.new()
			g.level.add_child(ct)
			ct.setup(g, g.level)
			var cp1: Dictionary = ct.add(Lc.position + Vector3(0, 0, -30), Lc.position + Vector3(9, 0, -30))
			fz.hp = 99
			fz.safe_t = 0
			fz.vel = Vector3.ZERO
			fz.position = cp1.target + Vector3(Catapults.BLAST + 1.0, 0, 0)
			g.coins = 0
			ct.fire(cp1)
			for i in int(Catapults.FLY * 60) + 3:
				ct.step(1.0 / 60)
			check(ct.squashed == 1, "BIG ROCK: a bad guy just outside the patch is squashed too")
			check(fz.hp == 99 - Catapults.DMG - 3, "HEAVY ROCK: 3 harder (%d)" % fz.hp)
			check(g.coins == 3, "KNIGHT'S PURSE: 3 coins (%d)" % g.coins)
			check(cp1.state == "rest" and absf(cp1.t - Catapults.REST * 0.4) < 0.1, "FAST CRANK: ready sooner (%.1f)" % cp1.t)
			ct.queue_free()
			g.gear = {"longbolt": 2, "farbolt": 1, "skypass": 2, "fastsky": 2}
			check(Workshop.bolt_more(g) == 2 and absf(Workshop.bolt_far(g) - 2.0) < 0.01, "LONG and FAR LIGHTNING")
			check(Workshop.sky_coins(g) == 10 and absf(Workshop.sky_lap(g) - 0.6) < 0.01, "SKY TRAIN PASS and FAST SKY TRAIN")
			g.gear = {"superspring": 2, "bumperbank": 1, "goldbumper": 2, "hardrubber": 1}
			var bm := Bumpers.new()
			g.level.add_child(bm)
			bm.setup(g, g.level)
			var keep8: Vector3 = Lc.position
			var bp1: Dictionary = bm.add(Lc.position + Vector3(0, 0, -30))
			g.coins = 0
			for i in 12:
				bp1.cool = 0.0
				Lc.position = bp1.pos + Vector3(Bumpers.R + Lc.hw + 0.2, 0.05, 0)
				bm.bounce_hero(bp1)
			check(absf(Lc.vel.y - (Bumpers.HOP + 6.0)) < 0.01, "SUPER SPRINGS: a higher hop (%.1f)" % Lc.vel.y)
			check(g.coins == (Bumpers.PAY_MAX + 5) * (Bumpers.PAY + 2), "BUMPER BANK and GOLDEN BUMPERS: 10 bounces pay 3 each (%d)" % g.coins)
			check(Workshop.bumper_dmg(g) == 3, "HARD RUBBER: 3 harder")
			bm.queue_free()
			Lc.position = keep8
			Lc.vel = Vector3.ZERO
			g.gear = {"bigboomer": 2, "farboomer": 2, "twinboomer": 1, "boomerpurse": 1}
			check(Workshop.boomer_dmg(g) == 4 and absf(Workshop.boomer_far(g) - 0.5) < 0.01 and Workshop.boomer_more(g) == 1 and Workshop.boomer_coins(g) == 2, "the four BOOMERANG pieces")
			g.gear = {"fastpuck": 2, "farpuck": 1, "heavypuck": 2, "widepuck": 1, "puckpurse": 2, "homingpuck": 2, "goalpurse": 1, "goalbank": 2}
			check(absf(Workshop.puck_fast(g) - 6.0) < 0.01 and absf(Workshop.puck_far(g) - 6.0) < 0.01 and Workshop.puck_dmg(g) == 6 and absf(Workshop.puck_wide(g) - 0.3) < 0.01, "the PUCK pieces: faster, farther, harder, wider")
			check(Workshop.puck_coins(g) == 2 and absf(Workshop.puck_home(g) - 4.0) < 0.01 and Workshop.pond_coins(g) == 2 and Workshop.pond_more(g) == 8, "... the purses, the whistle and the GOAL pieces")
			var pk := Pucks.new()
			g.level.add_child(pk)
			pk.setup(g, g.level)
			var keep9: Vector3 = Lc.position
			var pc1: Dictionary = pk.add(Lc.position + Vector3(0, 0, -30))
			Lc.position = keep9 + Vector3(0, 40, 0)
			pk.push(pc1, Vector3.RIGHT)
			check(absf(float(pc1.left) - (Pucks.FAR + 6.0)) < 0.01, "LONG SLIDE: 6 blocks farther (%.1f)" % float(pc1.left))
			pk.queue_free()
			Lc.position = keep9
			Lc.vel = Vector3.ZERO
			g.gear = {"heavydomino": 2, "widedomino": 1, "dominopurse": 2, "quicksetup": 2, "runpurse": 1, "runbank": 2, "pingspring": 1, "slapwax": 2}
			check(Workshop.domino_dmg(g) == 6 and absf(Workshop.domino_wide(g) - 0.35) < 0.01 and Workshop.domino_coins(g) == 2 and absf(Workshop.domino_rest(g) - 2.4) < 0.01, "the DOMINO pieces: harder, wider, a purse, a quicker set-up")
			check(Workshop.run_coins(g) == 2 and Workshop.run_more(g) == 6 and absf(Workshop.ping_up(g) - 3.0) < 0.01 and absf(Workshop.slap_push(g) - 8.0) < 0.01, "... the RUN pieces, PING SPRING and STICK WAX")
			var dm := Dominoes.new()
			g.level.add_child(dm)
			dm.setup(g, g.level)
			var keep10: Vector3 = Lc.position
			var drow: Dictionary = dm.add_row(Lc.position + Vector3(0, 0, -40), Vector3.RIGHT, 3)
			Lc.position = keep10 + Vector3(0, 40, 0)
			dm.push(drow, 0, 1.0)
			for i in int((Dominoes.NEXT * 3 + Dominoes.FALL) * 60) + 5:
				dm.step(1.0 / 60)
			check(drow.state == "down", "a row is down")
			for i in int((Dominoes.REST - 2.4 + Dominoes.UP) * 60) + 5:
				dm.step(1.0 / 60)
			check(drow.state == "up", "QUICK SET-UP: it stands up 2.4 s sooner (%s)" % drow.state)
			dm.queue_free()
			Lc.position = keep10
			g.gear = {"heavyball": 2, "bigball": 1, "smartball": 2, "ballpurse": 2, "quickball": 2, "springplank": 1, "tosspurse": 1, "tossbank": 2}
			check(Workshop.seesaw_dmg(g) == 6 and absf(Workshop.seesaw_blast(g) - 0.5) < 0.01 and absf(Workshop.seesaw_aim(g) - 3.0) < 0.01 and Workshop.seesaw_coins(g) == 2, "the SEESAW pieces: harder, bigger, smarter, a purse")
			check(absf(Workshop.seesaw_rest(g) - 1.8) < 0.01 and absf(Workshop.seesaw_hop(g) - 2.5) < 0.01 and Workshop.toss_coins(g) == 2 and Workshop.toss_more(g) == 6, "... quicker, springier, and the TOSS pieces")
			var sw := Seesaws.new()
			g.level.add_child(sw)
			sw.setup(g, g.level)
			var saw: Dictionary = sw.add(keep10 + Vector3(0, 0, -40), Vector3.RIGHT, Seesaws.THROW)
			Lc.position = sw.high_end(saw) + Vector3(0, 1.2, 0)
			Lc.vel = Vector3(0, -4, 0)
			sw.step(1.0 / 60)
			check(saw.state == "fly" and absf(Lc.vel.y - (Seesaws.BOUNCE + 2.5)) < 0.01, "SPRINGY PLANK: a higher hop (%.1f)" % Lc.vel.y)
			Lc.position = keep10 + Vector3(0, 40, 0)
			for i in int(Seesaws.FLY * 60) + 4:
				sw.step(1.0 / 60)
			check(saw.state == "rest", "the ball is down")
			for i in int((Seesaws.REST - 1.8) * 60) + 4:
				sw.step(1.0 / 60)
			check(saw.state == "ready", "QUICK BALL: a new one rolls up 1.8 s sooner (%s)" % saw.state)
			sw.queue_free()
			g.gear = {"longbubbles": 2, "stickybubbles": 1, "soapybubbles": 2, "bubblepurse": 2, "quickrefill": 2, "morebubbles": 2, "poppurse": 1, "popbank": 2}
			check(absf(Workshop.bubble_far(g) - 4.0) < 0.01 and absf(Workshop.bubble_trap(g) - 1.5) < 0.01 and Workshop.bubble_dmg(g) == 6 and Workshop.bubble_coins(g) == 2 and absf(Workshop.bubble_cool(g) - 2.4) < 0.01, "the BUBBLE pieces: longer, stickier, soapier, a purse, a quick refill")
			check(Workshop.pop_count(g) == 2 and Workshop.pop_coins(g) == 1 and Workshop.pop_more(g) == 10, "... and the PRIZE BUBBLE pieces")
			var bb := Bubblers.new()
			g.level.add_child(bb)
			bb.setup(g, g.level)
			var blw: Dictionary = bb.add(keep10 + Vector3(0, 0, -40), Vector3.RIGHT, Bubblers.REACH)
			check(bb.in_fan(blw, (blw.pos as Vector3) + Vector3.RIGHT * (Bubblers.REACH + 3.5), 0.0), "LONG BUBBLES: they reach 4 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(bb.blow(blw), "blow")
			for i in int(Bubblers.BLOW * 60) + 2:
				bb.step(1.0 / 60)
			for i in int((Bubblers.COOL - 2.4) * 60) + 4:
				bb.step(1.0 / 60)
			check(blw.state == "ready", "QUICK REFILL: full 2.4 s sooner (%s)" % blw.state)
			bb.queue_free()
			g.gear = {"longspring": 2, "ironglove": 2, "glovepurse": 1, "fastcrank2": 2, "bagpurse": 1, "bagbank": 2, "bubblewand": 2, "bigtile": 1}
			check(absf(Workshop.punch_far(g) - 3.0) < 0.01 and Workshop.punch_dmg(g) == 6 and Workshop.punch_coins(g) == 1 and absf(Workshop.punch_cool(g) - 1.8) < 0.01, "the PUNCH BOX pieces: longer, harder, a purse, a quick wind-up")
			check(Workshop.bag_coins(g) == 2 and Workshop.bag_more(g) == 6 and absf(Workshop.bubbly_stick(g) - 2.0) < 0.01 and absf(Workshop.topple_far(g) - 1.5) < 0.01, "... the PUNCH BAG pieces, BUBBLE WAND and BIG TILE")
			var pbx := PunchBoxes.new()
			g.level.add_child(pbx)
			pbx.setup(g, g.level)
			var bx: Dictionary = pbx.add(keep10 + Vector3(0, 0, -40), Vector3.RIGHT, PunchBoxes.REACH)
			check(pbx.in_lane(bx, (bx.pos as Vector3) + Vector3.RIGHT * (PunchBoxes.REACH + 2.5), 0.0), "LONG SPRING: the glove reaches 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(pbx.punch(bx), "punch")
			for i in int((PunchBoxes.WIND + PunchBoxes.OUT + PunchBoxes.HOLD + PunchBoxes.BACK) * 60) + 4:
				pbx.step(1.0 / 60)
			check(bx.state == "cool", "the glove is back")
			for i in int((PunchBoxes.COOL - 1.8) * 60) + 4:
				pbx.step(1.0 / 60)
			check(bx.state == "ready", "QUICK WIND-UP: ready 1.8 s sooner (%s)" % bx.state)
			pbx.queue_free()
			g.gear = {"biggong": 2, "loudgong": 2, "gongpurse": 1, "softmallet": 2, "longbong": 2, "echo": 1, "luckypurse": 1, "luckybank": 2}
			check(absf(Workshop.gong_far(g) - 3.0) < 0.01 and Workshop.gong_dmg(g) == 4 and Workshop.gong_coins(g) == 1 and absf(Workshop.gong_cool(g) - 2.4) < 0.01, "the GONG pieces: bigger, louder, a purse, a soft mallet")
			check(absf(Workshop.gong_stun(g) - 2.0) < 0.01 and Workshop.gong_echo(g) == 1 and Workshop.lucky_coins(g) == 2 and Workshop.lucky_more(g) == 6, "... LONG BONG, ECHO and the LUCKY GONG pieces")
			var gx := Gongs.new()
			g.level.add_child(gx)
			gx.setup(g, g.level)
			var gb: Dictionary = gx.add(keep10 + Vector3(0, 0, -40), Gongs.RING)
			check(absf(gx.reach(gb) - (Gongs.RING + 3.0)) < 0.01, "BIG GONG: the ring goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(gx.bong(gb), "bong")
			var one_ring: int = int(gx.reach(gb) / Gongs.SPEED * 60) + 3
			for i in one_ring:
				gx.step(1.0 / 60)
			check(gb.state == "ring", "ECHO: it rings a second time (%s)" % gb.state)
			for i in one_ring:
				gx.step(1.0 / 60)
			check(gb.state == "cool", "... then it's done")
			for i in int((Gongs.COOL - 2.4) * 60) + 4:
				gx.step(1.0 / 60)
			check(gb.state == "ready", "SOFT MALLET: ready 2.4 s sooner (%s)" % gb.state)
			gx.queue_free()
			g.gear = {"bigfan": 2, "widewind": 2, "strongwind": 2, "windpurse": 1, "longgust": 2, "fastfan": 2, "kitepurse": 1, "kitebank": 2}
			check(absf(Workshop.fan_far(g) - 3.0) < 0.01 and absf(Workshop.fan_wide(g) - 1.0) < 0.01 and Workshop.fan_dmg(g) == 4 and Workshop.fan_coins(g) == 1, "the BIG FAN pieces: farther, wider, stronger, a purse")
			check(absf(Workshop.fan_time(g) - 1.5) < 0.01 and absf(Workshop.fan_cool(g) - 2.0) < 0.01 and Workshop.kite_coins(g) == 2 and Workshop.kite_more(g) == 6, "... LONG GUST, QUICK REST and the KITE pieces")
			var fx2 := Fans.new()
			g.level.add_child(fx2)
			fx2.setup(g, g.level)
			var fb: Dictionary = fx2.add(keep10 + Vector3(0, 0, -40), Vector3.RIGHT, Fans.REACH)
			check(fx2.in_lane(fb, (fb.pos as Vector3) + Vector3.RIGHT * (Fans.REACH + 2.5), 0.0), "BIGGER FAN: the wind goes 3 blocks farther")
			check(fx2.in_lane(fb, (fb.pos as Vector3) + Vector3.RIGHT * 4.0 + Vector3(0, 0, Fans.WIDE + 0.8), 0.0), "WIDE WIND: a block wider")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fx2.blow(fb), "blow")
			for i in int(Fans.BLOW * 60) + 4:
				fx2.step(1.0 / 60)
			check(fb.state == "blow", "LONG GUST: still blowing after the usual time (%s)" % fb.state)
			for i in int(1.5 * 60):
				fx2.step(1.0 / 60)
			check(fb.state == "cool", "... then it rests")
			for i in int((Fans.COOL - 2.0) * 60) + 4:
				fx2.step(1.0 / 60)
			check(fb.state == "ready", "QUICK REST: ready 2 s sooner (%s)" % fb.state)
			fx2.queue_free()
			g.gear = {"bigscrapmag": 2, "longpull": 2, "hardclank": 2, "scrappurse": 1, "superglue": 2, "coolcoil": 2, "coinmagpurse": 1, "coinmagbank": 2}
			check(absf(Workshop.scrapmag_far(g) - 3.0) < 0.01 and absf(Workshop.scrapmag_time(g) - 1.5) < 0.01 and Workshop.scrapmag_dmg(g) == 4 and Workshop.scrapmag_coins(g) == 1, "the BIG MAGNET pieces: farther, longer, harder, a purse")
			check(absf(Workshop.scrapmag_stick(g) - 2.0) < 0.01 and absf(Workshop.scrapmag_cool(g) - 2.4) < 0.01 and Workshop.coinmag_coins(g) == 2 and Workshop.coinmag_more(g) == 6, "... SUPER STICK, COOL COIL and the COIN MAGNET pieces")
			var mx := ScrapMagnets.new()
			g.level.add_child(mx)
			mx.setup(g, g.level)
			var mb: Dictionary = mx.add(keep10 + Vector3(0, 0, -40), ScrapMagnets.RANGE)
			check(absf(mx.reach(mb) - (ScrapMagnets.RANGE + 3.0)) < 0.01, "BIGGER MAGNET: it pulls from 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(mx.pull(mb), "pull")
			for i in int(ScrapMagnets.PULL * 60) + 4:
				mx.step(1.0 / 60)
			check(mb.state == "pull", "LONG PULL: still pulling after the usual time (%s)" % mb.state)
			for i in int(1.5 * 60):
				mx.step(1.0 / 60)
			check(mb.state == "cool", "... then it cools down")
			for i in int((ScrapMagnets.COOL - 2.4) * 60) + 4:
				mx.step(1.0 / 60)
			check(mb.state == "ready", "COOL COIL: ready 2.4 s sooner (%s)" % mb.state)
			mx.queue_free()
			g.gear = {"bigspray": 2, "hardspray": 2, "spraypurse": 1, "quickfill": 2, "slippy": 2, "twirl": 1, "flowerpurse": 1, "flowerbank": 2}
			check(absf(Workshop.spray_far(g) - 3.0) < 0.01 and Workshop.spray_dmg(g) == 4 and Workshop.spray_coins(g) == 1 and absf(Workshop.spray_cool(g) - 2.4) < 0.01, "the SPRINKLER pieces: farther, harder, a purse, a quick fill")
			check(absf(Workshop.spray_stun(g) - 2.0) < 0.01 and Workshop.spray_echo(g) == 1 and Workshop.flower_coins(g) == 2 and Workshop.flower_more(g) == 6, "... SLIPPY SPLASH, TWIRL and the FLOWER SPRINKLER pieces")
			var sx := Sprinklers.new()
			g.level.add_child(sx)
			sx.setup(g, g.level)
			var sb: Dictionary = sx.add(keep10 + Vector3(0, 0, -40), Sprinklers.RING)
			check(absf(sx.reach(sb) - (Sprinklers.RING + 3.0)) < 0.01, "BIG SPRAY: the spray goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sx.spray(sb), "spray")
			var one_spray: int = int(sx.reach(sb) / Sprinklers.SPEED * 60) + 3
			for i in one_spray:
				sx.step(1.0 / 60)
			check(sb.state == "ring", "TWIRL: it sprays a second time (%s)" % sb.state)
			for i in one_spray:
				sx.step(1.0 / 60)
			check(sb.state == "cool", "... then it's done")
			for i in int((Sprinklers.COOL - 2.4) * 60) + 4:
				sx.step(1.0 / 60)
			check(sb.state == "ready", "QUICK FILL: ready 2.4 s sooner (%s)" % sb.state)
			sx.queue_free()
			g.gear = {"bigorb": 2, "strongzap": 2, "orbpurse": 1, "quickcharge": 2, "longfrog": 2, "doublezap": 1, "wishpurse": 1, "wishbank": 2}
			check(absf(Workshop.orb_far(g) - 3.0) < 0.01 and Workshop.orb_dmg(g) == 4 and Workshop.orb_coins(g) == 1 and absf(Workshop.orb_cool(g) - 2.4) < 0.01, "the MAGIC ORB pieces: farther, stronger, a purse, a quick charge")
			check(absf(Workshop.orb_stun(g) - 2.0) < 0.01 and Workshop.orb_echo(g) == 1 and Workshop.wish_coins(g) == 2 and Workshop.wish_more(g) == 6, "... LONG FROG, DOUBLE ZAP and the WISHING ORB pieces")
			var ox := MagicOrbs.new()
			g.level.add_child(ox)
			ox.setup(g, g.level)
			var ob: Dictionary = ox.add(keep10 + Vector3(0, 0, -40), MagicOrbs.RING)
			check(absf(ox.reach(ob) - (MagicOrbs.RING + 3.0)) < 0.01, "BIG ORB: the magic goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ox.zap(ob), "zap")
			var one_zap: int = int(ox.reach(ob) / MagicOrbs.SPEED * 60) + 3
			for i in one_zap:
				ox.step(1.0 / 60)
			check(ob.state == "ring", "DOUBLE ZAP: it zaps a second time (%s)" % ob.state)
			for i in one_zap:
				ox.step(1.0 / 60)
			check(ob.state == "cool", "... then it's done")
			for i in int((MagicOrbs.COOL - 2.4) * 60) + 4:
				ox.step(1.0 / 60)
			check(ob.state == "ready", "QUICK CHARGE: ready 2.4 s sooner (%s)" % ob.state)
			ox.queue_free()
			g.gear = {"bigclam": 2, "hardsnap": 2, "clampurse": 1, "quicksnap": 2, "longpearl": 2, "doublesnap": 1, "pearlpurse": 1, "pearlbank": 2}
			check(absf(Workshop.clam_far(g) - 3.0) < 0.01 and Workshop.clam_dmg(g) == 4 and Workshop.clam_coins(g) == 1 and absf(Workshop.clam_cool(g) - 2.4) < 0.01, "the GIANT CLAM pieces: farther, harder, a purse, a quick snap")
			check(absf(Workshop.clam_stun(g) - 2.0) < 0.01 and Workshop.clam_echo(g) == 1 and Workshop.pearl_coins(g) == 2 and Workshop.pearl_more(g) == 6, "... LONG PEARL, DOUBLE SNAP and the PEARL CLAM pieces")
			var cx_ := GiantClams.new()
			g.level.add_child(cx_)
			cx_.setup(g, g.level)
			var cb: Dictionary = cx_.add(keep10 + Vector3(0, 0, -40), GiantClams.RING)
			check(absf(cx_.reach(cb) - (GiantClams.RING + 3.0)) < 0.01, "BIG CLAM: the bubbles go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(cx_.snap(cb), "snap")
			var one_snap: int = int(cx_.reach(cb) / GiantClams.SPEED * 60) + 3
			for i in one_snap:
				cx_.step(1.0 / 60)
			check(cb.state == "ring", "DOUBLE SNAP: it snaps a second time (%s)" % cb.state)
			for i in one_snap:
				cx_.step(1.0 / 60)
			check(cb.state == "cool", "... then it's done")
			for i in int((GiantClams.COOL - 2.4) * 60) + 4:
				cx_.step(1.0 / 60)
			check(cb.state == "ready", "QUICK SNAP: ready 2.4 s sooner (%s)" % cb.state)
			cx_.queue_free()
			g.gear = {"bigdrum": 2, "loudboom": 2, "drumpurse": 1, "quickbeat": 2, "longdance": 2, "doubleboom": 1, "bongopurse": 1, "bongobank": 2}
			check(absf(Workshop.drum_far(g) - 3.0) < 0.01 and Workshop.drum_dmg(g) == 4 and Workshop.drum_coins(g) == 1 and absf(Workshop.drum_cool(g) - 2.4) < 0.01, "the JUNGLE DRUM pieces: farther, louder, a purse, a quick beat")
			check(absf(Workshop.drum_stun(g) - 2.0) < 0.01 and Workshop.drum_echo(g) == 1 and Workshop.bongo_coins(g) == 2 and Workshop.bongo_more(g) == 6, "... LONG DANCE, DOUBLE BOOM and the BONGO DRUMS pieces")
			var dx_ := JungleDrums.new()
			g.level.add_child(dx_)
			dx_.setup(g, g.level)
			var db: Dictionary = dx_.add(keep10 + Vector3(0, 0, -40), JungleDrums.RING)
			check(absf(dx_.reach(db) - (JungleDrums.RING + 3.0)) < 0.01, "BIG DRUM: the beat goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(dx_.boom(db), "boom")
			var one_boom: int = int(dx_.reach(db) / JungleDrums.SPEED * 60) + 3
			for i in one_boom:
				dx_.step(1.0 / 60)
			check(db.state == "ring", "DOUBLE BOOM: it booms a second time (%s)" % db.state)
			for i in one_boom:
				dx_.step(1.0 / 60)
			check(db.state == "cool", "... then it's done")
			for i in int((JungleDrums.COOL - 2.4) * 60) + 4:
				dx_.step(1.0 / 60)
			check(db.state == "ready", "QUICK BEAT: ready 2.4 s sooner (%s)" % db.state)
			dx_.queue_free()
			g.gear = {"biglull": 2, "dreambonk": 2, "lullpurse": 1, "quicktune": 2, "longnap": 2, "doublesong": 1, "dreampurse": 1, "dreambank": 2}
			check(absf(Workshop.lull_far(g) - 3.0) < 0.01 and Workshop.lull_dmg(g) == 4 and Workshop.lull_coins(g) == 1 and absf(Workshop.lull_cool(g) - 2.4) < 0.01, "the MUSIC BOX pieces: farther, harder, a purse, a quick tune")
			check(absf(Workshop.lull_stun(g) - 2.0) < 0.01 and Workshop.lull_echo(g) == 1 and Workshop.dream_coins(g) == 2 and Workshop.dream_more(g) == 6, "... LONG NAP, DOUBLE SONG and the DREAM BOX pieces")
			var lx_ := MusicBoxes.new()
			g.level.add_child(lx_)
			lx_.setup(g, g.level)
			var lb: Dictionary = lx_.add(keep10 + Vector3(0, 0, -40), MusicBoxes.RING)
			check(absf(lx_.reach(lb) - (MusicBoxes.RING + 3.0)) < 0.01, "BIG LULLABY: the lullaby goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(lx_.sing(lb), "sing")
			var one_song: int = int(lx_.reach(lb) / MusicBoxes.SPEED * 60) + 3
			for i in one_song:
				lx_.step(1.0 / 60)
			check(lb.state == "ring", "DOUBLE SONG: it plays a second time (%s)" % lb.state)
			for i in one_song:
				lx_.step(1.0 / 60)
			check(lb.state == "cool", "... then it's done")
			for i in int((MusicBoxes.COOL - 2.4) * 60) + 4:
				lx_.step(1.0 / 60)
			check(lb.state == "ready", "QUICK TUNE: ready 2.4 s sooner (%s)" % lb.state)
			lx_.queue_free()
			g.gear = {"bigpop": 2, "hardpop": 2, "partypurse": 1, "quickpop": 2, "longfloat": 2, "doublepop": 1, "cakepurse": 1, "cakebank": 2}
			check(absf(Workshop.popper_far(g) - 3.0) < 0.01 and Workshop.popper_dmg(g) == 4 and Workshop.popper_coins(g) == 1 and absf(Workshop.popper_cool(g) - 2.4) < 0.01, "the PARTY POPPER pieces: farther, harder, a purse, a quick pop")
			check(absf(Workshop.popper_stun(g) - 2.0) < 0.01 and Workshop.popper_echo(g) == 1 and Workshop.cake_coins(g) == 2 and Workshop.cake_more(g) == 6, "... LONG FLOAT, DOUBLE POP and the PARTY CAKE pieces")
			var px_ := PartyPoppers.new()
			g.level.add_child(px_)
			px_.setup(g, g.level)
			var pb: Dictionary = px_.add(keep10 + Vector3(0, 0, -40), PartyPoppers.RING)
			check(absf(px_.reach(pb) - (PartyPoppers.RING + 3.0)) < 0.01, "BIG POP: the confetti goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(px_.bang(pb), "bang")
			var one_pop: int = int(px_.reach(pb) / PartyPoppers.SPEED * 60) + 3
			for i in one_pop:
				px_.step(1.0 / 60)
			check(pb.state == "ring", "DOUBLE POP: it pops a second time (%s)" % pb.state)
			for i in one_pop:
				px_.step(1.0 / 60)
			check(pb.state == "cool", "... then it's done")
			for i in int((PartyPoppers.COOL - 2.4) * 60) + 4:
				px_.step(1.0 / 60)
			check(pb.state == "ready", "QUICK POP: ready 2.4 s sooner (%s)" % pb.state)
			px_.queue_free()
			g.gear = {"bigspore": 2, "hardspore": 2, "sporepurse": 1, "quickspore": 2, "longshrink": 2, "doublespore": 1, "patchpurse": 1, "patchbank": 2}
			check(absf(Workshop.shroom_far(g) - 3.0) < 0.01 and Workshop.shroom_dmg(g) == 4 and Workshop.shroom_coins(g) == 1 and absf(Workshop.shroom_cool(g) - 2.4) < 0.01, "the SHRINK SHROOM pieces: farther, harder, a purse, quick spores")
			check(absf(Workshop.shroom_stun(g) - 2.0) < 0.01 and Workshop.shroom_echo(g) == 1 and Workshop.patch_coins(g) == 2 and Workshop.patch_more(g) == 6, "... LONG SHRINK, DOUBLE PUFF and the SHROOM PATCH pieces")
			var sx_ := ShrinkShrooms.new()
			g.level.add_child(sx_)
			sx_.setup(g, g.level)
			var sb_: Dictionary = sx_.add(keep10 + Vector3(0, 0, -40), ShrinkShrooms.RING)
			check(absf(sx_.reach(sb_) - (ShrinkShrooms.RING + 3.0)) < 0.01, "BIG SPORES: the spores go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sx_.puff(sb_), "puff")
			var one_puff: int = int(sx_.reach(sb_) / ShrinkShrooms.SPEED * 60) + 3
			for i in one_puff:
				sx_.step(1.0 / 60)
			check(sb_.state == "ring", "DOUBLE PUFF: it puffs a second time (%s)" % sb_.state)
			for i in one_puff:
				sx_.step(1.0 / 60)
			check(sb_.state == "cool", "... then it's done")
			for i in int((ShrinkShrooms.COOL - 2.4) * 60) + 4:
				sx_.step(1.0 / 60)
			check(sb_.state == "ready", "QUICK SPORES: ready 2.4 s sooner (%s)" % sb_.state)
			sx_.queue_free()
			g.gear = {"bigfrost": 2, "hardfrost": 2, "frostpurse": 1, "quickfrost": 2, "longchill": 2, "doublefrost": 1, "cartpurse": 1, "cartbank": 2}
			check(absf(Workshop.cone_far(g) - 3.0) < 0.01 and Workshop.cone_dmg(g) == 4 and Workshop.cone_coins(g) == 1 and absf(Workshop.cone_cool(g) - 2.4) < 0.01, "the FROST CONE pieces: farther, harder, a purse, quick frost")
			check(absf(Workshop.cone_stun(g) - 2.0) < 0.01 and Workshop.cone_echo(g) == 1 and Workshop.cart_coins(g) == 2 and Workshop.cart_more(g) == 6, "... LONG CHILL, DOUBLE BLAST and the SUNDAE STAND pieces")
			var fx_ := FrostCones.new()
			g.level.add_child(fx_)
			fx_.setup(g, g.level)
			var fb_: Dictionary = fx_.add(keep10 + Vector3(0, 0, -40), FrostCones.RING)
			check(absf(fx_.reach(fb_) - (FrostCones.RING + 3.0)) < 0.01, "BIG FROST: the frost goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fx_.blast(fb_), "blast")
			var one_blast: int = int(fx_.reach(fb_) / FrostCones.SPEED * 60) + 3
			for i in one_blast:
				fx_.step(1.0 / 60)
			check(fb_.state == "ring", "DOUBLE BLAST: it blasts a second time (%s)" % fb_.state)
			for i in one_blast:
				fx_.step(1.0 / 60)
			check(fb_.state == "cool", "... then it's done")
			for i in int((FrostCones.COOL - 2.4) * 60) + 4:
				fx_.step(1.0 / 60)
			check(fb_.state == "ready", "QUICK FROST: ready 2.4 s sooner (%s)" % fb_.state)
			fx_.queue_free()
			g.gear = {"bigsplash": 2, "hardsplash": 2, "paintpurse": 1, "quicksplash": 2, "longspin": 2, "doublesplash": 1, "easelpurse": 1, "easelbank": 2}
			check(absf(Workshop.bucket_far(g) - 3.0) < 0.01 and Workshop.bucket_dmg(g) == 4 and Workshop.bucket_coins(g) == 1 and absf(Workshop.bucket_cool(g) - 2.4) < 0.01, "the PAINT BUCKET pieces: farther, harder, a purse, a quick splash")
			check(absf(Workshop.bucket_stun(g) - 2.0) < 0.01 and Workshop.bucket_echo(g) == 1 and Workshop.easel_coins(g) == 2 and Workshop.easel_more(g) == 6, "... LONG SPIN, DOUBLE SPLASH and the PAINT EASEL pieces")
			var ax_ := PaintBuckets.new()
			g.level.add_child(ax_)
			ax_.setup(g, g.level)
			var ab_: Dictionary = ax_.add(keep10 + Vector3(0, 0, -40), PaintBuckets.RING)
			check(absf(ax_.reach(ab_) - (PaintBuckets.RING + 3.0)) < 0.01, "BIG SPLASH: the paint goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ax_.splash(ab_), "splash")
			var one_splash: int = int(ax_.reach(ab_) / PaintBuckets.SPEED * 60) + 3
			for i in one_splash:
				ax_.step(1.0 / 60)
			check(ab_.state == "ring", "DOUBLE SPLASH: it splashes a second time (%s)" % ab_.state)
			for i in one_splash:
				ax_.step(1.0 / 60)
			check(ab_.state == "cool", "... then it's done")
			for i in int((PaintBuckets.COOL - 2.4) * 60) + 4:
				ax_.step(1.0 / 60)
			check(ab_.state == "ready", "QUICK SPLASH: ready 2.4 s sooner (%s)" % ab_.state)
			ax_.queue_free()
			g.gear = {"bigbeam": 2, "hardbeam": 2, "beampurse": 1, "quickbeam": 2, "longlift": 2, "doublebeam": 1, "padpurse": 1, "padbank": 2}
			check(absf(Workshop.ufo_far(g) - 3.0) < 0.01 and Workshop.ufo_dmg(g) == 4 and Workshop.ufo_coins(g) == 1 and absf(Workshop.ufo_cool(g) - 2.4) < 0.01, "the UFO BEAM pieces: farther, harder, a purse, a quick beam")
			check(absf(Workshop.ufo_stun(g) - 2.0) < 0.01 and Workshop.ufo_echo(g) == 1 and Workshop.pad_coins(g) == 2 and Workshop.pad_more(g) == 6, "... LONG LIFT, DOUBLE BEAM and the UFO PAD pieces")
			var ux_ := UfoPads.new()
			g.level.add_child(ux_)
			ux_.setup(g, g.level)
			var ub_: Dictionary = ux_.add(keep10 + Vector3(0, 0, -40), UfoPads.RING)
			check(absf(ux_.reach(ub_) - (UfoPads.RING + 3.0)) < 0.01, "BIG BEAM: the beam goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ux_.beam(ub_), "beam")
			var one_beam: int = int(ux_.reach(ub_) / UfoPads.SPEED * 60) + 3
			for i in one_beam:
				ux_.step(1.0 / 60)
			check(ub_.state == "ring", "DOUBLE BEAM: it beams a second time (%s)" % ub_.state)
			for i in one_beam:
				ux_.step(1.0 / 60)
			check(ub_.state == "cool", "... then it's done")
			for i in int((UfoPads.COOL - 2.4) * 60) + 4:
				ux_.step(1.0 / 60)
			check(ub_.state == "ready", "QUICK BEAM: ready 2.4 s sooner (%s)" % ub_.state)
			ux_.queue_free()
			g.gear = {"bigbake": 2, "hotoven": 2, "pizzapurse": 1, "quickbake": 2, "longsquash": 2, "doublebake": 1, "ovenpurse": 1, "ovenbank": 2}
			check(absf(Workshop.oven_far(g) - 3.0) < 0.01 and Workshop.oven_dmg(g) == 4 and Workshop.oven_coins(g) == 1 and absf(Workshop.oven_cool(g) - 2.4) < 0.01, "the PIZZA OVEN pieces: farther, harder, a purse, a quick bake")
			check(absf(Workshop.oven_stun(g) - 2.0) < 0.01 and Workshop.oven_echo(g) == 1 and Workshop.pizza_coins(g) == 2 and Workshop.pizza_more(g) == 6, "... LONG SQUASH, DOUBLE BAKE and the PIZZA OVEN pieces")
			var zx_ := PizzaOvens.new()
			g.level.add_child(zx_)
			zx_.setup(g, g.level)
			var zb_: Dictionary = zx_.add(keep10 + Vector3(0, 0, -40), PizzaOvens.RING)
			check(absf(zx_.reach(zb_) - (PizzaOvens.RING + 3.0)) < 0.01, "BIG BAKE: the ring goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(zx_.bake(zb_), "bake")
			var one_bake: int = int(zx_.reach(zb_) / PizzaOvens.SPEED * 60) + 3
			for i in one_bake:
				zx_.step(1.0 / 60)
			check(zb_.state == "ring", "DOUBLE BAKE: it bakes a second time (%s)" % zb_.state)
			for i in one_bake:
				zx_.step(1.0 / 60)
			check(zb_.state == "cool", "... then it's done")
			for i in int((PizzaOvens.COOL - 2.4) * 60) + 4:
				zx_.step(1.0 / 60)
			check(zb_.state == "ready", "QUICK BAKE: ready 2.4 s sooner (%s)" % zb_.state)
			zx_.queue_free()
			g.gear = {"bigwrap": 2, "tightwrap": 2, "wrappurse": 1, "quickwrap": 2, "longwrap": 2, "doublewrap": 1, "jarpurse": 1, "jarbank": 2}
			check(absf(Workshop.jar_far(g) - 3.0) < 0.01 and Workshop.jar_dmg(g) == 4 and Workshop.jar_coins(g) == 1 and absf(Workshop.jar_cool(g) - 2.4) < 0.01, "the MUMMY JAR pieces: farther, harder, a purse, a quick wrap")
			check(absf(Workshop.jar_stun(g) - 2.0) < 0.01 and Workshop.jar_echo(g) == 1 and Workshop.mummy_coins(g) == 2 and Workshop.mummy_more(g) == 6, "... LONG WRAP, DOUBLE WRAP and the MUMMY JAR pieces")
			var mx_ := MummyJars.new()
			g.level.add_child(mx_)
			mx_.setup(g, g.level)
			var mb_: Dictionary = mx_.add(keep10 + Vector3(0, 0, -40), MummyJars.RING)
			check(absf(mx_.reach(mb_) - (MummyJars.RING + 3.0)) < 0.01, "BIG WRAP: the ring goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(mx_.open_jar(mb_), "wrap")
			var one_wrap: int = int(mx_.reach(mb_) / MummyJars.SPEED * 60) + 3
			for i in one_wrap:
				mx_.step(1.0 / 60)
			check(mb_.state == "ring", "DOUBLE WRAP: it wraps a second time (%s)" % mb_.state)
			for i in one_wrap:
				mx_.step(1.0 / 60)
			check(mb_.state == "cool", "... then it's done")
			for i in int((MummyJars.COOL - 2.4) * 60) + 4:
				mx_.step(1.0 / 60)
			check(mb_.state == "ready", "QUICK WRAP: ready 2.4 s sooner (%s)" % mb_.state)
			mx_.queue_free()
			g.gear = {"bigpuff": 2, "hotpuff": 2, "eggpurse": 1, "quickhatch": 2, "longtoast": 2, "doublehatch": 1, "nestpurse": 1, "nestbank": 2}
			check(absf(Workshop.egg_far(g) - 3.0) < 0.01 and Workshop.egg_dmg(g) == 4 and Workshop.egg_coins(g) == 1 and absf(Workshop.egg_cool(g) - 2.4) < 0.01, "the DRAGON EGG pieces: farther, harder, a purse, a quick hatch")
			check(absf(Workshop.egg_stun(g) - 2.0) < 0.01 and Workshop.egg_echo(g) == 1 and Workshop.nest_coins(g) == 2 and Workshop.nest_more(g) == 6, "... LONG TOAST, DOUBLE PUFF and the DRAGON EGG pieces")
			var dg_ := DragonEggs.new()
			g.level.add_child(dg_)
			dg_.setup(g, g.level)
			var dk_: Dictionary = dg_.add(keep10 + Vector3(0, 0, -40), DragonEggs.RING)
			check(absf(dg_.reach(dk_) - (DragonEggs.RING + 3.0)) < 0.01, "BIG PUFF: the puff goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(dg_.hatch(dk_), "puff")
			var one_dragon_puff: int = int(dg_.reach(dk_) / DragonEggs.SPEED * 60) + 3
			for i in one_dragon_puff:
				dg_.step(1.0 / 60)
			check(dk_.state == "ring", "DOUBLE PUFF: it puffs a second time (%s)" % dk_.state)
			for i in one_dragon_puff:
				dg_.step(1.0 / 60)
			check(dk_.state == "cool", "... then it's done")
			for i in int((DragonEggs.COOL - 2.4) * 60) + 4:
				dg_.step(1.0 / 60)
			check(dk_.state == "ready", "QUICK HATCH: ready 2.4 s sooner (%s)" % dk_.state)
			dg_.queue_free()
			g.gear = {"bigflash": 2, "superflash": 2, "heropurse": 1, "quickflash": 2, "strongnet": 2, "doubleflash": 1, "capepurse": 1, "capebank": 2}
			check(absf(Workshop.beacon_far(g) - 3.0) < 0.01 and Workshop.beacon_dmg(g) == 4 and Workshop.beacon_coins(g) == 1 and absf(Workshop.beacon_cool(g) - 2.4) < 0.01, "the HERO BEACON pieces: farther, harder, a purse, a quick flash")
			check(absf(Workshop.beacon_stun(g) - 2.0) < 0.01 and Workshop.beacon_echo(g) == 1 and Workshop.signal_coins(g) == 2 and Workshop.signal_more(g) == 6, "... STRONG NET, DOUBLE FLASH and the HERO BEACON pieces")
			var hg_ := HeroBeacons.new()
			g.level.add_child(hg_)
			hg_.setup(g, g.level)
			var hk_: Dictionary = hg_.add(keep10 + Vector3(0, 0, -40), HeroBeacons.RING)
			check(absf(hg_.reach(hk_) - (HeroBeacons.RING + 3.0)) < 0.01, "BIG FLASH: the light goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(hg_.flash(hk_), "flash")
			var one_hero_flash: int = int(hg_.reach(hk_) / HeroBeacons.SPEED * 60) + 3
			for i in one_hero_flash:
				hg_.step(1.0 / 60)
			check(hk_.state == "ring", "DOUBLE FLASH: it flashes a second time (%s)" % hk_.state)
			for i in one_hero_flash:
				hg_.step(1.0 / 60)
			check(hk_.state == "cool", "... then it's done")
			for i in int((HeroBeacons.COOL - 2.4) * 60) + 4:
				hg_.step(1.0 / 60)
			check(hk_.state == "ready", "QUICK FLASH: ready 2.4 s sooner (%s)" % hk_.state)
			hg_.queue_free()
			g.gear = {"bigzap": 2, "powerzap": 2, "boltpurse": 1, "fastcoil": 2, "longjolt": 2, "twinzap": 1, "robopurse": 1, "robobank": 2}
			check(absf(Workshop.coil_far(g) - 3.0) < 0.01 and Workshop.coil_dmg(g) == 4 and Workshop.coil_coins(g) == 1 and absf(Workshop.coil_cool(g) - 2.4) < 0.01, "the ZAP COIL pieces: farther, harder, a purse, a fast coil")
			check(absf(Workshop.coil_stun(g) - 2.0) < 0.01 and Workshop.coil_echo(g) == 1 and Workshop.lab_coins(g) == 2 and Workshop.lab_more(g) == 6, "... LONG JOLT, TWIN ZAP and the ZAP COIL pieces")
			var rz_ := ZapCoils.new()
			g.level.add_child(rz_)
			rz_.setup(g, g.level)
			var rk_: Dictionary = rz_.add(keep10 + Vector3(0, 0, -40), ZapCoils.RING)
			check(absf(rz_.reach(rk_) - (ZapCoils.RING + 3.0)) < 0.01, "BIG ZAP: the sparks go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(rz_.shock(rk_), "zap")
			var one_robo_zap: int = int(rz_.reach(rk_) / ZapCoils.SPEED * 60) + 3
			for i in one_robo_zap:
				rz_.step(1.0 / 60)
			check(rk_.state == "ring", "TWIN ZAP: it zaps a second time (%s)" % rk_.state)
			for i in one_robo_zap:
				rz_.step(1.0 / 60)
			check(rk_.state == "cool", "... then it's done")
			for i in int((ZapCoils.COOL - 2.4) * 60) + 4:
				rz_.step(1.0 / 60)
			check(rk_.state == "ready", "FAST COIL: ready 2.4 s sooner (%s)" % rk_.state)
			rz_.queue_free()
			g.gear = {"bigbeat": 2, "loudbeat": 2, "beatpurse": 1, "fastbeat": 2, "longgroove": 2, "doublebeat": 1, "skatepurse": 1, "skatebank": 2}
			check(absf(Workshop.boombox_far(g) - 3.0) < 0.01 and Workshop.boombox_dmg(g) == 4 and Workshop.boombox_coins(g) == 1 and absf(Workshop.boombox_cool(g) - 2.4) < 0.01, "the BOOMBOX pieces: farther, harder, a purse, a fast beat")
			check(absf(Workshop.boombox_stun(g) - 2.0) < 0.01 and Workshop.boombox_echo(g) == 1 and Workshop.park_coins(g) == 2 and Workshop.park_more(g) == 6, "... LONG GROOVE, DOUBLE BEAT and the BOOMBOX pieces")
			var bx_ := Boomboxes.new()
			g.level.add_child(bx_)
			bx_.setup(g, g.level)
			var bkx_: Dictionary = bx_.add(keep10 + Vector3(0, 0, -40), Boomboxes.RING)
			check(absf(bx_.reach(bkx_) - (Boomboxes.RING + 3.0)) < 0.01, "BIG BEAT: the music goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(bx_.jam(bkx_), "jam")
			var one_skate_beat: int = int(bx_.reach(bkx_) / Boomboxes.SPEED * 60) + 3
			for i in one_skate_beat:
				bx_.step(1.0 / 60)
			check(bkx_.state == "ring", "DOUBLE BEAT: it jams a second time (%s)" % bkx_.state)
			for i in one_skate_beat:
				bx_.step(1.0 / 60)
			check(bkx_.state == "cool", "... then it's done")
			for i in int((Boomboxes.COOL - 2.4) * 60) + 4:
				bx_.step(1.0 / 60)
			check(bkx_.state == "ready", "FAST BEAT: ready 2.4 s sooner (%s)" % bkx_.state)
			bx_.queue_free()
			g.gear = {"bighonk": 2, "loudhonk": 2, "honkpurse": 1, "quickhonk": 2, "longstars": 2, "doublehonk": 1, "truckpurse": 1, "truckbank": 2}
			check(absf(Workshop.horn_far(g) - 3.0) < 0.01 and Workshop.horn_dmg(g) == 4 and Workshop.horn_coins(g) == 1 and absf(Workshop.horn_cool(g) - 2.4) < 0.01, "the AIR HORN pieces: farther, harder, a purse, a quick honk")
			check(absf(Workshop.horn_stun(g) - 2.0) < 0.01 and Workshop.horn_echo(g) == 1 and Workshop.rally_coins(g) == 2 and Workshop.rally_more(g) == 6, "... LONG STARS, DOUBLE HONK and the AIR HORN pieces")
			var hx_ := AirHorns.new()
			g.level.add_child(hx_)
			hx_.setup(g, g.level)
			var hkx_: Dictionary = hx_.add(keep10 + Vector3(0, 0, -40), AirHorns.RING)
			check(absf(hx_.reach(hkx_) - (AirHorns.RING + 3.0)) < 0.01, "BIG HONK: the honk goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(hx_.honk(hkx_), "honk")
			var one_truck_honk: int = int(hx_.reach(hkx_) / AirHorns.SPEED * 60) + 3
			for i in one_truck_honk:
				hx_.step(1.0 / 60)
			check(hkx_.state == "ring", "DOUBLE HONK: it honks a second time (%s)" % hkx_.state)
			for i in one_truck_honk:
				hx_.step(1.0 / 60)
			check(hkx_.state == "cool", "... then it's done")
			for i in int((AirHorns.COOL - 2.4) * 60) + 4:
				hx_.step(1.0 / 60)
			check(hkx_.state == "ready", "QUICK HONK: ready 2.4 s sooner (%s)" % hkx_.state)
			hx_.queue_free()
			g.gear = {"bigblorp": 2, "gloopyblorp": 2, "blorppurse": 1, "quickblorp": 2, "longgoo": 2, "doubleblorp": 1, "gooeypurse": 1, "gooeybank": 2}
			check(absf(Workshop.goo_far(g) - 3.0) < 0.01 and Workshop.goo_dmg(g) == 4 and Workshop.goo_coins(g) == 1 and absf(Workshop.goo_cool(g) - 2.4) < 0.01, "the GOO CANNON pieces: farther, harder, a purse, a quick blorp")
			check(absf(Workshop.goo_stun(g) - 2.0) < 0.01 and Workshop.goo_echo(g) == 1 and Workshop.gulch_coins(g) == 2 and Workshop.gulch_more(g) == 6, "... LONG GOO, DOUBLE BLORP and the GOO CANNON pieces")
			var gox_ := GooCannons.new()
			g.level.add_child(gox_)
			gox_.setup(g, g.level)
			var gokx_: Dictionary = gox_.add(keep10 + Vector3(0, 0, -40), GooCannons.RING)
			check(absf(gox_.reach(gokx_) - (GooCannons.RING + 3.0)) < 0.01, "BIG BLORP: the slime goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(gox_.blorp(gokx_), "blorp")
			var one_goo_blorp: int = int(gox_.reach(gokx_) / GooCannons.SPEED * 60) + 3
			for i in one_goo_blorp:
				gox_.step(1.0 / 60)
			check(gokx_.state == "ring", "DOUBLE BLORP: it blorps a second time (%s)" % gokx_.state)
			for i in one_goo_blorp:
				gox_.step(1.0 / 60)
			check(gokx_.state == "cool", "... then it's done")
			for i in int((GooCannons.COOL - 2.4) * 60) + 4:
				gox_.step(1.0 / 60)
			check(gokx_.state == "ready", "QUICK BLORP: ready 2.4 s sooner (%s)" % gokx_.state)
			gox_.queue_free()
			g.gear = {"megaflash": 2, "brightflash": 2, "flashpurse": 1, "speedyflash": 2, "longdazzle": 2, "encoreflash": 1, "moviepurse": 1, "moviebank": 2}
			check(absf(Workshop.flash_far(g) - 3.0) < 0.01 and Workshop.flash_dmg(g) == 4 and Workshop.flash_coins(g) == 1 and absf(Workshop.flash_cool(g) - 2.4) < 0.01, "the FLASH CAMERA pieces: farther, harder, a purse, a speedy flash")
			check(absf(Workshop.flash_stun(g) - 2.0) < 0.01 and Workshop.flash_echo(g) == 1 and Workshop.studio_coins(g) == 2 and Workshop.studio_more(g) == 6, "... LONG DAZZLE, ENCORE FLASH and the FLASH CAMERA pieces")
			var fcx_ := FlashCams.new()
			g.level.add_child(fcx_)
			fcx_.setup(g, g.level)
			var fckx_: Dictionary = fcx_.add(keep10 + Vector3(0, 0, -40), FlashCams.RING)
			check(absf(fcx_.reach(fckx_) - (FlashCams.RING + 3.0)) < 0.01, "MEGA FLASH: the flash goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fcx_.cheese(fckx_), "cheese")
			var one_movie_flash: int = int(fcx_.reach(fckx_) / FlashCams.SPEED * 60) + 3
			for i in one_movie_flash:
				fcx_.step(1.0 / 60)
			check(fckx_.state == "ring", "ENCORE FLASH: it cheeses a second time (%s)" % fckx_.state)
			for i in one_movie_flash:
				fcx_.step(1.0 / 60)
			check(fckx_.state == "cool", "... then it's done")
			for i in int((FlashCams.COOL - 2.4) * 60) + 4:
				fcx_.step(1.0 / 60)
			check(fckx_.state == "ready", "SPEEDY FLASH: ready 2.4 s sooner (%s)" % fckx_.state)
			fcx_.queue_free()
			g.gear = {"bighose": 2, "powerhose": 2, "hosepurse": 1, "quickhose": 2, "longsoak": 2, "doublehose": 1, "firepurse": 1, "firebank": 2}
			check(absf(Workshop.hose_far(g) - 3.0) < 0.01 and Workshop.hose_dmg(g) == 4 and Workshop.hose_coins(g) == 1 and absf(Workshop.hose_cool(g) - 2.4) < 0.01, "the FIRE HOSE pieces: farther, harder, a purse, a quick hose")
			check(absf(Workshop.hose_stun(g) - 2.0) < 0.01 and Workshop.hose_echo(g) == 1 and Workshop.station_coins(g) == 2 and Workshop.station_more(g) == 6, "... LONG SOAK, DOUBLE HOSE and the FIRE HOSE pieces")
			var fhx_ := FireHoses.new()
			g.level.add_child(fhx_)
			fhx_.setup(g, g.level)
			var fhkx_: Dictionary = fhx_.add(keep10 + Vector3(0, 0, -40), FireHoses.RING)
			check(absf(fhx_.reach(fhkx_) - (FireHoses.RING + 3.0)) < 0.01, "BIG HOSE: the water goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fhx_.sploosh(fhkx_), "sploosh")
			var one_fire_sploosh: int = int(fhx_.reach(fhkx_) / FireHoses.SPEED * 60) + 3
			for i in one_fire_sploosh:
				fhx_.step(1.0 / 60)
			check(fhkx_.state == "ring", "DOUBLE HOSE: it splooshes a second time (%s)" % fhkx_.state)
			for i in one_fire_sploosh:
				fhx_.step(1.0 / 60)
			check(fhkx_.state == "cool", "... then it's done")
			for i in int((FireHoses.COOL - 2.4) * 60) + 4:
				fhx_.step(1.0 / 60)
			check(fhkx_.state == "ready", "QUICK HOSE: ready 2.4 s sooner (%s)" % fhkx_.state)
			fhx_.queue_free()
			g.gear = {"bigjack": 2, "hardjack": 2, "jackpurse": 1, "quickjack": 2, "longshake": 2, "doublejack": 1, "sitepurse": 1, "sitebank": 2}
			check(absf(Workshop.jack_far(g) - 3.0) < 0.01 and Workshop.jack_dmg(g) == 4 and Workshop.jack_coins(g) == 1 and absf(Workshop.jack_cool(g) - 2.4) < 0.01, "the JACKHAMMER pieces: farther, harder, a purse, a quick jack")
			check(absf(Workshop.jack_stun(g) - 2.0) < 0.01 and Workshop.jack_echo(g) == 1 and Workshop.site_coins(g) == 2 and Workshop.site_more(g) == 6, "... LONG SHAKE, DOUBLE JACK and the JACKHAMMER pieces")
			var jhx_ := Jackhammers.new()
			g.level.add_child(jhx_)
			jhx_.setup(g, g.level)
			var jhkx_: Dictionary = jhx_.add(keep10 + Vector3(0, 0, -40), Jackhammers.RING)
			check(absf(jhx_.reach(jhkx_) - (Jackhammers.RING + 3.0)) < 0.01, "BIG JACK: the rumble goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(jhx_.rattle(jhkx_), "rattle")
			var one_site_rattle: int = int(jhx_.reach(jhkx_) / Jackhammers.SPEED * 60) + 3
			for i in one_site_rattle:
				jhx_.step(1.0 / 60)
			check(jhkx_.state == "ring", "DOUBLE JACK: it rattles a second time (%s)" % jhkx_.state)
			for i in one_site_rattle:
				jhx_.step(1.0 / 60)
			check(jhkx_.state == "cool", "... then it's done")
			for i in int((Jackhammers.COOL - 2.4) * 60) + 4:
				jhx_.step(1.0 / 60)
			check(jhkx_.state == "ready", "QUICK JACK: ready 2.4 s sooner (%s)" % jhkx_.state)
			jhx_.queue_free()
			g.gear = {"bigacorn": 2, "hardacorn": 2, "acornpurse": 1, "quickacorn": 2, "longconk": 2, "doubleacorn": 1, "treepurse": 1, "treebank": 2}
			check(absf(Workshop.nut_far(g) - 3.0) < 0.01 and Workshop.nut_dmg(g) == 4 and Workshop.nut_coins(g) == 1 and absf(Workshop.nut_cool(g) - 2.4) < 0.01, "the ACORN POPPER pieces: farther, harder, a purse, a quick acorn")
			check(absf(Workshop.nut_stun(g) - 2.0) < 0.01 and Workshop.nut_echo(g) == 1 and Workshop.tree_coins(g) == 2 and Workshop.tree_more(g) == 6, "... LONG CONK, DOUBLE POP and the ACORN POPPER pieces")
			var apx_ := AcornPoppers.new()
			g.level.add_child(apx_)
			apx_.setup(g, g.level)
			var apkx_: Dictionary = apx_.add(keep10 + Vector3(0, 0, -40), AcornPoppers.RING)
			check(absf(apx_.reach(apkx_) - (AcornPoppers.RING + 3.0)) < 0.01, "BIG ACORN: the acorns go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(apx_.plonk(apkx_), "plonk")
			var one_tree_pop: int = int(apx_.reach(apkx_) / AcornPoppers.SPEED * 60) + 3
			for i in one_tree_pop:
				apx_.step(1.0 / 60)
			check(apkx_.state == "ring", "DOUBLE POP: it plonks a second time (%s)" % apkx_.state)
			for i in one_tree_pop:
				apx_.step(1.0 / 60)
			check(apkx_.state == "cool", "... then it's done")
			for i in int((AcornPoppers.COOL - 2.4) * 60) + 4:
				apx_.step(1.0 / 60)
			check(apkx_.state == "ready", "QUICK ACORN: ready 2.4 s sooner (%s)" % apkx_.state)
			apx_.queue_free()
			g.gear = {"bigsack": 2, "strongpuff": 2, "puffpurse": 1, "quickpuff": 2, "longflour": 2, "doublepuff": 1, "bakepurse": 1, "bakebank": 2}
			check(absf(Workshop.flour_far(g) - 3.0) < 0.01 and Workshop.flour_dmg(g) == 4 and Workshop.flour_coins(g) == 1 and absf(Workshop.flour_cool(g) - 2.4) < 0.01, "the FLOUR PUFFER pieces: farther, harder, a purse, a quick puff")
			check(absf(Workshop.flour_stun(g) - 2.0) < 0.01 and Workshop.flour_echo(g) == 1 and Workshop.bake_coins(g) == 2 and Workshop.bake_more(g) == 6, "... LONG FLOUR, DOUBLE PUFF and the FLOUR PUFFER pieces")
			var fpx_ := FlourPuffers.new()
			g.level.add_child(fpx_)
			fpx_.setup(g, g.level)
			var fpkx_: Dictionary = fpx_.add(keep10 + Vector3(0, 0, -40), FlourPuffers.RING)
			check(absf(fpx_.reach(fpkx_) - (FlourPuffers.RING + 3.0)) < 0.01, "BIG SACK: the flour goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fpx_.poof(fpkx_), "poof")
			var one_bake_poof: int = int(fpx_.reach(fpkx_) / FlourPuffers.SPEED * 60) + 3
			for i in one_bake_poof:
				fpx_.step(1.0 / 60)
			check(fpkx_.state == "ring", "DOUBLE PUFF: it puffs a second time (%s)" % fpkx_.state)
			for i in one_bake_poof:
				fpx_.step(1.0 / 60)
			check(fpkx_.state == "cool", "... then it's done")
			for i in int((FlourPuffers.COOL - 2.4) * 60) + 4:
				fpx_.step(1.0 / 60)
			check(fpkx_.state == "ready", "QUICK PUFF: ready 2.4 s sooner (%s)" % fpkx_.state)
			fpx_.queue_free()
			g.gear = {"bighorn": 2, "brighthorn": 2, "hornpurse": 1, "quickhorn": 2, "longglitter": 2, "doublehorn": 1, "unipurse": 1, "unibank": 2}
			check(absf(Workshop.glim_far(g) - 3.0) < 0.01 and Workshop.glim_dmg(g) == 4 and Workshop.glim_coins(g) == 1 and absf(Workshop.glim_cool(g) - 2.4) < 0.01, "the MAGIC HORN pieces: farther, harder, a purse, a quick horn")
			check(absf(Workshop.glim_stun(g) - 2.0) < 0.01 and Workshop.glim_echo(g) == 1 and Workshop.uni_coins(g) == 2 and Workshop.uni_more(g) == 6, "... LONG GLITTER, DOUBLE HORN and the MAGIC HORN pieces")
			var mhx_ := MagicHorns.new()
			g.level.add_child(mhx_)
			mhx_.setup(g, g.level)
			var mhkx_: Dictionary = mhx_.add(keep10 + Vector3(0, 0, -40), MagicHorns.RING)
			check(absf(mhx_.reach(mhkx_) - (MagicHorns.RING + 3.0)) < 0.01, "BIG HORN: the sparkles go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(mhx_.shimmer(mhkx_), "shimmer")
			var one_uni_shimmer: int = int(mhx_.reach(mhkx_) / MagicHorns.SPEED * 60) + 3
			for i in one_uni_shimmer:
				mhx_.step(1.0 / 60)
			check(mhkx_.state == "ring", "DOUBLE HORN: it shimmers a second time (%s)" % mhkx_.state)
			for i in one_uni_shimmer:
				mhx_.step(1.0 / 60)
			check(mhkx_.state == "cool", "... then it's done")
			for i in int((MagicHorns.COOL - 2.4) * 60) + 4:
				mhx_.step(1.0 / 60)
			check(mhkx_.state == "ready", "QUICK HORN: ready 2.4 s sooner (%s)" % mhkx_.state)
			mhx_.queue_free()
			g.gear = {"bigbone": 2, "loudsqueak": 2, "squeakpurse": 1, "quicksqueak": 2, "longlick": 2, "doublesqueak": 1, "dogpurse": 1, "dogbank": 2}
			check(absf(Workshop.pup_far(g) - 3.0) < 0.01 and Workshop.pup_dmg(g) == 4 and Workshop.pup_coins(g) == 1 and absf(Workshop.pup_cool(g) - 2.4) < 0.01, "the SQUEAKY BONE pieces: farther, harder, a purse, a quick squeak")
			check(absf(Workshop.pup_stun(g) - 2.0) < 0.01 and Workshop.pup_echo(g) == 1 and Workshop.dog_coins(g) == 2 and Workshop.dog_more(g) == 6, "... LONG LICK, DOUBLE SQUEAK and the SQUEAKY BONE pieces")
			var sqx_ := SqueakyBones.new()
			g.level.add_child(sqx_)
			sqx_.setup(g, g.level)
			var sqkx_: Dictionary = sqx_.add(keep10 + Vector3(0, 0, -40), SqueakyBones.RING)
			check(absf(sqx_.reach(sqkx_) - (SqueakyBones.RING + 3.0)) < 0.01, "BIG BONE: the squeak goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sqx_.squeak(sqkx_), "squeak")
			var one_dog_squeak: int = int(sqx_.reach(sqkx_) / SqueakyBones.SPEED * 60) + 3
			for i in one_dog_squeak:
				sqx_.step(1.0 / 60)
			check(sqkx_.state == "ring", "DOUBLE SQUEAK: it squeaks a second time (%s)" % sqkx_.state)
			for i in one_dog_squeak:
				sqx_.step(1.0 / 60)
			check(sqkx_.state == "cool", "... then it's done")
			for i in int((SqueakyBones.COOL - 2.4) * 60) + 4:
				sqx_.step(1.0 / 60)
			check(sqkx_.state == "ready", "QUICK SQUEAK: ready 2.4 s sooner (%s)" % sqkx_.state)
			sqx_.queue_free()
			g.gear = {"bigsiren": 2, "loudsiren": 2, "sirenpurse": 1, "quicksiren": 2, "longhalt": 2, "doublesiren": 1, "policepurse": 1, "policebank": 2}
			check(absf(Workshop.cop_far(g) - 3.0) < 0.01 and Workshop.cop_dmg(g) == 4 and Workshop.cop_coins(g) == 1 and absf(Workshop.cop_cool(g) - 2.4) < 0.01, "the POLICE SIREN pieces: farther, harder, a purse, a quick siren")
			check(absf(Workshop.cop_stun(g) - 2.0) < 0.01 and Workshop.cop_echo(g) == 1 and Workshop.police_coins(g) == 2 and Workshop.police_more(g) == 6, "... LONG HALT, DOUBLE SIREN and the POLICE SIREN pieces")
			var psx_ := PoliceSirens.new()
			g.level.add_child(psx_)
			psx_.setup(g, g.level)
			var pskx_: Dictionary = psx_.add(keep10 + Vector3(0, 0, -40), PoliceSirens.RING)
			check(absf(psx_.reach(pskx_) - (PoliceSirens.RING + 3.0)) < 0.01, "BIG SIREN: the light goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(psx_.wail(pskx_), "wail")
			var one_cop_wail: int = int(psx_.reach(pskx_) / PoliceSirens.SPEED * 60) + 3
			for i in one_cop_wail:
				psx_.step(1.0 / 60)
			check(pskx_.state == "ring", "DOUBLE SIREN: it wails a second time (%s)" % pskx_.state)
			for i in one_cop_wail:
				psx_.step(1.0 / 60)
			check(pskx_.state == "cool", "... then it's done")
			for i in int((PoliceSirens.COOL - 2.4) * 60) + 4:
				psx_.step(1.0 / 60)
			check(pskx_.state == "ready", "QUICK SIREN: ready 2.4 s sooner (%s)" % pskx_.state)
			psx_.queue_free()
			g.gear = {"bigflag": 2, "fastflag": 2, "flagpurse": 1, "quickflag": 2, "longskid": 2, "doubleflag": 1, "trackpurse": 1, "trackbank": 2}
			check(absf(Workshop.zoom_far(g) - 3.0) < 0.01 and Workshop.zoom_dmg(g) == 4 and Workshop.zoom_coins(g) == 1 and absf(Workshop.zoom_cool(g) - 2.4) < 0.01, "the CHECKERED FLAG pieces: farther, harder, a purse, a quick flag")
			check(absf(Workshop.zoom_stun(g) - 2.0) < 0.01 and Workshop.zoom_echo(g) == 1 and Workshop.track_coins(g) == 2 and Workshop.track_more(g) == 6, "... LONG SKID, DOUBLE FLAG and the CHECKERED FLAG pieces")
			var ksx_ := RaceFlags.new()
			g.level.add_child(ksx_)
			ksx_.setup(g, g.level)
			var kskx_: Dictionary = ksx_.add(keep10 + Vector3(0, 0, -40), RaceFlags.RING)
			check(absf(ksx_.reach(kskx_) - (RaceFlags.RING + 3.0)) < 0.01, "BIG FLAG: the wind goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ksx_.vroom(kskx_), "vroom")
			var one_flag_wave: int = int(ksx_.reach(kskx_) / RaceFlags.SPEED * 60) + 3
			for i in one_flag_wave:
				ksx_.step(1.0 / 60)
			check(kskx_.state == "ring", "DOUBLE FLAG: it vrooms a second time (%s)" % kskx_.state)
			for i in one_flag_wave:
				ksx_.step(1.0 / 60)
			check(kskx_.state == "cool", "... then it's done")
			for i in int((RaceFlags.COOL - 2.4) * 60) + 4:
				ksx_.step(1.0 / 60)
			check(kskx_.state == "ready", "QUICK FLAG: ready 2.4 s sooner (%s)" % kskx_.state)
			ksx_.queue_free()
			g.gear = {"biglantern": 2, "brightlantern": 2, "lanternpurse": 1, "quicklantern": 2, "longshine": 2, "doublelantern": 1, "tentpurse": 1, "tentbank": 2}
			check(absf(Workshop.camp_far(g) - 3.0) < 0.01 and Workshop.camp_dmg(g) == 4 and Workshop.camp_coins(g) == 1 and absf(Workshop.camp_cool(g) - 2.4) < 0.01, "the CAMP LANTERN pieces: farther, harder, a purse, a quick lantern")
			check(absf(Workshop.camp_stun(g) - 2.0) < 0.01 and Workshop.camp_echo(g) == 1 and Workshop.tent_coins(g) == 2 and Workshop.tent_more(g) == 6, "... LONG SHINE, DOUBLE LANTERN and the CAMP LANTERN pieces")
			var clx_ := CampLanterns.new()
			g.level.add_child(clx_)
			clx_.setup(g, g.level)
			var clkx_: Dictionary = clx_.add(keep10 + Vector3(0, 0, -40), CampLanterns.RING)
			check(absf(clx_.reach(clkx_) - (CampLanterns.RING + 3.0)) < 0.01, "BIG LANTERN: the light goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(clx_.shine(clkx_), "shine")
			var one_camp_shine: int = int(clx_.reach(clkx_) / CampLanterns.SPEED * 60) + 3
			for i in one_camp_shine:
				clx_.step(1.0 / 60)
			check(clkx_.state == "ring", "DOUBLE LANTERN: it shines a second time (%s)" % clkx_.state)
			for i in one_camp_shine:
				clx_.step(1.0 / 60)
			check(clkx_.state == "cool", "... then it's done")
			for i in int((CampLanterns.COOL - 2.4) * 60) + 4:
				clx_.step(1.0 / 60)
			check(clkx_.state == "ready", "QUICK LANTERN: ready 2.4 s sooner (%s)" % clkx_.state)
			clx_.queue_free()
			g.gear = {"bigbell": 2, "loudbell": 2, "bellpurse": 1, "quickbell": 2, "longjingle": 2, "doublebell": 1, "elfpurse": 1, "elfbank": 2}
			check(absf(Workshop.bell_far(g) - 3.0) < 0.01 and Workshop.bell_dmg(g) == 4 and Workshop.bell_coins(g) == 1 and absf(Workshop.bell_cool(g) - 2.4) < 0.01, "the JINGLE BELL pieces: farther, harder, a purse, a quick bell")
			check(absf(Workshop.bell_stun(g) - 2.0) < 0.01 and Workshop.bell_echo(g) == 1 and Workshop.elf_coins(g) == 2 and Workshop.elf_more(g) == 6, "... LONG JINGLE, DOUBLE BELL and the JINGLE BELL pieces")
			var jbx_ := JingleBells.new()
			g.level.add_child(jbx_)
			jbx_.setup(g, g.level)
			var jbkx_: Dictionary = jbx_.add(keep10 + Vector3(0, 0, -40), JingleBells.RING)
			check(absf(jbx_.reach(jbkx_) - (JingleBells.RING + 3.0)) < 0.01, "BIG BELL: the ring goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(jbx_.jingle(jbkx_), "jingle")
			var one_bell_ring: int = int(jbx_.reach(jbkx_) / JingleBells.SPEED * 60) + 3
			for i in one_bell_ring:
				jbx_.step(1.0 / 60)
			check(jbkx_.state == "ring", "DOUBLE BELL: it jingles a second time (%s)" % jbkx_.state)
			for i in one_bell_ring:
				jbx_.step(1.0 / 60)
			check(jbkx_.state == "cool", "... then it's done")
			for i in int((JingleBells.COOL - 2.4) * 60) + 4:
				jbx_.step(1.0 / 60)
			check(jbkx_.state == "ready", "QUICK BELL: ready 2.4 s sooner (%s)" % jbkx_.state)
			jbx_.queue_free()
			g.gear = {"bigbook": 2, "scarybook": 2, "bookpurse": 1, "quickbook": 2, "longstory": 2, "doublebook": 1, "shelfpurse": 1, "shelfbank": 2}
			check(absf(Workshop.book_far(g) - 3.0) < 0.01 and Workshop.book_dmg(g) == 4 and Workshop.book_coins(g) == 1 and absf(Workshop.book_cool(g) - 2.4) < 0.01, "the POP-UP BOOK pieces: farther, harder, a purse, a quick book")
			check(absf(Workshop.book_stun(g) - 2.0) < 0.01 and Workshop.book_echo(g) == 1 and Workshop.shelf_coins(g) == 2 and Workshop.shelf_more(g) == 6, "... LONG STORY, DOUBLE BOOK and the POP-UP BOOK pieces")
			var sbx_ := StoryBooks.new()
			g.level.add_child(sbx_)
			sbx_.setup(g, g.level)
			var sbkx_: Dictionary = sbx_.add(keep10 + Vector3(0, 0, -40), StoryBooks.RING)
			check(absf(sbx_.reach(sbkx_) - (StoryBooks.RING + 3.0)) < 0.01, "BIG BOOK: the pages go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sbx_.popup(sbkx_), "pop up")
			var one_book_pop: int = int(sbx_.reach(sbkx_) / StoryBooks.SPEED * 60) + 3
			for i in one_book_pop:
				sbx_.step(1.0 / 60)
			check(sbkx_.state == "ring", "DOUBLE BOOK: it popups a second time (%s)" % sbkx_.state)
			for i in one_book_pop:
				sbx_.step(1.0 / 60)
			check(sbkx_.state == "cool", "... then it's done")
			for i in int((StoryBooks.COOL - 2.4) * 60) + 4:
				sbx_.step(1.0 / 60)
			check(sbkx_.state == "ready", "QUICK BOOK: ready 2.4 s sooner (%s)" % sbkx_.state)
			sbx_.queue_free()
			g.gear = {"bighat": 2, "tallhat": 2, "hatpurse": 1, "swifthat": 2, "longpoof": 2, "twinhat": 1, "showpurse": 1, "showbank": 2}
			check(absf(Workshop.hat_far(g) - 3.0) < 0.01 and Workshop.hat_dmg(g) == 4 and Workshop.hat_coins(g) == 1 and absf(Workshop.hat_cool(g) - 2.4) < 0.01, "the MAGIC HAT pieces: farther, harder, a purse, a swift hat")
			check(absf(Workshop.hat_stun(g) - 2.0) < 0.01 and Workshop.hat_echo(g) == 1 and Workshop.show_coins(g) == 2 and Workshop.show_more(g) == 6, "... LONG POOF, TWIN HAT and the MAGIC HAT pieces")
			var mgx_ := MagicHats.new()
			g.level.add_child(mgx_)
			mgx_.setup(g, g.level)
			var mgkx_: Dictionary = mgx_.add(keep10 + Vector3(0, 0, -40), MagicHats.RING)
			check(absf(mgx_.reach(mgkx_) - (MagicHats.RING + 3.0)) < 0.01, "BIG HAT: the sparkles go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(mgx_.tada(mgkx_), "ta-da")
			var one_hat_trick: int = int(mgx_.reach(mgkx_) / MagicHats.SPEED * 60) + 3
			for i in one_hat_trick:
				mgx_.step(1.0 / 60)
			check(mgkx_.state == "ring", "TWIN HAT: it tadas a second time (%s)" % mgkx_.state)
			for i in one_hat_trick:
				mgx_.step(1.0 / 60)
			check(mgkx_.state == "cool", "... then it's done")
			for i in int((MagicHats.COOL - 2.4) * 60) + 4:
				mgx_.step(1.0 / 60)
			check(mgkx_.state == "ready", "SWIFT HAT: ready 2.4 s sooner (%s)" % mgkx_.state)
			mgx_.queue_free()
			g.gear = {"bigcup": 2, "fastcup": 2, "cuppurse": 1, "quickcup": 2, "longwhirl": 2, "doublecup": 1, "fairpurse": 1, "fairbank": 2}
			check(absf(Workshop.cup_far(g) - 3.0) < 0.01 and Workshop.cup_dmg(g) == 4 and Workshop.cup_coins(g) == 1 and absf(Workshop.cup_cool(g) - 2.4) < 0.01, "the SPINNING TEACUP pieces: farther, harder, a purse, a quick cup")
			check(absf(Workshop.cup_stun(g) - 2.0) < 0.01 and Workshop.cup_echo(g) == 1 and Workshop.fair_coins(g) == 2 and Workshop.fair_more(g) == 6, "... LONG WHIRL, DOUBLE CUP and the SPINNING TEACUP pieces")
			var tcx_ := TeaCups.new()
			g.level.add_child(tcx_)
			tcx_.setup(g, g.level)
			var tckx_: Dictionary = tcx_.add(keep10 + Vector3(0, 0, -40), TeaCups.RING)
			check(absf(tcx_.reach(tckx_) - (TeaCups.RING + 3.0)) < 0.01, "BIG CUP: the wind goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(tcx_.whirl(tckx_), "whirl")
			var one_cup_spin: int = int(tcx_.reach(tckx_) / TeaCups.SPEED * 60) + 3
			for i in one_cup_spin:
				tcx_.step(1.0 / 60)
			check(tckx_.state == "ring", "DOUBLE CUP: it whirls a second time (%s)" % tckx_.state)
			for i in one_cup_spin:
				tcx_.step(1.0 / 60)
			check(tckx_.state == "cool", "... then it's done")
			for i in int((TeaCups.COOL - 2.4) * 60) + 4:
				tcx_.step(1.0 / 60)
			check(tckx_.state == "ready", "QUICK CUP: ready 2.4 s sooner (%s)" % tckx_.state)
			tcx_.queue_free()
			g.gear = {"bigsonar": 2, "loudsonar": 2, "sonarpurse": 1, "quicksonar": 2, "longping": 2, "doublesonar": 1, "baypurse": 1, "baybank": 2}
			check(absf(Workshop.sonar_far(g) - 3.0) < 0.01 and Workshop.sonar_dmg(g) == 4 and Workshop.sonar_coins(g) == 1 and absf(Workshop.sonar_cool(g) - 2.4) < 0.01, "the SONAR BUOY pieces: farther, harder, a purse, a quick sonar")
			check(absf(Workshop.sonar_stun(g) - 2.0) < 0.01 and Workshop.sonar_echo(g) == 1 and Workshop.bay_coins(g) == 2 and Workshop.bay_more(g) == 6, "... LONG PING, DOUBLE SONAR and the SONAR BUOY pieces")
			var snx_ := SonarBuoys.new()
			g.level.add_child(snx_)
			snx_.setup(g, g.level)
			var snkx_: Dictionary = snx_.add(keep10 + Vector3(0, 0, -40), SonarBuoys.RING)
			check(absf(snx_.reach(snkx_) - (SonarBuoys.RING + 3.0)) < 0.01, "BIG SONAR: the ping goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(snx_.ping(snkx_), "ping")
			var one_sonar_ping: int = int(snx_.reach(snkx_) / SonarBuoys.SPEED * 60) + 3
			for i in one_sonar_ping:
				snx_.step(1.0 / 60)
			check(snkx_.state == "ring", "DOUBLE SONAR: it pings a second time (%s)" % snkx_.state)
			for i in one_sonar_ping:
				snx_.step(1.0 / 60)
			check(snkx_.state == "cool", "... then it's done")
			for i in int((SonarBuoys.COOL - 2.4) * 60) + 4:
				snx_.step(1.0 / 60)
			check(snkx_.state == "ready", "QUICK SONAR: ready 2.4 s sooner (%s)" % snkx_.state)
			snx_.queue_free()
			g.gear = {"bigtele": 2, "strongtele": 2, "telepurse": 1, "quicktele": 2, "longbeam": 2, "doubletele": 1, "deckpurse": 1, "deckbank": 2}
			check(absf(Workshop.tele_far(g) - 3.0) < 0.01 and Workshop.tele_dmg(g) == 4 and Workshop.tele_coins(g) == 1 and absf(Workshop.tele_cool(g) - 2.4) < 0.01, "the TELEPORTER PAD pieces: farther, harder, a purse, a quick tele")
			check(absf(Workshop.tele_stun(g) - 2.0) < 0.01 and Workshop.tele_echo(g) == 1 and Workshop.deck_coins(g) == 2 and Workshop.deck_more(g) == 6, "... LONG BEAM, DOUBLE TELE and the TELEPORTER PAD pieces")
			var tlx_ := TelePads.new()
			g.level.add_child(tlx_)
			tlx_.setup(g, g.level)
			var tlkx_: Dictionary = tlx_.add(keep10 + Vector3(0, 0, -40), TelePads.RING)
			check(absf(tlx_.reach(tlkx_) - (TelePads.RING + 3.0)) < 0.01, "BIG TELE: the beam goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(tlx_.warp(tlkx_), "warp")
			var one_tele_warp: int = int(tlx_.reach(tlkx_) / TelePads.SPEED * 60) + 3
			for i in one_tele_warp:
				tlx_.step(1.0 / 60)
			check(tlkx_.state == "ring", "DOUBLE TELE: it warps a second time (%s)" % tlkx_.state)
			for i in one_tele_warp:
				tlx_.step(1.0 / 60)
			check(tlkx_.state == "cool", "... then it's done")
			for i in int((TelePads.COOL - 2.4) * 60) + 4:
				tlx_.step(1.0 / 60)
			check(tlkx_.state == "ready", "QUICK TELE: ready 2.4 s sooner (%s)" % tlkx_.state)
			tlx_.queue_free()
			g.gear = {"bigbtn": 2, "strongbtn": 2, "btnpurse": 1, "quickbtn": 2, "longpixel": 2, "doublebtn": 1, "pixelpurse": 1, "pixelbank": 2}
			check(absf(Workshop.btn_far(g) - 3.0) < 0.01 and Workshop.btn_dmg(g) == 4 and Workshop.btn_coins(g) == 1 and absf(Workshop.btn_cool(g) - 2.4) < 0.01, "the GAME BUTTON pieces: farther, harder, a purse, a quick button")
			check(absf(Workshop.btn_stun(g) - 2.0) < 0.01 and Workshop.btn_echo(g) == 1 and Workshop.pixel_coins(g) == 2 and Workshop.pixel_more(g) == 6, "... LONG PIXEL, DOUBLE BLIP and the GAME BUTTON pieces")
			var gbx_ := GameButtons.new()
			g.level.add_child(gbx_)
			gbx_.setup(g, g.level)
			var gbkx_: Dictionary = gbx_.add(keep10 + Vector3(0, 0, -40), GameButtons.RING)
			check(absf(gbx_.reach(gbkx_) - (GameButtons.RING + 3.0)) < 0.01, "BIG BUTTON: the pixel wave goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(gbx_.blip(gbkx_), "blip")
			var one_btn_blip: int = int(gbx_.reach(gbkx_) / GameButtons.SPEED * 60) + 3
			for i in one_btn_blip:
				gbx_.step(1.0 / 60)
			check(gbkx_.state == "ring", "DOUBLE BLIP: it blips a second time (%s)" % gbkx_.state)
			for i in one_btn_blip:
				gbx_.step(1.0 / 60)
			check(gbkx_.state == "cool", "... then it's done")
			for i in int((GameButtons.COOL - 2.4) * 60) + 4:
				gbx_.step(1.0 / 60)
			check(gbkx_.state == "ready", "QUICK BUTTON: ready 2.4 s sooner (%s)" % gbkx_.state)
			gbx_.queue_free()
			g.gear = {"bigchoc": 2, "strongchoc": 2, "chocpurse": 1, "quickchoc": 2, "longfudge": 2, "doublechoc": 1, "chocopurse": 1, "chocobank": 2}
			check(absf(Workshop.choc_far(g) - 3.0) < 0.01 and Workshop.choc_dmg(g) == 4 and Workshop.choc_coins(g) == 1 and absf(Workshop.choc_cool(g) - 2.4) < 0.01, "the CHOCOLATE FOUNTAIN pieces: farther, harder, a purse, a quick choc")
			check(absf(Workshop.choc_stun(g) - 2.0) < 0.01 and Workshop.choc_echo(g) == 1 and Workshop.choco_coins(g) == 2 and Workshop.choco_more(g) == 6, "... LONG FUDGE, DOUBLE CHOC and the CHOCOLATE FOUNTAIN pieces")
			var chx_ := ChocoFountains.new()
			g.level.add_child(chx_)
			chx_.setup(g, g.level)
			var chkx_: Dictionary = chx_.add(keep10 + Vector3(0, 0, -40), ChocoFountains.RING)
			check(absf(chx_.reach(chkx_) - (ChocoFountains.RING + 3.0)) < 0.01, "BIG CHOC: the chocolate wave goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(chx_.splosh(chkx_), "splosh")
			var one_choc_splosh: int = int(chx_.reach(chkx_) / ChocoFountains.SPEED * 60) + 3
			for i in one_choc_splosh:
				chx_.step(1.0 / 60)
			check(chkx_.state == "ring", "DOUBLE CHOC: it sploshes a second time (%s)" % chkx_.state)
			for i in one_choc_splosh:
				chx_.step(1.0 / 60)
			check(chkx_.state == "cool", "... then it's done")
			for i in int((ChocoFountains.COOL - 2.4) * 60) + 4:
				chx_.step(1.0 / 60)
			check(chkx_.state == "ready", "QUICK CHOC: ready 2.4 s sooner (%s)" % chkx_.state)
			chx_.queue_free()
			g.gear = {"bigprism": 2, "strongprism": 2, "prismpurse": 1, "quickprism": 2, "longrainbow": 2, "doubleprism": 1, "huepurse": 1, "huebank": 2}
			check(absf(Workshop.prism_far(g) - 3.0) < 0.01 and Workshop.prism_dmg(g) == 4 and Workshop.prism_coins(g) == 1 and absf(Workshop.prism_cool(g) - 2.4) < 0.01, "the RAINBOW PRISM pieces: farther, harder, a purse, a quick prism")
			check(absf(Workshop.prism_stun(g) - 2.0) < 0.01 and Workshop.prism_echo(g) == 1 and Workshop.hue_coins(g) == 2 and Workshop.hue_more(g) == 6, "... LONG RAINBOW, DOUBLE PRISM and the RAINBOW PRISM pieces")
			var prx_ := Prisms.new()
			g.level.add_child(prx_)
			prx_.setup(g, g.level)
			var prkx_: Dictionary = prx_.add(keep10 + Vector3(0, 0, -40), Prisms.RING)
			check(absf(prx_.reach(prkx_) - (Prisms.RING + 3.0)) < 0.01, "BIG PRISM: the rainbow light goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(prx_.gleam(prkx_), "gleam")
			var one_prism_gleam: int = int(prx_.reach(prkx_) / Prisms.SPEED * 60) + 3
			for i in one_prism_gleam:
				prx_.step(1.0 / 60)
			check(prkx_.state == "ring", "DOUBLE PRISM: it gleams a second time (%s)" % prkx_.state)
			for i in one_prism_gleam:
				prx_.step(1.0 / 60)
			check(prkx_.state == "cool", "... then it's done")
			for i in int((Prisms.COOL - 2.4) * 60) + 4:
				prx_.step(1.0 / 60)
			check(prkx_.state == "ready", "QUICK PRISM: ready 2.4 s sooner (%s)" % prkx_.state)
			prx_.queue_free()
			g.gear = {"bigjar": 2, "strongjar": 2, "bugpurse": 1, "quickjar": 2, "longsnooze": 2, "doublejar": 1, "duskpurse": 1, "duskbank": 2}
			check(absf(Workshop.ffly_far(g) - 3.0) < 0.01 and Workshop.ffly_dmg(g) == 4 and Workshop.ffly_coins(g) == 1 and absf(Workshop.ffly_cool(g) - 2.4) < 0.01, "the FIREFLY JAR pieces: farther, harder, a purse, a quick jar")
			check(absf(Workshop.ffly_stun(g) - 2.0) < 0.01 and Workshop.ffly_echo(g) == 1 and Workshop.dusk_coins(g) == 2 and Workshop.dusk_more(g) == 6, "... LONG SNOOZE, DOUBLE GLOW and the FIREFLY JAR pieces")
			var fjx_ := FireflyJars.new()
			g.level.add_child(fjx_)
			fjx_.setup(g, g.level)
			var fjkx_: Dictionary = fjx_.add(keep10 + Vector3(0, 0, -40), FireflyJars.RING)
			check(absf(fjx_.reach(fjkx_) - (FireflyJars.RING + 3.0)) < 0.01, "BIG JAR: the firefly light goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fjx_.flicker(fjkx_), "flicker")
			var one_ffly_flicker: int = int(fjx_.reach(fjkx_) / FireflyJars.SPEED * 60) + 3
			for i in one_ffly_flicker:
				fjx_.step(1.0 / 60)
			check(fjkx_.state == "ring", "DOUBLE GLOW: it flickers a second time (%s)" % fjkx_.state)
			for i in one_ffly_flicker:
				fjx_.step(1.0 / 60)
			check(fjkx_.state == "cool", "... then it's done")
			for i in int((FireflyJars.COOL - 2.4) * 60) + 4:
				fjx_.step(1.0 / 60)
			check(fjkx_.state == "ready", "QUICK JAR: ready 2.4 s sooner (%s)" % fjkx_.state)
			fjx_.queue_free()
			g.gear = {"bigyarn": 2, "strongyarn": 2, "yarnpurse": 1, "quickyarn": 2, "longknot": 2, "doubleyarn": 1, "purrpurse": 1, "purrbank": 2}
			check(absf(Workshop.yarn_far(g) - 3.0) < 0.01 and Workshop.yarn_dmg(g) == 4 and Workshop.yarn_coins(g) == 1 and absf(Workshop.yarn_cool(g) - 2.4) < 0.01, "the YARN BALL pieces: farther, harder, a purse, a quick yarn")
			check(absf(Workshop.yarn_stun(g) - 2.0) < 0.01 and Workshop.yarn_echo(g) == 1 and Workshop.purr_coins(g) == 2 and Workshop.purr_more(g) == 6, "... LONG KNOT, DOUBLE YARN and the YARN BALL pieces")
			var ybx_ := YarnBalls.new()
			g.level.add_child(ybx_)
			ybx_.setup(g, g.level)
			var ybkx_: Dictionary = ybx_.add(keep10 + Vector3(0, 0, -40), YarnBalls.RING)
			check(absf(ybx_.reach(ybkx_) - (YarnBalls.RING + 3.0)) < 0.01, "BIG YARN: the yarn goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ybx_.tangle(ybkx_), "tangle")
			var one_yarn_tangle: int = int(ybx_.reach(ybkx_) / YarnBalls.SPEED * 60) + 3
			for i in one_yarn_tangle:
				ybx_.step(1.0 / 60)
			check(ybkx_.state == "ring", "DOUBLE YARN: it tangles a second time (%s)" % ybkx_.state)
			for i in one_yarn_tangle:
				ybx_.step(1.0 / 60)
			check(ybkx_.state == "cool", "... then it's done")
			for i in int((YarnBalls.COOL - 2.4) * 60) + 4:
				ybx_.step(1.0 / 60)
			check(ybkx_.state == "ready", "QUICK YARN: ready 2.4 s sooner (%s)" % ybkx_.state)
			ybx_.queue_free()
			g.gear = {"bigprop": 2, "strongprop": 2, "proppurse": 1, "quickprop": 2, "longsweep": 2, "doublewhirl": 1, "jetpurse": 1, "jetbank": 2}
			check(absf(Workshop.propel_far(g) - 3.0) < 0.01 and Workshop.propel_dmg(g) == 4 and Workshop.propel_coins(g) == 1 and absf(Workshop.propel_cool(g) - 2.4) < 0.01, "the PROPELLER pieces: farther, harder, a purse, a quick propeller")
			check(absf(Workshop.propel_stun(g) - 2.0) < 0.01 and Workshop.propel_echo(g) == 1 and Workshop.jet_coins(g) == 2 and Workshop.jet_more(g) == 6, "... LONG GUST, DOUBLE WHIRL and the PROPELLER pieces")
			var ppx_ := Propellers.new()
			g.level.add_child(ppx_)
			ppx_.setup(g, g.level)
			var ppkx_: Dictionary = ppx_.add(keep10 + Vector3(0, 0, -40), Propellers.RING)
			check(absf(ppx_.reach(ppkx_) - (Propellers.RING + 3.0)) < 0.01, "BIG PROPELLER: the wind goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ppx_.whirl(ppkx_), "whirl")
			var one_prop_whirl: int = int(ppx_.reach(ppkx_) / Propellers.SPEED * 60) + 3
			for i in one_prop_whirl:
				ppx_.step(1.0 / 60)
			check(ppkx_.state == "ring", "DOUBLE WHIRL: it whirls a second time (%s)" % ppkx_.state)
			for i in one_prop_whirl:
				ppx_.step(1.0 / 60)
			check(ppkx_.state == "cool", "... then it's done")
			for i in int((Propellers.COOL - 2.4) * 60) + 4:
				ppx_.step(1.0 / 60)
			check(ppkx_.state == "ready", "QUICK PROPELLER: ready 2.4 s sooner (%s)" % ppkx_.state)
			ppx_.queue_free()
			g.gear = {"biggum": 2, "stronggum": 2, "gumpurse": 1, "quickgum": 2, "longgum": 2, "doublegum": 1, "chewpurse": 1, "chewbank": 2}
			check(absf(Workshop.gum_far(g) - 3.0) < 0.01 and Workshop.gum_dmg(g) == 4 and Workshop.gum_coins(g) == 1 and absf(Workshop.gum_cool(g) - 2.4) < 0.01, "the GUMBALL MACHINE pieces: farther, harder, a purse, a quick gum")
			check(absf(Workshop.gum_stun(g) - 2.0) < 0.01 and Workshop.gum_echo(g) == 1 and Workshop.chew_coins(g) == 2 and Workshop.chew_more(g) == 6, "... LONG GUM, DOUBLE BUBBLE and the GUMBALL MACHINE pieces")
			var gmx_ := Gumballs.new()
			g.level.add_child(gmx_)
			gmx_.setup(g, g.level)
			var gmkx_: Dictionary = gmx_.add(keep10 + Vector3(0, 0, -40), Gumballs.RING)
			check(absf(gmx_.reach(gmkx_) - (Gumballs.RING + 3.0)) < 0.01, "BIG GUM: the gum goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(gmx_.gumpop(gmkx_), "gumpop")
			var one_gum_pop: int = int(gmx_.reach(gmkx_) / Gumballs.SPEED * 60) + 3
			for i in one_gum_pop:
				gmx_.step(1.0 / 60)
			check(gmkx_.state == "ring", "DOUBLE BUBBLE: it gumpops a second time (%s)" % gmkx_.state)
			for i in one_gum_pop:
				gmx_.step(1.0 / 60)
			check(gmkx_.state == "cool", "... then it's done")
			for i in int((Gumballs.COOL - 2.4) * 60) + 4:
				gmx_.step(1.0 / 60)
			check(gmkx_.state == "ready", "QUICK GUM: ready 2.4 s sooner (%s)" % gmkx_.state)
			gmx_.queue_free()
			g.gear = {"bigfrogup": 2, "strongfrog": 2, "frogpurse": 1, "quickfrog": 2, "longcroak": 2, "doublefrog": 1, "croakpurse": 1, "croakbank": 2}
			check(absf(Workshop.frog_far(g) - 3.0) < 0.01 and Workshop.frog_dmg(g) == 4 and Workshop.frog_coins(g) == 1 and absf(Workshop.frog_cool(g) - 2.4) < 0.01, "the BIG FROG pieces: farther, harder, a purse, a quick frog")
			check(absf(Workshop.frog_stun(g) - 2.0) < 0.01 and Workshop.frog_echo(g) == 1 and Workshop.croak_coins(g) == 2 and Workshop.croak_more(g) == 6, "... LONG SOAK, DOUBLE CROAK and the BIG FROG pieces")
			var fgx_ := BigFrogs.new()
			g.level.add_child(fgx_)
			fgx_.setup(g, g.level)
			var fgkx_: Dictionary = fgx_.add(keep10 + Vector3(0, 0, -40), BigFrogs.RING)
			check(absf(fgx_.reach(fgkx_) - (BigFrogs.RING + 3.0)) < 0.01, "BIG FROG: the splash goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(fgx_.ribbit(fgkx_), "ribbit")
			var one_frog_ribbit: int = int(fgx_.reach(fgkx_) / BigFrogs.SPEED * 60) + 3
			for i in one_frog_ribbit:
				fgx_.step(1.0 / 60)
			check(fgkx_.state == "ring", "DOUBLE CROAK: it ribbits a second time (%s)" % fgkx_.state)
			for i in one_frog_ribbit:
				fgx_.step(1.0 / 60)
			check(fgkx_.state == "cool", "... then it's done")
			for i in int((BigFrogs.COOL - 2.4) * 60) + 4:
				fgx_.step(1.0 / 60)
			check(fgkx_.state == "ready", "QUICK FROG: ready 2.4 s sooner (%s)" % fgkx_.state)
			fgx_.queue_free()
			g.gear = {"bigtoast": 2, "strongtoast": 2, "toastpurse": 1, "quicktoast": 2, "longbutter": 2, "doubletoast": 1, "brunchpurse": 1, "brunchbank": 2}
			check(absf(Workshop.toast_far(g) - 3.0) < 0.01 and Workshop.toast_dmg(g) == 4 and Workshop.toast_coins(g) == 1 and absf(Workshop.toast_cool(g) - 2.4) < 0.01, "the TOASTER pieces: farther, harder, a purse, a quick toaster")
			check(absf(Workshop.toast_stun(g) - 2.0) < 0.01 and Workshop.toast_echo(g) == 1 and Workshop.brunch_coins(g) == 2 and Workshop.brunch_more(g) == 6, "... LONG BUTTER, DOUBLE TOAST and the TOASTER pieces")
			var ttx_ := Toasters.new()
			g.level.add_child(ttx_)
			ttx_.setup(g, g.level)
			var ttkx_: Dictionary = ttx_.add(keep10 + Vector3(0, 0, -40), Toasters.RING)
			check(absf(ttx_.reach(ttkx_) - (Toasters.RING + 3.0)) < 0.01, "BIG TOASTER: the butter goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ttx_.toastpop(ttkx_), "toastpop")
			var one_toast_pop: int = int(ttx_.reach(ttkx_) / Toasters.SPEED * 60) + 3
			for i in one_toast_pop:
				ttx_.step(1.0 / 60)
			check(ttkx_.state == "ring", "DOUBLE TOAST: it toastpops a second time (%s)" % ttkx_.state)
			for i in one_toast_pop:
				ttx_.step(1.0 / 60)
			check(ttkx_.state == "cool", "... then it's done")
			for i in int((Toasters.COOL - 2.4) * 60) + 4:
				ttx_.step(1.0 / 60)
			check(ttkx_.state == "ready", "QUICK TOASTER: ready 2.4 s sooner (%s)" % ttkx_.state)
			ttx_.queue_free()
			g.gear = {"bigreg": 2, "strongreg": 2, "regpurse": 1, "quickreg": 2, "longtag": 2, "doublereg": 1, "shoppurse": 1, "shopbank": 2}
			check(absf(Workshop.cash_far(g) - 3.0) < 0.01 and Workshop.cash_dmg(g) == 4 and Workshop.cash_coins(g) == 1 and absf(Workshop.cash_cool(g) - 2.4) < 0.01, "the CASH REGISTER pieces: farther, harder, a purse, a quick register")
			check(absf(Workshop.cash_stun(g) - 2.0) < 0.01 and Workshop.cash_echo(g) == 1 and Workshop.shop_coins(g) == 2 and Workshop.shop_more(g) == 6, "... STICKY TAGS, DOUBLE CHING and the CASH REGISTER pieces")
			var crx_ := CashRegs.new()
			g.level.add_child(crx_)
			crx_.setup(g, g.level)
			var crkx_: Dictionary = crx_.add(keep10 + Vector3(0, 0, -40), CashRegs.RING)
			check(absf(crx_.reach(crkx_) - (CashRegs.RING + 3.0)) < 0.01, "BIG REGISTER: the ring goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(crx_.ching(crkx_), "ching")
			var one_cash_ching: int = int(crx_.reach(crkx_) / CashRegs.SPEED * 60) + 3
			for i in one_cash_ching:
				crx_.step(1.0 / 60)
			check(crkx_.state == "ring", "DOUBLE CHING: it chings a second time (%s)" % crkx_.state)
			for i in one_cash_ching:
				crx_.step(1.0 / 60)
			check(crkx_.state == "cool", "... then it's done")
			for i in int((CashRegs.COOL - 2.4) * 60) + 4:
				crx_.step(1.0 / 60)
			check(crkx_.state == "ready", "QUICK REGISTER: ready 2.4 s sooner (%s)" % crkx_.state)
			crx_.queue_free()
			g.gear = {"bigring": 2, "hardbell": 2, "lunchpurse": 1, "fastbell": 2, "longchalk": 2, "twobell": 1, "recesspurse": 1, "recessbank": 2}
			check(absf(Workshop.school_far(g) - 3.0) < 0.01 and Workshop.school_dmg(g) == 4 and Workshop.school_coins(g) == 1 and absf(Workshop.school_cool(g) - 2.4) < 0.01, "the SCHOOL BELL pieces: farther, harder, a purse, a fast bell")
			check(absf(Workshop.school_stun(g) - 2.0) < 0.01 and Workshop.school_echo(g) == 1 and Workshop.recess_coins(g) == 2 and Workshop.recess_more(g) == 6, "... LONG CHALK, DOUBLE RING and the SCHOOL BELL pieces")
			var syx_ := SchoolBells.new()
			g.level.add_child(syx_)
			syx_.setup(g, g.level)
			var sykx_: Dictionary = syx_.add(keep10 + Vector3(0, 0, -40), SchoolBells.RING)
			check(absf(syx_.reach(sykx_) - (SchoolBells.RING + 3.0)) < 0.01, "BIG BELL: the chalk dust goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(syx_.ringring(sykx_), "ringring")
			var one_school_ring: int = int(syx_.reach(sykx_) / SchoolBells.SPEED * 60) + 3
			for i in one_school_ring:
				syx_.step(1.0 / 60)
			check(sykx_.state == "ring", "DOUBLE RING: it ringrings a second time (%s)" % sykx_.state)
			for i in one_school_ring:
				syx_.step(1.0 / 60)
			check(sykx_.state == "cool", "... then it's done")
			for i in int((SchoolBells.COOL - 2.4) * 60) + 4:
				syx_.step(1.0 / 60)
			check(sykx_.state == "ready", "FAST BELL: ready 2.4 s sooner (%s)" % sykx_.state)
			syx_.queue_free()
			g.gear = {"bigbarrel": 2, "strongbarrel": 2, "barrelpurse": 1, "quickbarrel": 2, "longsoot": 2, "doublekaboom": 1, "fusepurse": 1, "fusebank": 2}
			check(absf(Workshop.kaboom_far(g) - 3.0) < 0.01 and Workshop.kaboom_dmg(g) == 4 and Workshop.kaboom_coins(g) == 1 and absf(Workshop.kaboom_cool(g) - 2.4) < 0.01, "the BLUE BOMB BARREL pieces: farther, harder, a purse, a quick barrel")
			check(absf(Workshop.kaboom_stun(g) - 2.0) < 0.01 and Workshop.kaboom_echo(g) == 1 and Workshop.fuse_coins(g) == 2 and Workshop.fuse_more(g) == 6, "... LONG SOOT, DOUBLE KA-BOOM and the BLUE BOMB BARREL pieces")
			var bfx_ := BombBarrels.new()
			g.level.add_child(bfx_)
			bfx_.setup(g, g.level)
			var bfkx_: Dictionary = bfx_.add(keep10 + Vector3(0, 0, -40), BombBarrels.RING)
			check(absf(bfx_.reach(bfkx_) - (BombBarrels.RING + 3.0)) < 0.01, "BIG BARREL: the blast goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(bfx_.blowup(bfkx_), "blowup")
			var one_barrel_kaboom: int = int(bfx_.reach(bfkx_) / BombBarrels.SPEED * 60) + 3
			for i in one_barrel_kaboom:
				bfx_.step(1.0 / 60)
			check(bfkx_.state == "ring", "DOUBLE KA-BOOM: it blowups a second time (%s)" % bfkx_.state)
			for i in one_barrel_kaboom:
				bfx_.step(1.0 / 60)
			check(bfkx_.state == "cool", "... then it's done")
			for i in int((BombBarrels.COOL - 2.4) * 60) + 4:
				bfx_.step(1.0 / 60)
			check(bfkx_.state == "ready", "QUICK BARREL: ready 2.4 s sooner (%s)" % bfkx_.state)
			bfx_.queue_free()
			g.gear = {"bigpipe": 2, "strongpipe": 2, "swirlpurse": 1, "quickpipe": 2, "longwarp": 2, "doublebloop": 1, "plumbpurse": 1, "plumbbank": 2}
			check(absf(Workshop.warp_far(g) - 3.0) < 0.01 and Workshop.warp_dmg(g) == 4 and Workshop.warp_coins(g) == 1 and absf(Workshop.warp_cool(g) - 2.4) < 0.01, "the WARP PIPE pieces: farther, harder, a purse, a quick pipe")
			check(absf(Workshop.warp_stun(g) - 2.0) < 0.01 and Workshop.warp_echo(g) == 1 and Workshop.plumb_coins(g) == 2 and Workshop.plumb_more(g) == 6, "... LONG WARP, DOUBLE BLOOP and the WARP PIPE pieces")
			var plx_ := WarpPipes.new()
			g.level.add_child(plx_)
			plx_.setup(g, g.level)
			var plkx_: Dictionary = plx_.add(keep10 + Vector3(0, 0, -40), WarpPipes.RING)
			check(absf(plx_.reach(plkx_) - (WarpPipes.RING + 3.0)) < 0.01, "BIG PIPE: the swirl goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(plx_.bloop(plkx_), "bloop")
			var one_pipe_bloop: int = int(plx_.reach(plkx_) / WarpPipes.SPEED * 60) + 3
			for i in one_pipe_bloop:
				plx_.step(1.0 / 60)
			check(plkx_.state == "ring", "DOUBLE BLOOP: it bloops a second time (%s)" % plkx_.state)
			for i in one_pipe_bloop:
				plx_.step(1.0 / 60)
			check(plkx_.state == "cool", "... then it's done")
			for i in int((WarpPipes.COOL - 2.4) * 60) + 4:
				plx_.step(1.0 / 60)
			check(plkx_.state == "ready", "QUICK PIPE: ready 2.4 s sooner (%s)" % plkx_.state)
			plx_.queue_free()
			g.gear = {"bigwasher": 2, "strongwasher": 2, "washerpurse": 1, "quickwasher": 2, "longsuds": 2, "doublespin": 1, "sudspurse": 1, "sudsbank": 2}
			check(absf(Workshop.wash_far(g) - 3.0) < 0.01 and Workshop.wash_dmg(g) == 4 and Workshop.wash_coins(g) == 1 and absf(Workshop.wash_cool(g) - 2.4) < 0.01, "the WASHING MACHINE pieces: farther, harder, a purse, a quick washer")
			check(absf(Workshop.wash_stun(g) - 2.0) < 0.01 and Workshop.wash_echo(g) == 1 and Workshop.suds_coins(g) == 2 and Workshop.suds_more(g) == 6, "... LONG SUDS, DOUBLE SPIN and the WASHING MACHINE pieces")
			var ldx_ := Washers.new()
			g.level.add_child(ldx_)
			ldx_.setup(g, g.level)
			var ldkx_: Dictionary = ldx_.add(keep10 + Vector3(0, 0, -40), Washers.RING)
			check(absf(ldx_.reach(ldkx_) - (Washers.RING + 3.0)) < 0.01, "BIG WASHER: the suds go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ldx_.spinwash(ldkx_), "spinwash")
			var one_washer_spin: int = int(ldx_.reach(ldkx_) / Washers.SPEED * 60) + 3
			for i in one_washer_spin:
				ldx_.step(1.0 / 60)
			check(ldkx_.state == "ring", "DOUBLE SPIN: it spinwashes a second time (%s)" % ldkx_.state)
			for i in one_washer_spin:
				ldx_.step(1.0 / 60)
			check(ldkx_.state == "cool", "... then it's done")
			for i in int((Washers.COOL - 2.4) * 60) + 4:
				ldx_.step(1.0 / 60)
			check(ldkx_.state == "ready", "QUICK WASHER: ready 2.4 s sooner (%s)" % ldkx_.state)
			ldx_.queue_free()
			g.gear = {"bigcloud": 2, "heavyrain": 2, "rainpurse": 1, "quickcloud": 2, "longdrench": 2, "doubledrizzle": 1, "puddlepurse": 1, "puddlebank": 2}
			check(absf(Workshop.drizzle_far(g) - 3.0) < 0.01 and Workshop.drizzle_dmg(g) == 4 and Workshop.drizzle_coins(g) == 1 and absf(Workshop.drizzle_cool(g) - 2.4) < 0.01, "the RAIN CLOUD pieces: farther, harder, a purse, a quick cloud")
			check(absf(Workshop.drizzle_stun(g) - 2.0) < 0.01 and Workshop.drizzle_echo(g) == 1 and Workshop.puddle_coins(g) == 2 and Workshop.puddle_more(g) == 6, "... LONG DRENCH, DOUBLE DRIZZLE and the RAIN CLOUD pieces")
			var rdx_ := RainClouds.new()
			g.level.add_child(rdx_)
			rdx_.setup(g, g.level)
			var rdkx_: Dictionary = rdx_.add(keep10 + Vector3(0, 0, -40), RainClouds.RING)
			check(absf(rdx_.reach(rdkx_) - (RainClouds.RING + 3.0)) < 0.01, "BIG CLOUD: the rain goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(rdx_.pitterpat(rdkx_), "pitterpat")
			var one_cloud_rain: int = int(rdx_.reach(rdkx_) / RainClouds.SPEED * 60) + 3
			for i in one_cloud_rain:
				rdx_.step(1.0 / 60)
			check(rdkx_.state == "ring", "DOUBLE DRIZZLE: it pitterpats a second time (%s)" % rdkx_.state)
			for i in one_cloud_rain:
				rdx_.step(1.0 / 60)
			check(rdkx_.state == "cool", "... then it's done")
			for i in int((RainClouds.COOL - 2.4) * 60) + 4:
				rdx_.step(1.0 / 60)
			check(rdkx_.state == "ready", "QUICK CLOUD: ready 2.4 s sooner (%s)" % rdkx_.state)
			rdx_.queue_free()
			g.gear = {"bigtee": 2, "hardswing": 2, "teepurse": 1, "quicktee": 2, "longputt": 2, "doublefore": 1, "holepurse": 1, "holebank": 2}
			check(absf(Workshop.fore_far(g) - 3.0) < 0.01 and Workshop.fore_dmg(g) == 4 and Workshop.fore_coins(g) == 1 and absf(Workshop.fore_cool(g) - 2.4) < 0.01, "the GIANT GOLF BALL pieces: farther, harder, a purse, a quick tee")
			check(absf(Workshop.fore_stun(g) - 2.0) < 0.01 and Workshop.fore_echo(g) == 1 and Workshop.putt_coins(g) == 2 and Workshop.putt_more(g) == 6, "... LONG PUTT, DOUBLE FORE and the GIANT GOLF BALL pieces")
			var golfx_ := GolfTees.new()
			g.level.add_child(golfx_)
			golfx_.setup(g, g.level)
			var golfkx_: Dictionary = golfx_.add(keep10 + Vector3(0, 0, -40), GolfTees.RING)
			check(absf(golfx_.reach(golfkx_) - (GolfTees.RING + 3.0)) < 0.01, "BIG TEE: the golf balls go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(golfx_.teeoff(golfkx_), "teeoff")
			var one_golf_fore: int = int(golfx_.reach(golfkx_) / GolfTees.SPEED * 60) + 3
			for i in one_golf_fore:
				golfx_.step(1.0 / 60)
			check(golfkx_.state == "ring", "DOUBLE FORE: it teeoffs a second time (%s)" % golfkx_.state)
			for i in one_golf_fore:
				golfx_.step(1.0 / 60)
			check(golfkx_.state == "cool", "... then it's done")
			for i in int((GolfTees.COOL - 2.4) * 60) + 4:
				golfx_.step(1.0 / 60)
			check(golfkx_.state == "ready", "QUICK TEE: ready 2.4 s sooner (%s)" % golfkx_.state)
			golfx_.queue_free()
			g.gear = {"bigcannon": 2, "hardpack": 2, "cannonpurse": 1, "quickcannon": 2, "longshiver": 2, "doublesplat": 1, "flurrypurse": 1, "flurrybank": 2}
			check(absf(Workshop.splat_far(g) - 3.0) < 0.01 and Workshop.splat_dmg(g) == 4 and Workshop.splat_coins(g) == 1 and absf(Workshop.splat_cool(g) - 2.4) < 0.01, "the SNOWBALL CANNON pieces: farther, harder, a purse, a quick cannon")
			check(absf(Workshop.splat_stun(g) - 2.0) < 0.01 and Workshop.splat_echo(g) == 1 and Workshop.flurry_coins(g) == 2 and Workshop.flurry_more(g) == 6, "... LONG SHIVER, DOUBLE SPLAT and the SNOWBALL CANNON pieces")
			var sbfx_ := SnowCannons.new()
			g.level.add_child(sbfx_)
			sbfx_.setup(g, g.level)
			var sbfkx_: Dictionary = sbfx_.add(keep10 + Vector3(0, 0, -40), SnowCannons.RING)
			check(absf(sbfx_.reach(sbfkx_) - (SnowCannons.RING + 3.0)) < 0.01, "BIG CANNON: the snowballs fly 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sbfx_.snowblast(sbfkx_), "snowblast")
			var one_cannon_fire: int = int(sbfx_.reach(sbfkx_) / SnowCannons.SPEED * 60) + 3
			for i in one_cannon_fire:
				sbfx_.step(1.0 / 60)
			check(sbfkx_.state == "ring", "DOUBLE SPLAT: it snowblasts a second time (%s)" % sbfkx_.state)
			for i in one_cannon_fire:
				sbfx_.step(1.0 / 60)
			check(sbfkx_.state == "cool", "... then it's done")
			for i in int((SnowCannons.COOL - 2.4) * 60) + 4:
				sbfx_.step(1.0 / 60)
			check(sbfkx_.state == "ready", "QUICK CANNON: ready 2.4 s sooner (%s)" % sbfkx_.state)
			sbfx_.queue_free()
			g.gear = {"bigbloom": 2, "strongsneeze": 2, "pollenpurse": 1, "quickbloom": 2, "longsniffle": 2, "doubleachoo": 1, "petalpurse": 1, "petalbank": 2}
			check(absf(Workshop.achoo_far(g) - 3.0) < 0.01 and Workshop.achoo_dmg(g) == 4 and Workshop.achoo_coins(g) == 1 and absf(Workshop.achoo_cool(g) - 2.4) < 0.01, "the SNEEZE FLOWER pieces: farther, harder, a purse, a quick bloom")
			check(absf(Workshop.achoo_stun(g) - 2.0) < 0.01 and Workshop.achoo_echo(g) == 1 and Workshop.petal_coins(g) == 2 and Workshop.petal_more(g) == 6, "... LONG SNIFFLE, DOUBLE ACHOO and the SNEEZE FLOWER pieces")
			var sgx_ := SneezeFlowers.new()
			g.level.add_child(sgx_)
			sgx_.setup(g, g.level)
			var sgkx_: Dictionary = sgx_.add(keep10 + Vector3(0, 0, -40), SneezeFlowers.RING)
			check(absf(sgx_.reach(sgkx_) - (SneezeFlowers.RING + 3.0)) < 0.01, "BIG BLOOM: the pollen goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(sgx_.kerchoo(sgkx_), "kerchoo")
			var one_sneeze_burst: int = int(sgx_.reach(sgkx_) / SneezeFlowers.SPEED * 60) + 3
			for i in one_sneeze_burst:
				sgx_.step(1.0 / 60)
			check(sgkx_.state == "ring", "DOUBLE ACHOO: it kerchoos a second time (%s)" % sgkx_.state)
			for i in one_sneeze_burst:
				sgx_.step(1.0 / 60)
			check(sgkx_.state == "cool", "... then it's done")
			for i in int((SneezeFlowers.COOL - 2.4) * 60) + 4:
				sgx_.step(1.0 / 60)
			check(sgkx_.state == "ready", "QUICK BLOOM: ready 2.4 s sooner (%s)" % sgkx_.state)
			sgx_.queue_free()
			g.gear = {"bigpalm": 2, "strongpalm": 2, "palmpurse": 1, "quickpalm": 2, "longbonk": 2, "doublebonk": 1, "luaupurse": 1, "luaubank": 2}
			check(absf(Workshop.coconut_far(g) - 3.0) < 0.01 and Workshop.coconut_dmg(g) == 4 and Workshop.coconut_coins(g) == 1 and absf(Workshop.coconut_cool(g) - 2.4) < 0.01, "the COCONUT PALM pieces: farther, harder, a purse, a quick palm")
			check(absf(Workshop.coconut_stun(g) - 2.0) < 0.01 and Workshop.coconut_echo(g) == 1 and Workshop.luau_coins(g) == 2 and Workshop.luau_more(g) == 6, "... LONG BONK, DOUBLE BONK and the COCONUT PALM pieces")
			var tkx_ := CoconutPalms.new()
			g.level.add_child(tkx_)
			tkx_.setup(g, g.level)
			var tkkx_: Dictionary = tkx_.add(keep10 + Vector3(0, 0, -40), CoconutPalms.RING)
			check(absf(tkx_.reach(tkkx_) - (CoconutPalms.RING + 3.0)) < 0.01, "BIG PALM: the coconuts roll 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(tkx_.palmshake(tkkx_), "palmshake")
			var one_palm_shake: int = int(tkx_.reach(tkkx_) / CoconutPalms.SPEED * 60) + 3
			for i in one_palm_shake:
				tkx_.step(1.0 / 60)
			check(tkkx_.state == "ring", "DOUBLE BONK: it palmshakes a second time (%s)" % tkkx_.state)
			for i in one_palm_shake:
				tkx_.step(1.0 / 60)
			check(tkkx_.state == "cool", "... then it's done")
			for i in int((CoconutPalms.COOL - 2.4) * 60) + 4:
				tkx_.step(1.0 / 60)
			check(tkkx_.state == "ready", "QUICK PALM: ready 2.4 s sooner (%s)" % tkkx_.state)
			tkx_.queue_free()
			g.gear = {"biggrill": 2, "hotgrill": 2, "grillpurse": 1, "quickgrill": 2, "longsauce": 2, "doublesizzle": 1, "ketchuppurse": 1, "ketchupbank": 2}
			check(absf(Workshop.sizzle_far(g) - 3.0) < 0.01 and Workshop.sizzle_dmg(g) == 4 and Workshop.sizzle_coins(g) == 1 and absf(Workshop.sizzle_cool(g) - 2.4) < 0.01, "the BURGER GRILL pieces: farther, harder, a purse, a quick grill")
			check(absf(Workshop.sizzle_stun(g) - 2.0) < 0.01 and Workshop.sizzle_echo(g) == 1 and Workshop.ketchup_coins(g) == 2 and Workshop.ketchup_more(g) == 6, "... LONG SAUCE, DOUBLE SIZZLE and the BURGER GRILL pieces")
			var dinx_ := Grills.new()
			g.level.add_child(dinx_)
			dinx_.setup(g, g.level)
			var dinkx_: Dictionary = dinx_.add(keep10 + Vector3(0, 0, -40), Grills.RING)
			check(absf(dinx_.reach(dinkx_) - (Grills.RING + 3.0)) < 0.01, "BIG GRILL: the smoke goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(dinx_.sizzlecook(dinkx_), "sizzlecook")
			var one_grill_sizzle: int = int(dinx_.reach(dinkx_) / Grills.SPEED * 60) + 3
			for i in one_grill_sizzle:
				dinx_.step(1.0 / 60)
			check(dinkx_.state == "ring", "DOUBLE SIZZLE: it sizzlecooks a second time (%s)" % dinkx_.state)
			for i in one_grill_sizzle:
				dinx_.step(1.0 / 60)
			check(dinkx_.state == "cool", "... then it's done")
			for i in int((Grills.COOL - 2.4) * 60) + 4:
				dinx_.step(1.0 / 60)
			check(dinkx_.state == "ready", "QUICK GRILL: ready 2.4 s sooner (%s)" % dinkx_.state)
			dinx_.queue_free()
			g.gear = {"bigpot": 2, "hotboil": 2, "pastapurse": 1, "quickboil": 2, "longnoodle": 2, "doubleslurp": 1, "meatballpurse": 1, "meatballbank": 2}
			check(absf(Workshop.noodly_far(g) - 3.0) < 0.01 and Workshop.noodly_dmg(g) == 4 and Workshop.noodly_coins(g) == 1 and absf(Workshop.noodly_cool(g) - 2.4) < 0.01, "the SPAGHETTI POT pieces: farther, harder, a purse, a quick boil")
			check(absf(Workshop.noodly_stun(g) - 2.0) < 0.01 and Workshop.noodly_echo(g) == 1 and Workshop.linguine_coins(g) == 2 and Workshop.linguine_more(g) == 6, "... LONG NOODLE, DOUBLE SLURP and the SPAGHETTI POT pieces")
			var ndlx_ := SpaghettiPots.new()
			g.level.add_child(ndlx_)
			ndlx_.setup(g, g.level)
			var ndlkx_: Dictionary = ndlx_.add(keep10 + Vector3(0, 0, -40), SpaghettiPots.RING)
			check(absf(ndlx_.reach(ndlkx_) - (SpaghettiPots.RING + 3.0)) < 0.01, "BIG POT: the noodles fly 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(ndlx_.noodleslurp(ndlkx_), "noodleslurp")
			var one_pot_slurp: int = int(ndlx_.reach(ndlkx_) / SpaghettiPots.SPEED * 60) + 3
			for i in one_pot_slurp:
				ndlx_.step(1.0 / 60)
			check(ndlkx_.state == "ring", "DOUBLE SLURP: it noodleslurps a second time (%s)" % ndlkx_.state)
			for i in one_pot_slurp:
				ndlx_.step(1.0 / 60)
			check(ndlkx_.state == "cool", "... then it's done")
			for i in int((SpaghettiPots.COOL - 2.4) * 60) + 4:
				ndlx_.step(1.0 / 60)
			check(ndlkx_.state == "ready", "QUICK BOIL: ready 2.4 s sooner (%s)" % ndlkx_.state)
			ndlx_.queue_free()
			g.gear = {"bigplunge": 2, "hardploop": 2, "plungerpurse": 1, "quickplunge": 2, "stickyplunge": 2, "doubleploop": 1, "flushpurse": 1, "flushbank": 2}
			check(absf(Workshop.ploop_far(g) - 3.0) < 0.01 and Workshop.ploop_dmg(g) == 4 and Workshop.ploop_coins(g) == 1 and absf(Workshop.ploop_cool(g) - 2.4) < 0.01, "the GIANT PLUNGER pieces: farther, harder, a purse, a quick plunger")
			check(absf(Workshop.ploop_stun(g) - 2.0) < 0.01 and Workshop.ploop_echo(g) == 1 and Workshop.flush_coins(g) == 2 and Workshop.flush_more(g) == 6, "... STICKY PLUNGER, DOUBLE PLOOP and the GIANT PLUNGER pieces")
			var potx_ := BigPlungers.new()
			g.level.add_child(potx_)
			potx_.setup(g, g.level)
			var potkx_: Dictionary = potx_.add(keep10 + Vector3(0, 0, -40), BigPlungers.RING)
			check(absf(potx_.reach(potkx_) - (BigPlungers.RING + 3.0)) < 0.01, "BIG PLUNGER: the air puff goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(potx_.ploopplunge(potkx_), "ploopplunge")
			var one_plunger_ploop: int = int(potx_.reach(potkx_) / BigPlungers.SPEED * 60) + 3
			for i in one_plunger_ploop:
				potx_.step(1.0 / 60)
			check(potkx_.state == "ring", "DOUBLE PLOOP: it ploopplunges a second time (%s)" % potkx_.state)
			for i in one_plunger_ploop:
				potx_.step(1.0 / 60)
			check(potkx_.state == "cool", "... then it's done")
			for i in int((BigPlungers.COOL - 2.4) * 60) + 4:
				potx_.step(1.0 / 60)
			check(potkx_.state == "ready", "QUICK PLUNGER: ready 2.4 s sooner (%s)" % potkx_.state)
			potx_.queue_free()
			g.gear = {"biglamp": 2, "brightbeam": 2, "lamppurse": 1, "quicklamp": 2, "longglint": 2, "doublewhooom": 1, "tidepurse": 1, "tidebank": 2}
			check(absf(Workshop.lumo_far(g) - 3.0) < 0.01 and Workshop.lumo_dmg(g) == 4 and Workshop.lumo_coins(g) == 1 and absf(Workshop.lumo_cool(g) - 2.4) < 0.01, "the LIGHTHOUSE pieces: farther, harder, a purse, a quick lamp")
			check(absf(Workshop.lumo_stun(g) - 2.0) < 0.01 and Workshop.lumo_echo(g) == 1 and Workshop.foghorn_coins(g) == 2 and Workshop.foghorn_more(g) == 6, "... LONG GLINT, DOUBLE WHOOOM and the LIGHTHOUSE pieces")
			var lhx_ := Lighthouses.new()
			g.level.add_child(lhx_)
			lhx_.setup(g, g.level)
			var lhkx_: Dictionary = lhx_.add(keep10 + Vector3(0, 0, -40), Lighthouses.RING)
			check(absf(lhx_.reach(lhkx_) - (Lighthouses.RING + 3.0)) < 0.01, "BIG LAMP: the light sweeps out 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(lhx_.beamsweep(lhkx_), "beamsweep")
			var one_lighthouse_whooom: int = int(lhx_.reach(lhkx_) / Lighthouses.SPEED * 60) + 3
			for i in one_lighthouse_whooom:
				lhx_.step(1.0 / 60)
			check(lhkx_.state == "ring", "DOUBLE WHOOOM: it beamsweeps a second time (%s)" % lhkx_.state)
			for i in one_lighthouse_whooom:
				lhx_.step(1.0 / 60)
			check(lhkx_.state == "cool", "... then it's done")
			for i in int((Lighthouses.COOL - 2.4) * 60) + 4:
				lhx_.step(1.0 / 60)
			check(lhkx_.state == "ready", "QUICK LAMP: ready 2.4 s sooner (%s)" % lhkx_.state)
			lhx_.queue_free()
			g.gear = {"bigsauce": 2, "extrahot": 2, "saucepurse": 1, "quicksauce": 2, "longspicy": 2, "doublewhoosh": 1, "salsapurse": 1, "salsabank": 2}
			check(absf(Workshop.spicy_far(g) - 3.0) < 0.01 and Workshop.spicy_dmg(g) == 4 and Workshop.spicy_coins(g) == 1 and absf(Workshop.spicy_cool(g) - 2.4) < 0.01, "the HOT SAUCE BOTTLE pieces: farther, harder, a purse, a quick sauce")
			check(absf(Workshop.spicy_stun(g) - 2.0) < 0.01 and Workshop.spicy_echo(g) == 1 and Workshop.salsa_coins(g) == 2 and Workshop.salsa_more(g) == 6, "... LONG SPICY, DOUBLE WHOOSH and the HOT SAUCE BOTTLE pieces")
			var tacx_ := HotSauces.new()
			g.level.add_child(tacx_)
			tacx_.setup(g, g.level)
			var tackx_: Dictionary = tacx_.add(keep10 + Vector3(0, 0, -40), HotSauces.RING)
			check(absf(tacx_.reach(tackx_) - (HotSauces.RING + 3.0)) < 0.01, "BIG SAUCE: the spicy steam goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(tacx_.spicewhoosh(tackx_), "spicewhoosh")
			var one_bottle_whoosh: int = int(tacx_.reach(tackx_) / HotSauces.SPEED * 60) + 3
			for i in one_bottle_whoosh:
				tacx_.step(1.0 / 60)
			check(tackx_.state == "ring", "DOUBLE WHOOSH: it spicewhooshes a second time (%s)" % tackx_.state)
			for i in one_bottle_whoosh:
				tacx_.step(1.0 / 60)
			check(tackx_.state == "cool", "... then it's done")
			for i in int((HotSauces.COOL - 2.4) * 60) + 4:
				tacx_.step(1.0 / 60)
			check(tackx_.state == "ready", "QUICK SAUCE: ready 2.4 s sooner (%s)" % tackx_.state)
			tacx_.queue_free()
			g.gear = {"bigpopper": 2, "hotpopper": 2, "popperpurse": 1, "quickpopper": 2, "extrabutter": 2, "extrapop": 1, "kettlepurse": 1, "kettlebank": 2}
			check(absf(Workshop.poppity_far(g) - 3.0) < 0.01 and Workshop.poppity_dmg(g) == 4 and Workshop.poppity_coins(g) == 1 and absf(Workshop.poppity_cool(g) - 2.4) < 0.01, "the POPCORN MACHINE pieces: farther, harder, a purse, a quick popper")
			check(absf(Workshop.poppity_stun(g) - 2.0) < 0.01 and Workshop.poppity_echo(g) == 1 and Workshop.kettle_coins(g) == 2 and Workshop.kettle_more(g) == 6, "... EXTRA BUTTER, EXTRA POP and the POPCORN MACHINE pieces")
			var popx_ := PopcornMachines.new()
			g.level.add_child(popx_)
			popx_.setup(g, g.level)
			var popkx_: Dictionary = popx_.add(keep10 + Vector3(0, 0, -40), PopcornMachines.RING)
			check(absf(popx_.reach(popkx_) - (PopcornMachines.RING + 3.0)) < 0.01, "BIG POPPER: the popcorn goes 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(popx_.kernelburst(popkx_), "kernelburst")
			var one_machine_pop: int = int(popx_.reach(popkx_) / PopcornMachines.SPEED * 60) + 3
			for i in one_machine_pop:
				popx_.step(1.0 / 60)
			check(popkx_.state == "ring", "EXTRA POP: it kernelbursts a second time (%s)" % popkx_.state)
			for i in one_machine_pop:
				popx_.step(1.0 / 60)
			check(popkx_.state == "cool", "... then it's done")
			for i in int((PopcornMachines.COOL - 2.4) * 60) + 4:
				popx_.step(1.0 / 60)
			check(popkx_.state == "ready", "QUICK POPPER: ready 2.4 s sooner (%s)" % popkx_.state)
			popx_.queue_free()
			g.gear = {"widepump": 2, "hardpump": 2, "pumppurse": 1, "quickpump": 2, "longpuffy": 2, "doubleboing": 1, "beachballpurse": 1, "beachballbank": 2}
			check(absf(Workshop.boingo_far(g) - 3.0) < 0.01 and Workshop.boingo_dmg(g) == 4 and Workshop.boingo_coins(g) == 1 and absf(Workshop.boingo_cool(g) - 2.4) < 0.01, "the AIR PUMP pieces: farther, harder, a purse, a quick pump")
			check(absf(Workshop.boingo_stun(g) - 2.0) < 0.01 and Workshop.boingo_echo(g) == 1 and Workshop.inflate_coins(g) == 2 and Workshop.inflate_more(g) == 6, "... LONG PUFFY, DOUBLE BOING and the AIR PUMP pieces")
			var bncx_ := AirPumps.new()
			g.level.add_child(bncx_)
			bncx_.setup(g, g.level)
			var bnckx_: Dictionary = bncx_.add(keep10 + Vector3(0, 0, -40), AirPumps.RING)
			check(absf(bncx_.reach(bnckx_) - (AirPumps.RING + 3.0)) < 0.01, "WIDE PUMP: the air puffs go 3 blocks farther")
			Lc.position = keep10 + Vector3(0, 40, 0)
			check(bncx_.airpuff(bnckx_), "airpuff")
			var one_pump_puff: int = int(bncx_.reach(bnckx_) / AirPumps.SPEED * 60) + 3
			for i in one_pump_puff:
				bncx_.step(1.0 / 60)
			check(bnckx_.state == "ring", "DOUBLE BOING: it airpuffs a second time (%s)" % bnckx_.state)
			for i in one_pump_puff:
				bncx_.step(1.0 / 60)
			check(bnckx_.state == "cool", "... then it's done")
			for i in int((AirPumps.COOL - 2.4) * 60) + 4:
				bncx_.step(1.0 / 60)
			check(bnckx_.state == "ready", "QUICK PUMP: ready 2.4 s sooner (%s)" % bnckx_.state)
			bncx_.queue_free()
			Lc.position = keep10
			Lc.vel = Vector3.ZERO
			Lc.vel = Vector3.ZERO
			g.gear = {"toybox": 2}
			check(Workshop.toy_coins(g) == 4, "TOY BOX: 4 coins when a decoration plays")
			g.gear = {"boombank": 2}
			g.coins = 0
			Workshop.pay_boom(g, g.leader().position, 2)
			check(g.coins == 12, "BOOM BANK: 6 coins for each bad guy in a boom (%d)" % g.coins)
			g.gear = {"springs": 2}
			var Lh = g.leader()
			var cellt := Vector3i(floori(Lh.position.x), floori(Lh.position.y + 0.1), floori(Lh.position.z))
			if not g.home.decor.has(cellt):
				g.home._put_decor(cellt, "trampoline", 0)
				Lh.on_floor = true
				g.home.mode = ""
				check(g.tramp_check(Lh) and absf(Lh.vel.y - g.HOME_TRAMP_V * 1.24) < 0.01, "SUPER SPRINGS: trampolines throw you higher (%.1f)" % Lh.vel.y)
			g.gear = {}
			step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	if f > 60 * 60:
		print("TEST FAILED: timed out at step %d" % step)
		quit(1)
		return true
	return false
