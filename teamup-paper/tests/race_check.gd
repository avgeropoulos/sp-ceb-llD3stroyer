extends SceneTree
## ZIPPY THE SPEEDY TURTLE at home (race.gd): he waits by the START flag, touching him starts
## a countdown, he runs a real way (never through blocks) to the FINISH flag; getting there
## first pays once per race and makes him faster; losing pays nothing.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/race_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_race"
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
				var r: Race = g.race
				check(r != null and r.state == "idle", "ZIPPY waits at home")
				if r == null:
					step = 9
					return false
				var L = g.leader()
				check(r.path.size() > 40, "there's a long way to the finish (%d steps)" % r.path.size())
				check(r.start.distance_to(L.position) < 20.0 and r.start.distance_to(Bunny.spot(g.level)) > 3.0, "the start is near the door, not on NIBBLES")
				var bad := ""
				for i in r.path.size():
					if not Bunny._free(g.level, r.path[i]):
						bad = "the way goes through a block at %s" % r.path[i]
					if i > 0 and (absf(r.path[i].y - r.path[i - 1].y) > 1.1 or r.path[i].distance_to(r.path[i - 1]) > 1.6):
						bad = "the way jumps at %s" % r.path[i]
				check(bad == "", bad)
				check(r.flag.visible and r.flag.position == r.finish and r.marks.get_child_count() >= 5, "a FINISH flag and little flags on the way")
				# far away: nothing happens
				L.position = r.start + Vector3(8, 0, 0)
				for i in 30:
					r.step(1.0 / 60)
				check(r.state == "idle", "he waits until you touch him")
				# touch him: countdown, both held on the line
				L.position = r.start + Vector3(0.5, 0, 0)
				r.step(1.0 / 60)
				check(r.state == "count", "touching him starts the countdown (%s)" % r.state)
				L.position.x += 5.0
				r.step(1.0 / 60)
				check(absf(L.position.x - r.start.x) < 1.5 and r.pos == r.start, "nobody leaves before GO")
				for i in int(Race.COUNT * 60) + 2:
					r.step(1.0 / 60)
				check(r.state == "race", "then GO!")
				# he runs; you stand still: he wins, no prize
				var coins0: int = g.coins
				var n := 0
				while r.state == "race" and n < 3000:
					var before := r.pos
					r.step(1.0 / 60)
					n += 1
					if r.pos.distance_to(before) > r.speed() / 60.0 * 1.6:
						bad = "he teleported at %s" % r.pos
				check(bad == "", bad)
				check(r.state == "lost" and g.coins == coins0 and g.zippy_wins == 0, "he gets there first: no prize (%s)" % r.state)
				var secs := n / 60.0
				check(secs > 6.0 and secs < 20.0, "the race takes a while but not forever (%.1f s)" % secs)
				for i in int(Race.AFTER * 60) + 5:
					r.step(1.0 / 60)
				check(r.state == "idle" and r.pos == r.start, "he walks back to the start")
				r.step(1.0 / 60)
				check(r.state == "idle", "no new race until you step away")
				# step away, come back, and this time get to the flag first
				L.position = r.start + Vector3(6, 0, 0)
				r.step(1.0 / 60)
				L.position = r.start + Vector3(0.5, 0, 0)
				r.step(1.0 / 60)
				check(r.state == "count", "a rematch")
				for i in int(Race.COUNT * 60) + 2:
					r.step(1.0 / 60)
				g.flying = true
				r.step(1.0 / 60)
				check(r.state == "lost", "flying loses the race")
				g.flying = false
				for i in int(Race.AFTER * 60) + 5:
					r.step(1.0 / 60)
				L.position = r.start + Vector3(6, 0, 0)
				r.step(1.0 / 60)
				L.position = r.start + Vector3(0.5, 0, 0)
				r.step(1.0 / 60)
				for i in int(Race.COUNT * 60) + 2:
					r.step(1.0 / 60)
				var v0 := r.speed()
				var gold0: int = g.ores["gold"]
				L.position = r.finish + Vector3(0.5, 0, 0)
				r.step(1.0 / 60)
				check(r.state == "won" and g.zippy_wins == 1, "reaching the flag first wins")
				check(g.coins == coins0 + 30 and g.ores["gold"] == gold0 + 2, "he pays coins and gold")
				r.step(1.0 / 60)
				check(g.coins == coins0 + 30, "only once")
				check(r.speed() > v0 and r.speed() < 8.7, "next time he's faster, but a sprint still beats him")
				check(int(Saves.read(1).get("zippy_wins", 0)) == 1, "saved with the file")
				g.zippy_wins = 30
				check(r.speed() == Race.SPEED_MAX and Race.prize(30).coins == 15, "he tops out, and then pays a little")
				# wall him in: no race, no crash
				g.zippy_wins = 1
				for i in int(Race.AFTER * 60) + 5:
					r.step(1.0 / 60)
				for dx in range(-2, 3):
					for dz in range(-2, 3):
						if maxi(absi(dx), absi(dz)) == 2:
							for dy in 3:
								g.level.set_cell(floori(r.start.x) + dx, floori(r.start.y) + dy, floori(r.start.z) + dz, Level.STONE)
				check(not r.plan() and r.path.is_empty(), "walled in: there's no way")
				L.position = r.start + Vector3(0.5, 0, 0)
				r.away = false
				r.step(1.0 / 60)
				check(r.state == "idle", "... so no race starts")
				step = 9
		9:
			if failed == "":
				print("TEST PASSED: ZIPPY races to the flag")
				quit(0)
			else:
				print("TEST FAILED: " + failed)
				quit(1)
			return true
	return false
