extends SceneTree
## World 28 TICK TOCK TOWN: clock towers, giant gears, bells, hourglasses, STOP CLOCKS
## (stopclock.gd), and CLOCK KRAG, who DODGES every hit until you stop time.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/clock_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "clock"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: StopClocks, n: int) -> void:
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
	check(lv.world == "clock" and Worlds.INFO.clock.name.contains("TICK TOCK"), "the world is TICK TOCK TOWN")
	check(Worlds.ORDER[-1] == "clock" and Worlds.INFO.clock.after == "hive", "it comes after HONEY HIVE HILLS")
	check(Bosses.for_world("clock") == "clockkrag", "its boss is CLOCK KRAG")
	for pic in ["clockkrag_1", "clockkrag_2", "clockkrag_attack", "clockkrag_hurt", "clockkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.clock_towers >= 3, "clock towers (%d)" % lv.clock_towers)
	check(lv.gears >= 3, "giant gears (%d)" % lv.gears)
	check(lv.bells >= 3, "bells (%d)" % lv.bells)
	check(lv.hourglasses >= 4, "hourglasses (%d)" % lv.hourglasses)
	check(lv.clock_spots.size() >= 4, "STOP CLOCKS (%d)" % lv.clock_spots.size())
	var h: StopClocks = g.clocks
	check(h != null and h.list.size() == lv.clock_spots.size(), "a clock for every spot")
	var lead = g.leader()
	g.invincible = true
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos), "every clock stands on free ground")
	# ---------------- a clock out in the town
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < StopClocks.REACH + 5.0:
			g.foes.erase(x)
			x.queue_free()
	var d1 := dummy(at + Vector3(6, 0.01, 2))
	var far := dummy(at + Vector3(StopClocks.REACH + 8.0, 0.01, 0))
	lead.position = at + Vector3(3, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 10)
	check(h.stops == 0 and d1.stuck_t <= 0, "nothing happens until you touch it")
	lead.position = at + Vector3(0.4, 0.05, 0.2)
	tick(h, 1)
	check(h.stops == 1 and h.left > 0, "touch it: TIME STOP!")
	check(d1.stuck_t > 0 and d1.time_stop and h.frozen == 1, "a bad guy near you is FROZEN")
	check(far.stuck_t <= 0, "... one far away is not")
	var dp: Vector3 = d1.position
	d1.vel = Vector3(3, 0, 0)
	d1.tick(1.0 / 60, g)
	check(d1.harmless and d1.position.distance_to(dp) < 0.01 and d1.vel.length() < 0.01, "frozen: it can't move or hurt you")
	check(c0.wait > 0, "the clock winds itself up")
	tick(h, 30)
	check(h.stops == 1, "... and can't be used meanwhile")
	for i in int(StopClocks.FREEZE * 60) + 2:
		d1.tick(1.0 / 60, g)
	check(d1.stuck_t <= 0 and not d1.harmless and not d1.time_stop, "then time starts again")
	lead.position = at + Vector3(5, 0.05, 0)
	tick(h, int(StopClocks.REST * 60) + 5)
	check(c0.wait <= 0, "the clock is ready again")
	lead.position = at + Vector3(0.4, 0.05, 0.2)
	tick(h, 1)
	check(h.stops == 2 and d1.stuck_t > 0, "... and stops time once more")
	# ---------------- CLOCK KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "clockkrag":
			k = x
	check(k != null and k.is_boss, "CLOCK KRAG should be in his tower")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.list.size()
		k.position = mid
		lead.position = mid + Vector3(0, 0, 3)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 STOP CLOCKS in his tower (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.clock.pos.x, l.clock.pos.z)), "the clocks are inside the tower")
		check(k.armoured(), "he DODGES")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.freezes == 0, "hits do nothing")
		tick(h, 10)
		check(k.freezes == 0 and k.armoured(), "nothing happens away from the clocks")
		var s1: Dictionary = k.lamps[1].clock
		lead.position = s1.pos + Vector3(0.3, 0.05, 0.2)
		tick(h, 1)
		check(k.freezes == 1 and not k.armoured() and k.state == "lit" and k.harmless, "touch a clock: he's FROZEN! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		check(s1.wait > 0, "that clock is winding up")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's frozen (%d)" % k.hp)
		var s2: Dictionary = k.lamps[2].clock
		lead.position = s2.pos + Vector3(0.3, 0.05, 0.2)
		tick(h, 1)
		check(k.freezes == 1, "a second clock can't freeze him twice at once")
		lead.position = mid
		run(k, lead, int(Foe.CLOCK_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then time starts again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
