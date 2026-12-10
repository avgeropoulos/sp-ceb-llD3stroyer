extends SceneTree
## World 36 PLAYGROUND: SEESAWS (seesaw.gd), swing sets, slides, sandboxes, monkey bars, and
## TEETER KRAG, who is TOO STRONG until a seesaw ball lands on him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/playground_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "playground"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Seesaws, n: int) -> void:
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
	check(lv.world == "playground" and Worlds.INFO.playground.name.contains("PLAYGROUND"), "the world is PLAYGROUND")
	check(Worlds.ORDER.has("playground") and Worlds.INFO.playground.after == "games", "it comes after GAME NIGHT")
	check(Bosses.for_world("playground") == "teeterkrag", "its boss is TEETER KRAG")
	for pic in ["teeterkrag_1", "teeterkrag_2", "teeterkrag_attack", "teeterkrag_hurt", "teeterkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.seesaw_spots.size() >= 5, "SEESAWS (%d)" % lv.seesaw_spots.size())
	check(lv.swing_sets >= 3, "swing sets (%d)" % lv.swing_sets)
	check(lv.play_slides >= 3, "slides (%d)" % lv.play_slides)
	check(lv.sandboxes >= 2, "sandboxes (%d)" % lv.sandboxes)
	check(lv.monkey_bars >= 3, "monkey bars (%d)" % lv.monkey_bars)
	var h: Seesaws = g.seesaws
	check(h != null and h.saws.size() == lv.seesaw_spots.size(), "a seesaw for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for s: Dictionary in h.saws:
		check(Bunny._free(lv, s.pos) and Bunny._free(lv, h.high_end(s)) and Bunny._free(lv, h.landing(s)), "every seesaw and its landing spot is on free flat ground")
		check(lv.get_cell(int(floorf(h.landing(s).x)), int(s.pos.y) - 1, int(floorf(h.landing(s).z))) == Level.WOOL_RED, "... with a red X where the ball lands")
	# ---------------- a seesaw out on the lawn
	var s0: Dictionary = h.saws[0]
	var p0: Vector3 = s0.pos
	var dir: Vector3 = s0.dir
	var side := Vector3(-dir.z, 0, dir.x)
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.launches == 0 and s0.state == "ready", "a seesaw never goes off by itself")
	check(absf(s0.plank.rotation.x - Seesaws.TILT) < 0.001 and s0.ball.visible, "the ball sits on the low end")
	check(s0.ball.position.distance_to(h.ball_end(s0)) < 0.01, "... and stays there")
	# walking under the high end: nothing
	lead.position = h.high_end(s0) + Vector3(0, 0.05, 0)
	tick(h, 10)
	check(h.launches == 0, "walking under the high end does nothing")
	# jumping up through it: nothing
	lead.position = h.high_end(s0) + Vector3(0, 1.0, 0)
	lead.vel = Vector3(0, 6, 0)
	tick(h, 3)
	check(h.launches == 0, "... and neither does jumping up past it")
	# bad guys: one on the X, one near it, one far off to the side, one behind
	var d1 := dummy(h.landing(s0) + Vector3(0, 0.01, 0))
	var d2 := dummy(h.landing(s0) + side * 1.2 + Vector3(0, 0.01, 0))
	var d3 := dummy(h.landing(s0) + side * 9.0 + Vector3(0, 0.01, 0))
	var d4 := dummy(p0 - dir * 5.0 + Vector3(0, 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hearts0: int = g.hearts
	# ... landing on the high end
	lead.position = h.high_end(s0) + Vector3(0, 1.2, 0)
	lead.vel = Vector3(0, -4, 0)
	tick(h, 1)
	check(h.launches == 1 and s0.state == "fly", "land on the high end: BOING, the ball flies")
	check(lead.vel.y == Seesaws.BOUNCE, "... and you get a little hop")
	check(absf(s0.plank.rotation.x + Seesaws.TILT) < 0.001, "the plank tips the other way")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, int(Seesaws.FLY * 30))
	check(s0.ball.position.y > p0.y + Seesaws.ARC * 0.7, "the ball flies in a high arc (%.1f)" % (s0.ball.position.y - p0.y))
	check(d1.hp == hp1, "nobody is hurt while it's in the air")
	tick(h, int(Seesaws.FLY * 30) + 4)
	check(s0.state == "rest" and h.thuds == 1 and not s0.ball.visible, "THUD: it comes down")
	check(d1.hp == hp1 - Seesaws.DMG or d1.dying >= 0, "the bad guy on the X is hit")
	check(d2.hp == hp2 - Seesaws.DMG or d2.dying >= 0, "... and so is the one right next to it")
	check(d3.hp == hp3 and d4.hp == hp4, "... not the ones far away")
	check(h.foe_hits == 2 and h.paid == 2 * Seesaws.PAY, "each one pays a coin")
	check(g.hearts == hearts0, "it never hurts you")
	# while there's no ball, jumping on it does nothing
	lead.position = h.high_end(s0) + Vector3(0, 1.2, 0)
	lead.vel = Vector3(0, -4, 0)
	tick(h, 2)
	check(h.launches == 1, "no ball, no launch")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, int(Seesaws.REST * 60) + 5)
	check(s0.state == "ready" and h.reloads == 1 and s0.ball.visible, "then a new ball is on the plank")
	check(absf(s0.plank.rotation.x - Seesaws.TILT) < 0.001, "... and the plank is back")
	# the ball leans towards a bad guy out in front
	for x in [d1, d2, d3, d4]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	var d5 := dummy(h.landing(s0) + side * 3.0 - dir * 2.0 + Vector3(0, 0.01, 0))
	var hp5: int = d5.hp
	check(h.launch(s0), "launch again")
	check(Vector2(s0.to.x - d5.position.x, s0.to.z - d5.position.z).length() < 0.01, "the ball leans towards a bad guy out in front")
	tick(h, int(Seesaws.FLY * 60) + 4)
	check(d5.hp == hp5 - Seesaws.DMG or d5.dying >= 0, "... and lands on him")
	g.foes.erase(d5)
	d5.queue_free()
	# with nobody there it lands on the X
	var s1: Dictionary = h.saws[1]
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(s1.pos) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	check(h.launch(s1) and (s1.to as Vector3).distance_to(h.landing(s1)) < 0.01, "with nobody out in front it lands on the X")
	g.invincible = true
	# ---------------- TEETER KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "teeterkrag":
			k = x
	check(k != null and k.is_boss, "TEETER KRAG should be in his yard")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.saws.size()
		k.position = mid + Vector3(0, 0, -2)
		lead.position = mid + Vector3(0, 0, 3)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.saws.size() == n0 + 4, "4 SEESAWS in his yard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.saw
			var he: Vector3 = h.high_end(t)
			check(ar.grow(-0.5).has_point(Vector2(he.x, he.z)), "the seesaws are inside his yard")
			check(Vector2(h.landing(t).x - mid.x, h.landing(t).z - mid.z).length() < 0.5, "every one is aimed at the middle")
			check(float(t.throw) > 3.0, "... from a good way off (%.1f)" % float(t.throw))
		check(k.armoured(), "he's TOO STRONG")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.seesaw_bonks == 0, "hits do nothing")
		# a ball that lands far from him: nothing
		var b0: Dictionary = k.lamps[0].saw
		var b1: Dictionary = k.lamps[1].saw
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (b1.pos as Vector3) + Vector3(0, 0.05, 0)
		k.state = "walk"
		check(h.launch(b0), "launch one while he's far away")
		tick(h, int(Seesaws.FLY * 60) + 4)
		check(k.seesaw_bonks == 0 and k.armoured(), "a ball that lands far from him does nothing")
		# ... but one he's standing in front of
		k.position = mid + (b1.dir as Vector3) * -2.0
		check(h.launch(b1), "launch one he's in front of")
		check(Vector2(b1.to.x - k.position.x, b1.to.z - k.position.z).length() < 0.01, "the ball leans towards him")
		tick(h, int(Seesaws.FLY * 60) + 4)
		check(k.seesaw_bonks == 1 and h.boss_hits == 1, "it lands on him: KA-BONK! (%d)" % k.seesaw_bonks)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.SEESAW_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
