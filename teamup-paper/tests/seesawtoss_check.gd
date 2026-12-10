extends SceneTree
## The SEESAW TOSS at home: a seesaw that flings its ball into a basket (seesaw.gd `home_spot`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/seesawtoss_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_seesawtoss"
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
				var hs: Seesaws = g.home_seesaws
				check(hs != null and hs.saws.size() == 1 and hs.home_toss and hs.basket != null, "the home has its SEESAW TOSS")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var s: Dictionary = hs.saws[0]
				var dir: Vector3 = s.dir
				var land: Vector3 = hs.landing(s)
				check(hs.basket.position.distance_to(land) < 0.01, "the basket is where the ball comes down")
				for a: Vector3 in [s.pos, hs.high_end(s), land, (s.pos as Vector3) + dir * 5.0]:
					check(Bunny._free(g.level, a), "the seesaw, the basket and the strip between are on free ground")
					check(a.distance_to(g.home_cannon.spot) > 5.0 and a.distance_to(g.sky_train.spot) > 5.0, "... away from the cannon and the SKY TRAIN")
					for b: Dictionary in g.home_bumpers.list:
						check(a.distance_to(b.pos) > 4.0, "... away from the BUMPER PARK")
					for c: Dictionary in g.home_pucks.list:
						check(a.distance_to(c.home) > 4.0, "... away from the PUCK POND")
					for r: Dictionary in g.home_dominoes.rows:
						for k in int(r.n):
							check(a.distance_to(g.home_dominoes.at(r, k)) > 4.0, "... and away from the DOMINO RUN")
				var mid: Vector3 = (s.pos as Vector3) + dir * 4.0
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 7.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				check(mid.distance_to(L.position) < 70.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				L.position = (s.pos as Vector3) - dir * 7.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hs.step(1.0 / 60)
				check(hs.launches == 0, "nothing happens by itself")
				var coins0: int = g.coins
				L.position = hs.high_end(s) + Vector3(0, 1.2, 0)
				L.vel = Vector3(0, -4, 0)
				hs.step(1.0 / 60)
				check(hs.launches == 1 and s.state == "fly", "jump on the high end: the ball flies")
				check((s.to as Vector3).distance_to(land) < 0.01, "... straight at the basket")
				L.position = (s.pos as Vector3) - dir * 7.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in int(Seesaws.FLY * 60) + 4:
					hs.step(1.0 / 60)
				check(hs.tosses == 1 and g.coins == coins0 + Seesaws.HOME_PAY, "SWISH! That pays %d coins (%d)" % [Seesaws.HOME_PAY, g.coins - coins0])
				for r in Seesaws.HOME_MAX + 1:
					for i in int(Seesaws.REST * 60) + 10:
						hs.step(1.0 / 60)
					hs.launch(s)
					for i in int(Seesaws.FLY * 60) + 4:
						hs.step(1.0 / 60)
				check(hs.tosses == Seesaws.HOME_MAX + 2, "it works every time (%d)" % hs.tosses)
				check(g.coins == coins0 + Seesaws.HOME_PAY * Seesaws.HOME_MAX, "only the first %d pay (%d)" % [Seesaws.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
