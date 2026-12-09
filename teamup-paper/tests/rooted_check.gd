extends SceneTree
## The bad guys that stay put: SNOOZY (a sleeping flower: tiptoe and bop it, run and it wakes
## up and bites) and THUMPER (a stone block that slams down when you walk under it).
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/rooted_check.gd -- [toy] [meadow|fort]

var f := 0
var failed := ""
var g
var world := "fort"


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	var a := OS.get_cmdline_user_args()
	Look.toy = a.has("toy")
	if a.has("meadow"):
		world = "meadow"
	Boot.place = "level"
	Boot.level = world
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func tick(foe: Foe, lead, n: int) -> void:
	for i in n:
		if not is_instance_valid(foe) or foe.dying >= 0:
			return
		var to: Vector3 = lead.position - foe.position
		var flat := Vector3(to.x, 0, to.z)
		foe.state_t += 1.0 / 60
		foe._tick_foe2(1.0 / 60, g, lead, to, flat, flat.length())


func spawn(kind: String, at: Vector3) -> Foe:
	var x := Foe.new()
	g.level.add_child(x)
	x.init(g.level, kind, at)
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
	var want := "snoozy" if world in Level.SNOOZY_WORLDS else "thumper"
	var n := 0
	for x in g.foes:
		if is_instance_valid(x) and x.kind == want:
			n += 1
			var c := Vector3i(floori(x.home.x), floori(x.home.y + 0.2), floori(x.home.z))
			check(g.level.get_cell(c.x, c.y, c.z) == Level.AIR and g.level.get_cell(c.x, c.y - 1, c.z) != Level.AIR, "a %s stands on the ground in the open" % want)
			check(x.home.distance_to(g.level.start_pos) > 10.0, "... not right at the start")
	check(n >= 2, "%s: a few %ss about (%d)" % [world, want, n])
	var lead = g.leader()
	g.invincible = false
	var base: Vector3 = lead.position
	# ---------------- SNOOZY
	var s := spawn("snoozy", base + Vector3(5.0, 0.0, 0))
	tick(s, lead, 30)
	check(s.state == "sleep" and s.harmless and s.stompable, "SNOOZY is fast asleep")
	lead.vel = Vector3(1.5, 0, 0)   # tiptoe right up to it
	lead.position = s.position + Vector3(-1.0, 0, 0)
	tick(s, lead, 30)
	check(s.state == "sleep", "walking slowly doesn't wake it")
	var h0: int = g.hearts
	s.hurt(1, g)
	check(s.dying >= 0 or not s.alive, "one bop beats a sleeping SNOOZY")
	s = spawn("snoozy", base + Vector3(5.0, 0.0, 2.0))
	tick(s, lead, 10)
	lead.position = s.position + Vector3(-2.5, 0, 0)
	lead.vel = Vector3(5.6, 0, 0)   # running
	tick(s, lead, 2)
	check(s.state == "wake" and not s.harmless and not s.stompable, "running near wakes it up (%s)" % s.state)
	lead.position = s.position + Vector3(-1.2, 0, 0)
	g.hurt_t = 0
	tick(s, lead, 45)
	check(s.state == "bite" and g.hearts == h0 - 1, "and it bites (hearts %d -> %d)" % [h0, g.hearts])
	s.safe_t = 0
	s.hurt(1, g)
	check(s.dying < 0 and s.hp == 3, "awake it takes more than one hit")
	lead.position = s.position + Vector3(-20, 0, 0)
	lead.vel = Vector3.ZERO
	tick(s, lead, int(Foe.SNOOZY_AWAKE * 60) + 20)
	check(s.state == "sleep" and s.harmless, "left alone it nods off again (%s)" % s.state)
	s.remove()
	# ---------------- PEEPER
	var peepers := 0
	for x in g.foes:
		if is_instance_valid(x) and x.kind == "peeper":
			peepers += 1
			check(x.home.distance_to(g.level.start_pos) > 10.0, "a PEEPER isn't right at the start")
	check(peepers >= 1, "%s: PEEPERS about (%d)" % [world, peepers])
	lead.vel = Vector3.ZERO
	var pe := spawn("peeper", base + Vector3(-6.0, 0.0, 3.0))
	lead.position = pe.position + Vector3(3.0, 0, 0)
	tick(pe, lead, 20)
	check(pe.state != "dizzy" and not pe.harmless and not pe.stompable, "PEEPER stands and stares")
	check(pe.facing.dot(Vector3(1, 0, 0)) > 0.95, "... right at you")
	pe.hurt(99, g)
	check(pe.dying < 0 and pe.alive, "hits do nothing (BLINK!)")
	# half a circle and away again: it gets its balance back
	for i in 60:
		var a := PI * i / 60.0
		lead.position = pe.position + Vector3(cos(a), 0, sin(a)) * 3.0
		tick(pe, lead, 1)
	check(absf(pe.turned) > 2.6 and pe.state != "dizzy", "half a ring isn't enough (%.1f)" % pe.turned)
	lead.position = pe.position + Vector3(30, 0, 0)
	tick(pe, lead, 300)
	check(absf(pe.turned) < 0.01, "walk away and it gets its balance back")
	# run rings round it: dizzy, then POP
	var coins0: int = g.coins
	var steps := 0
	while pe.state != "dizzy" and steps < 400:
		var a := TAU * steps / 90.0
		lead.position = pe.position + Vector3(cos(a), 0, sin(a)) * 3.0
		tick(pe, lead, 1)
		steps += 1
	check(pe.state == "dizzy" and pe.harmless, "run rings round it and it gets dizzy (after %d steps)" % steps)
	check(steps <= int(90 * Foe.PEEP_TURNS) + 4, "... in %.2f rings" % Foe.PEEP_TURNS)
	tick(pe, lead, int(Foe.PEEP_DIZZY * 60) + 5)
	check((not is_instance_valid(pe) or pe.dying >= 0 or not pe.alive) and g.coins >= coins0 + Foe.PEEP_COINS, "then it POPS into coins (%d -> %d)" % [coins0, g.coins])
	# ---------------- THUMPER
	lead.position = base
	g.hurt_t = 0
	g.hearts = h0
	var th := spawn("thumper", base + Vector3(6.0, 0.0, -2.0))
	var ground: float = th.home.y
	lead.position = base
	tick(th, lead, 30)
	check(th.state == "idle" and th.position.y > ground + Foe.THUMP_HIGH - 0.3, "THUMPER hangs up in the air (%.1f)" % (th.position.y - ground))
	th.hurt(99, g)
	check(th.dying < 0 and th.alive, "nothing hurts it")
	lead.position = Vector3(th.home.x + 0.3, ground, th.home.z)
	tick(th, lead, 10)
	check(th.state == "shake", "walk under it and it shakes (%s)" % th.state)
	# step away in time: it slams and misses
	tick(th, lead, 25)
	lead.position = Vector3(th.home.x + 3.0, ground, th.home.z)
	tick(th, lead, 60)
	check(th.state == "down" and absf(th.position.y - ground) < 0.2, "it slams down to the ground (%s %.1f)" % [th.state, th.position.y - ground])
	check(g.hearts == h0, "stepping aside: it misses")
	tick(th, lead, 300)
	check(th.state == "idle" and th.position.y > ground + Foe.THUMP_HIGH - 0.3, "then it floats back up (%s %.2f)" % [th.state, th.position.y - ground])
	# stay under it: squashed
	lead.position = Vector3(th.home.x, ground, th.home.z)
	g.hurt_t = 0
	tick(th, lead, 100)
	check(g.hearts == h0 - 1, "standing under it: squashed (hearts %d)" % g.hearts)
	check(Identity.BOOK_FOES.has("snoozy") and Identity.BOOK_FOES.has("thumper") and Identity.BOOK_FOES.has("peeper"), "both are in the bad guy book")
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
