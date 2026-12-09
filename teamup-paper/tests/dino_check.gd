extends SceneTree
## World 20 DINO VALLEY: a green valley with tar pits, giant bones, giant spotted eggs and
## little volcanoes, and REX KRAG, who is too fierce to hurt until a baby dino bites his tail.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/dino_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "dino"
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
	check(lv.world == "dino" and Worlds.INFO.dino.name.contains("DINO VALLEY"), "the world is DINO VALLEY")
	check(Worlds.ORDER[-1] == "dino" and Worlds.INFO.dino.after == "pirate", "it comes after PIRATE COVE")
	check(Bosses.for_world("dino") == "rexkrag", "its boss is REX KRAG")
	for pic in ["rexkrag_1", "rexkrag_2", "rexkrag_attack", "rexkrag_hurt", "rexkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	var white := 0
	var lava := 0
	var mud := 0
	for i in lv.cells.size():
		var c: int = lv.cells[i]
		if c == Level.WOOL_WHITE:
			white += 1
		elif c == Level.LAVA:
			lava += 1
		elif c == Level.MUD:
			mud += 1
	check(lv.bones.size() >= 3, "giant dinosaur skeletons (%d)" % lv.bones.size())
	check(white > 300, "white bones and eggs (%d blocks)" % white)
	check(lava >= 10, "little volcanoes with lava in the top (%d)" % lava)
	check(mud > 100, "tar pits in the low spots (%d)" % mud)
	check("dino" in Extras.DASH_WORLDS, "DASH the dino lives here")
	# ---------------- REX KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "rexkrag":
			k = x
	check(k != null and k.is_boss, "REX KRAG should be in his castle")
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
		check(k.lamps.size() == 4, "4 DINO EGGS in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.5).has_point(Vector2(l.pos.x, l.pos.z)), "an egg stands inside the castle")
			check(l.on <= 0, "... whole")
		check(k.armoured(), "he wears his armour")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1, "hits do nothing: he's TOO FIERCE")
		# touch a cannon: BOOM, a cannonball flies at him
		var l0: Dictionary = k.lamps[0]
		lead.position = l0.pos + Vector3(0.6, 0.05, 0)
		k.state = "walk"
		k.state_t = 0.0
		k.safe_t = 0
		run(k, lead, 2)
		check(l0.on > 0 and k.ball_t >= 0 and k.ball.visible, "touching a DINO EGG hatches it")
		check(not l0.egg.visible, "the egg is gone (it hatched)")
		check(k.armoured() and k.hp == hp1, "(the baby dino is still running)")
		run(k, lead, int(Foe.EGG_RUN * 60) + 3)
		check(not k.armoured() and k.state == "lit" and k.harmless, "the baby dino's bite makes him dizzy (state %s)" % k.state)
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
		check(l0.on == 0.0 and l0.egg.visible, "a new egg is laid after a bit")
		run(k, lead, 5)
		check(k.ball_t < 0, "cannons don't fire while he's asleep")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
