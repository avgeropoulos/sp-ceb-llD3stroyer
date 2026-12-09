extends SceneTree
## The TROPHY PLAZA at home (trophies.gd): a pedestal for every boss, a statue for each one
## you've beaten in its world, a gold pedestal after winning its BOSS ARENA rematch.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/trophy_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_trophy"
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


func statues() -> int:
	var n := 0
	for s in g.level.get_meta("trophies", []):
		if is_instance_valid(s) and not s.is_queued_for_deletion() and not (s is Label3D):
			n += 1
	return n


func _process(_dt: float) -> bool:
	f += 1
	if f > 3000:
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
				var ks := Trophies.kinds()
				check(ks.size() == Bosses.INFO.size(), "a pedestal for every boss (%d of %d)" % [ks.size(), Bosses.INFO.size()])
				check(g.home.trophies_at != Vector3.ZERO, "the plaza is built")
				check(ks.size() <= Trophies.COLS * Trophies.ROWS, "the plaza has room for every boss")
				check(not Level.TROPHY_SPOT.intersects(Level.BOSS_SPOT) and not Level.TROPHY_SPOT.intersects(Level.ARCADE_SPOT), "not on top of another building")
				for i in ks.size():
					var c := Trophies.spot(i)
					check(Level.TROPHY_SPOT.has_point(Vector2i(c.x, c.z)), "pedestal %d is on the plaza" % i)
					check(g.level.get_cell(c.x, c.y, c.z) == Level.STONE_BRICK and g.level.locked.has(c), "pedestal %d is stone and can't be dug" % i)
					check(g.level.get_cell(c.x, c.y - 1, c.z) != Level.AIR and g.level.get_cell(c.x, c.y + 1, c.z) == Level.AIR, "pedestal %d stands on the floor in the open" % i)
				check(Trophies.count(g) == 0 and statues() == 0, "a new file has no statues yet")
				# beat some bosses
				g.cleared_w["meadow"] = 2
				g.cleared_w["frost"] = 1
				g.boss_wins["zippo"] = 1
				Trophies.refresh(g.level, g)
				check(Trophies.count(g) == 3 and statues() == 3, "KRAG JR., TINY KRAG and ZIPPO KRAG stand there (%d statues)" % statues())
				var z := Trophies.spot(ks.find("zippo"))
				check(g.level.get_cell(z.x, z.y, z.z) == Level.GOLD_BLOCK, "a BOSS ARENA win turns the pedestal to gold")
				var k := Trophies.spot(ks.find("kragjr"))
				check(g.level.get_cell(k.x, k.y, k.z) == Level.STONE_BRICK, "the others stay stone")
				# saved and loaded: the statues come back by themselves
				g.save_game(false)
				g.go("home", 1)
				step = 2
				f = 0
		2:
			if f > 20 and ready_in("home"):
				check(Trophies.count(g) == 3 and statues() == 3, "loading the file puts its statues back (%d)" % statues())
				var z2 := Trophies.spot(Trophies.kinds().find("zippo"))
				check(g.level.get_cell(z2.x, z2.y, z2.z) == Level.GOLD_BLOCK, "and the gold pedestal")
				print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
				quit(1 if failed != "" else 0)
				return true
	return false
