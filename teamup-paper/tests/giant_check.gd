extends SceneTree
## World 17 GIANT LAND: giant bad guys (twice the size, much more health) and swarms of tiny
## ones, and TITAN KRAG, who is too big to hurt until he shrinks.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/giant_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "giant"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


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
	check(g.level.world == "giant" and Worlds.INFO.giant.name.contains("GIANT LAND"), "the world is GIANT LAND")
	check(Worlds.ORDER[-1] == "giant" and Worlds.INFO.giant.after == "volcano", "it comes after BUMPO VOLCANO")
	check(Bosses.for_world("giant") == "titankrag" and "shrink" in Bosses.INFO.titankrag.attacks, "its boss is TITAN KRAG, who shrinks")
	for pic in ["titankrag_1", "titankrag_2", "titankrag_attack", "titankrag_hurt", "titankrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	var giants := 0
	var tinies := 0
	var k: Foe = null
	for x in g.foes:
		if not is_instance_valid(x):
			continue
		if x.kind == "titankrag":
			k = x
		elif x.size_k > 1.5:
			giants += 1
			check(x.scale.x > 1.9 and x.hw > 0.6, "a giant %s is drawn and hit twice the size" % x.kind)
		elif x.size_k < 0.8:
			tinies += 1
			check(x.hp == 1 or x.kind == "bomber", "a tiny %s goes down in one hit (hp %d)" % [x.kind, x.hp])
		elif x.get_meta("camp", false):
			check(x.size_k == 1.0, "the camp's bad guys are the usual size")
	check(giants >= 6, "giants wander about (%d)" % giants)
	check(tinies >= 6, "and swarms of tiny ones (%d)" % tinies)
	# a giant grumbler has 2.5x the health of a normal one
	var lead = g.leader()
	var a := Foe.new()
	g.level.add_child(a)
	a.init(g.level, "grumbler", lead.position + Vector3(5, 0, 0))
	var hp0: int = a.hp
	a.resize(Level.GIANT_K)
	check(a.hp > hp0 * 2 and a.max_hp == a.hp, "a giant has much more health (%d -> %d)" % [hp0, a.hp])
	a.remove()
	# ---------------- TITAN KRAG
	check(k != null and k.is_boss, "TITAN KRAG should be in his castle")
	if k != null:
		var ar: Rect2 = g.level.arena
		var mid := Vector3(ar.get_center().x, g.level.arena_y + 0.05, ar.get_center().y)
		k.position = mid
		lead.position = mid + Vector3(0, 0, 4)
		g.invincible = true
		k.state = "walk"
		k.state_t = 0.0
		for i in 30:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
		check(k.scale.x > 1.3 and k.height > 3.0, "he's a giant (scale %.2f, %.1f tall)" % [k.scale.x, k.height])
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(2, g)
		check(k.hp == hp1, "TOO BIG: a stomp does nothing")
		# his third attack is SHRINK
		k.state = "shrink"
		k.state_t = 0.0
		for i in 70:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
		check(k.state == "tiny" and k.harmless, "he runs out of puff and shrinks (state %s)" % k.state)
		for i in 40:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
		check(k.scale.x < 0.5 and k.height < 1.4, "now he's little (scale %.2f)" % k.scale.x)
		var d0: float = Vector2(k.position.x - lead.position.x, k.position.z - lead.position.z).length()
		var inside := true
		for i in 120:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
			if not ar.grow(-0.3).has_point(Vector2(k.position.x, k.position.z)):
				inside = false
		var d1: float = Vector2(k.position.x - lead.position.x, k.position.z - lead.position.z).length()
		check(d1 > d0 + 1.0, "and runs away from you (%.1f -> %.1f)" % [d0, d1])
		check(inside, "but stays in his castle")
		k.safe_t = 0
		k.hurt(2, g)
		check(k.hp == hp1 - 6, "a stomp on the little guy counts three times (%d -> %d)" % [hp1, k.hp])
		for i in int(Foe.TITAN_TINY * 60) + 80:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
			if k.state == "walk":
				break
		check(k.state == "walk" and not k.harmless, "then he grows back (state %s)" % k.state)
		for i in 40:
			k.state_t += 1.0 / 60
			k._boss_open(1.0 / 60, g, lead)
		check(k.scale.x > 1.3, "into a giant again")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
