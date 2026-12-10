extends SceneTree
## World 35 GAME NIGHT: rows of DOMINOES (domino.gd), giant dice, chess pawns, checker boards,
## game chips, and DOMINO KRAG, who is TOO STURDY until a domino falls on him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/games_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "games"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Dominoes, n: int) -> void:
	for i in n:
		h.step(1.0 / 60)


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
	check(lv.world == "games" and Worlds.INFO.games.name.contains("GAME NIGHT"), "the world is GAME NIGHT")
	check(Worlds.ORDER.has("games") and Worlds.INFO.games.after == "rink", "it comes after FROSTY RINK")
	check(Bosses.for_world("games") == "dominokrag", "its boss is DOMINO KRAG")
	for pic in ["dominokrag_1", "dominokrag_2", "dominokrag_attack", "dominokrag_hurt", "dominokrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.domino_rows.size() >= 5, "rows of DOMINOES (%d)" % lv.domino_rows.size())
	check(lv.giant_dice >= 3, "giant dice (%d)" % lv.giant_dice)
	check(lv.chess_pawns >= 4, "chess pawns (%d)" % lv.chess_pawns)
	check(lv.checker_boards >= 2, "checker boards (%d)" % lv.checker_boards)
	check(lv.chip_stacks >= 6, "stacks of game chips (%d)" % lv.chip_stacks)
	var h: Dominoes = g.dominoes
	check(h != null and h.rows.size() == lv.domino_rows.size(), "a row for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for r: Dictionary in h.rows:
		check(r.nodes.size() == Dominoes.N, "%d dominoes in a row" % Dominoes.N)
		for k in Dominoes.N:
			check(Bunny._free(lv, h.at(r, k)), "every domino stands on free flat ground")
		check(Bunny._free(lv, h.at(r, Dominoes.N - 1) + r.dir * Dominoes.H) and Bunny._free(lv, h.at(r, 0) - r.dir * 1.5), "... with room for the last one to land")
	# ---------------- a row out on the table
	var r0: Dictionary = h.rows[0]
	var p0: Vector3 = r0.pos
	var dir: Vector3 = r0.dir
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and x.position.distance_to(p0) < 34.0:
			g.foes.erase(x)
			x.queue_free()
	lead.position = p0 - dir * 5.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(h.topples == 0 and r0.state == "up", "dominoes never fall by themselves")
	for nd: Node3D in r0.nodes:
		check(absf(nd.rotation.x) < 0.001, "... they stand straight up")
	# bad guys: one between two dominoes, one just past the end, one far off to the side
	var d1 := dummy(h.at(r0, 2) + dir * 0.75 + Vector3(0, 0.01, 0))
	var d2 := dummy(h.at(r0, Dominoes.N - 1) + dir * 1.6 + Vector3(0, 0.01, 0))
	var side := Vector3(-dir.z, 0, dir.x)
	var d3 := dummy(h.at(r0, 2) + side * 4.0 + Vector3(0, 0.01, 0))
	var hp1: int = d1.hp
	var hp2: int = d2.hp
	var hp3: int = d3.hp
	var hearts0: int = g.hearts
	lead.position = p0 - dir * (Dominoes.T * 0.5 + lead.hw + 0.15) + Vector3(0, 0.05, 0)
	tick(h, 1)
	check(h.topples == 1 and r0.state == "fall" and r0.sign > 0, "touch the first one: it topples away from you")
	check(r0.order == [0, 1, 2, 3, 4], "... and the whole row is going to go")
	tick(h, 6)
	check(r0.nodes[0].rotation.x > 0.0 and absf(r0.nodes[3].rotation.x) < 0.001, "one after another, not all at once")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int((Dominoes.NEXT * Dominoes.N + Dominoes.FALL) * 60) + 10)
	check(r0.state == "down" and h.clacks == Dominoes.N, "CLACK CLACK CLACK: all %d are down (%d)" % [Dominoes.N, h.clacks])
	check(absf(r0.nodes[Dominoes.N - 1].rotation.x - PI / 2) < 0.01, "the last one lies flat")
	check(absf(r0.nodes[0].rotation.x - Dominoes.LEAN) < 0.01, "the others lean on the next one")
	check(d1.hp == hp1 - Dominoes.DMG or d1.dying >= 0, "a bad guy between two dominoes is squashed")
	check(d2.hp == hp2 - Dominoes.DMG or d2.dying >= 0, "... and so is the one where the last domino lands")
	check(d3.hp == hp3, "... not the one off to the side")
	check(h.foe_hits == 2 and h.paid == 2 * Dominoes.PAY, "each one pays a coin")
	check(g.hearts == hearts0, "they never hurt you")
	# while they're down, touching does nothing
	lead.position = p0 - dir * (Dominoes.T * 0.5 + lead.hw + 0.15) + Vector3(0, 0.05, 0)
	tick(h, 5)
	check(h.topples == 1, "they can't be knocked over while they're down")
	lead.position = p0 - dir * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int((Dominoes.REST + Dominoes.UP) * 60) + 10)
	check(r0.state == "up" and h.stood_up == 1, "then they stand up again")
	for nd: Node3D in r0.nodes:
		check(absf(nd.rotation.x) < 0.001, "... straight up")
	# from the other end: they fall the other way
	lead.position = h.at(r0, Dominoes.N - 1) + dir * (Dominoes.T * 0.5 + lead.hw + 0.15) + Vector3(0, 0.05, 0)
	tick(h, 1)
	check(h.topples == 2 and r0.sign < 0 and r0.order == [4, 3, 2, 1, 0], "touch the last one: the row falls back the other way")
	lead.position = p0 + side * 8.0 + Vector3(0, 0.05, 0)
	tick(h, 120)
	check(r0.nodes[0].rotation.x < -1.5, "... and the first one ends up flat")
	# one in the middle: only the ones after it fall
	var r1: Dictionary = h.rows[1]
	check(h.push(r1, 3, 1.0) and r1.order == [3, 4], "knock over one in the middle: only the ones after it go")
	# high above a row: nothing
	var r2: Dictionary = h.rows[2]
	lead.position = (r2.pos as Vector3) + Vector3(0, Dominoes.H + 1.0, 0)
	tick(h, 3)
	check(r2.state == "up", "jumping high over a row doesn't knock it over")
	g.invincible = true
	# ---------------- DOMINO KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "dominokrag":
			k = x
	check(k != null and k.is_boss, "DOMINO KRAG should be on his table")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.rows.size()
		k.position = mid + Vector3(0, 0, -2)
		lead.position = mid + Vector3(0, 0, 3)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.rows.size() == n0 + 4, "4 rows of DOMINOES on his table (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.row
			check(t.n == Foe.BOSS_ROW, "%d dominoes in each" % Foe.BOSS_ROW)
			check(h.at(t, Foe.BOSS_ROW - 1).distance_to(Vector3(mid.x, h.at(t, 0).y, mid.z)) > 2.8, "the rows leave the middle clear")
			for q in Foe.BOSS_ROW:
				var a: Vector3 = h.at(t, q)
				check(ar.grow(-1.0).has_point(Vector2(a.x, a.z)), "the dominoes are inside his table")
			var endp: Vector3 = h.at(t, Foe.BOSS_ROW - 1) + t.dir * Dominoes.H
			check(Vector2(endp.x - mid.x, endp.z - mid.z).length() < 3.5, "every row points at the middle (%.1f)" % Vector2(endp.x - mid.x, endp.z - mid.z).length())
		check(k.armoured(), "he's TOO STURDY")
		var hpk: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk and k.domino_bonks == 0, "hits do nothing")
		# standing next to a row that isn't falling: nothing
		var b0: Dictionary = k.lamps[0].row
		lead.position = mid + Vector3(0, 30, 0)
		k.position = mid
		k.state = "walk"
		tick(h, 30)
		check(k.domino_bonks == 0 and k.armoured(), "dominoes that aren't falling do nothing")
		# ... but knock the row over while he's in the middle
		check(h.push(b0, 0, 1.0), "knock a row over")
		tick(h, int((Dominoes.NEXT * Foe.BOSS_ROW + Dominoes.FALL) * 60) + 10)
		check(k.domino_bonks == 1 and h.boss_hits == 1, "the last domino lands on him: TIMBER! (%d)" % k.domino_bonks)
		check(not k.armoured() and k.state == "lit" and k.harmless, "... he's dizzy (state %s)" % k.state)
		check(k.hp == hpk - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hpk, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hpk - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.DOMINO_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
