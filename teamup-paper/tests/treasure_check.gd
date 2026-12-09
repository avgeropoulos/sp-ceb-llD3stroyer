extends SceneTree
## BURIED TREASURE at home (treasure.gd): a new file has 2 X marks out in the open; standing
## on one digs it up (a ground pound at once) and pays coins and ores once; every star buries
## one more, at most 3 are out, and what's dug is saved.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/treasure_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_treasure"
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
				var t: Treasure = g.treasure
				check(t != null and Treasure.waiting(g) == 2 and t.spots.size() == 2, "a new file has 2 X marks")
				if t == null or t.spots.size() < 2:
					step = 9
					return false
				var L = g.leader()
				for s in t.spots:
					check(Bunny._free(g.level, s.pos), "an X lies in the open")
					check(s.pos.distance_to(g.race.start) > 3.5, "not under ZIPPY")
				check(t.spots[0].pos.distance_to(t.spots[1].pos) > 7.0, "they're apart")
				# standing somewhere else: nothing
				L.position = t.spots[0].pos + Vector3(4, 0, 0)
				L.on_floor = true
				for i in 120:
					t.step(1.0 / 60)
				check(t.spots.size() == 2 and g.treasure_dug == 0, "you have to stand on it")
				# on the X: it takes a moment
				var p0: Dictionary = Treasure.prize(int(t.spots[0].n))
				var coins0: int = g.coins
				var ores0: Dictionary = g.ores.duplicate()
				L.position = t.spots[0].pos + Vector3(0.3, 0, 0)
				for i in 30:
					L.on_floor = true
					t.step(1.0 / 60)
				check(g.treasure_dug == 0 and t.dig_t > 0.3, "digging takes a moment")
				for i in int(Treasure.DIG_TIME * 60):
					L.on_floor = true
					t.step(1.0 / 60)
				check(g.treasure_dug == 1 and t.spots.size() == 1, "then the chest comes up")
				check(g.coins == coins0 + int(p0.coins), "it pays its coins")
				var paid := 0
				for k in Hud.ORES:
					check(g.ores[k] == int(ores0[k]) + int(p0.get(k, 0)), "... and its %s" % k)
					paid += int(p0.get(k, 0))
				check(paid >= 3, "every chest has ore in it")
				check(int(Saves.read(1).get("treasure_dug", 0)) == 1, "saved with the file")
				# a ground pound digs at once
				check(not t.pound(t.spots[0].pos + Vector3(5, 0, 0)), "a pound somewhere else does nothing")
				check(t.pound(t.spots[0].pos) and g.treasure_dug == 2 and t.spots.is_empty(), "a ground pound on the X digs it up at once")
				check(Treasure.waiting(g) == 0, "no more until you win a star")
				# stars bury more, at most 3 are out
				g.stars_w["meadow"] = [0, 1, 2, 3, 4]
				check(Treasure.waiting(g) == 5, "5 stars: 5 more")
				t.refill()
				check(t.spots.size() == Treasure.SHOWN, "3 are out at a time")
				var ns := {}
				for s in t.spots:
					ns[int(s.n)] = true
				check(ns.size() == 3 and ns.has(2) and ns.has(3) and ns.has(4), "they're the next three")
				check(t.pound(t.spots[1].pos) and t.spots.size() == 3, "dig one and the next appears")
				# the prizes: gems in every other chest, a big one every fifth
				var gems := 0
				for n in 10:
					var p: Dictionary = Treasure.prize(n)
					check(int(p.coins) >= 15, "coins in chest %d" % n)
					if p.has("diamond") or p.has("emerald") or p.has("ruby"):
						gems += 1
				check(gems >= 5 and int(Treasure.prize(4).coins) >= 55, "gems in half of them, a big chest every fifth")
				step = 9
		9:
			if failed == "":
				print("TEST PASSED: buried treasure at home")
				quit(0)
			else:
				print("TEST FAILED: " + failed)
				quit(1)
			return true
	return false
