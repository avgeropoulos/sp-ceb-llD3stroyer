extends SceneTree
## World 29 FIREWORK FESTIVAL: lantern poles, red gates, giant rockets, stalls, FIRECRACKER
## BOXES (cracker.gd), and ROCKET KRAG, who is TOO JUMPY until a box goes BANG next to him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/festival_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "festival"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Crackers, n: int) -> void:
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
	check(lv.world == "festival" and Worlds.INFO.festival.name.contains("FIREWORK FESTIVAL"), "the world is FIREWORK FESTIVAL")
	check(Worlds.ORDER[-1] == "festival" and Worlds.INFO.festival.after == "clock", "it comes after TICK TOCK TOWN")
	check(Bosses.for_world("festival") == "rocketkrag", "its boss is ROCKET KRAG")
	for pic in ["rocketkrag_1", "rocketkrag_2", "rocketkrag_attack", "rocketkrag_hurt", "rocketkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.lantern_poles >= 8, "lantern poles (%d)" % lv.lantern_poles)
	check(lv.festival_gates >= 3, "festival gates (%d)" % lv.festival_gates)
	check(lv.big_rockets >= 4, "giant rockets (%d)" % lv.big_rockets)
	check(lv.stalls >= 3, "stalls (%d)" % lv.stalls)
	check(lv.cracker_spots.size() >= 5, "FIRECRACKER BOXES (%d)" % lv.cracker_spots.size())
	var h: Crackers = g.crackers
	check(h != null and h.list.size() == lv.cracker_spots.size(), "a box for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos), "every box stands on free ground")
	# ---------------- a box out at the festival
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 14.0:
			g.foes.erase(x)
			x.queue_free()
	var d1 := dummy(at + Vector3(2.0, 0.01, 1.0))
	var far := dummy(at + Vector3(Crackers.BLAST + 3.0, 0.01, 0))
	var hp_d: int = d1.hp
	var hp_f: int = far.hp
	lead.position = at + Vector3(3, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 10)
	check(h.lit == 0 and c0.state == "ready", "nothing happens until you touch it")
	lead.position = at + Vector3(0.5, 0.05, 0.2)
	tick(h, 1)
	check(h.lit == 1 and c0.state == "lit" and c0.spark.visible, "touch it: the fuse is lit")
	tick(h, 30)
	check(h.lit == 1 and h.booms == 0 and c0.node.position.distance_to(at) < 0.001, "it never moves, and can't be lit twice")
	var hearts0: int = g.hearts
	tick(h, int(Crackers.FUSE * 60))
	check(h.booms == 1 and c0.state == "gone" and not c0.node.visible, "3, 2, 1... BANG!")
	check(h.blasted == 1 and (d1.hp < hp_d or d1.dying >= 0), "a bad guy next to it is blown away")
	check(far.hp == hp_f and far.dying < 0, "... one far away is not")
	check(g.hearts == hearts0, "your own fireworks never hurt you")
	tick(h, int(Crackers.BACK * 60) - 60)
	check(c0.state == "gone", "the spot is empty for a while")
	lead.position = at + Vector3(6, 0.05, 0)
	tick(h, 70)
	check(c0.state == "ready" and c0.node.visible, "then a new box pops up")
	g.invincible = true
	# ---------------- ROCKET KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "rocketkrag":
			k = x
	check(k != null and k.is_boss, "ROCKET KRAG should be on his stage")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 FIRECRACKER BOXES on his stage (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.box.pos.x, l.box.pos.z)), "the boxes are on the stage")
		check(k.armoured(), "he's TOO JUMPY")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.bangs == 0, "hits do nothing")
		# a box goes BANG while he's far away: nothing
		var s0: Dictionary = k.lamps[0].box
		k.position = s0.pos + Vector3(Crackers.BOSS_R + 4.0, 0.05, 0)
		h.light(s0)
		tick(h, int(Crackers.FUSE * 60) + 2)
		check(h.booms == 2 and k.bangs == 0 and k.armoured(), "a BANG far from him does nothing")
		# ... and one right next to him
		var s1: Dictionary = k.lamps[1].box
		lead.position = s1.pos + Vector3(0.4, 0.05, 0.2)
		tick(h, 1)
		check(s1.state == "lit", "light a box")
		k.position = s1.pos + Vector3(2.0, 0.05, 1.0)
		k.state = "walk"
		tick(h, int(Crackers.FUSE * 60) + 2)
		check(k.bangs == 1 and h.boss_hits == 1 and not k.armoured() and k.state == "lit" and k.harmless, "BANG right next to him: he's dizzy! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.CRACKER_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's off again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
