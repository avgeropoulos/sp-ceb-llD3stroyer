extends SceneTree
## The BUBBLE POP at home: a blower whose PRIZE BUBBLES you pop for coins (bubbler.gd `home_spot`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bubblepop_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_bubblepop"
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
				var hb: Bubblers = g.home_bubbler
				check(hb != null and hb.list.size() == 1 and hb.home_fun, "the home has its BUBBLE POP")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var b: Dictionary = hb.list[0]
				var dir: Vector3 = b.dir
				var p0: Vector3 = b.pos
				for a: Vector3 in [p0, p0 + dir * 3.0, p0 + dir * 6.0, p0 + dir * Bubblers.REACH]:
					check(Bunny._free(g.level, a), "the blower and its lane are on free ground")
					check(a.distance_to(g.home_cannon.spot) > 5.0 and a.distance_to(g.sky_train.spot) > 5.0, "... away from the cannon and the SKY TRAIN")
					for bp: Dictionary in g.home_bumpers.list:
						check(a.distance_to(bp.pos) > 4.0, "... away from the BUMPER PARK")
					for c: Dictionary in g.home_pucks.list:
						check(a.distance_to(c.home) > 4.0, "... away from the PUCK POND")
					for r: Dictionary in g.home_dominoes.rows:
						for k in int(r.n):
							check(a.distance_to(g.home_dominoes.at(r, k)) > 3.5, "... away from the DOMINO RUN")
					for s: Dictionary in g.home_seesaws.saws:
						check(a.distance_to(s.pos) > 4.0 and a.distance_to(g.home_seesaws.landing(s)) > 4.0, "... and away from the SEESAW TOSS")
				var mid: Vector3 = p0 + dir * 5.0
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 7.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				check(mid.distance_to(L.position) < 75.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hb.step(1.0 / 60)
				check(hb.blows == 0 and hb.prizes.is_empty(), "nothing happens by itself")
				var coins0: int = g.coins
				L.position = p0 - dir * 0.5 + Vector3(0, 0.05, 0)
				hb.step(1.0 / 60)
				check(hb.blows == 1 and hb.prizes.size() == Bubblers.HOME_N, "touch it: %d PRIZE BUBBLES float out (%d)" % [Bubblers.HOME_N, hb.prizes.size()])
				for pr: Dictionary in hb.prizes:
					check(hb.in_fan(b, Vector3(pr.pos.x, p0.y, pr.pos.z), 0.5), "... all in its lane")
				check(g.coins == coins0, "they pay nothing until you pop them")
				var first: Vector3 = hb.prizes[0].pos
				L.position = Vector3(first.x, p0.y + 0.05, first.z)
				hb.step(1.0 / 60)
				check(hb.pops == 1 and hb.prizes.size() == Bubblers.HOME_N - 1 and g.coins == coins0 + Bubblers.HOME_PAY, "walk into one: POP! +%d coin" % Bubblers.HOME_PAY)
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				for i in int(Bubblers.HOME_LAST * 60) + 5:
					hb.step(1.0 / 60)
				check(hb.prizes.is_empty() and hb.pops == 1, "the others float away after a while")
				# pop lots: only the first HOME_MAX pay
				for r in 5:
					for i in int(Bubblers.COOL * 60) + 5:
						hb.step(1.0 / 60)
					check(hb.blow(b), "blow again")
					for pr: Dictionary in hb.prizes.duplicate():
						L.position = Vector3(pr.pos.x, p0.y + 0.05, pr.pos.z)
						hb.step(1.0 / 60)
					L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
					for i in int(Bubblers.BLOW * 60) + 5:
						hb.step(1.0 / 60)
				check(hb.pops == 1 + 5 * Bubblers.HOME_N, "every bubble pops (%d)" % hb.pops)
				check(g.coins == coins0 + Bubblers.HOME_PAY * Bubblers.HOME_MAX, "only the first %d pay (%d)" % [Bubblers.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
