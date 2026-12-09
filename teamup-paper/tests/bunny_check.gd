extends SceneTree
## NIBBLES THE GOLDEN BUNNY at home (bunny.gd): he waits on the grass, runs when you come
## close (never through blocks or off the plot), gets tired and stops, and catching him pays
## coins and gems once; a new chase comes with every world cleared.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bunny_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_bunny"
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
				var b: Bunny = g.bunny
				check(b != null and Bunny.waiting(g) == 1, "a new file has NIBBLES waiting at home")
				if b == null:
					step = 9
					return false
				check(b.pos.distance_to(g.leader().position) > 5.0 and b.pos.distance_to(g.leader().position) < 20.0, "a little way from the start")
				check(Bunny._free(g.level, b.pos), "standing in the open")
				var L = g.leader()
				# far away: he just sits there
				L.position = b.pos + Vector3(15, 0, 0)
				var p0 := b.pos
				for i in 60:
					b.step(1.0 / 60)
				check(b.state == "idle" and b.pos == p0, "he sits still when you're far away")
				# close: he runs away, staying on the ground and out of blocks
				L.position = b.pos + Vector3(3, 0, 0)
				var ran := 0.0
				var bad := ""
				for i in int(Bunny.RUN_TIME * 60) - 10:
					var before := b.pos
					L.position = b.pos + (L.position - b.pos).normalized() * 3.0   # (keep chasing)
					b.step(1.0 / 60)
					ran += before.distance_to(b.pos)
					if not Bunny._free(g.level, b.pos):
						bad = "he hopped into a block at %s" % b.pos
				check(bad == "", bad)
				check(b.state == "run" and ran > Bunny.SPEED0 * Bunny.RUN_TIME * 0.6, "he runs from you (%.1f blocks)" % ran)
				check(b.speed() > 5.6 and b.speed() < 5.6 * 1.55, "faster than a walk, slower than a sprint")
				# ... then he's out of breath
				for i in 30:
					L.position = b.pos + (L.position - b.pos).normalized() * 3.0
					b.step(1.0 / 60)
				check(b.state == "rest", "after a while he has to stop for a breath (%s)" % b.state)
				# flying doesn't count
				g.flying = true
				L.position = b.pos + Vector3(0.3, 0, 0)
				b.step(1.0 / 60)
				check(b.state != "caught", "no catching him while flying")
				g.flying = false
				var coins0: int = g.coins
				var em0: int = g.ores["emerald"]
				b.step(1.0 / 60)
				check(b.state == "caught" and g.bunny_caught == 1, "touching him catches him")
				check(g.coins == coins0 + 20 and g.ores["emerald"] == em0 + 2, "he pays coins and gems")
				b.catch()
				check(g.bunny_caught == 1 and g.coins == coins0 + 20, "only once")
				check(int(Saves.read(1).get("bunny_caught", 0)) == 1, "saved with the file")
				for i in 90:
					if is_instance_valid(b):
						b.step(1.0 / 60)
				step = 2
		2:
			check(g.bunny == null, "then he's gone")
			check(Bunny.waiting(g) == 0, "no more chases until a world is cleared")
			g.cleared_w["meadow"] = 1
			check(Bunny.waiting(g) == 1, "clearing a world brings him back")
			g.save_game(false)
			g.go("home", 1)
			f = 0
			step = 3
		3:
			if f > 20 and ready_in("home"):
				check(g.bunny != null and g.bunny.speed() > Bunny.SPEED0, "back at home he's waiting again, a little faster")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
