extends SceneTree
## KRAG JR. AMBUSH: after a while out in a world he swoops in (once per visit, never at home),
## dives at you, 3 stomps beat him (+20 coins, full SUPER bar), and running far away makes him leave.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/ambush_check.gd [-- toy]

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
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func krag() -> Foe:
	for x in g.foes:
		if is_instance_valid(x) and x.ambush and x.alive and x.dying < 0:
			return x
	return null


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	match step:
		0:
			g.process_mode = Node.PROCESS_MODE_DISABLED
			var l: Hero = g.leader()
			l.position = g.level.start_pos
			l.vel = Vector3.ZERO
			for i in 20:
				g._update_leader(l, 1.0 / 60)
			g._ambush_step(1.0)
			check(krag() == null, "no ambush right away")
			g.ambush_t = g.AMBUSH_AT
			g._ambush_step(0.1)
			var k := krag()
			check(k != null, "Krag Jr. should swoop in after a while")
			if k == null:
				step = 9
				return false
			check(not k.is_boss and not g.boss_on, "the ambush is not the castle boss fight")
			g.ambush_t = g.AMBUSH_AT
			g._ambush_step(0.1)
			var n := 0
			for x in g.foes:
				if is_instance_valid(x) and x.ambush:
					n += 1
			check(n == 1, "only once per visit (%d)" % n)
			# he dives at you sometime
			var low := false
			for i in 60 * 12:
				k.tick(1.0 / 60, g)
				if k.state == "low":
					low = true
					break
			check(low, "Krag Jr. should dive down to you")
			# 3 stomps
			var coins: int = g.coins
			g.super_charge = 0.0
			for i in 3:
				k.safe_t = 0
				k.hurt(2, g)
			check(k.dying >= 0, "3 stomps should beat Krag Jr. (hp %d)" % k.hp)
			check(g.coins >= coins + 20 and g.super_charge >= 1.0, "beating him gives +20 coins and a full SUPER bar")
			check(g.boss_done == false, "the castle boss still waits")
			# a new one, then run far away: he flies off
			g.ambush_done = false
			g.ambush_t = g.AMBUSH_AT
			g._ambush_step(0.1)
			var k2 := krag()
			check(k2 != null, "a second ambush (new visit)")
			if k2:
				l.position += Vector3(60, 0, 0)
				for i in 5:
					k2.tick(1.0 / 60, g)
				check(not k2.alive or not is_instance_valid(k2), "run far away and he gives up")
			step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	if f > 60 * 60:
		print("TEST FAILED: timed out")
		quit(1)
		return true
	return false
