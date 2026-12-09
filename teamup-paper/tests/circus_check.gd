extends SceneTree
## World 23 BIG TOP CIRCUS: striped tents, giant balls, flag poles and bouncy TRAMPOLINES, and
## STILT KRAG, who is TOO TALL to hurt until you bounce off a trampoline onto his head.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/circus_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "circus"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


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
	check(lv.world == "circus" and Worlds.INFO.circus.name.contains("BIG TOP CIRCUS"), "the world is BIG TOP CIRCUS")
	check(Worlds.ORDER[-1] == "circus" and Worlds.INFO.circus.after == "disco", "it comes after DISCO PARK")
	check(Bosses.for_world("circus") == "stiltkrag", "its boss is STILT KRAG")
	for pic in ["stiltkrag_1", "stiltkrag_2", "stiltkrag_attack", "stiltkrag_hurt", "stiltkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.tents.size() >= 2, "striped tents (%d)" % lv.tents.size())
	check(lv.trampolines.size() >= 5, "trampolines (%d)" % lv.trampolines.size())
	var n_world: int = lv.trampolines.size()
	for t: Vector3 in lv.trampolines:
		check(lv.get_cell(floori(t.x), floori(t.y) - 1, floori(t.z)) == Level.WOOL_WHITE, "a trampoline has a white middle")
		check(lv.get_cell(floori(t.x) + 1, floori(t.y) - 1, floori(t.z)) == Level.WOOL_BLUE, "... and a blue edge")
		for y in range(floori(t.y), floori(t.y) + 8):
			check(lv.get_cell(floori(t.x), y, floori(t.z)) == Level.AIR, "... with open sky above")
	# ---------------- a trampoline bounce
	var lead = g.leader()
	var t0: Vector3 = lv.trampolines[0]
	lead.position = t0 + Vector3(6, 0.01, 0)
	lead.on_floor = true
	lead.vel = Vector3.ZERO
	check(not g.tramp_check(lead) and not g.tramp_air, "standing next to a trampoline does nothing")
	lead.position = t0 + Vector3(0.6, 0.01, -0.4)
	lead.on_floor = true
	check(g.tramp_check(lead) and g.tramp_air and is_equal_approx(lead.vel.y, Level.TRAMP_V), "standing on one: BOING!")
	var top: float = lead.position.y
	for i in 200:
		lead.vel.y -= Actor.GRAVITY / 60.0
		lead.move(1.0 / 60)
		top = maxf(top, lead.position.y)
		if lead.on_floor:
			break
	check(top - t0.y > 6.0 and top - t0.y < 9.0, "it throws you about 7 blocks up (%.1f)" % (top - t0.y))
	lead.position = t0 + Vector3(6, 0.01, 0)
	lead.on_floor = true
	g.tramp_check(lead)
	check(not g.tramp_air, "landing on the ground ends the bounce")
	lead.position = t0 + Vector3(0.3, 0.01, 0.3)
	lead.on_floor = false
	check(not g.tramp_check(lead), "flying over one doesn't count")
	# ---------------- STILT KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "stiltkrag":
			k = x
	check(k != null and k.is_boss, "STILT KRAG should be in his castle")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		k.position = mid
		lead.position = mid + Vector3(0, 0, 5)
		lead.on_floor = true
		lead.vel = Vector3.ZERO
		g.invincible = true
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 60)
		check(k.lamps.size() == 4 and lv.trampolines.size() == n_world + 4, "4 TRAMPOLINES in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.5).has_point(Vector2(l.pos.x, l.pos.z)), "a trampoline lies inside the castle")
			check(lv.tramp_at(l.pos + Vector3(0.5, 0.01, 0.5)) >= 0, "... and it bounces")
		check(k.armoured() and absf(k.lift - Foe.STILT_H) < 0.01 and k.stilts.visible, "he's up on his stilts: TOO TALL (lift %.1f)" % k.lift)
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.timbers == 0, "hits from the ground do nothing")
		# jumping at him without a trampoline: nothing
		lead.position = k.position + Vector3(0.3, Foe.STILT_H + 1.0, 0)
		lead.vel = Vector3(0, -5, 0)
		lead.on_floor = false
		g.tramp_air = false
		k.state = "walk"
		run(k, lead, 1)
		check(k.timbers == 0 and k.armoured(), "an ordinary jump isn't high enough")
		# off a trampoline, but still going up past him: nothing yet
		g.tramp_air = true
		lead.position = k.position + Vector3(0.3, Foe.STILT_H + 1.0, 0)
		lead.vel = Vector3(0, 8, 0)
		k.state = "walk"
		run(k, lead, 1)
		check(k.timbers == 0, "flying up past him doesn't count")
		# coming down far away: nothing
		lead.position = k.position + Vector3(Foe.STILT_R + 1.5, Foe.STILT_H + 1.0, 0)
		lead.vel = Vector3(0, -8, 0)
		k.state = "walk"
		run(k, lead, 1)
		check(k.timbers == 0, "coming down next to him misses")
		# coming down on his head: TIMBER!
		lead.position = k.position + Vector3(0.3, Foe.STILT_H + 1.0, 0)
		lead.vel = Vector3(0, -8, 0)
		k.state = "walk"
		run(k, lead, 1)
		check(k.timbers == 1 and not k.armoured() and k.state == "lit" and k.harmless, "bounced onto his head: TIMBER! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		check(lead.vel.y > 0, "you bounce off him")
		lead.position = mid + Vector3(0, 0, 5)
		lead.on_floor = true
		g.tramp_air = false
		run(k, lead, 30)
		check(k.lift < 0.01 and not k.stilts.visible, "he's on the ground (lift %.2f)" % k.lift)
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		run(k, lead, int(Foe.STILT_STUN * 60) + 60)
		check(k.armoured() and k.state != "lit" and not k.harmless and absf(k.lift - Foe.STILT_H) < 0.01, "then he climbs back up (state %s, lift %.1f)" % [k.state, k.lift])
		# a stomp that lands on his box during a trampoline bounce works too
		g.tramp_air = true
		k.safe_t = 0
		k.hurt(3, g)
		check(k.timbers == 2, "a trampoline stomp knocks him off too")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
