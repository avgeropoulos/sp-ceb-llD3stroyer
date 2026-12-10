extends SceneTree
## The KITE FAN at home: the fan blows a kite up high for coins (fan.gd `home_spot`, `add_kite`).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/kitefan_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_kitefan"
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
				var hf: Fans = g.home_fan
				check(hf != null and hf.list.size() == 1 and hf.home_fun and hf.kite != null, "the home has its KITE FAN")
				if failed != "":
					step = 2
					return false
				var L = g.leader()
				g.home.mode = ""
				var b: Dictionary = hf.list[0]
				var dir: Vector3 = b.dir
				var p0: Vector3 = b.pos
				check(hf.in_lane(b, Vector3(hf.kite.position.x, p0.y, hf.kite.position.z), 0.5), "the kite waits at the end of the fan's lane")
				for a: Vector3 in [p0, p0 + dir * 3.0, p0 + dir * 6.0, p0 + dir * Fans.REACH]:
					check(Bunny._free(g.level, a), "the fan and its lane are on free ground")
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
						check(a.distance_to(bb.pos) > 4.0 and a.distance_to(bb.pos + bb.dir * 5.0) > 3.5, "... away from the BUBBLE POP")
					for pb: Dictionary in g.home_puncher.list:
						for k in 8:
							check(a.distance_to(pb.pos + pb.dir * float(k)) > 3.5, "... away from the PUNCH BAG")
					for gb: Dictionary in g.home_gong.list:
						check(a.distance_to(gb.pos) > 4.0, "... and away from the LUCKY GONG")
				var mid: Vector3 = p0 + dir * 5.0
				for op: Vector3 in [PrizeWheel.spot(g.level), BombAlley.spot(g.level)[0], GoalKick.spot(g.level)[0], BopGame.spot(g.level)[0]]:
					check(mid.distance_to(op) > 8.0, "not on top of another game (%.1f)" % mid.distance_to(op))
				check(mid.distance_to(L.position) < 90.0, "not far from the house (%.1f)" % mid.distance_to(L.position))
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				L.vel = Vector3.ZERO
				for i in 60:
					hf.step(1.0 / 60)
				check(hf.blows == 0 and hf.kite_h < 0.01, "nothing happens by itself")
				var coins0: int = g.coins
				L.position = p0 - dir * 0.5 + Vector3(0, 0.05, 0)
				hf.step(1.0 / 60)
				check(hf.blows == 1, "touch the fan: it blows")
				L.position = p0 - dir * 7.0 + Vector3(0, 0.05, 0)
				for i in 30:
					hf.step(1.0 / 60)
				check(hf.kite_h > 0.5 and hf.kite_tops == 0 and g.coins == coins0, "the kite goes up (%.1f)" % hf.kite_h)
				for i in int(Fans.BLOW * 60):
					hf.step(1.0 / 60)
				check(hf.kite_tops == 1 and g.coins == coins0 + Fans.HOME_PAY, "UP HIGH! It pays %d coins (%d)" % [Fans.HOME_PAY, g.coins - coins0])
				for i in int(Fans.COOL * 60) + 10:
					hf.step(1.0 / 60)
				check(hf.kite_h < 0.5, "then the kite floats back down (%.1f)" % hf.kite_h)
				for r in Fans.HOME_MAX + 1:
					check(hf.blow(b), "it blows again")
					for i in int((Fans.BLOW + Fans.COOL) * 60) + 10:
						hf.step(1.0 / 60)
				check(hf.kite_tops == Fans.HOME_MAX + 2, "it works every time (%d)" % hf.kite_tops)
				check(g.coins == coins0 + Fans.HOME_PAY * Fans.HOME_MAX, "only the first %d pay (%d)" % [Fans.HOME_MAX, g.coins - coins0])
				step = 2
		2:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
