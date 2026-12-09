extends SceneTree
## World 30 SPLASH PARK: pools, water slides, umbrellas, rubber rings, GEYSERS (geyser.gd)
## that go up by themselves, and BLAZE KRAG, who is TOO HOT until a geyser soaks him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/splash_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "splash"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Geysers, n: int) -> void:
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
	check(lv.world == "splash" and Worlds.INFO.splash.name.contains("SPLASH PARK"), "the world is SPLASH PARK")
	check(Worlds.ORDER[-1] == "splash" and Worlds.INFO.splash.after == "festival", "it comes after FIREWORK FESTIVAL")
	check(Bosses.for_world("splash") == "blazekrag", "its boss is BLAZE KRAG")
	for pic in ["blazekrag_1", "blazekrag_2", "blazekrag_attack", "blazekrag_hurt", "blazekrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.pools >= 3, "paddling pools (%d)" % lv.pools)
	check(lv.slides >= 3, "water slides (%d)" % lv.slides)
	check(lv.umbrellas >= 8, "sun umbrellas (%d)" % lv.umbrellas)
	check(lv.swim_rings >= 4, "rubber rings (%d)" % lv.swim_rings)
	check(lv.geyser_spots.size() >= 5, "GEYSERS (%d)" % lv.geyser_spots.size())
	var h: Geysers = g.geysers
	check(h != null and h.list.size() == lv.geyser_spots.size(), "a geyser for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos), "every geyser is on free ground")
	# ---------------- a geyser out in the park
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 12.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = at + Vector3(6, 0.05, 0)
	lead.vel = Vector3.ZERO
	# its clock: rest, bubbles, then up, all by itself
	c0.state = "rest"
	c0.t = 0.2
	tick(h, 15)
	check(c0.state == "warn" and c0.bubbles.visible and not c0.water.visible, "first it bubbles")
	var e0: int = h.erupts
	tick(h, int(Geysers.WARN * 60) + 2)
	check(c0.state == "up" and c0.water.visible and h.erupts > e0, "then the water shoots up by itself")
	check(c0.node.position.distance_to(at) < 0.001, "it never moves")
	tick(h, int(Geysers.UP * 60) + 2)
	check(c0.state == "rest" and not c0.water.visible, "then it rests again")
	# a bad guy on it is thrown and hurt, one beside it is not
	var d1 := dummy(at + Vector3(0.4, 0.01, 0.2))
	var far := dummy(at + Vector3(Geysers.R + 2.0, 0.01, 0))
	var hp_d: int = d1.hp
	var hp_f: int = far.hp
	h.erupt(c0)
	tick(h, 3)
	check(h.tossed == 1 and (d1.hp < hp_d or d1.dying >= 0), "a bad guy on the geyser is thrown up and hurt")
	check(far.hp == hp_f and far.dying < 0, "... one beside it is not")
	tick(h, 20)
	check(h.tossed == 1, "only once an eruption")
	# you: WHEE!
	var hearts0: int = g.hearts
	lead.position = at + Vector3(0.3, 0.05, 0.1)
	lead.vel = Vector3.ZERO
	tick(h, 2)
	check(h.rides == 1 and lead.vel.y >= Geysers.BOUNCE - 0.01, "stand on it: WHEE! It throws you up (%.1f)" % lead.vel.y)
	check(g.hearts == hearts0, "it never hurts you")
	lead.vel = Vector3.ZERO
	tick(h, 5)
	check(h.rides == 1, "once an eruption")
	g.invincible = true
	for c: Dictionary in h.list:   # (quiet for the boss part)
		c.state = "rest"
		c.t = 999.0
		c.water.visible = false
	# ---------------- BLAZE KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "blazekrag":
			k = x
	check(k != null and k.is_boss, "BLAZE KRAG should be at his pool")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 GEYSERS at his pool (%d)" % k.lamps.size())
		var states := {}
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.geyser.pos.x, l.geyser.pos.z)), "the geysers are inside his pool")
			states[snappedf(l.geyser.t, 0.1)] = true
			l.geyser.state = "rest"
			l.geyser.t = 999.0
		check(states.size() >= 3, "they don't all go up together")
		check(k.armoured(), "he's TOO HOT")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.soaks == 0, "hits do nothing")
		# a geyser goes up while he's somewhere else: nothing
		var s0: Dictionary = k.lamps[0].geyser
		k.position = s0.pos + Vector3(Geysers.BOSS_R + 4.0, 0.05, 0)
		h.erupt(s0)
		tick(h, 5)
		check(k.soaks == 0 and k.armoured(), "a geyser he isn't on does nothing")
		# ... and one right under him
		var s1: Dictionary = k.lamps[1].geyser
		k.position = s1.pos + Vector3(0.5, 0.05, 0.3)
		k.state = "walk"
		lead.position = mid
		h.erupt(s1)
		tick(h, 2)
		check(k.soaks == 1 and h.boss_hits == 1 and not k.armoured() and k.state == "lit" and k.harmless, "a geyser under him: SOAKED! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while his fire is out (%d)" % k.hp)
		tick(h, 30)
		check(k.soaks == 1, "the same eruption doesn't soak him twice")
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.SOAK_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he catches fire again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
