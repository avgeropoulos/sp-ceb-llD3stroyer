extends SceneTree
## THUMPERS (thumper.gd): grumpy stone blocks that slam down when you walk under them.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/thump_check.gd -- toy [world]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	var args := OS.get_cmdline_user_args()
	Look.toy = args.has("toy")
	Boot.place = "level"
	Boot.level = "factory"
	for a in args:
		if Worlds.ORDER.has(a):
			Boot.level = a
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func tick(b: Thumpers, n: int) -> void:
	for i in n:
		b.step(1.0 / 60)


func dummy(at: Vector3) -> Foe:
	var x := Foe.new()
	g.level.add_child(x)
	x.init(g.level, "grumbler", at)
	x.position = at
	x.set_meta("spawn", -1)
	g.foes.append(x)
	return x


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
	var th: Thumpers = g.thumpers
	check(th != null, "the thumpers exist")
	if not Thumpers.WORLDS.has(lv.world):
		check(th.list.is_empty(), "no thumpers in %s" % lv.world)
	else:
		check(th.list.size() >= 2 and th.list.size() <= Thumpers.COUNT, "%s has thumpers (%d)" % [lv.world, th.list.size()])
	if th != null and th.list.size() >= 2:
		var lead = g.leader()
		for i in th.list.size():
			var a: Dictionary = th.list[i]
			check(a.pos.distance_to(lv.start_pos) >= Thumpers.START_GAP - 0.1, "none right at the start")
			check(not lv.arena.has_point(Vector2(a.pos.x, a.pos.z)), "none in the boss's castle")
			check(Bunny._free(lv, a.pos), "each floats over free ground")
			for j in i:
				check(a.pos.distance_to(th.list[j].pos) >= Thumpers.GAP - 0.1, "they're spread out")
		var t0: Dictionary = th.list[0]
		var at: Vector3 = t0.pos
		for x in g.foes.duplicate():
			if is_instance_valid(x) and not x.is_boss and x.position.distance_to(at) < 12.0:
				g.foes.erase(x)
				x.queue_free()
		g.invincible = false
		g.hurt_t = 0.0
		lead.position = at + Vector3(6, 0.05, 0)
		lead.vel = Vector3.ZERO
		tick(th, 120)
		check(t0.state == "wait" and absf(t0.node.position.y - at.y - Thumpers.UP) < 0.2 and th.thumps == 0, "it floats and waits")
		check(absf(t0.node.position.x - at.x) < 0.01 and absf(t0.node.position.z - at.z) < 0.01, "it never moves from its spot")
		# walk under it, then run away while it shakes: no ouch
		var h0: int = g.hearts
		lead.position = at + Vector3(0.3, 0.05, 0)
		tick(th, 2)
		check(t0.state == "shake", "walk under it: it shakes first")
		lead.position = at + Vector3(4, 0.05, 0)
		tick(th, int(Thumpers.SHAKE * 60) + 30)
		check(th.thumps == 1 and t0.state == "down" and t0.node.position.y < at.y + 0.01, "THUMP")
		check(g.hearts == h0 and th.ouch == 0, "you got away in time")
		tick(th, int(Thumpers.DOWN * 60) + int(Thumpers.UP / Thumpers.RISE * 60) + 10)
		check(t0.state == "wait" and absf(t0.node.position.y - at.y - Thumpers.UP) < 0.2, "it goes back up")
		# a bad guy under it gets squashed, and so do you if you stay
		var d1 := dummy(at + Vector3(-0.6, 0.01, 0.4))
		var c0: int = g.coins
		lead.position = at + Vector3(0.3, 0.05, 0)
		tick(th, int(Thumpers.SHAKE * 60) + 20)
		check(th.thumps == 2, "it thumps again")
		check(th.squashed == 1 and (not is_instance_valid(d1) or d1.dying >= 0 or d1.hp <= 0), "the bad guy under it is SQUASHED")
		check(g.coins >= c0 + Thumpers.SQUASH_COINS, "... for coins")
		check(g.hearts == h0 - 1 and th.ouch == 1, "staying under it hurts (%d -> %d)" % [h0, g.hearts])
		check(Vector2(lead.position.x - at.x, lead.position.z - at.z).length() >= Thumpers.SIZE * 0.5, "you're pushed out of the block")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
