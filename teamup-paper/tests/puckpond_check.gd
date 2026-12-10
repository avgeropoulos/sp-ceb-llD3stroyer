extends SceneTree
## The PUCK POND at home: two pucks and a hockey goal (puck.gd `home_spots`, `add_goal`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/puckpond_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_puckpond"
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
				var hp: Pucks = g.home_pucks
				check(hp != null and hp.list.size() == 2 and hp.goals.size() == 1, "the home has 2 PUCKS and a goal")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var gp: Vector3 = hp.goals[0].pos
				for c: Dictionary in hp.list:
					check(hp.room(c.home), "every puck is on free ground")
					check(c.home.distance_to(g.home_cannon.spot) > 6.0 and c.home.distance_to(g.sky_train.spot) > 6.0, "... away from the cannon and the SKY TRAIN")
					for b: Dictionary in g.home_bumpers.list:
						check(c.home.distance_to(b.pos) > 6.0, "... and away from the BUMPER PARK")
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(gp.distance_to(op) > 7.0, "not on top of another game (%.1f)" % gp.distance_to(op))
				check(gp.distance_to(L.position) < 60.0, "not far from the house (%.1f)" % gp.distance_to(L.position))
				L.position = gp + Vector3(8, 0.05, 8)
				L.vel = Vector3.ZERO
				for i in 60:
					hp.step(1.0 / 60)
				check(hp.pushes == 0 and hp.goals_scored == 0, "nothing moves by itself")
				# a miss: pushed sideways
				var c0: Dictionary = hp.list[0]
				var coins0: int = g.coins
				check(hp.push(c0, Vector3.LEFT), "push a puck the wrong way")
				for i in 200:
					hp.step(1.0 / 60)
				check(hp.goals_scored == 0 and g.coins == coins0, "a miss is no goal")
				for i in int(Pucks.HOME_T * 60) + 30:
					hp.step(1.0 / 60)
				check(c0.state == "rest" and c0.at.distance_to(c0.home) < 0.01, "the puck comes back")
				# run into it from behind: it slides at the goal
				var aim: Vector3 = (gp - c0.home)
				aim.y = 0
				aim = aim.normalized()
				L.position = c0.home - aim * (Pucks.R + L.hw + 0.2) + Vector3(0, 0.05, 0)
				hp.step(1.0 / 60)
				check(c0.state == "slide" and c0.dir.dot(aim) > 0.99, "run into it: it slides straight at the goal")
				L.position = gp + Vector3(8, 0.05, 8)
				for i in 120:
					hp.step(1.0 / 60)
				check(hp.goals_scored == 1, "GOAL!")
				check(g.coins == coins0 + Pucks.GOAL_PAY, "a goal pays %d coins (%d)" % [Pucks.GOAL_PAY, g.coins - coins0])
				check(c0.state == "rest" and c0.at.distance_to(c0.home) < 0.01, "and the puck is back on its spot")
				for k in Pucks.GOAL_MAX + 2:
					for i in 30:
						hp.step(1.0 / 60)
					hp.push(c0, aim)
					for i in 120:
						hp.step(1.0 / 60)
				check(hp.goals_scored == Pucks.GOAL_MAX + 3, "every shot on target is a goal (%d)" % hp.goals_scored)
				check(g.coins == coins0 + Pucks.GOAL_PAY * Pucks.GOAL_MAX, "only the first %d pay (%d)" % [Pucks.GOAL_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
