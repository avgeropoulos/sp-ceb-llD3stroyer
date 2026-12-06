extends SceneTree
## WONDER KING KRAG (13-1 WONDER WORLD): his WONDER EFFECTS work and wear off:
## GIANT KRAG (bigger body and box), FLOATY (low gravity), SPIKE RAIN, BOMB PARTY.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/wonder_check.gd [-- toy]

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
	Boot.level = "wonder"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	if step == 0:
		g.process_mode = Node.PROCESS_MODE_DISABLED
		g.invincible = true
		check(g.level.world == "wonder" and Bosses.for_world("wonder") == "wonderkrag", "WONDER WORLD's boss is WONDER KING KRAG")
		var k: Foe = null
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "wonderkrag":
				k = x
		check(k != null and k.is_boss, "WONDER KING KRAG should be in his castle")
		if k == null:
			step = 9
			return false
		check("wonder" in Bosses.INFO.wonderkrag.attacks, "he has WONDER attacks")
		# GIANT
		var h0: float = k.height
		g.wonder_i = 0
		g.wonder_effect(k)
		for i in 60:
			k.tick(1.0 / 60, g)
		check(k.scale.x > 1.5 and k.height > h0 * 1.5, "GIANT KRAG should be twice as big (%.2f)" % k.scale.x)
		k.giant_t = 0.01
		k.tick(1.0 / 60, g)
		check(absf(k.height - h0) < 0.01 and k.scale.x < 1.01, "and back to normal after")
		# FLOATY
		var gr: float = g.grav
		g.wonder_effect(k)
		check(g.grav < gr * 0.6, "FLOATY lowers gravity")
		g.wonder_float_t = 0.01
		g._wonder_step(0.02)
		check(absf(g.grav - gr) < 0.001, "FLOATY wears off (%.2f)" % g.grav)
		# SPIKE RAIN
		var shots0: int = g.shots.size()
		g.wonder_effect(k)
		for i in 60:
			g._wonder_step(1.0 / 60)
		check(g.shots.size() > shots0, "SPIKE RAIN drops spiky balls")
		g.wonder_rain_t = 0
		# BOMB PARTY
		var bombs0 := 0
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "bomber":
				bombs0 += 1
		g.wonder_effect(k)
		var bombs := 0
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "bomber":
				bombs += 1
		check(bombs == bombs0 + 3, "BOMB PARTY brings 3 walking bombs (%d)" % (bombs - bombs0))
		check(g.wonder_i == 4, "the effects take turns")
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
