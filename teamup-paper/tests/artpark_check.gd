extends SceneTree
## World 50 ART PARK: PAINT BUCKETS (paintbucket.gd), crayons, paint splats, paint pots,
## and PAINT KRAG, who is TOO ARTSY until a paint bucket's paint reaches him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/artpark_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "artpark"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: PaintBuckets, n: int) -> void:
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
	check(lv.world == "artpark" and Worlds.INFO.artpark.name.contains("ART PARK"), "the world is ART PARK")
	check(Worlds.ORDER.has("artpark") and Worlds.INFO.artpark.after == "icecream", "it comes after ICE CREAM ISLAND")
	check(Bosses.for_world("artpark") == "paintkrag", "its boss is PAINT KRAG")
	for pic in ["paintkrag_1", "paintkrag_2", "paintkrag_attack", "paintkrag_hurt", "paintkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.bucket_spots.size() >= 5, "PAINT BUCKETS (%d)" % lv.bucket_spots.size())
	check(lv.crayons >= 4, "giant crayons (%d)" % lv.crayons)
	check(lv.paint_splats >= 4, "paint splats (%d)" % lv.paint_splats)
	check(lv.paint_pots >= 2, "paint pots (%d)" % lv.paint_pots)
	var h: PaintBuckets = g.buckets
	check(h != null and h.list.size() == lv.bucket_spots.size(), "a bucket for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos + Vector3(2, 0, 0)) and Bunny._free(lv, b.pos + Vector3(0, 0, 2)) and Bunny._free(lv, b.pos + Vector3(-2, 0, -2)), "every bucket stands on a free flat pad")
	var ring_n: int = int(PaintBuckets.RING / PaintBuckets.SPEED * 60) + 3
	# ---------------- a paint bucket out in the park
	var b0: Dictionary = h.list[0]
	var p0: Vector3 = b0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(6, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.splashes == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a paint bucket never splashes by itself (green light)")
	# bad guys: one near, one at the edge of the ring, one too far, one high up
	var d1 := dummy(p0 + Vector3(3, 0.01, 0))
	var d2 := dummy(p0 + Vector3(0, 0.01, -(PaintBuckets.RING - 0.5)))
	var d3 := dummy(p0 + Vector3(-(PaintBuckets.RING + 3.0), 0.01, 0))
	var d4 := dummy(p0 + Vector3(-2, 8.0, 2))
	d2.hp = 40   # (a tough one, so it's still there to spin)
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hearts0: int = g.hearts
	lead.position = p0 + Vector3(PaintBuckets.R * 0.5, 0.05, 0)
	tick(h, 1)
	check(h.splashes == 1 and b0.state == "ring" and b0.red.visible and b0.wave.visible, "touch it: SPLASH (red light, a ring of paint)")
	check(d2.hp == hp2, "the ring hasn't reached the far one yet")
	tick(h, ring_n)
	check(b0.state == "cool" and not b0.wave.visible, "the ring spreads out and is gone (%s)" % b0.state)
	check(d1.hp == hp1 - PaintBuckets.DMG or d1.dying >= 0, "a bad guy near the bucket is hit")
	check(d2.hp == hp2 - PaintBuckets.DMG or d2.dying >= 0, "... and one at the edge of the ring")
	check(d3.hp == hp3 and d4.hp == hp4, "... not the one too far away or the one high up")
	check(d1.dying >= 0 or (d1.stuck_t > PaintBuckets.STUN - 1.0 and d2.stuck_t > PaintBuckets.STUN - 1.0), "they spin round and hold still (%.1f)" % d1.stuck_t)
	check(d3.stuck_t <= 0, "... the far one doesn't")
	tick(h, 30)
	check(h.spinners.size() >= 1 and d2.dying < 0 and h.spinners.any(func(d): return d.foe == d2) and d2.spin_t > 0, "they really spin: round and round (%d)" % h.spinners.size())
	check(not h.spinners.any(func(d): return d.foe == d3), "... the far one doesn't")
	check(h.foe_hits == 2 and h.paid == 2 * PaintBuckets.PAY, "each one pays a coin")
	check(g.hearts == hearts0, "the ring never hurts you")
	check(h.splashes == 1 and h.foe_hits == 2, "it can't splash while it's filling up, and nobody is hit twice")
	lead.position = p0 + Vector3(6, 0.05, 0)
	tick(h, int(PaintBuckets.COOL * 60))
	check(b0.state == "ready" and h.restocks == 1 and b0.green.visible, "then it's ready again (green light)")
	check(h.spinners.is_empty(), "... and then they stop spinning (the paint is gone)")
	for x in [d1, d2, d3, d4]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(0, 4.0, 0)
	tick(h, 3)
	check(h.splashes == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- PAINT KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "paintkrag":
			k = x
	check(k != null and k.is_boss, "PAINT KRAG should be in his art studio")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 PAINT BUCKETS in his art studio (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.bucket
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the buckets are inside his art studio")
		check(k.armoured(), "he's TOO ARTSY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.splats == 0, "hits do nothing")
		var c0: Dictionary = k.lamps[0].bucket
		var c3: Dictionary = k.lamps[3].bucket
		var boss_n: int = int(PaintBuckets.BOSS_RING / PaintBuckets.SPEED * 60) + 3
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c3.pos as Vector3) + Vector3(0, 0.05, 0)
		k.state = "walk"
		check((c0.pos as Vector3).distance_to(c3.pos) > PaintBuckets.BOSS_RING + k.hw + 1.0, "the far bucket is out of the ring")
		check(h.splash(c0), "tip one while he's far away")
		tick(h, boss_n)
		check(k.splats == 0 and k.armoured(), "a ring that doesn't reach him does nothing")
		var c1: Dictionary = k.lamps[1].bucket
		k.position = (c1.pos as Vector3) + ((mid - (c1.pos as Vector3)).normalized() * 5.0)
		check(h.splash(c1), "tip one he's near")
		tick(h, boss_n)
		check(k.splats == 1 and h.boss_hits == 1, "the paint reaches him: SPLASH! (%d)" % k.splats)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.PAINT_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless and k.rotation.z == 0.0, "then he's artsy again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
