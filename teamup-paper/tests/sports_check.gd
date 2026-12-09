extends SceneTree
## World 24 SPORTS PARK: football pitches with goals, hoops, stands and BOMB BALLS you kick
## (kickbomb.gd), and CHAMP KRAG, who is TOO TOUGH to hurt until a kicked bomb ball hits him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/sports_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "sports"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func roll(kb: KickBombs, n: int) -> void:
	for i in n:
		kb.step(1.0 / 60)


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
	check(lv.world == "sports" and Worlds.INFO.sports.name.contains("SPORTS PARK"), "the world is SPORTS PARK")
	check(Worlds.ORDER[-1] == "sports" and Worlds.INFO.sports.after == "circus", "it comes after BIG TOP CIRCUS")
	check(Bosses.for_world("sports") == "champkrag", "its boss is CHAMP KRAG")
	for pic in ["champkrag_1", "champkrag_2", "champkrag_attack", "champkrag_hurt", "champkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.pitches.size() >= 2, "football pitches (%d)" % lv.pitches.size())
	check(lv.hoops >= 3, "hoops (%d)" % lv.hoops)
	check(lv.bomb_spots.size() >= 6, "bomb ball spots (%d)" % lv.bomb_spots.size())
	var kb: KickBombs = g.kick_bombs
	check(kb != null and kb.balls.size() == lv.bomb_spots.size(), "a BOMB BALL on every spot")
	var lead = g.leader()
	g.invincible = true
	for b: Dictionary in kb.balls:
		check(Bunny._free(lv, b.home), "a bomb ball stands on free ground (%s)" % b.home)
	# ---------------- kicking a bomb ball (on a pitch: flat and open)
	var b0: Dictionary = kb.balls[0]
	for x in g.foes.duplicate():   # (clear the pitch)
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(b0.home) < 12.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = b0.home + Vector3(0, 0.01, 4)
	lead.vel = Vector3.ZERO
	roll(kb, 60)
	check(not b0.rolling and b0.at.distance_to(b0.home) < 0.01 and kb.kicks == 0, "a bomb ball stays put by itself")
	var d1 := dummy(b0.home + Vector3(4.0, 0.01, 0.3))
	var d2 := dummy(b0.home + Vector3(5.2, 0.01, -0.8))
	var far := dummy(b0.home + Vector3(-5.0, 0.01, 0))
	var hp_far: int = far.hp
	lead.position = b0.home + Vector3(-0.7, 0.01, 0)
	lead.vel = Vector3(6, 0, 0)
	roll(kb, 1)
	check(b0.rolling and kb.kicks == 1 and b0.dir.x > 0.99, "running into it kicks it the way you ran")
	lead.position = b0.home + Vector3(-0.7, 0.01, 0)
	roll(kb, 60)
	check(not b0.rolling and kb.booms == 1 and not b0.node.visible, "it goes BOOM on the first bad guy it meets")
	check(kb.last_hits == 2 and (not is_instance_valid(d1) or d1.dying >= 0 or d1.hp <= 0) , "... and gets both bad guys near it (%d)" % kb.last_hits)
	check(is_instance_valid(far) and far.hp == hp_far, "... but not one far away")
	check(g.hearts == g.max_hearts(), "the boom never hurts you")
	roll(kb, int(KickBombs.BACK * 60) + 5)
	check(b0.node.visible and b0.at.distance_to(b0.home) < 0.01 and not b0.rolling, "a new ball pops up on the spot")
	roll(kb, 30)
	check(kb.kicks == 1, "... and it waits until you've stepped away")
	lead.position = b0.home + Vector3(0, 0.01, 5)
	lead.vel = Vector3.ZERO
	roll(kb, 3)
	# no bad guy in the way: the fuse runs out
	lead.position = b0.home + Vector3(0, 0.01, -0.7)
	roll(kb, 1)
	check(b0.rolling and b0.dir.z > 0.99, "walking up slowly kicks it away from you")
	lead.position = b0.home + Vector3(0, 0.01, -5)
	roll(kb, int(KickBombs.FUSE * 60) + 3)
	check(not b0.rolling and kb.booms == 2, "its fuse runs out")
	# ---------------- CHAMP KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "champkrag":
			k = x
	check(k != null and k.is_boss, "CHAMP KRAG should be in his castle")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = kb.balls.size()
		k.position = mid
		lead.position = mid + Vector3(0, 0, 5)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 3 and kb.balls.size() == n0 + 3, "3 BOMB BALLS in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.0).has_point(Vector2(l.pos.x, l.pos.z)), "a bomb ball lies inside the castle")
		check(k.armoured(), "he's TOO TOUGH")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.goals == 0, "hits do nothing")
		# kick a ball that misses: nothing
		var ball: Dictionary = k.lamps[0].ball
		k.position = ball.home + Vector3(0, 0, 7)
		k.state = "walk"
		lead.position = ball.home + Vector3(0.7, 0.01, 0)
		lead.vel = Vector3(-6, 0, 0)
		roll(kb, 1)
		check(ball.rolling, "kicked the wrong way")
		lead.position = mid
		roll(kb, int(KickBombs.FUSE * 60) + 3)
		check(k.goals == 0 and k.hp == hp1 and k.armoured(), "a ball that misses does nothing")
		# kick one into him: GOAL!
		ball = k.lamps[1].ball
		var to_mid := Vector3(mid.x - ball.home.x, 0, mid.z - ball.home.z).normalized()
		k.position = ball.home + to_mid * 5.0
		k.state = "walk"
		lead.position = ball.home - to_mid * 0.7
		lead.vel = to_mid * 6.0
		roll(kb, 1)
		check(ball.rolling, "kicked at him")
		lead.position = ball.home - to_mid * 3.0
		roll(kb, 60)
		check(k.goals == 1 and not k.armoured() and k.state == "lit" and k.harmless, "a kicked bomb ball hits him: GOAL! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid + Vector3(0, 0, 5)
		run(k, lead, int(Foe.KICK_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he shakes it off (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
