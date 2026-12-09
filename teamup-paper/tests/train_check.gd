extends SceneTree
## World 31 TRAIN TOWN: stations, water towers, wagons, signals, TRAIN LEVERS (train.gd) that
## send a toy train down a track, and STEAM KRAG, who is TOO HEAVY until a train bonks him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/train_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "train"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Trains, n: int) -> void:
	for i in n:
		h.step(1.0 / 60)


func dummy(at: Vector3) -> Foe:
	var x := Foe.new()
	g.level.add_child(x)
	x.init(g.level, "grumbler", at)
	x.position = at
	x.set_meta("spawn", -1)
	g.foes.append(x)
	return x


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		if f > 3000:
			print("TEST FAILED: never started")
			quit(1)
			return true
		return false
	g.process_mode = Node.PROCESS_MODE_DISABLED
	var lv: Level = g.level
	check(lv.world == "train" and Worlds.INFO.train.name.contains("TRAIN TOWN"), "the world is TRAIN TOWN")
	check(Worlds.ORDER[-1] == "train" and Worlds.INFO.train.after == "splash", "it comes after SPLASH PARK")
	check(Bosses.for_world("train") == "steamkrag", "its boss is STEAM KRAG")
	for pic in ["steamkrag_1", "steamkrag_2", "steamkrag_attack", "steamkrag_hurt", "steamkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.stations >= 3, "stations (%d)" % lv.stations)
	check(lv.water_towers >= 4, "water towers (%d)" % lv.water_towers)
	check(lv.wagons >= 4, "parked wagons (%d)" % lv.wagons)
	check(lv.signals >= 8, "signals (%d)" % lv.signals)
	check(lv.train_spots.size() >= 5, "TRAIN LEVERS (%d)" % lv.train_spots.size())
	var h: Trains = g.trains
	check(h != null and h.list.size() == lv.train_spots.size(), "a lever for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos), "every lever is on free ground")
		for k in range(1, int(p.len)):
			var q: Vector3 = p.pos + p.dir * k
			check(absi(lv.ground_at(int(floor(q.x)), int(floor(q.z))) - int(p.pos.y)) == 0, "its track is flat")
	# ---------------- a lever out in the town
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	var dir: Vector3 = c0.dir
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 24.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = at + Vector3(-dir.z, 0, dir.x) * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(c0.state == "ready" and h.pulls == 0 and not c0.train.visible, "nothing happens by itself")
	var on_track := dummy(at + dir * 7.0 + Vector3(0, 0.01, 0))
	var beside := dummy(at + dir * 7.0 + Vector3(-dir.z, 0, dir.x) * (Trains.HALF_W + 2.0) + Vector3(0, 0.01, 0))
	var hp_d: int = on_track.hp
	var hp_f: int = beside.hp
	var hearts0: int = g.hearts
	lead.position = at + Vector3(0.2, 0.05, 0.1)
	tick(h, 2)
	check(h.pulls == 1 and c0.state == "run" and c0.train.visible, "touch the lever: TOOT TOOT! The train comes out")
	tick(h, int(Trains.RUN * 60) + 3)
	check(h.run_over == 1 and (on_track.hp < hp_d or on_track.dying >= 0), "a bad guy on the track is bonked")
	check(beside.hp == hp_f and beside.dying < 0, "... one beside the track is not")
	check(c0.state == "rest" and not c0.train.visible, "then the train is gone and the lever rests")
	check(g.hearts == hearts0, "it never hurts you")
	check(c0.node.position.distance_to(at) < 0.001, "the lever never moves")
	tick(h, 30)
	check(h.pulls == 1, "it doesn't go again while it rests")
	lead.position = at + Vector3(-dir.z, 0, dir.x) * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Trains.REST * 60) + 5)
	check(c0.state == "ready", "then it's ready again")
	g.invincible = true
	# ---------------- STEAM KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "steamkrag":
			k = x
	check(k != null and k.is_boss, "STEAM KRAG should be in his yard")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.list.size()
		k.position = mid + Vector3(0, 0, -2)
		lead.position = mid + Vector3(0, 0, 3)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 TRAIN LEVERS in his yard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.train
			check(ar.grow(-1.0).has_point(Vector2(t.pos.x, t.pos.z)), "the levers are inside his yard")
			var end: Vector3 = t.pos + t.dir * t.len
			check(ar.grow(0.5).has_point(Vector2(end.x, end.z)), "the tracks stay inside his yard")
			check(absf((t.pos + t.dir * (t.len * 0.5 + 0.5) - mid).length()) < 1.5, "every track crosses the middle")
		check(k.armoured(), "he's TOO HEAVY")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.bonks == 0, "hits do nothing")
		# a train runs while he's off its track: nothing
		var t0: Dictionary = k.lamps[0].train
		var d0: Vector3 = t0.dir
		k.position = t0.pos + d0 * 6.0 + Vector3(-d0.z, 0, d0.x) * (Trains.HALF_W + k.hw + 3.0) + Vector3(0, 0.05, 0)
		lead.position = mid + Vector3(0, 30, 0)
		h.pull(t0)
		tick(h, int(Trains.RUN * 60) + 3)
		check(k.bonks == 0 and k.armoured(), "a train on another track does nothing")
		# ... and one down the track he's standing on
		var t1: Dictionary = k.lamps[1].train
		k.position = t1.pos + t1.dir * 6.0 + Vector3(0, 0.05, 0)
		k.state = "walk"
		h.pull(t1)
		tick(h, int(Trains.RUN * 60) + 3)
		check(k.bonks == 1 and h.boss_hits == 1 and not k.armoured() and k.state == "lit" and k.harmless, "the train on his track: BONK! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's bonked (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.TRAIN_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
