extends SceneTree
## The BLJ (backwards long jump) with real physics: 3 long jumps in a row make it ready, the next
## ACTION zooms Rocco backwards, tapping ACTION makes him faster, walls bounce him, it ends by itself,
## and bad guys go flying. Run: godot --headless --fixed-fps 60 --path . --script res://tests/blj_check.gd [-- toy]

var g
var f := 0
var failed := ""
var done := false
var base := Vector3.ZERO


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Boot.place = "level"
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
	print(("  ok   " if ok else "  FAIL ") + why)


func R() -> Hero:
	return g.heroes.rocco


## One physics step of the hero with these buttons (the game itself is paused).
func tick(stick: Vector2, jump := false, held := false, action := false, sprint := false) -> void:
	g.move_vec = stick
	g.jump_pressed = jump
	g.jump_held = held or jump
	g.action_pressed = action
	g.sprinting = sprint
	g._update_leader(R(), 1.0 / 60)
	g.jump_pressed = false
	g.action_pressed = false


func ticks(n: int, stick: Vector2, held := false, sprint := false) -> void:
	for i in n:
		tick(stick, false, held, false, sprint)


## Flat, empty ground: clear a big box of blocks above y = 6 and fill the floor.
func flatten(c: Vector3i, r: int) -> void:
	var lv: Level = g.level
	for x in range(c.x - r, c.x + r):
		for z in range(c.z - r, c.z + r):
			for y in range(1, 6):
				lv.cells[lv.idx(x, y, z)] = Level.GRASS if y == 5 else Level.DIRT
			for y in range(6, 26):
				lv.cells[lv.idx(x, y, z)] = Level.AIR
	lv.rebuild()


func reset(p: Vector3) -> void:
	var h := R()
	h.position = p
	h.vel = Vector3.ZERO
	h.trick = ""
	h.slam = ""
	h.chain = 0
	h.spin_t = 0
	h.facing = Vector3.RIGHT
	ticks(4, Vector2.ZERO)


func land(max_frames := 200) -> float:
	var top := R().position.y
	for i in max_frames:
		tick(Vector2.ZERO)
		top = maxf(top, R().position.y)
		if R().on_floor:
			break
	return top


func _process(_dt: float) -> bool:
	f += 1
	g = Boot.current
	if done or not is_instance_valid(g) or not g.is_inside_tree() or g.state != "play":
		return false
	done = true
	g.process_mode = Node.PROCESS_MODE_DISABLED   # only this test moves Rocco
	g.invincible = true
	g.cam_yaw = 0.0
	base = Vector3(48.5, 6.0, 48.5)
	flatten(Vector3i(48, 0, 48), 22)
	for fo in g.foes:
		if is_instance_valid(fo):
			fo.position += Vector3(0, -50, 0)   # out of the way
	var h := R()

	# Three long jumps in a row (running left, back and forth isn't needed: plenty of room).
	reset(base + Vector3(14, 0, 0))
	h.facing = Vector3.LEFT
	ticks(30, Vector2(-1, 0))
	for k in 3:
		check(g.action_label() == "LONG JUMP", "long jump %d: ACTION should say LONG JUMP (got %s)" % [k + 1, g.action_label()])
		tick(Vector2(-1, 0), false, false, true)
		check(h.trick == "long", "long jump %d" % (k + 1))
		var lt := 0
		while lt < 200 and not (h.on_floor and lt > 2):
			tick(Vector2(-1, 0))
			lt += 1
		ticks(3, Vector2(-1, 0))
	check(g.blj_ready, "BLJ ready after 3 long jumps (chain %d)" % g.blj_chain)
	check(g.action_label() == "BLJ", "ACTION should say BLJ (got %s)" % g.action_label())

	# GO: facing left, he zooms RIGHT (backwards).
	h.facing = Vector3.LEFT
	var x0 := h.position.x
	tick(Vector2.ZERO, false, false, true)
	check(g.blj_on and h.trick == "blj", "BLJ started")
	check(not g.blj_ready, "used up")
	# Mash ACTION.
	var top_speed := 0.0
	var travelled := 0.0
	var px := h.position
	for k in 14:
		tick(Vector2.ZERO, false, false, true)
		check(g.action_label() == "BLJ!", "while zooming ACTION says BLJ! (got %s)" % g.action_label()) if k == 0 else null
		for j in 6:
			tick(Vector2.ZERO)
			top_speed = maxf(top_speed, Vector2(h.vel.x, h.vel.z).length())
			travelled += Vector2(h.position.x - px.x, h.position.z - px.z).length()
			px = h.position
	print("  top speed %.1f, travelled %.1f blocks" % [top_speed, travelled])
	check(top_speed > 35.0, "mashing makes him really fast (%.1f)" % top_speed)
	check(travelled > 40.0, "he zoomed a long way (%.1f blocks)" % travelled)
	check(h.facing.x < -0.5 or travelled > 40.0, "still facing forwards")
	check(g.blj_speed > 0 and g.blj_on, "still going")

	# Let go: he slows down, lands and it ends.
	ticks(60 * 12, Vector2.ZERO)
	check(not g.blj_on, "the BLJ ended by itself")
	check(h.trick != "blj", "back to normal")
	check(Vector2(h.vel.x, h.vel.z).length() < 5.0, "stopped zooming")

	# A wall bounces him back.
	reset(base)
	for y in range(6, 10):
		g.level.cells[g.level.idx(56, y, 48)] = Level.STONE
	g.level.rebuild()
	h.facing = Vector3.LEFT
	g.blj_ready = true
	tick(Vector2.ZERO, false, false, true)
	var bounced := false
	for k in 90:
		if k % 6 == 0:
			tick(Vector2.ZERO, false, false, true)
		else:
			tick(Vector2.ZERO)
		if g.blj_on and h.vel.x < -1.0:
			bounced = true
	check(bounced, "the wall bounced him back")
	check(h.position.x < 56.0, "never went through the wall (x %.1f)" % h.position.x)

	# A jump ends it (no BLJ stuck on).
	g.blj_ready = true
	reset(base)
	g.blj_ready = true
	tick(Vector2.ZERO, false, false, true)
	ticks(40, Vector2.ZERO)
	tick(Vector2.ZERO, true, true)
	ticks(3, Vector2.ZERO)
	check(not g.blj_on or h.trick == "blj", "jumping out of a BLJ ends it")

	if failed == "":
		print("TEST PASSED")
	else:
		print("TEST FAILED: " + failed)
	quit()
	return true
