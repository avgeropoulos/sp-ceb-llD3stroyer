extends SceneTree
## The DOMINO RUN at home: a long row of dominoes to knock over (domino.gd `home_spot`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/dominorun_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_dominorun"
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
				var hd: Dominoes = g.home_dominoes
				check(hd != null and hd.rows.size() == 1 and hd.home_run, "the home has its DOMINO RUN")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var row: Dictionary = hd.rows[0]
				var n: int = Dominoes.HOME_N
				check(row.n == n and row.nodes.size() == n, "%d dominoes in the run" % n)
				var mid: Vector3 = hd.at(row, n / 2)
				for k in n:
					var a: Vector3 = hd.at(row, k)
					check(Bunny._free(g.level, a), "every domino stands on free ground")
					check(a.distance_to(g.home_cannon.spot) > 5.0 and a.distance_to(g.sky_train.spot) > 5.0, "... away from the cannon and the SKY TRAIN")
					for b: Dictionary in g.home_bumpers.list:
						check(a.distance_to(b.pos) > 4.0, "... away from the BUMPER PARK")
					for c: Dictionary in g.home_pucks.list:
						check(a.distance_to(c.home) > 4.0, "... and away from the PUCK POND")
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 7.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				check(mid.distance_to(L.position) < 70.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				var dir: Vector3 = row.dir
				L.position = (row.pos as Vector3) - dir * 5.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hd.step(1.0 / 60)
				check(hd.topples == 0, "nothing falls by itself")
				var coins0: int = g.coins
				# only half the run: no prize
				check(hd.push(row, n / 2, 1.0), "knock over the one in the middle")
				for i in int((Dominoes.NEXT * n + Dominoes.FALL + Dominoes.REST + Dominoes.UP) * 60) + 20:
					hd.step(1.0 / 60)
				check(hd.runs_done == 0 and g.coins == coins0 and row.state == "up", "half a run pays nothing, and they stand up again")
				# the whole run, by walking into the first one
				L.position = (row.pos as Vector3) - dir * (Dominoes.T * 0.5 + L.hw + 0.15) + Vector3(0, 0.05, 0)
				hd.step(1.0 / 60)
				check(row.state == "fall" and row.order.size() == n, "walk into the first one: the whole run goes")
				L.position = (row.pos as Vector3) - dir * 5.0 + Vector3(0, 0.05, 0)
				for i in int((Dominoes.NEXT * n + Dominoes.FALL) * 60) + 10:
					hd.step(1.0 / 60)
				check(hd.runs_done == 1 and g.coins == coins0 + Dominoes.HOME_PAY, "ALL DOWN! That pays %d coins (%d)" % [Dominoes.HOME_PAY, g.coins - coins0])
				for r in Dominoes.HOME_MAX + 1:
					for i in int((Dominoes.REST + Dominoes.UP) * 60) + 10:
						hd.step(1.0 / 60)
					hd.push(row, n - 1, -1.0)
					for i in int((Dominoes.NEXT * n + Dominoes.FALL) * 60) + 10:
						hd.step(1.0 / 60)
				check(hd.runs_done == Dominoes.HOME_MAX + 2, "it works from the other end too, every time (%d)" % hd.runs_done)
				check(g.coins == coins0 + Dominoes.HOME_PAY * Dominoes.HOME_MAX, "only the first %d pay (%d)" % [Dominoes.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
