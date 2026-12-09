extends SceneTree
## World 22 DISCO PARK: dance floors, giant speakers, light towers and piano keys, and
## DISCO KRAG, who is TOO GROOVY to hurt until you're on the dance pad he calls in time.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/disco_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "disco"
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
	check(lv.world == "disco" and Worlds.INFO.disco.name.contains("DISCO PARK"), "the world is DISCO PARK")
	check(Worlds.ORDER[-1] == "disco" and Worlds.INFO.disco.after == "spooky", "it comes after SPOOKY HOLLOW")
	check(Bosses.for_world("disco") == "discokrag", "its boss is DISCO KRAG")
	for pic in ["discokrag_1", "discokrag_2", "discokrag_attack", "discokrag_hurt", "discokrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	for w in Worlds.ORDER:
		check(ResourceLoader.exists("res://art/t_%s.png" % Worlds.INFO[w].top) and ResourceLoader.exists("res://art/t_%s.png" % Worlds.INFO[w].side), "%s: its island on the map has real pictures" % w)
	var lantern := 0
	var colours := 0
	for i in lv.cells.size():
		var c: int = lv.cells[i]
		if c == Level.LANTERN:
			lantern += 1
		elif c in [Level.WOOL_RED, Level.WOOL_YELLOW, Level.WOOL_GREEN]:
			colours += 1
	check(lv.dance_floors.size() >= 4, "dance floors (%d)" % lv.dance_floors.size())
	check(lv.speakers >= 5, "giant speakers (%d)" % lv.speakers)
	check(lantern >= 30, "glowing lights (%d)" % lantern)
	check(colours > 100, "coloured tiles (%d)" % colours)
	# ---------------- DISCO KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "discokrag":
			k = x
	check(k != null and k.is_boss, "DISCO KRAG should be in his castle")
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
		check(k.lamps.size() == 4, "4 DANCE PADS in his castle (%d)" % k.lamps.size())
		for l in k.lamps:
			check(ar.grow(-2.5).has_point(Vector2(l.pos.x, l.pos.z)), "a pad lies inside the castle")
		check(k.armoured() and k.call_i < 0, "he's TOO GROOVY, and hasn't called a colour yet")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1, "hits do nothing")
		# he calls a colour after a moment
		var n := 0
		while k.call_i < 0 and n < 600:
			k.state = "walk"
			run(k, lead, 1)
			n += 1
		check(k.call_i == Foe.DISCO_ORDER[0] and n <= int(Foe.DISCO_WAIT * 60) + 2, "he calls a colour (pad %d after %d frames)" % [k.call_i, n])
		var pad: Dictionary = k.lamps[k.call_i]
		check(pad.tip.text.begins_with(pad.name) or pad.tip.text.begins_with("STAND"), "the pad shows it")
		# miss the beat: nothing happens
		lead.position = mid + Vector3(0, 0, 0.5)
		for i in int(Foe.DISCO_COUNT * 60) + 3:
			k.state = "walk"
			run(k, lead, 1)
		check(k.beats_missed == 1 and k.armoured() and k.hp == hp1 and k.call_i < 0, "not on the pad in time: missed the beat")
		# the next call: be on the pad
		n = 0
		while k.call_i < 0 and n < 600:
			k.state = "walk"
			run(k, lead, 1)
			n += 1
		check(k.call_i == Foe.DISCO_ORDER[1], "the next call is another pad (%d)" % k.call_i)
		pad = k.lamps[k.call_i]
		lead.position = pad.pos + Vector3(0.8, 0.05, 0.5)
		run(k, lead, 30)
		check(pad.tip.text.begins_with("STAND HERE!"), "the called pad counts down (%s)" % pad.tip.text.replace("\n", " "))
		check(k.armoured(), "(still counting)")
		for i in int(Foe.DISCO_COUNT * 60):
			if k.state == "lit":
				break
			k.state = "walk"
			run(k, lead, 1)
		check(k.beats_hit == 1 and not k.armoured() and k.state == "lit" and k.harmless, "on the pad in time: DANCE POWER makes him dizzy (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid + Vector3(0, 0, 3)
		run(k, lead, int(Foe.DISCO_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he shakes it off (state %s)" % k.state)
		# asleep: no calls
		k.state = "sleep"
		run(k, lead, int(Foe.DISCO_WAIT * 60) + 60)
		check(k.call_i < 0, "he doesn't call colours while he's asleep")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
