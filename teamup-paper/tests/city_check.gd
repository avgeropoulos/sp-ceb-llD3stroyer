extends SceneTree
## World 18 THE BIG CITY: skyscrapers with lit windows and street lamps at night, and
## SHADOW KRAG, a see-through shadow that hits go through until a SPOTLIGHT catches him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/city_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "city"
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
	check(lv.world == "city" and Worlds.INFO.city.name.contains("BIG CITY"), "the world is THE BIG CITY")
	check(Worlds.ORDER[-1] == "city" and Worlds.INFO.city.after == "giant", "it comes after GIANT LAND")
	check(Bosses.for_world("city") == "shadowkrag", "its boss is SHADOW KRAG")
	for pic in ["shadowkrag_1", "shadowkrag_2", "shadowkrag_attack", "shadowkrag_hurt", "shadowkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	# the city: roads, lit windows, street lamps, tall towers
	var road := 0
	var lit := 0
	var windows := 0
	var tall := 0
	for i in lv.cells.size():
		var c: int = lv.cells[i]
		if c == Level.ROAD:
			road += 1
		elif c == Level.LANTERN:
			lit += 1
		elif c == Level.WINDOW:
			windows += 1
	for x in range(4, lv.sx - 4, 2):
		for z in range(4, lv.sz - 4, 2):
			if not lv.arena.grow(6).has_point(Vector2(x, z)) and lv.ground_at(x, z) >= 15 and lv.get_cell(x, lv.ground_at(x, z) - 1, z) in [Level.STONE_BRICK, Level.IRON_BLOCK, Level.BRICK, Level.WOOL_BLUE, Level.STONE]:
				tall += 1
	check(road > 3000, "streets (%d road blocks)" % road)
	check(lit > 80 and windows > 60, "lit and dark windows, street lamps (%d, %d)" % [lit, windows])
	check(tall > 20, "skyscraper roofs you can stand on (%d spots)" % tall)
	var start_g: int = lv.ground_at(floori(lv.start_pos.x), floori(lv.start_pos.z))
	check(absf(lv.start_pos.y - start_g) < 0.6, "the start is on the street, not on a roof")
	# ---------------- SHADOW KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "shadowkrag":
			k = x
	check(k != null and k.is_boss, "SHADOW KRAG should be in his castle")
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
		check(k.lamps.size() == 4, "4 SPOTLIGHTS in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.5).has_point(Vector2(l.pos.x, l.pos.z)), "a spotlight stands inside the castle")
			check(l.pos.distance_to(mid) > Foe.LAMP_R + 1.0, "... away from the middle")
			check(not l.on_node.visible and l.on <= 0, "... and starts switched off")
		check(k.shadowy() and k.shadow_drawn == 1, "he's a see-through shadow")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1, "hits go right through him")
		g.boss = k
		g.boss_on = true
		k.facing = Vector3(0, 0, -1)
		lead.position = k.position + Vector3(0, 0, 2.0)
		lead.on_floor = true
		check(g.grab._tail_target(lead) == null, "no grabbing a shadow by the tail")
		k.solid_t = 1.0
		check(g.grab._tail_target(lead) == k, "(a solid Krag can be grabbed there)")
		k.solid_t = 0.0
		# touch a spotlight: it switches on, he isn't in it yet
		var l0: Dictionary = k.lamps[0]
		lead.position = l0.pos + Vector3(0.6, 0.05, 0)
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 2)
		check(l0.on > 0 and l0.on_node.visible, "touching a SPOTLIGHT switches it on")
		check(k.shadowy(), "he's still a shadow outside the light")
		# he walks to you... into the light
		var n := 0
		while k.shadowy() and n < 900:
			if not k.state in ["walk", "lit"]:
				k.state = "walk"
			run(k, lead, 1)
			n += 1
		check(not k.shadowy() and k.state == "lit" and k.harmless, "walking into the light makes him solid and dizzy (after %d frames, state %s)" % [n, k.state])
		check(k.shadow_drawn == 0, "... and drawn solid")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - 6, "now a hit counts, double (%d -> %d)" % [hp1, k.hp])
		run(k, lead, int(Foe.SHADOW_STUN * 60) + 5)
		check(k.shadowy() and k.state == "walk" and not k.harmless, "then he slips back into the dark (state %s)" % k.state)
		check(l0.on < 0 and not l0.on_node.visible, "... and smashes the light that caught him")
		lead.position = l0.pos + Vector3(0.6, 0.05, 0)
		k.position = mid
		run(k, lead, 3)
		check(l0.on < 0, "a smashed light can't be switched on right away")
		lead.position = mid + Vector3(0, 0, 3)
		k.position = mid + Vector3(0, 0, -2)
		k.state = "sleep"
		run(k, lead, int(Foe.LAMP_COOL * 60) + 5)
		check(l0.on == 0.0 and l0.tip.visible, "it mends itself after a bit")
		# a light goes out by itself
		var l1: Dictionary = k.lamps[1]
		l1.on = 0.2
		l1.on_node.visible = true
		run(k, lead, 20)
		check(l1.on == 0.0 and not l1.on_node.visible, "a spotlight goes out after a while")
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - 6, "and he can't be hurt again")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
