extends SceneTree
## World 25 WILD WEST CANYON: red mesas, a wooden town, water towers, and TNT barrels with
## PLUNGERS (tnt.gd), and BANDIT KRAG, who is TOO QUICK to hurt until a TNT barrel blows up
## next to him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/west_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "west"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(t: TntBarrels, n: int) -> void:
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
	check(lv.world == "west" and Worlds.INFO.west.name.contains("WILD WEST"), "the world is WILD WEST CANYON")
	check(Worlds.ORDER[-1] == "west" and Worlds.INFO.west.after == "sports", "it comes after SPORTS PARK")
	check(Bosses.for_world("west") == "banditkrag", "its boss is BANDIT KRAG")
	for pic in ["banditkrag_1", "banditkrag_2", "banditkrag_attack", "banditkrag_hurt", "banditkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.mesas >= 3, "red mesas (%d)" % lv.mesas)
	check(lv.saloons.size() >= 2, "wooden houses (%d)" % lv.saloons.size())
	for s: Vector2i in lv.saloons:
		var sg := lv.ground_at(s.x, s.y + 1)
		check(lv.get_cell(s.x, sg, s.y) == Level.AIR and lv.get_cell(s.x, sg + 1, s.y) == Level.AIR, "a house has an open doorway")
	check(lv.tnt_spots.size() >= 4, "TNT barrels (%d)" % lv.tnt_spots.size())
	var t: TntBarrels = g.tnt
	check(t != null and t.sets.size() == lv.tnt_spots.size(), "a barrel and a plunger for every spot")
	var lead = g.leader()
	g.invincible = true
	for b: Dictionary in t.sets:
		check(Bunny._free(lv, b.barrel) and Bunny._free(lv, b.plunger), "barrel and plunger stand on free ground")
		check(absf(b.barrel.distance_to(b.plunger) - 5.0) < 0.01 and b.barrel.distance_to(b.plunger) > TntBarrels.BLAST, "the plunger is outside the boom")
	# ---------------- a barrel out in the canyon
	var b0: Dictionary = t.sets[0]
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(b0.barrel) < 14.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = b0.plunger + (b0.plunger - b0.barrel).normalized() * 5.0
	lead.vel = Vector3.ZERO
	tick(t, 60)
	check(b0.t < 0 and t.presses == 0 and b0.node.visible, "a barrel never goes off by itself")
	var d1 := dummy(b0.barrel + Vector3(1.5, 0.01, 0.5))
	var d2 := dummy(b0.barrel + Vector3(-1.2, 0.01, -1.0))
	var far := dummy(b0.barrel + (b0.barrel - b0.plunger).normalized() * 9.0)
	var hp_far: int = far.hp
	lead.position = b0.plunger + Vector3(0, 0.01, 0.3)
	tick(t, 1)
	check(b0.t >= 0 and t.presses == 1, "touching the plunger starts the fuse")
	check(b0.handle.position.y < b0.plunger.y + 0.4, "the handle goes down")
	tick(t, int(TntBarrels.FUSE * 60) + 3)
	check(t.booms == 1 and not b0.node.visible, "KABOOM")
	check(t.last_hits == 2 and (not is_instance_valid(d1) or d1.dying >= 0 or d1.hp <= 0) and (not is_instance_valid(d2) or d2.dying >= 0 or d2.hp <= 0), "it gets both bad guys near the barrel (%d)" % t.last_hits)
	check(is_instance_valid(far) and far.hp == hp_far, "... but not one far away")
	check(g.hearts == g.max_hearts(), "the boom never hurts you")
	tick(t, int(TntBarrels.BACK * 60) + 5)
	check(b0.node.visible, "a new barrel comes back")
	tick(t, 60)
	check(t.presses == 1 and not b0.armed, "... but the handle stays down while you stand on it")
	lead.position = b0.plunger + (b0.plunger - b0.barrel).normalized() * 5.0
	tick(t, 2)
	check(b0.armed and b0.handle.position.y > b0.plunger.y + 0.45, "step away: the handle pops up")
	# ---------------- BANDIT KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "banditkrag":
			k = x
	check(k != null and k.is_boss, "BANDIT KRAG should be in his hideout")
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
		check(k.lamps.size() == 4 and t.sets.size() == n0 + 4, "4 TNT barrels in his hideout (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-1.5).has_point(Vector2(l.tnt.barrel.x, l.tnt.barrel.z)) and ar.grow(-1.5).has_point(Vector2(l.tnt.plunger.x, l.tnt.plunger.z)), "barrel and plunger are inside the hideout")
			check(l.tnt.barrel.distance_to(l.tnt.plunger) > TntBarrels.BLAST, "its plunger is outside the boom")
		check(k.armoured(), "he's TOO QUICK")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.blasts == 0, "hits do nothing")
		# a boom with him far away: nothing
		var s0: Dictionary = k.lamps[0].tnt
		k.position = s0.barrel + (mid - s0.barrel).normalized() * 9.0
		k.state = "walk"
		lead.position = s0.plunger + Vector3(0, 0.01, 0.2)
		tick(t, int(TntBarrels.FUSE * 60) + 5)
		check(not s0.node.visible, "that barrel blew up")
		check(k.blasts == 0 and k.hp == hp1 and k.armoured(), "a boom far from him does nothing")
		# get him next to a barrel, then the plunger: KABOOM
		var s1: Dictionary = k.lamps[1].tnt
		k.position = s1.barrel + Vector3(0, 0.05, 1.5)
		k.state = "walk"
		lead.position = s1.plunger + Vector3(0, 0.01, 0.2)
		tick(t, int(TntBarrels.FUSE * 60) + 5)
		check(k.blasts == 1 and not k.armoured() and k.state == "lit" and k.harmless, "a TNT boom next to him: KABOOM! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid + Vector3(0, 0, 5)
		run(k, lead, int(Foe.TNT_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he shakes it off (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
