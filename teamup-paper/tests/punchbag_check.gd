extends SceneTree
## The PUNCH BAG at home: a punch box that punches a swinging bag for coins (punchbox.gd `home_spot`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/punchbag_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_punchbag"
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
				var hp: PunchBoxes = g.home_puncher
				check(hp != null and hp.list.size() == 1 and hp.home_fun and hp.bag != null, "the home has its PUNCH BAG")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var b: Dictionary = hp.list[0]
				var dir: Vector3 = b.dir
				var p0: Vector3 = b.pos
				check(hp.in_lane(b, Vector3(hp.bag.position.x, p0.y, hp.bag.position.z), 0.5), "the bag hangs at the end of the glove's lane")
				for a: Vector3 in [p0, p0 + dir * 3.0, p0 + dir * 6.0, p0 + dir * PunchBoxes.REACH]:
					check(Bunny._free(g.level, a), "the box and its lane are on free ground")
					check(a.distance_to(g.home_cannon.spot) > 5.0 and a.distance_to(g.sky_train.spot) > 5.0, "... away from the cannon and the SKY TRAIN")
					for bp: Dictionary in g.home_bumpers.list:
						check(a.distance_to(bp.pos) > 4.0, "... away from the BUMPER PARK")
					for c: Dictionary in g.home_pucks.list:
						check(a.distance_to(c.home) > 4.0, "... away from the PUCK POND")
					for r: Dictionary in g.home_dominoes.rows:
						for k in int(r.n):
							check(a.distance_to(g.home_dominoes.at(r, k)) > 3.5, "... away from the DOMINO RUN")
					for s: Dictionary in g.home_seesaws.saws:
						check(a.distance_to(s.pos) > 4.0 and a.distance_to(g.home_seesaws.landing(s)) > 4.0, "... away from the SEESAW TOSS")
					for bb: Dictionary in g.home_bubbler.list:
						check(a.distance_to(bb.pos) > 4.0 and a.distance_to(bb.pos + bb.dir * 5.0) > 3.5, "... and away from the BUBBLE POP")
				var mid: Vector3 = p0 + dir * 4.0
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 7.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				check(mid.distance_to(L.position) < 80.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				var all_t: float = PunchBoxes.WIND + PunchBoxes.OUT + PunchBoxes.HOLD + PunchBoxes.BACK
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hp.step(1.0 / 60)
				check(hp.punches == 0 and hp.bag_hits == 0, "nothing happens by itself")
				var coins0: int = g.coins
				L.position = p0 - dir * 0.5 + Vector3(0, 0.05, 0)
				hp.step(1.0 / 60)
				check(hp.punches == 1, "touch the box: it winds up")
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				for i in int((PunchBoxes.WIND + PunchBoxes.OUT) * 60) + 3:
					hp.step(1.0 / 60)
				check(hp.bag_hits == 1 and g.coins == coins0 + PunchBoxes.HOME_PAY, "POW! The bag pays %d coins (%d)" % [PunchBoxes.HOME_PAY, g.coins - coins0])
				for i in 20:
					hp.step(1.0 / 60)
				check(hp.bag.rotation.length() > 0.02, "the bag swings")
				for r in PunchBoxes.HOME_MAX + 1:
					for i in int((all_t + PunchBoxes.COOL) * 60) + 10:
						hp.step(1.0 / 60)
					hp.punch(b)
					for i in int((PunchBoxes.WIND + PunchBoxes.OUT) * 60) + 3:
						hp.step(1.0 / 60)
				check(hp.bag_hits == PunchBoxes.HOME_MAX + 2, "it works every time (%d)" % hp.bag_hits)
				check(g.coins == coins0 + PunchBoxes.HOME_PAY * PunchBoxes.HOME_MAX, "only the first %d pay (%d)" % [PunchBoxes.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
