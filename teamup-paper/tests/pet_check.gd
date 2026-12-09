extends SceneTree
## PIP THE BABY DINO (pet.gd): he isn't at home until REX KRAG is beaten; then he follows
## you, stops when he's close, pops up beside you when you're far away, gives a heart when
## you pet him and digs up a coin now and then.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/pet_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_pet"
	for ext in ["", ".bak", ".tmp", ".prev"]:
		if FileAccess.file_exists(Saves.path(1) + ext):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(Saves.path(1) + ext))
	Boot.place = "title"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = "step %d: %s" % [step, why]
		print("FAIL: " + why)


func ready_in(state: String) -> bool:
	g = Boot.current
	return is_instance_valid(g) and g.is_inside_tree() and g.state == state


func _process(_dt: float) -> bool:
	f += 1
	if f > 4000:
		print("TEST FAILED: timed out (step %d)" % step)
		quit(1)
		return true
	match step:
		0:
			if ready_in("title"):
				g.slot_pick(1)
				g.choose_partner("fire")
				step = 1
		1:
			if ready_in("home"):
				check(g.pet == null and not HomePet.has(g), "no pet before REX KRAG is beaten")
				g.cleared_w["dino"] = 1
				check(HomePet.has(g), "beating REX KRAG brings PIP home")
				var p := HomePet.new()
				g.level.add_child(p)
				p.setup(g, g.level)
				var L = g.leader()
				check(p.pos.distance_to(L.position) < 4.0, "he starts beside you")
				# walk away: he follows and stops near you
				L.position += Vector3(9, 0, 0)
				L.position.y = g.level.ground_below(L.position.x, L.position.z, L.position.y + 3.0)
				var moved := false
				for i in 240:
					p.step(1.0 / 60)
					moved = moved or p.moving
				var d: float = Vector2(p.pos.x - L.position.x, p.pos.z - L.position.z).length()
				check(moved and d <= HomePet.FOLLOW + 0.2, "he hops after you and stops close by (%.1f away)" % d)
				check(Bunny._free(g.level, p.pos), "he stands on the ground, not in a block")
				# far away (the cannon, the rocket): he pops up beside you
				L.position += Vector3(40, 0, 0)
				L.position.y = g.level.ground_below(L.position.x, L.position.z, 60.0)
				L.on_floor = true
				p.step(1.0 / 60)
				check(p.pos.distance_to(L.position) < 4.0, "far away he pops up beside you (%.1f)" % p.pos.distance_to(L.position))
				# pet him: a heart, not again right away
				L.position = p.pos + Vector3(0.5, 0, 0)
				p.step(1.0 / 60)
				p.step(1.0 / 60)
				check(p.pets == 1 and p.pet_cool > 0, "coming close pets him once (%d)" % p.pets)
				# he digs up a coin
				var c0: int = g.coins
				p.dig_t = 0.05
				L.position = p.pos + Vector3(2.0, 0, 0)
				for i in 10:
					p.step(1.0 / 60)
				check(g.coins == c0 + 1 and p.coins_dug == 1, "now and then he digs up a coin")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
