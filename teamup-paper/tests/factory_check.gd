extends SceneTree
## World 26 ROBOT FACTORY: chimneys, giant gears, and GIANT MAGNETS with BUTTONS (magnet.gd),
## and ROBO KRAG, who is made of STEEL until a magnet drags him in and he's stuck.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/factory_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "factory"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(t: Magnets, n: int) -> void:
	for i in n:
		t.step(1.0 / 60)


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
	check(lv.world == "factory" and Worlds.INFO.factory.name.contains("ROBOT FACTORY"), "the world is ROBOT FACTORY")
	check(Worlds.ORDER[-1] == "factory" and Worlds.INFO.factory.after == "west", "it comes after WILD WEST CANYON")
	check(Bosses.for_world("factory") == "robokrag", "its boss is ROBO KRAG")
	for pic in ["robokrag_1", "robokrag_2", "robokrag_attack", "robokrag_hurt", "robokrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.chimneys >= 3, "chimneys (%d)" % lv.chimneys)
	check(lv.gears >= 3, "giant gears (%d)" % lv.gears)
	check(lv.magnet_spots.size() >= 4, "GIANT MAGNETS (%d)" % lv.magnet_spots.size())
	var t: Magnets = g.magnets
	check(t != null and t.sets.size() == lv.magnet_spots.size(), "a magnet and a button for every spot")
	var lead = g.leader()
	g.invincible = true
	for b: Dictionary in t.sets:
		check(Bunny._free(lv, b.magnet) and Bunny._free(lv, b.button), "magnet and button stand on free ground")
		check(absf(b.magnet.distance_to(b.button) - 6.0) < 0.01, "the button is 6 blocks from its magnet")
	# ---------------- a magnet out in the factory
	var b0: Dictionary = t.sets[0]
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(b0.magnet) < 16.0:
			g.foes.erase(x)
			x.queue_free()
	var away: Vector3 = (b0.button - b0.magnet).normalized()
	lead.position = b0.button + away * 5.0
	lead.vel = Vector3.ZERO
	tick(t, 60)
	check(b0.t < 0 and t.presses == 0 and not b0.glow.visible, "a magnet never switches on by itself")
	var side := Vector3(-away.z, 0, away.x)
	var d1 := dummy(b0.magnet + side * 5.0 + Vector3(0, 0.01, 0))
	var d2 := dummy(b0.magnet - side * 6.5 + Vector3(0, 0.01, 0))
	var far := dummy(b0.magnet - away * (Magnets.PULL + 5.0) + Vector3(0, 0.01, 0))
	var hp_far: int = far.hp
	var far_at: Vector3 = far.position
	var p0: Vector3 = lead.position
	lead.position = b0.button + Vector3(0, 0.01, 0.3)
	p0 = lead.position
	tick(t, 1)
	check(b0.t >= 0 and t.presses == 1 and b0.glow.visible, "stepping on the button switches it on")
	check(b0.cap.position.y < b0.button.y, "the button goes down")
	tick(t, 20)
	check(is_instance_valid(d1) and d1.position.distance_to(b0.magnet) < 4.0, "it drags a bad guy towards it")
	tick(t, int(Magnets.ON * 60))
	check(t.last_hits == 2 and (not is_instance_valid(d1) or d1.dying >= 0 or d1.hp <= 0) and (not is_instance_valid(d2) or d2.dying >= 0 or d2.hp <= 0), "both bad guys near it get zapped (%d)" % t.last_hits)
	check(is_instance_valid(far) and far.hp == hp_far and far.position.distance_to(far_at) < 0.01, "... but not one far away")
	check(lead.position.distance_to(p0) < 0.01 and g.hearts == g.max_hearts(), "it never pulls or hurts you")
	check(b0.t < 0 and not b0.glow.visible and b0.wait > 0, "then it switches off and rests")
	tick(t, int(Magnets.REST * 60) + 60)
	check(t.presses == 1 and not b0.armed, "the button stays down while you stand on it")
	lead.position = b0.button + away * 5.0
	tick(t, 2)
	check(b0.armed and b0.cap.position.y > b0.button.y, "step off: the button pops up")
	# ---------------- ROBO KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "robokrag":
			k = x
	check(k != null and k.is_boss, "ROBO KRAG should be in his workshop")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = t.sets.size()
		k.position = mid
		lead.position = mid + Vector3(0, 0, 5)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and t.sets.size() == n0 + 4, "4 GIANT MAGNETS in his workshop (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.mag.magnet.x, l.mag.magnet.z)) and ar.grow(-1.5).has_point(Vector2(l.mag.button.x, l.mag.button.z)), "magnet and button are inside the workshop")
		check(k.armoured(), "he's made of STEEL")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.sticks == 0, "hits do nothing")
		# a magnet with him far away: nothing
		var s0: Dictionary = k.lamps[0].mag
		var s3: Dictionary = k.lamps[3].mag
		k.position = s3.magnet + Vector3(0, 0.05, 0)
		k.position.x = mid.x
		var far_k: Vector3 = k.position
		k.state = "walk"
		lead.position = s0.button + Vector3(0, 0.01, 0.2)
		tick(t, int(Magnets.ON * 60) + 5)
		check(Vector2(far_k.x - s0.magnet.x, far_k.z - s0.magnet.z).length() > Magnets.PULL + k.hw, "(the far spot is out of reach)")
		check(k.sticks == 0 and k.hp == hp1 and k.armoured() and k.position.distance_to(far_k) < 0.01, "a magnet far from him does nothing")
		# get him near a magnet, then the button: it drags him in
		var s1: Dictionary = k.lamps[1].mag
		k.position = s1.magnet + (mid - s1.magnet).normalized() * 5.0 + Vector3(0, 0.05, 0)
		k.state = "walk"
		lead.position = s1.button + Vector3(0, 0.01, 0.2)
		tick(t, 8)
		check(k.sticks == 0 and k.armoured(), "he isn't stuck straight away: it has to drag him in")
		tick(t, int(Magnets.ON * 60))
		check(k.sticks == 1 and not k.armoured() and k.state == "lit" and k.harmless, "the magnet drags him in: CLANG! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		check(Vector2(k.position.x - s1.magnet.x, k.position.z - s1.magnet.z).length() < Magnets.STICK + k.hw + 0.2, "he's on the magnet")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's stuck (%d)" % k.hp)
		lead.position = mid + Vector3(0, 0, 5)
		run(k, lead, int(Foe.MAGNET_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he pulls himself off (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
