extends SceneTree
## The BUMPER PARK at home: three pinball bumpers in a triangle (bumper.gd `home_spots`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bumperpark_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_bumperpark"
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
				var hb: Bumpers = g.home_bumpers
				check(hb != null and hb.list.size() == 3, "the home has its 3 BUMPERS (%d)" % (hb.list.size() if hb else -1))
				var L = g.leader()
				g.home.mode = ""
				var mid := Vector3.ZERO
				for c: Dictionary in hb.list:
					mid += c.pos / 3.0
					check(Bunny._free(g.level, c.pos), "every bumper is on free ground")
					check(c.pos.distance_to(g.home_cannon.spot) > 6.0 and c.pos.distance_to(g.sky_train.spot) > 6.0, "... away from the cannon and the SKY TRAIN")
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 8.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				for i in 3:
					var d: float = hb.list[i].pos.distance_to(hb.list[(i + 1) % 3].pos)
					check(absf(d - Bumpers.PARK_SIDE) < 0.05, "they stand in a triangle (%.2f)" % d)
				check(mid.distance_to(L.position) < 50.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				L.position = mid + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hb.step(1.0 / 60)
				check(hb.bounces == 0, "standing in the middle: nothing")
				var hearts0: int = g.hearts
				var c0: Dictionary = hb.list[0]
				L.position = c0.pos + (mid - c0.pos).normalized() * (Bumpers.R + L.hw + 0.2) + Vector3(0, 0.05, 0)
				hb.step(1.0 / 60)
				check(hb.bounces == 1 and g.hearts == hearts0, "run into one: BOING! (no hearts lost)")
				var to_mid: Vector3 = (mid - c0.pos).normalized()
				check(Vector3(L.vel.x, 0, L.vel.z).normalized().dot(to_mid) > 0.95 and L.vel.y > 0, "you're bounced back towards the other two")
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
