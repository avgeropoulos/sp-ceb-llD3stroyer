extends SceneTree
## World 40 WINDY HILL: BIG FANS (fan.gd), windmills, kites, pinwheels, hay bales, and
## BALLOON KRAG, who is TOO FLOATY until a fan's wind reaches him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/windy_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "windy"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Fans, n: int) -> void:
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
	check(lv.world == "windy" and Worlds.INFO.windy.name.contains("WINDY HILL"), "the world is WINDY HILL")
	check(Worlds.ORDER.has("windy") and Worlds.INFO.windy.after == "ninja", "it comes after NINJA GARDEN")
	check(Bosses.for_world("windy") == "balloonkrag", "its boss is BALLOON KRAG")
	for pic in ["balloonkrag_1", "balloonkrag_2", "balloonkrag_attack", "balloonkrag_hurt", "balloonkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.fan_spots.size() >= 5, "BIG FANS (%d)" % lv.fan_spots.size())
	check(lv.windmills >= 2, "windmills (%d)" % lv.windmills)
	check(lv.kite_poles >= 4, "kites (%d)" % lv.kite_poles)
	check(lv.pinwheels >= 6, "pinwheels (%d)" % lv.pinwheels)
	check(lv.hay_bales >= 5, "hay bales (%d)" % lv.hay_bales)
	var h: Fans = g.fans
	check(h != null and h.list.size() == lv.fan_spots.size(), "a fan for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for b: Dictionary in h.list:
		check(Bunny._free(lv, b.pos) and Bunny._free(lv, b.pos + b.dir * 5.0) and Bunny._free(lv, b.pos + b.dir * Fans.REACH), "every fan has a free flat lane in front")
	# ---------------- a fan out on the hill
	var b0: Dictionary = h.list[0]
	var p0: Vector3 = b0.pos
	var dir: Vector3 = b0.dir
	var side := Vector3(-dir.z, 0, dir.x)
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 36.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.blows == 0 and b0.state == "ready" and b0.green.visible and not b0.red.visible, "a fan never blows by itself (green light)")
	# bad guys: two in the lane, one beside it, one behind, one too far
	var d1 := dummy(p0 + dir * 3.0 + Vector3(0, 0.01, 0))
	var d2 := dummy(p0 + dir * 6.0 + side * 0.8 + Vector3(0, 0.01, 0))
	var d3 := dummy(p0 + dir * 4.0 + side * 4.5 + Vector3(0, 0.01, 0))
	var d4 := dummy(p0 - dir * 4.0 + Vector3(0, 0.01, 0))
	var d5 := dummy(p0 + dir * (Fans.REACH + 5.0) + Vector3(0, 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hp4: int = d4.hp
	var hp5: int = d5.hp
	var at1: Vector3 = d1.position
	var at3: Vector3 = d3.position
	var hearts0: int = g.hearts
	lead.position = p0 - dir * (Fans.R * 0.5) + Vector3(0, 0.05, 0)
	var lead_at: Vector3 = lead.position
	tick(h, 1)
	check(h.blows == 1 and b0.state == "blow" and b0.red.visible, "touch it: WHOOSH (red light)")
	tick(h, 2)
	check(d1.hp == hp1 - Fans.DMG or d1.dying >= 0, "a bad guy in the wind is hit")
	check(d2.hp == hp2 - Fans.DMG or d2.dying >= 0, "... and one farther down the lane")
	check(d3.hp == hp3 and d4.hp == hp4 and d5.hp == hp5, "... not the ones beside it, behind it or too far away")
	tick(h, 40)
	check(d1.dying >= 0 or (d1.position - at1).dot(dir) > 2.0, "he's blown down the lane (%.1f)" % (d1.position - at1).dot(dir))
	check(d1.dying >= 0 or d1.stuck_t > 0, "... and can't walk meanwhile")
	check(d3.position.distance_to(at3) < 0.01, "the one beside the lane isn't")
	check(lead.position.distance_to(lead_at) < 0.01, "the wind never pushes you")
	check(h.foe_hits == 2 and h.paid == 2 * Fans.PAY, "each one pays a coin, once")
	check(g.hearts == hearts0, "the wind never hurts you")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Fans.BLOW * 60))
	check(b0.state == "cool", "then the fan rests (%s)" % b0.state)
	check(h.foe_hits == 2, "nobody is hit twice by one gust")
	for x in [d1, d2]:
		if is_instance_valid(x) and x.dying < 0:
			check(Bunny._free(lv, x.position), "nobody is blown into a wall or off an edge (%s)" % str(x.position - p0))
	lead.position = p0 - dir * (Fans.R * 0.5) + Vector3(0, 0.05, 0)
	tick(h, 30)
	check(h.blows == 1, "it can't blow while it's resting")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Fans.COOL * 60))
	check(b0.state == "ready" and h.rests == 1 and b0.green.visible, "then it's ready again (green light)")
	for x in [d1, d2, d3, d4, d5]:
		if is_instance_valid(x):
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 + Vector3(0, 3.0, 0)
	tick(h, 3)
	check(h.blows == 1, "jumping high over it does nothing")
	g.invincible = true
	# ---------------- BALLOON KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "balloonkrag":
			k = x
	check(k != null and k.is_boss, "BALLOON KRAG should be in his yard")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 BIG FANS in his yard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.fan
			check(ar.grow(-0.5).has_point(Vector2(t.pos.x, t.pos.z)), "the fans are inside his yard")
			check(h.in_lane(t, mid, 0.0), "every one points at the middle")
		check(k.armoured(), "he's TOO FLOATY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.whooshes == 0, "hits do nothing")
		var c0: Dictionary = k.lamps[0].fan
		var c1: Dictionary = k.lamps[1].fan
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (c0.pos as Vector3) - (c0.dir as Vector3) * 1.0 + Vector3(0, 0.05, 0)
		k.state = "walk"
		check(h.blow(c0), "switch one on while he's behind it")
		tick(h, int(Fans.BLOW * 60) + 2)
		check(k.whooshes == 0 and k.armoured(), "wind that misses him does nothing")
		k.position = mid
		check(h.blow(c1), "switch on one he's in front of")
		tick(h, 3)
		check(k.whooshes == 1 and h.boss_hits == 1, "the wind gets him: WHOOSH! (%d)" % k.whooshes)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		tick(h, 60)
		check(k.whooshes == 1 and k.position.distance_to(mid) < 0.5, "one gust only gets him once, and doesn't blow him about")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.WIND_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's floating again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
