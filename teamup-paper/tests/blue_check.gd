extends SceneTree
## The BLUE SWITCH (blueswitch.gd): step on it and BLUE COINS pop up for a few seconds.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/blue_check.gd -- toy [world]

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
	Boot.level = "meadow"
	for a in args:
		if Worlds.ORDER.has(a):
			Boot.level = a
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func tick(b: BlueSwitch, n: int) -> void:
	for i in n:
		b.step(1.0 / 60)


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
	var b: BlueSwitch = g.blue_switch
	check(b != null and b.found, "%s has a BLUE SWITCH" % lv.world)
	if b != null and b.found:
		var lead = g.leader()
		g.invincible = true
		check(Bunny._free(lv, b.pos), "the switch stands on free ground")
		check(b.coins.size() >= BlueSwitch.MIN_COINS and b.coins.size() <= BlueSwitch.N, "%d blue coins" % b.coins.size())
		for c: Dictionary in b.coins:
			check(Bunny._free(lv, c.pos), "every blue coin is over free ground")
			check(not c.node.visible, "the coins are hidden until you press it")
		check(not lv.arena.has_point(Vector2(b.pos.x, b.pos.z)), "it's not in the boss's castle")
		var away := Vector3(cos(PI / 8), 0, sin(PI / 8)) * 2.7
		lead.position = b.pos + away
		lead.vel = Vector3.ZERO
		var c0: int = g.coins
		tick(b, 30)
		check(b.t < 0 and b.presses == 0, "nothing happens until you step on it")
		lead.position = b.pos + Vector3(0.2, 0.05, 0)
		tick(b, 1)
		check(b.t >= 0 and b.presses == 1 and b.cap.position.y < b.pos.y, "step on it: CLICK")
		for c: Dictionary in b.coins:
			check(c.node.visible and not c.got, "the blue coins pop up")
		# grab one
		lead.position = b.coins[0].pos + Vector3(0, 0.05, 0)
		tick(b, 1)
		check(b.grabbed == 1 and g.coins == c0 + BlueSwitch.WORTH and not b.coins[0].node.visible, "a blue coin is worth %d" % BlueSwitch.WORTH)
		# ... then run out of time
		lead.position = b.pos + away
		tick(b, int((BlueSwitch.TIME - 1.0) * 60))
		check(b.t >= 0, "they stay for %d s" % int(BlueSwitch.TIME))
		tick(b, 70)
		check(b.t < 0 and b.wait > 0 and g.coins == c0 + BlueSwitch.WORTH, "then they're gone")
		for c: Dictionary in b.coins:
			check(not c.node.visible, "no coin is left showing")
		tick(b, 60)
		lead.position = b.pos + Vector3(0.2, 0.05, 0)
		tick(b, 5)
		check(b.presses == 1, "the switch rests for a while")
		lead.position = b.pos + away
		tick(b, int(BlueSwitch.REST * 60) + 5)
		check(b.armed and b.cap.position.y > b.pos.y, "then it pops up again")
		# press again and grab them all
		lead.position = b.pos + Vector3(0.2, 0.05, 0)
		tick(b, 1)
		check(b.presses == 2, "press it again")
		var c1: int = g.coins
		for c: Dictionary in b.coins:
			lead.position = c.pos + Vector3(0, 0.05, 0)
			tick(b, 1)
		check(b.all_got == 1 and b.t < 0, "grab them all")
		check(g.coins == c1 + BlueSwitch.WORTH * b.coins.size() + BlueSwitch.BONUS, "... for a bonus (%d)" % (g.coins - c1))
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
