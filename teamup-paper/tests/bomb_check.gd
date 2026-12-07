extends SceneTree
## 14-1 BLUE BOMB BATTLEFIELD: BLUE BOMBS stay put (bombers in blue that never walk, a bigger
## blue BOOM), the castle boss is BOOM KRAG, his BOMBS attack throws lit blue bombs around you
## (never more than 4 out), and a blue bomb blowing up next to him hurts him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/bomb_check.gd [-- toy]

var g
var f := 0
var step := 0
var failed := ""


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "bombs"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func _boss_bombs() -> Array:
	var out := []
	for x in g.foes:
		if is_instance_valid(x) and x.dying < 0 and x.blue and x.has_meta("boss_bomb"):
			out.append(x)
	return out


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	if step == 0:
		g.process_mode = Node.PROCESS_MODE_DISABLED
		g.invincible = true
		check(g.level.world == "bombs" and Worlds.INFO.bombs.name.contains("BLUE BOMB"), "the world is BLUE BOMB BATTLEFIELD")
		check(Bosses.for_world("bombs") == "boomkrag", "its boss is BOOM KRAG")
		var blues := 0
		for x in g.foes:
			if is_instance_valid(x) and x.blue:
				blues += 1
				check(x.kind == "bomber", "a blue bomb works like a bomber")
		check(blues >= 4, "blue bombs walk about the battlefield (%d)" % blues)
		var k: Foe = null
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "boomkrag":
				k = x
		check(k != null and k.is_boss, "BOOM KRAG should be in his castle")
		if k == null:
			step = 9
			return false
		g.boss = k
		# his BOMBS attack: 3 lit blue bombs around the hero, never more than 4 out at once
		var lead = g.leader()
		lead.position = Vector3(g.level.arena.get_center().x, g.level.arena_y + 0.05, g.level.arena.get_center().y + 4)
		k.state = "bombs"
		k.state_t = 0
		k.cool = 0
		k._boss_shoot("bombs", g, lead)
		var b := _boss_bombs()
		check(b.size() == 3, "he throws 3 blue bombs (%d)" % b.size())
		check(b.size() > 0 and b[0].state == "lit", "they land already lit")
		for bb in b:
			check(g.level.arena.grow(0.1).has_point(Vector2(bb.position.x, bb.position.z)), "bombs land inside the castle")
		k._boss_shoot("bombs", g, lead)
		check(_boss_bombs().size() == 4, "never more than 4 out (%d)" % _boss_bombs().size())
		# blue bombs never move, lit or not
		var sit: Foe = _boss_bombs()[1]
		for i in 4:   # let it land from its hop
			sit.tick(1.0 / 60, g)
		var p0 := sit.position
		for i in 60:
			sit.tick(1.0 / 60, g)
		check(Vector2(sit.position.x - p0.x, sit.position.z - p0.z).length() < 0.01, "a lit blue bomb stays where it is")
		# one blows up right next to him: it hurts him
		var hp0: int = k.hp
		var bomb: Foe = _boss_bombs()[0]
		bomb.position = k.position + Vector3(1.2, 0, 0)
		k.safe_t = 0
		bomb._explode(g)
		check(k.hp < hp0, "a blue bomb next to BOOM KRAG hurts him (%d -> %d)" % [hp0, k.hp])
		check(bomb.dying >= 0, "and the bomb is gone")
		step = 9
	elif step == 9:
		print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
		quit(1 if failed != "" else 0)
		return true
	if f > 60 * 60:
		print("TEST FAILED: timed out")
		quit(1)
		return true
	return false
