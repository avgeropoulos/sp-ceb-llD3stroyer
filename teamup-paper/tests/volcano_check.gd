extends SceneTree
## 16-1 BUMPO VOLCANO: black rock and lava pools. BUMPOS wander, then "!" and charge: they
## don't take a heart, they SHOVE you a long way. Every hit sends a BUMPO sliding, and one
## that ends up on lava is beaten at once. The castle boss is BULL KRAG: his CHARGE runs
## straight, and crashing into the castle wall leaves him dizzy for a long time.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/volcano_check.gd [-- toy]

var g
var f := 0
var step := 0
var failed := ""
var b: Foe


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "volcano"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func _tick(n: int, lead) -> void:
	for i in n:
		var to: Vector3 = lead.position - b.position
		var flat := Vector3(to.x, 0, to.z)
		b.state_t += 1.0 / 60
		b._bumpo(1.0 / 60, g, lead, flat, flat.length())


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	if step == 0:
		g.process_mode = Node.PROCESS_MODE_DISABLED
		check(g.level.world == "volcano" and Worlds.INFO.volcano.name.contains("BUMPO VOLCANO"), "the world is BUMPO VOLCANO")
		check(Worlds.ORDER[-1] == "volcano" and Worlds.INFO.volcano.after == "fort", "it comes after STONE SLAB FORTRESS")
		check(Bosses.for_world("volcano") == "bullkrag" and "charge" in Bosses.INFO.bullkrag.attacks, "its boss is BULL KRAG, who charges")
		var n := 0
		var k: Foe = null
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "bumpo":
				n += 1
			if is_instance_valid(x) and x.kind == "bullkrag":
				k = x
		check(n >= 4, "bumpos wander the volcano (%d)" % n)
		check(k != null and k.is_boss, "BULL KRAG should be in his castle")
		var lava := 0
		for i in g.level.cells.size():
			if g.level.cells[i] == Level.LAVA:
				lava += 1
		check(lava > 150, "lots of lava (%d blocks)" % lava)
		for kind in ["bumpo_1", "bumpo_2", "bumpo_angry", "bullkrag_1", "bullkrag_spin"]:
			check(ResourceLoader.exists("res://art/%s.png" % kind), "picture " + kind)
		# ---- a BUMPO on the flat start pad next to the hero
		var lead = g.leader()
		var p0: Vector3 = lead.position
		b = Foe.new()
		g.level.add_child(b)
		b.init(g.level, "bumpo", p0 + Vector3(4.0, 0.2, 0))
		b.set_meta("spawn", -1)
		g.foes.append(b)
		check(b.harmless and b.stompable and b.hp == 6, "a BUMPO: touching it costs no heart")
		g.hearts = 5
		g.hurt_t = 0.0
		lead.vel = Vector3.ZERO
		_tick(84, lead)
		check(b.state in ["ready", "charge"], "close by: \"!\" and it gets ready to charge (state %s)" % b.state)
		var shoved := false
		for i in 150:
			_tick(1, lead)
			if Vector2(lead.vel.x, lead.vel.z).length() > 5.0:
				shoved = true
				break
		check(shoved, "it runs into you and shoves you (state %s, dist %.1f)" % [b.state, b.position.distance_to(lead.position)])
		check(g.hearts == 5, "no heart lost (%d)" % g.hearts)
		check(lead.vel.x < -8.0 and lead.vel.y > 5.0, "you fly away from it (%.1f, %.1f)" % [lead.vel.x, lead.vel.y])
		check(b.state == "idle", "then it stops to gloat (state %s)" % b.state)
		check(not g.shove_hero(b.position, 10.0), "no second shove straight away")
		g.hurt_t = 0.0
		g.invincible = true
		check(not g.shove_hero(b.position, 10.0), "nothing shoves an invincible hero")
		g.invincible = false
		# ---- hit it: it slides away from you
		lead.vel = Vector3.ZERO
		lead.position = b.position + Vector3(-1.0, 0, 0)
		var x0: float = b.position.x
		b.hurt(1, g)
		check(b.hp == 5 and b.state == "shoved" and b.push.x > 8.0, "a hit sends it sliding away (push %.1f)" % b.push.x)
		lead.position = p0 + Vector3(-30, 0, 0)   # (stand far away so it doesn't charge again)
		_tick(45, lead)
		check(b.position.x > x0 + 2.0, "it slid a good way (%.1f blocks)" % (b.position.x - x0))
		check(b.state == "idle" and b.dying < 0, "and gets up again")
		# ---- onto lava: gone
		var c := Vector3i(floori(b.position.x), floori(b.position.y - 0.5), floori(b.position.z))
		g.level.set_cell(c.x, c.y, c.z, Level.LAVA)
		_tick(3, lead)
		check(b.dying >= 0 or not b.alive, "a BUMPO on lava is beaten")
		# ---- BULL KRAG's charge: straight into the wall, then dizzy
		if k != null:
			var ar: Rect2 = g.level.arena
			var mid := Vector3(ar.get_center().x, g.level.arena_y + 0.05, ar.get_center().y)
			k.position = mid
			lead.position = mid + Vector3(0, 0, 3)
			k.heading = Vector3.RIGHT
			k.state = "charge"
			k.state_t = 0.0
			var crashed := -1
			for i in 240:
				k.state_t += 1.0 / 60
				k._boss_open(1.0 / 60, g, lead)
				if k.state == "tired":
					crashed = i
					break
			check(crashed > 5, "he runs until the wall stops him (%d frames)" % crashed)
			check(k.position.x > ar.end.x - 3.0 and absf(k.position.z - mid.z) < 1.0, "straight across to the east wall (%.1f, %.1f)" % [k.position.x, k.position.z])
			check(k.state_t < -1.0, "and he's dizzy for much longer than usual (%.2f)" % k.state_t)
		step = 9
	if step == 9:
		print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
		quit(1 if failed != "" else 0)
		return true
	if f > 60 * 90:
		print("TEST FAILED: timed out at step %d" % step)
		quit(1)
		return true
	return false
