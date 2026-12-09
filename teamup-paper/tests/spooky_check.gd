extends SceneTree
## World 21 SPOOKY HOLLOW: a graveyard at night with haunted houses and bare trees, and
## SPOOK KRAG the ghost: hits go through him while you look at him; turn your back and he
## sneaks up and turns solid.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/spooky_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "spooky"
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
	check(lv.world == "spooky" and Worlds.INFO.spooky.name.contains("SPOOKY HOLLOW"), "the world is SPOOKY HOLLOW")
	check(Worlds.ORDER[-1] == "spooky" and Worlds.INFO.spooky.after == "dino", "it comes after DINO VALLEY")
	check(Bosses.for_world("spooky") == "spookkrag", "its boss is SPOOK KRAG")
	for pic in ["spookkrag_1", "spookkrag_2", "spookkrag_attack", "spookkrag_hurt", "spookkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	var lantern := 0
	var black := 0
	for i in lv.cells.size():
		var c: int = lv.cells[i]
		if c == Level.LANTERN:
			lantern += 1
		elif c == Level.WOOL_BLACK:
			black += 1
	check(lv.haunted.size() >= 2, "haunted houses (%d)" % lv.haunted.size())
	check(lv.graves >= 25, "a graveyard (%d gravestones)" % lv.graves)
	check(lantern >= 20, "glowing lamps (%d)" % lantern)
	check(black > 150, "dark walls and roofs (%d blocks)" % black)
	for o: Vector2i in lv.haunted:   # you can walk in through the door
		var gy := lv.ground_at(o.x, o.y + 3)
		check(lv.get_cell(o.x, gy, o.y + 3) == Level.AIR and lv.get_cell(o.x, gy + 1, o.y + 3) == Level.AIR, "a haunted house has an open door")
	var ghosts := 0
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "boohoo":
			ghosts += 1
	check(ghosts >= 3, "ghosts float around (%d)" % ghosts)
	# ---------------- SPOOK KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "spookkrag":
			k = x
	check(k != null and k.is_boss, "SPOOK KRAG should be in his castle")
	if k != null:
		var lead = g.leader()
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		k.position = mid
		lead.position = mid + Vector3(0, 0, 4)
		lead.facing = Vector3(0, 0, -1)   # looking right at him
		g.invincible = true
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 90)
		check(not k.looked_away(lead), "(the hero is looking at him)")
		check(k.shadowy() and k.shadow_drawn == 1, "he's a see-through ghost while you look at him")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1, "hits go right through a ghost")
		# turn your back: he sneaks up and turns solid
		k.position = mid
		lead.position = mid + Vector3(0, 0, 4)
		lead.facing = Vector3(0, 0, 1)
		check(k.looked_away(lead), "(the hero turned away)")
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.shadowy(), "not right away")
		var n := 20
		while k.shadowy() and n < 300:
			k.position = mid   # (stay close)
			run(k, lead, 1)
			n += 1
		check(not k.shadowy() and k.state == "lit" and k.harmless, "turn your back for a moment and he turns solid (after %d frames, state %s)" % [n, k.state])
		check(n <= int(Foe.SPOOK_PEEK * 60) + 3, "... in under a second")
		check(k.shadow_drawn == 0, "... and drawn solid")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - 6, "a hit counts double while he's solid (%d -> %d)" % [hp1, k.hp])
		run(k, lead, int(Foe.SPOOK_SOLID * 60) + 5)
		check(k.shadowy() and k.state != "lit" and not k.harmless, "then he's a ghost again (state %s)" % k.state)
		# far away, turning your back does nothing
		k.state = "walk"
		k.state_t = 0.0
		k.position = mid + Vector3(0, 0, -6)
		lead.position = mid + Vector3(0, 0, 8)
		for i in 120:
			k.position = mid + Vector3(0, 0, -6)
			run(k, lead, 1)
		check(k.shadowy(), "he has to be close to be caught")
		# asleep: nothing happens
		k.position = mid
		lead.position = mid + Vector3(0, 0, 4)
		k.state = "sleep"
		run(k, lead, 120)
		check(k.shadowy(), "he can't be caught while he's asleep")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
