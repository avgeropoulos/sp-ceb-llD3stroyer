extends SceneTree
## World 27 HONEY HIVE HILLS: giant beehives, honeycomb, giant flowers, sticky HONEY PUDDLES
## (honey.gd), and BUZZ KRAG, who is TOO FAST to hurt until he runs into a puddle.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/hive_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "hive"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Honey, n: int) -> void:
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
	check(lv.world == "hive" and Worlds.INFO.hive.name.contains("HONEY HIVE"), "the world is HONEY HIVE HILLS")
	check(Worlds.ORDER[-1] == "hive" and Worlds.INFO.hive.after == "factory", "it comes after ROBOT FACTORY")
	check(Bosses.for_world("hive") == "buzzkrag", "its boss is BUZZ KRAG")
	for pic in ["buzzkrag_1", "buzzkrag_2", "buzzkrag_attack", "buzzkrag_hurt", "buzzkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.beehives >= 3, "giant beehives (%d)" % lv.beehives)
	check(lv.honeycombs >= 3, "honeycomb walls (%d)" % lv.honeycombs)
	check(lv.big_flowers >= 5, "giant flowers (%d)" % lv.big_flowers)
	check(lv.honey_spots.size() >= 4, "HONEY PUDDLES (%d)" % lv.honey_spots.size())
	var h: Honey = g.honey
	check(h != null and h.puddles.size() == lv.honey_spots.size(), "a puddle for every spot")
	var lead = g.leader()
	g.invincible = true
	for p: Dictionary in h.puddles:
		check(Bunny._free(lv, p.pos), "every puddle lies on free ground")
	# ---------------- a puddle out in the hills
	var p0: Dictionary = h.puddles[0]
	var at: Vector3 = p0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 12.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = at + Vector3(0.2, 0.05, 0.1)
	lead.vel = Vector3.ZERO
	var lp: Vector3 = lead.position
	tick(h, 30)
	check(h.caught == 0 and lead.position.distance_to(lp) < 0.01 and g.hearts == g.max_hearts(), "you never stick, and it never hurts you")
	var d1 := dummy(at + Vector3(0.6, 0.01, 0.2))
	var far := dummy(at + Vector3(Honey.R + 2.5, 0.01, 0))
	tick(h, 1)
	check(h.caught == 1 and d1.stuck_t > 0, "a bad guy in the honey is STUCK")
	check(far.stuck_t <= 0, "... one beside it is not")
	var dp: Vector3 = d1.position
	d1.vel = Vector3(3, 0, 0)
	d1.tick(1.0 / 60, g)
	check(d1.harmless and d1.position.distance_to(dp) < 0.01 and d1.vel.length() < 0.01, "stuck: it can't move or hurt you")
	for i in int(Honey.STICK * 60) + 2:
		d1.tick(1.0 / 60, g)
	check(d1.stuck_t <= 0 and not d1.harmless, "then it pulls itself out")
	d1.position = dp
	tick(h, 2)
	check(h.caught == 1 and d1.stuck_t <= 0, "... and doesn't stick again straight away")
	check(p0.node.visible and p0.wait <= 0, "the puddle is still there")
	# ---------------- BUZZ KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "buzzkrag":
			k = x
	check(k != null and k.is_boss, "BUZZ KRAG should be in his hive")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.puddles.size()
		k.position = mid
		lead.position = mid + Vector3(0, 0, 5)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.puddles.size() == n0 + 4, "4 HONEY PUDDLES in his hive (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.honey.pos.x, l.honey.pos.z)), "the puddles are inside the hive")
		check(k.armoured(), "he's TOO FAST")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.stucks == 0, "hits do nothing")
		k.position = mid
		k.state = "walk"
		tick(h, 10)
		check(k.stucks == 0 and k.armoured(), "nothing happens away from the honey")
		var s1: Dictionary = k.lamps[1].honey
		k.position = s1.pos + Vector3(0.3, 0.05, 0.2)
		k.state = "walk"
		tick(h, 1)
		check(k.stucks == 1 and h.boss_caught == 1 and not k.armoured() and k.state == "lit" and k.harmless, "he runs into the honey: STUCK! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		check(s1.wait > 0 and not s1.node.visible, "that puddle is used up")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's stuck (%d)" % k.hp)
		lead.position = mid + Vector3(0, 0, 5)
		run(k, lead, int(Foe.HONEY_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he pulls his feet out (state %s)" % k.state)
		k.position = mid
		tick(h, int(Honey.BACK * 60) + 5)
		check(s1.wait <= 0 and s1.node.visible, "the puddle oozes back")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
