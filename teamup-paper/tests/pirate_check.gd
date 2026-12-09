extends SceneTree
## World 19 PIRATE COVE: sandy islands in a shallow sea, wooden pirate ships with decks to
## walk on, and CAPTAIN KRAG, whose armour only a CANNON gets through.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/pirate_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "pirate"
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
	check(lv.world == "pirate" and Worlds.INFO.pirate.name.contains("PIRATE COVE"), "the world is PIRATE COVE")
	check(Worlds.ORDER[-1] == "pirate" and Worlds.INFO.pirate.after == "city", "it comes after THE BIG CITY")
	check(Bosses.for_world("pirate") == "captainkrag", "its boss is CAPTAIN KRAG")
	for pic in ["captainkrag_1", "captainkrag_2", "captainkrag_attack", "captainkrag_hurt", "captainkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	# the cove: sea, sand, ships
	var water := 0
	var sand := 0
	var sail := 0
	for i in lv.cells.size():
		var c: int = lv.cells[i]
		if c == Level.WATER:
			water += 1
		elif c == Level.SAND:
			sand += 1
		elif c == Level.WOOL_WHITE:
			sail += 1
	check(water > 800, "a shallow sea (%d water blocks)" % water)
	check(sand > 3000, "sandy islands (%d sand blocks)" % sand)
	check(lv.ships.size() >= 3, "pirate ships in the sea (%d)" % lv.ships.size())
	check(sail >= lv.ships.size() * 15, "... with white sails (%d blocks)" % sail)
	for s: Vector3i in lv.ships:
		check(lv.get_cell(s.x + 2, s.y - 1, s.z + 1) == Level.PLANKS and lv.get_cell(s.x + 2, s.y, s.z + 1) == Level.AIR, "a deck you can walk on")
		check(lv.get_cell(s.x, s.y + 4, s.z) == Level.LOG, "a mast")
		check(not lv.arena.grow(4).has_point(Vector2(s.x, s.z)), "no ship in the castle")
	var start_g: int = lv.ground_at(floori(lv.start_pos.x), floori(lv.start_pos.z))
	check(absf(lv.start_pos.y - start_g) < 0.6 and lv.get_cell(floori(lv.start_pos.x), start_g - 1, floori(lv.start_pos.z)) != Level.WATER, "the start is on dry land")
	# ---------------- CAPTAIN KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "captainkrag":
			k = x
	check(k != null and k.is_boss, "CAPTAIN KRAG should be in his castle")
	if k != null:
		var lead = g.leader()
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		k.position = mid
		lead.position = mid + Vector3(0, 0, 3)
		g.invincible = true
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4, "4 CANNONS in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.5).has_point(Vector2(l.pos.x, l.pos.z)), "a cannon stands inside the castle")
			check(l.on <= 0, "... loaded")
		check(k.armoured(), "he wears his armour")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1, "hits go CLANG on his armour")
		# touch a cannon: BOOM, a cannonball flies at him
		var l0: Dictionary = k.lamps[0]
		lead.position = l0.pos + Vector3(0.6, 0.05, 0)
		k.state = "walk"
		k.state_t = 0.0
		k.safe_t = 0
		run(k, lead, 2)
		check(l0.on > 0 and k.ball_t >= 0 and k.ball.visible, "touching a CANNON fires it")
		check(k.armoured() and k.hp == hp1, "(the ball is still in the air)")
		run(k, lead, int(Foe.CANNON_FLY * 60) + 3)
		check(not k.armoured() and k.state == "lit" and k.harmless, "the cannonball makes him dizzy (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and hurts him (%d -> %d)" % [hp1, k.hp])
		check(not k.ball.visible, "the ball is gone")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		# the same cannon is loading: touching it again does nothing
		lead.position = l0.pos + Vector3(0.6, 0.05, 0)
		run(k, lead, 5)
		check(k.ball_t < 0, "a loading cannon can't fire")
		lead.position = mid + Vector3(0, 0, 3)
		run(k, lead, int(Foe.CANNON_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he shakes it off (state %s)" % k.state)
		var hp2: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp2, "and his armour is back")
		k.state = "sleep"
		run(k, lead, int(Foe.CANNON_LOAD * 60))
		check(l0.on == 0.0, "the cannon loads again after a bit")
		run(k, lead, 5)
		check(k.ball_t < 0, "cannons don't fire while he's asleep")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
