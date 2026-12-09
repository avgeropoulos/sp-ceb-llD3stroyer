extends SceneTree
## World 32 KNIGHTS' FAIR: tents, banners, hay targets, jousting fences, CATAPULTS (catapult.gd)
## that throw a rock onto a red X, and KNIGHT KRAG, who is TOO SHINY until a rock clonks him.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/knight_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "knight"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func run(k: Foe, lead, n: int) -> void:
	for i in n:
		k.state_t += 1.0 / 60
		k._boss_open(1.0 / 60, g, lead)


func tick(h: Catapults, n: int) -> void:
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
	check(lv.world == "knight" and Worlds.INFO.knight.name.contains("KNIGHTS' FAIR"), "the world is KNIGHTS' FAIR")
	check(Worlds.ORDER.has("knight") and Worlds.INFO.knight.after == "train", "it comes after TRAIN TOWN")
	check(Bosses.for_world("knight") == "knightkrag", "its boss is KNIGHT KRAG")
	for pic in ["knightkrag_1", "knightkrag_2", "knightkrag_attack", "knightkrag_hurt", "knightkrag_spin"]:
		check(ResourceLoader.exists("res://art/%s.png" % pic), "picture " + pic)
	check(lv.fair_tents >= 4, "tents (%d)" % lv.fair_tents)
	check(lv.joust_fences >= 2, "jousting fences (%d)" % lv.joust_fences)
	check(lv.hay_targets >= 6, "hay targets (%d)" % lv.hay_targets)
	check(lv.banners >= 10, "banners (%d)" % lv.banners)
	check(lv.catapult_spots.size() >= 4, "CATAPULTS (%d)" % lv.catapult_spots.size())
	var h: Catapults = g.catapults
	check(h != null and h.list.size() == lv.catapult_spots.size(), "a catapult for every spot")
	var lead = g.leader()
	g.invincible = false
	g.hurt_t = 0
	for p: Dictionary in h.list:
		check(Bunny._free(lv, p.pos), "every catapult is on free ground")
		check(Bunny._free(lv, p.target), "every red X is on free ground")
		check(absf(Vector2(p.target.x - p.pos.x, p.target.z - p.pos.z).length() - Level.CATAPULT_RANGE) < 0.01, "the X is CATAPULT_RANGE away")
	# ---------------- a catapult out at the fair
	var c0: Dictionary = h.list[0]
	var at: Vector3 = c0.pos
	var tg: Vector3 = c0.target
	for x in g.foes.duplicate():
		if is_instance_valid(x) and not x.is_boss and (x.position.distance_to(at) < 24.0 or x.position.distance_to(tg) < 24.0):
			g.foes.erase(x)
			x.queue_free()
	var side := (tg - at).normalized().cross(Vector3.UP)
	lead.position = at + side * 6.0 + Vector3(0, 0.05, 0)
	lead.vel = Vector3.ZERO
	tick(h, 120)
	check(c0.state == "ready" and h.shots == 0, "nothing happens by itself")
	var rock0: Vector3 = c0.rock.position
	var on_x := dummy(tg + Vector3(0.5, 0.01, 0))
	var away := dummy(tg + side * (Catapults.BLAST + 2.5) + Vector3(0, 0.01, 0))
	var hp_d: int = on_x.hp
	var hp_f: int = away.hp
	var hearts0: int = g.hearts
	lead.position = at + Vector3(0.2, 0.05, 0.1)
	tick(h, 2)
	check(h.shots == 1 and c0.state == "fly", "touch the catapult: TWANG!")
	tick(h, int(Catapults.FLY * 30))
	check(c0.rock.position.y > at.y + Catapults.TOP * 0.6, "the rock flies in a high arc (%.1f)" % (c0.rock.position.y - at.y))
	check(h.lands == 0, "... and hasn't landed yet")
	tick(h, int(Catapults.FLY * 30) + 4)
	check(h.lands == 1 and h.squashed == 1 and (on_x.hp < hp_d or on_x.dying >= 0), "it lands on the X: a bad guy there is squashed")
	check(away.hp == hp_f and away.dying < 0, "... one further away is not")
	check(c0.state == "rest" and not c0.rock.visible, "then the catapult winds back")
	check(g.hearts == hearts0, "it never hurts you")
	check(c0.node.position.distance_to(at) < 0.001, "the catapult never moves")
	tick(h, 30)
	check(h.shots == 1, "it doesn't fire again while it winds back")
	lead.position = at + side * 6.0 + Vector3(0, 0.05, 0)
	tick(h, int(Catapults.REST * 60) + 5)
	check(c0.state == "ready" and c0.rock.visible and c0.rock.position.distance_to(rock0) < 0.01, "then it's loaded again")
	# standing on the X when the rock lands: fine
	lead.position = tg + Vector3(0, 0.05, 0)
	h.fire(c0)
	tick(h, int(Catapults.FLY * 60) + 4)
	check(h.lands == 2 and g.hearts == hearts0, "standing on the X is safe too")
	g.invincible = true
	# ---------------- KNIGHT KRAG
	var k: Foe = null
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "knightkrag":
			k = x
	check(k != null and k.is_boss, "KNIGHT KRAG should be in his yard")
	if k != null:
		var ar: Rect2 = lv.arena
		var mid := Vector3(ar.get_center().x, lv.arena_y + 0.05, ar.get_center().y)
		var n0: int = h.list.size()
		k.position = mid + Vector3(0, 0, -2)
		lead.position = mid + Vector3(0, 0, 3)
		lead.vel = Vector3.ZERO
		k.state = "walk"
		k.state_t = 0.0
		run(k, lead, 20)
		check(k.lamps.size() == 4 and h.list.size() == n0 + 4, "4 CATAPULTS in his yard (%d)" % k.lamps.size())
		for l in k.lamps:
			var t: Dictionary = l.catapult
			check(ar.grow(-1.0).has_point(Vector2(t.pos.x, t.pos.z)), "the catapults are inside his yard")
			check(Vector2(t.target.x - mid.x, t.target.z - mid.z).length() < 0.1, "they all aim at the middle")
		check(k.armoured(), "he's TOO SHINY")
		var hp1: int = k.hp
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 and k.clonks == 0, "hits do nothing")
		# a rock lands while he's away from the X: nothing
		lead.position = mid + Vector3(0, 30, 0)
		k.position = mid + Vector3(Catapults.BOSS_R + k.hw + 3.0, 0, 0)
		h.fire(k.lamps[0].catapult)
		tick(h, int(Catapults.FLY * 60) + 4)
		check(k.clonks == 0 and k.armoured(), "a rock that misses him does nothing")
		# ... and one while he's on it
		k.position = mid + Vector3(0.4, 0, 0)
		k.state = "walk"
		h.fire(k.lamps[1].catapult)
		tick(h, int(Catapults.FLY * 60) + 4)
		check(k.clonks == 1 and h.boss_hits == 1 and not k.armoured() and k.state == "lit" and k.harmless, "a rock on his helmet: CLONK! (state %s)" % k.state)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2, "... and it hurts him (%d -> %d)" % [hp1, k.hp])
		k.safe_t = 0
		k.hurt(3, g)
		check(k.hp == hp1 - Foe.CANNON_HIT * 2 - 6, "a stomp counts double while he's dizzy (%d)" % k.hp)
		lead.position = mid
		k.position = mid + Vector3(0, 0, -3)
		run(k, lead, int(Foe.ROCK_STUN * 60) + 5)
		check(k.armoured() and k.state != "lit" and not k.harmless, "then he's up again (state %s)" % k.state)
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
