extends SceneTree
## World 38 FUN HOUSE: PUNCH BOXES (punchbox.gd), funny mirrors, ball pits, tents,
## jack-in-the-boxes, and GIGGLE KRAG, who is TOO SILLY until a glove punches him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/funhouse_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "funhouse"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: PunchBoxes, n: int) -> void:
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
	check(lv.world == "funhouse" and Worlds.INFO.funhouse.name.contains("FUN HOUSE"), "the world is FUN HOUSE")
	check(Worlds.ORDER.has("funhouse") and Worlds.INFO.funhouse.after == "bath", "it comes after BUBBLE BATH")
	check(Bosses.for_world("funhouse") == "gigglekrag", "its boss is GIGGLE KRAG")
	for pic in ["gigglekrag_1", "gigglekrag_2", "gigglekrag_attack", "gigglekrag_hurt", "gigglekrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.punch_spots.size() >= 5, "PUNCH BOXES (%d)" % lv.punch_spots.size())
	check(lv.fun_mirrors >= 3, "funny mirrors (%d)" % lv.fun_mirrors)
	check(lv.ball_pits >= 2, "ball pits (%d)" % lv.ball_pits)
	check(lv.fun_tents >= 3, "tents (%d)" % lv.fun_tents)
	check(lv.jack_boxes >= 3, "jack-in-the-boxes (%d)" % lv.jack_boxes)
	var h: PunchBoxes = g.punchers
	check(h != null and h.list.size() == lv.punch_spots.size(), "a punch box for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos) and Bunny._free(lv, b.pos + b.dir * 4.0) and Bunny._free(lv, b.pos + b.dir * PunchBoxes.REACH), "every punch box has a free flat lane in front")
	var all_t: float = PunchBoxes.WIND + PunchBoxes.OUT + PunchBoxes.HOLD + PunchBoxes.BACK
	# ---------------- a punch box out in the yard
	var b0: Dictionary = h.list[0]
	var p0: Vector3 = b0.pos
	var dir: Vector3 = b0.dir
	var side := Vector3(-dir.z, 0, dir.x)
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.punches == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a punch box never goes off by itself (green light)")
	check(b0.glove.position.z < 1.2, "the glove sits in its box")
	# bad guys: two in the lane, one beside it, one behind, one too far
	var d1 := dummy(p0 + dir * 3.0 + Vector3(0, 0.01, 0))
	var d2 := dummy(p0 + dir * 6.0 + side * 0.6 + Vector3(0, 0.01, 0))
	var d3 := dummy(p0 + dir * 4.0 + side * 3.5 + Vector3(0, 0.01, 0))
	var d4 := dummy(p0 - dir * 4.0 + Vector3(0, 0.01, 0))
	var d5 := dummy(p0 + dir * (PunchBoxes.REACH + 4.0) + Vector3(0, 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hp5: int = d5.hp
	var hearts0: int = g.hearts
	lead.position = p0 - dir * (PunchBoxes.R * 0.5) + Vector3(0, 0.05, 0)
	tick(h, 1)
	check(h.punches == 1 and b0.state == "wind" and b0.red.visible, "touch it: it winds up (red light)")
	check(d1.hp == hp1, "nobody is hit during the wind-up")
	tick(h, int((PunchBoxes.WIND + PunchBoxes.OUT) * 60) + 3)
	check(b0.state == "hold" and b0.glove.position.z > PunchBoxes.REACH - 1.0, "then the glove springs right out (%.1f)" % b0.glove.position.z)
	check(d1.hp == hp1 - PunchBoxes.DMG or d1.dying >= 0, "POW: a bad guy in the lane is punched")
	check(d2.hp == hp2 - PunchBoxes.DMG or d2.dying >= 0, "... and one at the far end")
	check(d3.hp == hp3 and d4.hp == hp4 and d5.hp == hp5, "... not the ones beside it, behind it or too far away")
	check(d1.dying >= 0 or d1.vel.dot(dir) > PunchBoxes.KNOCK * 0.5, "he's knocked flying")
	check(h.foe_hits == 2 and h.paid == 2 * PunchBoxes.PAY, "each one pays a coin")
	check(g.hearts == hearts0, "the glove never hurts you")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int((PunchBoxes.HOLD + PunchBoxes.BACK) * 60) + 3)
	check(b0.state == "cool" and b0.glove.position.z < 1.2, "the glove goes back in its box")
	check(h.foe_hits == 2, "nobody is punched twice by one punch")
	lead.position = p0 - dir * (PunchBoxes.R * 0.5) + Vector3(0, 0.05, 0)
	tick(h, 30)
	check(h.punches == 1, "it can't punch while it's winding up")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(PunchBoxes.COOL * 60))
	check(b0.state == "ready" and h.rewinds == 1 and b0.green.visible, "then it's ready again (green light)")
	for x in [d1, d2, d3, d4, d5]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(0, 3.0, 0)
	tick(h, 3)
	check(h.punches == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- GIGGLE KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "gigglekrag":
			k = x
	check(k != null and k.is_boss, "GIGGLE KRAG should be in his fun house")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 PUNCH BOXES in his fun house (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.box
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the punch boxes are inside his fun house")
			check(h.in_lane(t, mid, 0.0), "every one points at the middle")
		check(k.armoured(), "he's TOO SILLY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.pows == 0, "hits do nothing")
		var c0: Dictionary = k.lamps[0].box
		var c1: Dictionary = k.lamps[1].box
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c0.pos as Vector3) - (c0.dir as Vector3) * 1.0 + Vector3(0, 0.05, 0)
		k.state = "walk"
		check(h.punch(c0), "punch one while he's behind it")
		tick(h, int(all_t * 60) + 2)
		check(k.pows == 0 and k.armoured(), "a glove that misses him does nothing")
		k.position = mid
		check(h.punch(c1), "punch one he's in front of")
		tick(h, int((PunchBoxes.WIND + PunchBoxes.OUT) * 60) + 3)
		check(k.pows == 1 and h.boss_hits == 1, "the glove gets him: POW! (%d)" % k.pows)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.PUNCH_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's giggling again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
