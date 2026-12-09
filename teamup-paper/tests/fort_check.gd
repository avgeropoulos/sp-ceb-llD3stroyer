extends SceneTree
## 15-1 STONE SLAB FORTRESS: SLABBIES stand about; come close and one wobbles, falls flat
## (squashing you if you're under it), lies harmless with a stompable back, then gets up.
## The castle boss is STONE KRAG: his ROCKFALL drops boulders that break on the floor.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/fort_check.gd [-- toy]

var g
var f := 0
var step := 0
var failed := ""
var slab: Foe
var t0 := 0
var hits := 0


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Boot.place = "level"
	Boot.level = "fort"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func _tick(n: int, lead) -> void:
	for i in n:
		var to: Vector3 = lead.position - slab.position
		var flat := Vector3(to.x, 0, to.z)
		slab.state_t += 1.0 / 60
		slab._slabby(1.0 / 60, g, lead, flat, flat.length())


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	if step == 0:
		g.process_mode = Node.PROCESS_MODE_DISABLED
		check(g.level.world == "fort" and Worlds.INFO.fort.name.contains("STONE SLAB"), "the world is STONE SLAB FORTRESS")
		check(Worlds.ORDER[-1] == "fort" and Worlds.INFO.fort.after == "bombs", "it comes after BLUE BOMB BATTLEFIELD")
		check(Bosses.for_world("fort") == "stonekrag", "its boss is STONE KRAG")
		var n := 0
		var k: Foe = null
		for x in g.foes:
			if is_instance_valid(x) and x.kind == "slabby":
				n += 1
			if is_instance_valid(x) and x.kind == "stonekrag":
				k = x
		check(n >= 4, "slabbies stand about the fortress (%d)" % n)
		check(k != null and k.is_boss, "STONE KRAG should be in his castle")
		var bricks := 0
		for i in g.level.cells.size():
			if g.level.cells[i] == Level.STONE_BRICK:
				bricks += 1
		check(bricks > 300, "stone towers and walls (%d bricks)" % bricks)
		# ---- a SLABBY on flat ground next to the hero
		var lead = g.leader()
		slab = Foe.new()
		g.level.add_child(slab)
		slab.init(g.level, "slabby", lead.position + Vector3(4.0, 0.2, 0))
		slab.set_meta("spawn", -1)
		g.foes.append(slab)
		check(not slab.stompable and not slab.harmless and slab.hp == 3, "standing: can't be stomped, hurts to touch")
		_tick(90, lead)
		check(slab.state == "idle", "far away it just stands (state %s)" % slab.state)
		check(slab.facing.x < -0.9, "it turns to look at you")
		var home: Vector3 = slab.position
		# walk up in front of it: it wobbles, then falls on you
		lead.position = slab.position + Vector3(-1.2, 0, 0)
		g.hearts = 5
		g.hurt_t = 0.0
		_tick(2, lead)
		check(slab.state == "tip", "close in front: it wobbles (state %s)" % slab.state)
		_tick(60, lead)
		check(slab.state == "down", "then it falls flat (state %s)" % slab.state)
		check(g.hearts == 4, "and squashes whoever is under it (%d hearts)" % g.hearts)
		check(slab.stompable and slab.harmless and slab.height < 0.6, "lying flat: harmless, low, stompable")
		check(slab.position.distance_to(home + Vector3(-0.75, 0, 0)) < 0.3, "it lies in front of where it stood")
		# stand clear next time: no hurt
		_tick(int(Foe.SLAB_DOWN * 60) + 50, lead)
		check(slab.state == "idle" and not slab.stompable and not slab.harmless and slab.height > 1.5, "it gets up again (state %s)" % slab.state)
		check(slab.position.distance_to(home) < 0.3, "back where it stood")
		lead.position = slab.position + Vector3(-1.8, 0, 1.4)
		g.hurt_t = 0.0
		slab.state_t = 2.0
		_tick(2, lead)
		check(slab.state == "tip", "it tips again")
		lead.position = slab.position + Vector3(0.0, 0, 3.0)   # step aside
		_tick(60, lead)
		check(slab.state == "down" and g.hearts == 4, "step aside and it misses (%d hearts)" % g.hearts)
		# a stomp on its back hurts it; a ground pound (3) breaks it
		slab.hurt(2, g)
		check(slab.hp == 1 and slab.dying < 0, "a stomp leaves it cracked (hp %d)" % slab.hp)
		slab.hurt(3, g)
		check(slab.dying >= 0 or not slab.alive, "a pound breaks it")
		# ---- STONE KRAG's rockfall
		if k != null:
			var ar: Rect2 = g.level.arena
			lead.position = Vector3(ar.get_center().x, g.level.arena_y + 0.1, ar.get_center().y)
			k.state = "rockfall"
			k.state_t = 0.0
			var before: int = g.shots.size()
			for i in 5:
				k._boss_shoot("rockfall", g, lead)
			var rocks := []
			for sh in g.shots:
				if sh.kind == "boulder":
					rocks.append(sh)
			check(g.shots.size() == before + 5 and rocks.size() == 5, "5 boulders in the sky (%d)" % rocks.size())
			for sh in rocks:
				var p: Vector3 = sh.node.position
				check(ar.grow(0.1).has_point(Vector2(p.x, p.z)) and p.y > g.level.arena_y + 8, "boulders start high above the castle floor")
			check("rockfall" in Bosses.INFO.stonekrag.attacks, "rockfall is one of his attacks")
		g.invincible = true
		g.process_mode = Node.PROCESS_MODE_INHERIT
		t0 = f
		step = 1
		return false
	if step == 1 and f > t0 + 150:
		var left := 0
		for sh in g.shots:
			if sh.kind == "boulder":
				left += 1
		check(left == 0, "the boulders fall and break on the floor (%d left)" % left)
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
