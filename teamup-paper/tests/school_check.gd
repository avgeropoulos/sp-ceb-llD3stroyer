extends SceneTree
## World 86 SCHOOL YARD: SCHOOL BELLS (schoolbell.gd), school desks, book piles, chalkboards,
## and TEACHER KRAG, who is TOO CLEVER until a school bell's ring reaches him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/school_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "school"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: SchoolBells, n: int) -> void:
	for i in n:
		h.step(1.0 / 60)


func dummy(at: Vector3) -> Foe:
	var x := Foe.new()
	g.level.add_child(x)
	x.init(g.level, "gwailr", at)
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
	check(lv.world == "school" and Worlds.INFO.school.name.contains("SCHOOL YARD"), "the world is SCHOOL YARD")
	check(Worlds.ORDER.has("school") and Worlds.INFO.school.after == "market", "it comes after SUPER MARKET")
	check(Bosses.for_world("school") == "teacherkrag", "its boss is TEACHER KRAG")
	for pic in ["teacherkrag_1", "teacherkrag_2", "teacherkrag_attack", "teacherkrag_hurt", "teacherkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.school_spots.size() >= 5, "SCHOOL BELLS (%d)" % lv.school_spots.size())
	check(lv.school_desks >= 3, "school desks (%d)" % lv.school_desks)
	check(lv.book_piles >= 3, "book piles (%d)" % lv.book_piles)
	check(lv.chalkboards >= 2, "chalkboards (%d)" % lv.chalkboards)
	var h: SchoolBells = g.schoolbells
	check(h != null and h.list.size() == lv.school_spots.size(), "a school bell for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos + Vector3(2, 0, 0)) and Bunny._free(lv, b.pos + Vector3(0, 0, 2)) and Bunny._free(lv, b.pos + Vector3(-2, 0, -2)), "every school bell stands on a free flat pad")
	var ring_n: int = int(SchoolBells.RING / SchoolBells.SPEED * 60) + 3
	# ---------------- a school bell out in the school yard
	var b0: Dictionary = h.list[0]
	var p0: Vector3 = b0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(6, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.ringrings == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a school bell never rings by itself (green light)")
	# bad guys: one near, one at the edge of the ring, one too far, one high up
	var d1 := dummy(p0 + Vector3(3, 0.01, 0))
	var d2 := dummy(p0 + Vector3(0, 0.01, -(SchoolBells.RING - 0.5)))
	var d3 := dummy(p0 + Vector3(-(SchoolBells.RING + 3.0), 0.01, 0))
	var d4 := dummy(p0 + Vector3(-2, 8.0, 2))
	d2.hp = 40   # (a tough one, so it's still there to ring)
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hearts0: int = g.hearts
	lead.position = p0 + Vector3(SchoolBells.R * 0.5, 0.05, 0)
	tick(h, 1)
	check(h.ringrings == 1 and b0.state == "ring" and b0.red.visible and b0.wave.visible, "touch it: RING RING (red light, a ring of chalk dust)")
	check(d2.hp == hp2, "the ring hasn't reached the far one yet")
	tick(h, ring_n)
	check(b0.state == "cool" and not b0.wave.visible, "the ring spreads out and is gone (%s)" % b0.state)
	check(d1.hp == hp1 - SchoolBells.DMG or d1.dying >= 0, "a bad guy near the school bell is hit")
	check(d2.hp == hp2 - SchoolBells.DMG or d2.dying >= 0, "... and one at the edge of the ring")
	check(d3.hp == hp3 and d4.hp == hp4, "... not the one too far away or the one high up")
	check(d1.dying >= 0 or (d1.stuck_t > SchoolBells.STUN - 1.0 and d2.stuck_t > SchoolBells.STUN - 1.0), "they get all chalked and hold still (%.1f)" % d1.stuck_t)
	check(d3.stuck_t <= 0, "... the far one doesn't")
	tick(h, 30)
	check(h.chalked.size() >= 1 and d2.dying < 0 and h.chalked.any(func(d): return d.foe == d2) and (h.chalked.filter(func(d): return d.foe == d2)[0].node as Node3D).get_child_count() > 0, "they really get chalk dust over their heads (%d)" % h.chalked.size())
	check(not h.chalked.any(func(d): return d.foe == d3), "... the far one doesn't")
	check(h.foe_hits == 2 and h.paid == 2 * SchoolBells.PAY, "each one pays a coin")
	check(g.hearts == hearts0, "the ring never hurts you")
	check(h.ringrings == 1 and h.foe_hits == 2, "it can't ring while it's charging up, and nobody is hit twice")
	lead.position = p0 + Vector3(6, 0.05, 0)
	tick(h, int(SchoolBells.COOL * 60))
	check(b0.state == "ready" and h.recharges == 1 and b0.green.visible, "then it's ready again (green light)")
	check(h.chalked.is_empty(), "... and then the dust go away")
	for x in [d1, d2, d3, d4]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(0, 4.0, 0)
	tick(h, 3)
	check(h.ringrings == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- TEACHER KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "teacherkrag":
			k = x
	check(k != null and k.is_boss, "TEACHER KRAG should be in his school yard")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 SCHOOL BELLS in his school yard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.school
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the school bells are inside his school yard")
		check(k.armoured(), "he's TOO CLEVER")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.chalkings == 0, "hits do nothing")
		var c0: Dictionary = k.lamps[0].school
		var c3: Dictionary = k.lamps[3].school
		var boss_n: int = int(SchoolBells.BOSS_RING / SchoolBells.SPEED * 60) + 3
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c3.pos as Vector3) + Vector3(0, 0.05, 0)
		k.state = "walk"
		check((c0.pos as Vector3).distance_to(c3.pos) > SchoolBells.BOSS_RING + k.hw + 1.0, "the far school bell is out of the ring")
		check(h.ringring(c0), "ring one while he's far away")
		tick(h, boss_n)
		check(k.chalkings == 0 and k.armoured(), "a ring that doesn't reach him does nothing")
		var c1: Dictionary = k.lamps[1].school
		k.position = (c1.pos as Vector3) + ((mid - (c1.pos as Vector3)).normalized() * 5.0)
		check(h.ringring(c1), "ring one he's near")
		tick(h, boss_n)
		check(k.chalkings == 1 and h.boss_hits == 1, "the chalk dust reaches him: RING RING! (%d)" % k.chalkings)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.SCHOOLBELL_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless and k.rotation.z == 0.0, "then he's clever again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
