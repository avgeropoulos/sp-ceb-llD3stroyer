extends SceneTree
## World 33 PINBALL PALACE: BUMPERS (bumper.gd) on gold rings, giant steel balls, neon ramps,
## flippers, star lights, and PINBALL KRAG, who is TOO BOUNCY until he charges into a bumper.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/pinball_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "pinball"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Bumpers, n: int) -> void:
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
	check(lv.world == "pinball" and Worlds.INFO.pinball.name.contains("PINBALL PALACE"), "the world is PINBALL PALACE")
	check(Worlds.ORDER[-1] == "pinball" and Worlds.INFO.pinball.after == "knight", "it comes after KNIGHTS' FAIR")
	check(Bosses.for_world("pinball") == "pinballkrag", "its boss is PINBALL KRAG")
	for pic in ["pinballkrag_1", "pinballkrag_2", "pinballkrag_attack", "pinballkrag_hurt", "pinballkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.bumper_spots.size() >= 7, "BUMPERS (%d)" % lv.bumper_spots.size())
	check(lv.steel_balls >= 3, "giant steel balls (%d)" % lv.steel_balls)
	check(lv.pin_ramps >= 3, "neon ramps (%d)" % lv.pin_ramps)
	check(lv.flippers >= 3, "flippers (%d)" % lv.flippers)
	check(lv.star_lights >= 10, "star lights (%d)" % lv.star_lights)
	var h: Bumpers = g.bumpers
	check(h != null and h.list.size() == lv.bumper_spots.size(), "a bumper for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos + Vector3(2, 0, 0)) and Bunny._free(lv, p.pos + Vector3(0, 0, -2)), "room to run all round every bumper")
	# ---------------- a bumper out on the table
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 24.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = at + Vector3(6, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.bounces == 0 and h.foe_bounces == 0 and c0.node.position.distance_to(at) < 0.001, "nothing happens by itself")
	var hearts0: int = g.hearts
	var coins0: int = g.coins
	lead.position = at + Vector3(Bumpers.R + lead.hw + 0.2, 0.05, 0)
	tick(h, 1)
	check(h.bounces == 1, "run into the bumper: BOING!")
	check(lead.vel.x > Bumpers.BOUNCE * 0.9 and lead.vel.y > 0, "you're bounced away from it, with a hop (%.1f, %.1f)" % [lead.vel.x, lead.vel.y])
	check(g.hearts == hearts0, "it never hurts you")
	check(g.coins == coins0 + Bumpers.PAY, "DING! A coin")
	lead.position = at + Vector3(Bumpers.R + lead.hw + 0.2, 0.05, 0)
	tick(h, 2)
	check(h.bounces == 1, "it rests a moment before it bounces again")
	for k in 8:
		lead.position = at + Vector3(6, 0.05, 0)
		tick(h, int(Bumpers.COOL * 60) + 3)
		lead.position = at + Vector3(0, 0.05, Bumpers.R + lead.hw + 0.2)
		tick(h, 1)
	check(h.bounces == 9, "then BOING again, every time (%d)" % h.bounces)
	check(g.coins == coins0 + Bumpers.PAY * Bumpers.PAY_MAX, "only the first %d bounces pay (%d)" % [Bumpers.PAY_MAX, g.coins - coins0])
	check(c0.node.position.distance_to(at) < 0.001, "the bumper never moves")
	# a jump over the top doesn't count
	tick(h, 60)
	lead.position = at + Vector3(0, Bumpers.HIGH + 0.6, 0)
	tick(h, 2)
	check(h.bounces == 9, "high above it: nothing")
	# bad guys
	lead.position = at + Vector3(8, 0.05, 0)
	var d1 := dummy(at + Vector3(-(Bumpers.R + 0.2), 0.01, 0))
	var d2 := dummy(at + Vector3(-(Bumpers.R + 3.0), 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	tick(h, 2)
	check(h.foe_bounces == 1 and (d1.hp == hp1 - Bumpers.DMG or d1.dying >= 0), "a bad guy that touches it is bounced and hurt")
	check(d1.dying >= 0 or d1.vel.x < 0, "... away from the bumper")
	check(d2.hp == hp2, "... one further away is not")
	g.invincible = true
	# ---------------- PINBALL KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "pinballkrag":
			k = x
	check(k != null and k.is_boss, "PINBALL KRAG should be on his table")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 BUMPERS on his table (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.bumper
			check(ar.grow(-2.0).has_point(Vector2(t.pos.x, t.pos.z)), "the bumpers are inside his table")
		check(k.armoured(), "he's TOO BOUNCY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.boings == 0, "hits do nothing")
		# walking past a bumper: nothing
		var b0: Dictionary = k.lamps[0].bumper
		lead.position = mid + Vector3(0, 30, 0)
		k.position = b0.pos + Vector3(0.3, 0.05, 0)
		k.state = "walk"
		k.state_t = 0.0
		k._pinball_look(1.0 / 60, g, lead)
		check(k.boings == 0 and k.armoured(), "just walking past a bumper does nothing")
		# ... but charging into one
		k.state = "charge"
		k.heading = Vector3.RIGHT
		k.position = b0.pos + Vector3(-(Bumpers.R + k.hw), 0.05, 0)
		k._pinball_look(1.0 / 60, g, lead)
		check(k.boings == 1 and not k.armoured() and k.state == "lit" and k.harmless, "he charges into a bumper: BOING! (state %s)" % k.state)
		check(k.position.x < b0.pos.x - (Bumpers.R + k.hw), "... and he's bounced back off it")
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.BUMP_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
