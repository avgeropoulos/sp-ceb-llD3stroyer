extends SceneTree
## World 37 BUBBLE BATH: BUBBLE BLOWERS (bubbler.gd), rubber ducks, soap bars, shampoo bottles,
## sponges, and MUCKY KRAG, who is TOO MUDDY until the bubbles wash him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bath_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "bath"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Bubblers, n: int) -> void:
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
	check(lv.world == "bath" and Worlds.INFO.bath.name.contains("BUBBLE BATH"), "the world is BUBBLE BATH")
	check(Worlds.ORDER.has("bath") and Worlds.INFO.bath.after == "playground", "it comes after PLAYGROUND")
	check(Bosses.for_world("bath") == "muckykrag", "its boss is MUCKY KRAG")
	for pic in ["muckykrag_1", "muckykrag_2", "muckykrag_attack", "muckykrag_hurt", "muckykrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.bubbler_spots.size() >= 5, "BUBBLE BLOWERS (%d)" % lv.bubbler_spots.size())
	check(lv.rubber_ducks >= 3, "rubber ducks (%d)" % lv.rubber_ducks)
	check(lv.soap_bars >= 3, "soap bars (%d)" % lv.soap_bars)
	check(lv.shampoos >= 4, "shampoo bottles (%d)" % lv.shampoos)
	check(lv.sponges >= 3, "sponges (%d)" % lv.sponges)
	var h: Bubblers = g.bubblers
	check(h != null and h.list.size() == lv.bubbler_spots.size(), "a blower for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos) and Bunny._free(lv, b.pos + b.dir * 4.0) and Bunny._free(lv, b.pos + b.dir * Bubblers.REACH), "every blower has a free flat lane in front")
	# ---------------- a blower out on the tiles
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
	check(h.blows == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a blower never goes off by itself (green light)")
	# bad guys: two in the fan, one beside the machine, one behind, one too far
	var d1 := dummy(p0 + dir * 4.0 + Vector3(0, 0.01, 0))
	var d2 := dummy(p0 + dir * 7.0 + side * 2.5 + Vector3(0, 0.01, 0))
	var d3 := dummy(p0 + side * 5.0 + Vector3(0, 0.01, 0))
	var d4 := dummy(p0 - dir * 4.0 + Vector3(0, 0.01, 0))
	var d5 := dummy(p0 + dir * (Bubblers.REACH + 5.0) + Vector3(0, 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hp5: int = d5.hp
	var hearts0: int = g.hearts
	lead.position = p0 - dir * (Bubblers.R * 0.5) + Vector3(0, 0.05, 0)
	tick(h, 1)
	check(h.blows == 1 and b0.state == "blow" and b0.red.visible, "touch it: it blows (red light)")
	tick(h, 2)
	check(d1.hp == hp1 - Bubblers.DMG or d1.dying >= 0, "a bad guy in front is caught")
	check(d2.hp == hp2 - Bubblers.DMG or d2.dying >= 0, "... and one out at the side of the fan")
	check(d3.hp == hp3 and d4.hp == hp4 and d5.hp == hp5, "... not the ones beside it, behind it or too far away")
	check(d1.dying >= 0 or d1.stuck_t > Bubblers.TRAP - 0.2, "he's stuck in a bubble (%.1f)" % d1.stuck_t)
	check(h.caught == 2 and h.paid == 2 * Bubblers.PAY, "each one pays a coin")
	var seen := 0
	for bub: Node3D in b0.bubbles:
		if bub.visible and h.in_fan(b0, Vector3(bub.position.x, p0.y, bub.position.z), 0.3):
			seen += 1
	check(seen == Bubblers.POOL, "you can see the bubbles, all inside the fan (%d)" % seen)
	tick(h, 30)
	check(h.caught == 2, "nobody is caught twice by one blow")
	check(g.hearts == hearts0, "the bubbles never hurt you")
	# one who walks in while it's still blowing is caught too
	var d6 := dummy(p0 + dir * 5.5 + Vector3(0, 0.01, 0))
	tick(h, 2)
	check(h.caught == 3, "a bad guy who walks into the bubbles is caught too")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Bubblers.BLOW * 60))
	check(b0.state == "cool", "then it's empty")
	for bub: Node3D in b0.bubbles:
		check(not bub.visible, "... and the bubbles are gone")
	lead.position = p0 - dir * (Bubblers.R * 0.5) + Vector3(0, 0.05, 0)
	tick(h, 30)
	check(h.blows == 1, "it can't blow while it's filling up")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Bubblers.COOL * 60))
	check(b0.state == "ready" and h.refills == 1 and b0.green.visible, "then it's full again (green light)")
	for x in [d1, d2, d3, d4, d5, d6]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	# jumping high over it: nothing
	lead.position = p0 + Vector3(0, 3.0, 0)
	tick(h, 3)
	check(h.blows == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- MUCKY KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "muckykrag":
			k = x
	check(k != null and k.is_boss, "MUCKY KRAG should be in his bathroom")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 BUBBLE BLOWERS in his bathroom (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.blower
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the blowers are inside his bathroom")
			check(h.in_fan(t, mid, 0.0), "every one points at the middle")
		check(k.armoured(), "he's TOO MUDDY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.washes == 0, "hits do nothing")
		# a blower he's nowhere near: nothing
		var c0: Dictionary = k.lamps[0].blower
		var c1: Dictionary = k.lamps[1].blower
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c0.pos as Vector3) - (c0.dir as Vector3) * 1.0 + Vector3(0, 0.05, 0)
		k.state = "walk"
		check(h.blow(c0), "blow one while he's behind it")
		tick(h, int(Bubblers.BLOW * 60) + 2)
		check(k.washes == 0 and k.armoured(), "bubbles that miss him do nothing")
		# ... but one he's standing in front of
		k.position = mid
		check(h.blow(c1), "blow one he's in front of")
		tick(h, 3)
		check(k.washes == 1 and h.boss_hits == 1, "the bubbles wash him: SQUEAKY CLEAN! (%d)" % k.washes)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		tick(h, 60)
		check(k.washes == 1, "one blow washes him once")
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.BUBBLE_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's mucky again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
