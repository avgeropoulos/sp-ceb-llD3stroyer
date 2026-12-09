extends SceneTree
## The SKY TRAIN at home (skytrain.gd): walk into the train at its station and it carries you
## round a loop in the sky; JUMP hops off; a whole lap pays coins.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/skytrain_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_skytrain"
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
				var st: SkyTrain = g.sky_train
				check(st != null, "the home has its SKY TRAIN")
				var L = g.leader()
				g.home.mode = ""
				check(Bunny._free(g.level, st.spot), "the station is on free ground")
				check(st.spot.distance_to(g.home_cannon.spot) >= 8.0, "... away from the HOME CANNON (%.1f)" % st.spot.distance_to(g.home_cannon.spot))
				check(st.spot.distance_to(L.position) < 45.0, "... and not far from the house (%.1f)" % st.spot.distance_to(L.position))
				check(st.at_u(0.0).distance_to(st.spot) < 0.01, "the track starts at the station")
				var low := 99.0
				var top := -99.0
				for i in SkyTrain.N:
					var p: Vector3 = st.at_u(float(i) / SkyTrain.N)
					var gnd: float = g.level.ground_below(p.x, p.z, g.level.sy - 1.0)
					low = minf(low, p.y - gnd)
					top = maxf(top, p.y - st.spot.y)
					check(p.x > 2 and p.z > 2 and p.x < g.level.sx - 2 and p.z < g.level.sz - 2, "the loop stays over the home world")
				check(low > -0.01, "the track never goes through a hill (%.1f)" % low)
				check(top >= SkyTrain.HIGH - 0.5, "it climbs high in the sky (%.1f)" % top)
				# nothing moves by itself
				var p0: Vector3 = st.train.position
				L.position = st.spot + Vector3(9, 0.05, 0)
				for i in 120:
					st.step(1.0 / 60)
				check(not st.riding and st.train.position.distance_to(p0) < 0.001, "it waits at the station")
				# all aboard
				var hearts0: int = g.hearts
				var coins0: int = g.coins
				L.position = st.spot + Vector3(0.3, 0.05, 0.2)
				L.vel = Vector3.ZERO
				st.step(1.0 / 60)
				check(st.riding, "walk in: all aboard!")
				for i in int(SkyTrain.LAP * 0.5 * 60):
					st.step(1.0 / 60)
				check(st.riding and L.position.y - st.spot.y > SkyTrain.HIGH - 1.0, "half way round you're high in the sky (%.1f)" % (L.position.y - st.spot.y))
				check(L.position.distance_to(st.seat()) < 0.01 and L.vel.length() < 0.01, "you sit on the train")
				check(Vector2(L.position.x - st.spot.x, L.position.z - st.spot.z).length() > SkyTrain.R, "... on the far side of the loop")
				for i in int(SkyTrain.LAP * 0.5 * 60) + 5:
					st.step(1.0 / 60)
				check(not st.riding and st.laps == 1, "a whole lap brings you back")
				check(g.coins == coins0 + SkyTrain.LAP_COINS, "... and pays %d coins (%d)" % [SkyTrain.LAP_COINS, g.coins - coins0])
				check(L.position.distance_to(st.spot) < 4.0 and absf(L.position.y - st.spot.y) < 1.0, "you get off at the station")
				check(st.train.position.distance_to(st.spot) < 0.01, "the train's parked again")
				check(g.hearts == hearts0, "it never hurts")
				st.step(1.0 / 60)
				check(not st.riding, "it doesn't grab you straight back")
				# hop off half way
				st.cool = 0.0
				L.position = st.spot + Vector3(0.2, 0.05, 0.1)
				st.step(1.0 / 60)
				check(st.riding, "aboard again")
				for i in 200:
					st.step(1.0 / 60)
				g.jump_pressed = true
				st.step(1.0 / 60)
				g.jump_pressed = false
				check(not st.riding and st.hops == 1 and L.vel.y > 5.0, "JUMP: you hop off")
				var here: Vector3 = L.position
				for i in 600:
					st.step(1.0 / 60)
				check(L.position.distance_to(here) < 0.01, "the train lets go of you")
				check(not st.rolling and st.train.position.distance_to(st.spot) < 0.01, "the empty train rolls home by itself")
				check(g.coins == coins0 + SkyTrain.LAP_COINS, "no coins for half a lap")
				# not while you're building
				st.cool = 0.0
				g.home.mode = "build"
				L.position = st.spot + Vector3(0.2, 0.05, 0.1)
				st.step(1.0 / 60)
				check(not st.riding, "not while you're in BUILD")
				g.home.mode = ""
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
