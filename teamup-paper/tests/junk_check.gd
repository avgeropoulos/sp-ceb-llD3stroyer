extends SceneTree
## World 41 JUNKYARD: BIG MAGNETS (scrapmag.gd), scrap heaps, old cars, tyres, oil barrels, and
## JUNK KRAG, who is TOO RUSTY until a magnet is switched on near him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/junk_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "junk"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: ScrapMagnets, n: int) -> void:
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
	check(lv.world == "junk" and Worlds.INFO.junk.name.contains("JUNKYARD"), "the world is JUNKYARD")
	check(Worlds.ORDER.has("junk") and Worlds.INFO.junk.after == "windy", "it comes after WINDY HILL")
	check(Bosses.for_world("junk") == "junkkrag", "its boss is JUNK KRAG")
	for pic in ["junkkrag_1", "junkkrag_2", "junkkrag_attack", "junkkrag_hurt", "junkkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.scrapmag_spots.size() >= 5, "BIG MAGNETS (%d)" % lv.scrapmag_spots.size())
	check(lv.scrap_heaps >= 3, "scrap heaps (%d)" % lv.scrap_heaps)
	check(lv.old_cars >= 2, "old cars (%d)" % lv.old_cars)
	check(lv.tyre_stacks >= 5, "tyre stacks (%d)" % lv.tyre_stacks)
	check(lv.oil_barrels >= 5, "oil barrels (%d)" % lv.oil_barrels)
	var h: ScrapMagnets = g.scrapmags
	check(h != null and h.list.size() == lv.scrapmag_spots.size(), "a magnet for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos + Vector3(2, 0, 0)) and Bunny._free(lv, b.pos + Vector3(0, 0, 2)) and Bunny._free(lv, b.pos + Vector3(-2, 0, -2)), "every magnet stands on a free flat pad")
	# ---------------- a magnet out in the junkyard
	var b0: Dictionary = h.list[0]
	var p0: Vector3 = b0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(-3.5, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.pulls == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a magnet never switches on by itself (green light)")
	# bad guys: two close enough, one too far, one high up (all on the flat steel pad, or a step from it)
	var d1 := dummy(p0 + Vector3(3, 0.01, 0))
	var d2 := dummy(p0 + Vector3(0, 0.01, 3))
	var d3 := dummy(p0 + Vector3(0, 0.01, -(ScrapMagnets.RANGE + 4.0)))
	var d4 := dummy(p0 + Vector3(2, 8.0, -2))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var at3: Vector3 = d3.position
	var hearts0: int = g.hearts
	lead.position = p0 + Vector3(-ScrapMagnets.R * 0.5, 0.05, 0)
	var lead_at: Vector3 = lead.position
	tick(h, 1)
	check(h.pulls == 1 and b0.state == "pull" and b0.red.visible and b0.ring.visible, "touch it: ZZZZT (red light, rings)")
	tick(h, 2)
	check(d1.hp == hp1 - ScrapMagnets.DMG or d1.dying >= 0, "a bad guy near the magnet is hit")
	check(d2.hp == hp2 - ScrapMagnets.DMG or d2.dying >= 0, "... and another one")
	check(d3.hp == hp3 and d4.hp == hp4, "... not the one too far away or the one high up")
	tick(h, 50)
	check(d1.dying >= 0 or Vector2(d1.position.x - p0.x, d1.position.z - p0.z).length() < 2.6, "he's pulled right up to the magnet (%.1f)" % Vector2(d1.position.x - p0.x, d1.position.z - p0.z).length())
	check(d1.dying >= 0 or d1.stuck_t > 1.0, "... and sticks to it (%.1f)" % d1.stuck_t)
	check(d1.dying >= 0 or Bunny._free(lv, d1.position), "... never into a wall or off an edge")
	check(d3.position.distance_to(at3) < 0.01, "the far one isn't pulled")
	check(lead.position.distance_to(lead_at) < 0.01, "the magnet never pulls you")
	check(h.foe_hits == 2 and h.paid == 2 * ScrapMagnets.PAY, "each one pays a coin, once")
	check(g.hearts == hearts0, "the magnet never hurts you")
	lead.position = p0 + Vector3(-6, 0.05, 0)
	tick(h, int(ScrapMagnets.PULL * 60))
	check(b0.state == "cool" and not b0.ring.visible, "then it cools down (%s)" % b0.state)
	check(h.foe_hits == 2, "nobody is hit twice by one pull")
	lead.position = p0 + Vector3(-ScrapMagnets.R * 0.5, 0.05, 0)
	tick(h, 30)
	check(h.pulls == 1, "it can't switch on while it's cooling down")
	lead.position = p0 + Vector3(-6, 0.05, 0)
	tick(h, int(ScrapMagnets.COOL * 60))
	check(b0.state == "ready" and h.cools == 1 and b0.green.visible, "then it's ready again (green light)")
	for x in [d1, d2, d3, d4]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(0, 4.0, 0)
	tick(h, 3)
	check(h.pulls == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- JUNK KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "junkkrag":
			k = x
	check(k != null and k.is_boss, "JUNK KRAG should be in his scrapyard")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 BIG MAGNETS in his scrapyard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.smag
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the scrapmags are inside his scrapyard")
		check(k.armoured(), "he's TOO RUSTY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.clangs == 0, "hits do nothing")
		var c0: Dictionary = k.lamps[0].smag
		var c3: Dictionary = k.lamps[3].smag
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c3.pos as Vector3) + Vector3(0, 0.05, 0)
		k.state = "walk"
		check((c0.pos as Vector3).distance_to(c3.pos) > ScrapMagnets.BOSS_RANGE + k.hw + 1.0, "the far magnet is out of reach")
		check(h.pull(c0), "switch one on while he's far away")
		tick(h, int(ScrapMagnets.PULL * 60) + 2)
		check(k.clangs == 0 and k.armoured(), "a magnet that doesn't reach him does nothing")
		var c1: Dictionary = k.lamps[1].smag
		k.position = (c1.pos as Vector3) + ((mid - (c1.pos as Vector3)).normalized() * 5.0)
		var kat: Vector3 = k.position
		check(h.pull(c1), "switch on one he's near")
		tick(h, 3)
		check(k.clangs == 1 and h.boss_hits == 1, "the magnet gets him: CLANG! (%d)" % k.clangs)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		tick(h, 60)
		check(k.clangs == 1 and k.position.distance_to(kat) < 0.5, "one pull only gets him once, and doesn't drag him about")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.SCRAPMAG_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's rusty again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
