extends SceneTree
## World 34 FROSTY RINK: PUCKS (puck.gd) on little ice rinks, hockey goals, snow forts, ice
## arches, rink lamps, and HOCKEY KRAG, who is TOO PADDED until a puck slides into him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/rink_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "rink"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Pucks, n: int) -> void:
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
	check(lv.world == "rink" and Worlds.INFO.rink.name.contains("FROSTY RINK"), "the world is FROSTY RINK")
	check(Worlds.ORDER.has("rink") and Worlds.INFO.rink.after == "pinball", "it comes after PINBALL PALACE")
	check(Bosses.for_world("rink") == "hockeykrag", "its boss is HOCKEY KRAG")
	for pic in ["hockeykrag_1", "hockeykrag_2", "hockeykrag_attack", "hockeykrag_hurt", "hockeykrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.puck_spots.size() >= 6, "PUCKS (%d)" % lv.puck_spots.size())
	check(lv.rink_goals >= 3, "hockey goals (%d)" % lv.rink_goals)
	check(lv.rink_forts >= 2, "snow forts (%d)" % lv.rink_forts)
	check(lv.rink_arches >= 3, "ice arches (%d)" % lv.rink_arches)
	check(lv.rink_lamps >= 8, "rink lamps (%d)" % lv.rink_lamps)
	var h: Pucks = g.pucks
	check(h != null and h.list.size() == lv.puck_spots.size(), "a puck for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(h.room(p.home) and h.room(p.home + Vector3(2.0, 0, 0)) and h.room(p.home + Vector3(0, 0, -2.0)) and h.room(p.home + Vector3(-2.0, 0, 2.0)), "every puck sits on a flat rink")
		check(lv.get_cell(int(p.home.x) + 1, int(p.home.y) - 1, int(p.home.z)) == Level.ICE, "... of ice")
	# ---------------- a puck out on its rink
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.home
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 30.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = at + Vector3(6, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.pushes == 0 and c0.state == "rest" and c0.node.position.distance_to(at) < 0.001, "a puck never moves by itself")
	# high above it: nothing
	lead.position = at + Vector3(0, Pucks.HIGH + 0.6, 0)
	tick(h, 2)
	check(h.pushes == 0, "high above it: nothing")
	# bad guys: one in its way, one off to the side
	var d1 := dummy(at + Vector3(-2.2, 0.01, 0))
	var d2 := dummy(at + Vector3(-1.5, 0.01, 3.0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hearts0: int = g.hearts
	var coins0: int = g.coins
	lead.position = at + Vector3(Pucks.R + lead.hw + 0.2, 0.05, 0)
	tick(h, 1)
	check(h.pushes == 1 and c0.state == "slide", "run into it: it slides")
	check(c0.dir.x < -0.99, "... straight away from you")
	lead.position = at + Vector3(8, 0.05, 0)
	tick(h, 20)
	check(c0.at.x < at.x - 2.5, "it slides fast (%.1f)" % (at.x - c0.at.x))
	check(h.foe_hits == 1 and (d1.hp == hp1 - Pucks.DMG or d1.dying >= 0), "it bonks the bad guy in its way")
	check(d2.hp == hp2, "... not the one off to the side")
	check(h.paid == Pucks.PAY and g.coins >= coins0 + Pucks.PAY, "... and that pays a coin")
	check(g.hearts == hearts0, "it never hurts you")
	tick(h, 200)
	check(c0.state != "slide", "then it stops")
	check(h.foe_hits == 1, "one bonk for one bad guy")
	var went: float = Vector2(c0.at.x - at.x, c0.at.z - at.z).length()
	check(went > 2.0 and went <= Pucks.FAR + 0.01, "it went no further than %d blocks (%.1f)" % [int(Pucks.FAR), went])
	check(h.room(c0.at), "... and it stopped on the ground, not in a wall")
	check(absf(c0.at.y - at.y) < 0.01 and absf(c0.at.z - at.z) < 0.01, "... in a straight line")
	# push it again from where it stopped
	var stop_at: Vector3 = c0.at
	if c0.state == "stop":
		lead.position = stop_at + Vector3(-(Pucks.R + lead.hw + 0.2), 0.05, 0)
		tick(h, 1)
		check(h.pushes == 2 and c0.dir.x > 0.99, "you can push it again from there, back the other way")
		lead.position = at + Vector3(0, 20, 0)
		tick(h, 400)
		check(c0.state != "slide", "it stops again")
		# left alone it pops back to its dot
		if c0.state == "stop":
			tick(h, int(Pucks.HOME_T * 60) + 5)
			check(c0.state == "rest" and c0.at.distance_to(at) < 0.01 and c0.node.position.distance_to(at) < 0.01, "left alone, it pops back to its red dot")
	# a wall stops it
	var c1: Dictionary = h.list[1]
	var a1: Vector3 = c1.home
	lv.set_cell(int(a1.x) + 3, int(a1.y), int(a1.z), Level.STONE)
	lead.position = a1 + Vector3(0, 20, 0)
	check(h.push(c1, Vector3.RIGHT), "push another one at a wall")
	tick(h, 60)
	check(c1.state != "slide" and c1.at.x < a1.x + 2.5 and c1.at.x > a1.x + 1.0 and h.walls >= 1, "the wall stops it (%.2f)" % (c1.at.x - a1.x))
	# up against the wall it can't be pushed into the wall (and makes no noise about it)
	var n_push: int = h.pushes
	var n_wall: int = h.walls
	for i in 40:
		c1.cool = 0.0
		lead.position = (c1.at as Vector3) + Vector3(-(Pucks.R + lead.hw + 0.2), 0.05, 0)
		tick(h, 1)
	check(h.pushes == n_push and h.walls == n_wall and c1.state != "slide", "leaning on a puck that's against a wall does nothing")
	check(h.push(c1, Vector3.LEFT), "... but it can still be pushed back the other way")
	lead.position = a1 + Vector3(0, 20, 0)
	g.invincible = true
	# ---------------- HOCKEY KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "hockeykrag":
			k = x
	check(k != null and k.is_boss, "HOCKEY KRAG should be on his rink")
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
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 PUCKS on his rink (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.puck
			check(ar.grow(-2.0).has_point(Vector2(t.home.x, t.home.z)) and h.room(t.home), "the pucks are inside his rink")
		check(k.armoured(), "he's TOO PADDED")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.puck_bonks == 0, "hits do nothing")
		# a puck that just sits next to him: nothing
		var b0: Dictionary = k.lamps[0].puck
		lead.position = mid + Vector3(0, 30, 0)
		k.position = (b0.home as Vector3) + Vector3(0.6, 0.05, 0)
		k.state = "walk"
		tick(h, 30)
		check(k.puck_bonks == 0 and k.armoured(), "a puck that isn't sliding does nothing")
		# ... but one that slides into him
		k.position = (b0.home as Vector3) + Vector3(4.0, 0.05, 0)
		var kx: float = k.position.x
		check(h.push(b0, Vector3.RIGHT), "slide a puck at him")
		tick(h, 40)
		check(k.puck_bonks == 1 and h.boss_hits == 1, "the puck slides into him: BONK!")
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(b0.state != "slide", "... and the puck stops there")
		check(k.position.x > kx, "... he's knocked back")
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.PUCK_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
