extends SceneTree
## BOMB BOWLING at home (alley.gd): the bomb stays put until you run into it, then rolls the
## way you kicked it and blows up at the pins. Pins pay coins, all 6 is a STRIKE, a kick the
## wrong way misses, and the pins only come back once you've stepped away.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/alley_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_alley"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func run(a: BombAlley, n: int) -> void:
	for i in n:
		a.step(1.0 / 60)


func _process(_dt: float) -> bool:
	f += 1
	if f > 4000:
		print("TEST FAILED: timed out (step %d)" % step)
		quit(1)
		return true
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			if ready_in("home"):
				g.process_mode = Node.PROCESS_MODE_DISABLED
				var a: BombAlley = g.alley
				check(a != null and is_instance_valid(a), "BOMB BOWLING is at home")
				var lv: Level = g.level
				var others := [Bunny.spot(lv), Race.start_spot(lv), CoursePlay.home_spot(lv), PrizeWheel.spot(lv)]
				check(BombAlley.lane_free(lv, a.pos, a.dir, others), "the lane is flat, free and clear of the other things at home")
				check(a.pins.size() == BombAlley.PINS and a.standing() == BombAlley.PINS, "6 pins stand at the end")
				for i in BombAlley.PINS:
					check(Bunny._free(lv, a.pins[i].at), "pin %d stands on free ground" % i)
					check((a.pins[i].at - a.pos).dot(a.dir) >= BombAlley.LANE - 0.01, "... down the lane")
				var L = g.leader()
				check(a.pos.distance_to(L.position) > 6.0, "it isn't right at the start")
				# nobody near: the bomb stays where it is
				g.coins = 0
				var gems0: int = int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst)
				run(a, 120)
				check(not a.rolling and a.rolls == 0 and a.bomb_at.distance_to(a.pos) < 0.01, "the bomb stays put")
				# run into it straight down the lane: STRIKE
				L.position = a.pos - a.dir * 0.8
				L.vel = a.dir * 6.0
				run(a, 1)
				check(a.rolling and a.rolls == 1, "running into the bomb kicks it")
				run(a, 20)
				check(a.rolling and (a.bomb_at - a.pos).dot(a.dir) > 2.0, "it rolls down the lane")
				run(a, 90)
				check(not a.rolling and a.standing() == 0 and a.last_down == 6, "BOOM: all 6 pins (%d left)" % a.standing())
				check(g.coins == 6 * BombAlley.PIN_COINS + BombAlley.STRIKE_COINS, "a STRIKE pays %d coins (%d)" % [6 * BombAlley.PIN_COINS + BombAlley.STRIKE_COINS, g.coins])
				check(int(g.ores.emerald) + int(g.ores.ruby) + int(g.ores.amethyst) == gems0 + 1 and a.strikes == 1, "... and a gem")
				check(g.bowl_best == 6, "your best is remembered")
				check(not a.bomb.visible, "the bomb is gone")
				# still standing at the bomb's spot: nothing comes back
				run(a, 300)
				check(a.standing() == 0 and a.rolls == 1, "the pins stay down while you stand there")
				# step away: new pins and a new bomb
				L.position = a.pos - a.dir * 6.0
				L.vel = Vector3.ZERO
				run(a, 3)
				check(a.standing() == 6 and a.bomb.visible and a.bomb_at.distance_to(a.pos) < 0.01, "step away: new pins, new bomb")
				# kick it sideways: it rolls off, the fuse runs out, no pins
				var side := Vector3(-a.dir.z, 0, a.dir.x)
				g.coins = 0
				L.position = a.pos - side * 0.8
				L.vel = side * 6.0
				run(a, 1)
				check(a.rolling, "kicked sideways")
				run(a, int(BombAlley.FUSE * 60) + 5)
				check(not a.rolling and a.standing() == 6 and g.coins == 0 and a.last_down == 0, "a kick the wrong way misses")
				# a slanted kick: some pins, not all
				L.position = a.pos - a.dir * 6.0
				run(a, int(BombAlley.RESET * 60) + 5)
				check(a.bomb.visible, "a new bomb again")
				var slant := (a.dir * BombAlley.LANE + side * 1.6).normalized()
				L.position = a.pos - slant * 0.8
				L.vel = slant * 6.0
				run(a, 1)
				run(a, int(BombAlley.FUSE * 60) + 5)
				check(a.last_down >= 1 and a.last_down < 6, "a slanted kick gets some pins (%d)" % a.last_down)
				check(g.coins == a.last_down * BombAlley.PIN_COINS, "... %d coins each" % BombAlley.PIN_COINS)
				check(g.bowl_best == 6, "the best stays")
				# standing still next to it: kicked away from you
				L.position = a.pos - a.dir * 6.0
				run(a, int(BombAlley.RESET * 60) + 5)
				L.position = a.pos - a.dir * 0.8
				L.vel = Vector3.ZERO
				run(a, 1)
				check(a.rolling and a.roll_dir.dot(a.dir) > 0.99, "walking up slowly kicks it away from you")
				# the TRAMPOLINE decoration really bounces
				var cell := Vector3i(floori(a.pos.x) , floori(a.pos.y + 0.1), floori(a.pos.z)) - Vector3i(int(a.dir.x), 0, int(a.dir.z)) * 5
				g.home._put_decor(cell, "trampoline", 0)
				L.position = Vector3(cell.x + 0.5, a.pos.y + 0.01, cell.z + 0.5)
				L.vel = Vector3.ZERO
				L.on_floor = true
				check(g.tramp_check(L) and is_equal_approx(L.vel.y, g.HOME_TRAMP_V) and g.tramp_air, "the TRAMPOLINE decoration bounces you")
				L.position += Vector3(2, 0, 0)
				L.vel = Vector3.ZERO
				L.on_floor = true
				check(not g.tramp_check(L) and not g.tramp_air, "... only when you stand on it")
				L.position -= Vector3(2, 0, 0)
				g.home.mode = "decor"
				check(not g.tramp_check(L), "... and not while you're decorating")
				g.home.mode = ""
				# saved
				check(int(g.save_data(false).get("bowl_best", 0)) == 6, "the best is in the save file")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
