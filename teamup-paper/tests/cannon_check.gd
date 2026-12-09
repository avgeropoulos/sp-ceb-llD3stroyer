extends SceneTree
## The HOME CANNON (course.gd `setup_home`): it stands in the open near the plot, walking in
## puts you inside, the stick aims anywhere at home (the summit to begin with), JUMP fires
## you there in an arc; far shots fly longer. Not while building.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/cannon_check.gd [-- toy]

var f := 0
var step := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Cutscene.enabled = false
	Saves.prefix = "user://test_homecannon"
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
				var c: CoursePlay = g.home_cannon
				check(c != null and c.home_mode and c.cannon != null, "there's a cannon at home")
				if c == null:
					step = 9
					return false
				var L = g.leader()
				check(c.spot.distance_to(Race.start_spot(g.level)) >= 6.0 and c.spot.distance_to(Bunny.spot(g.level)) >= 5.0, "it's not on ZIPPY or NIBBLES")
				check(c.spot.distance_to(L.position) < 40.0, "it's near the plot (%.0f blocks away)" % c.spot.distance_to(L.position))
				for dx in range(-1, 2):
					for dz in range(-1, 2):
						check(Bunny._free(g.level, c.spot + Vector3(dx, 0, dz)), "it stands in the open")
				# building: you don't fall into it
				L.position = c.spot
				L.on_floor = true
				g.home.mode = "build"
				c.step(1.0 / 60)
				check(not c.inside, "not while building")
				g.home.mode = ""
				c.step(1.0 / 60)
				check(c.inside and not L.visible, "walking in puts you inside")
				check(c.aim.distance_to(g.level.summit) < 0.1, "it aims at the summit to begin with")
				var far_t: float = c.ft
				check(far_t > 2.0, "a far shot flies longer (%.1f s)" % far_t)
				# aim somewhere near: a short flight
				c.aim = c.spot + Vector3(10, 0, 0)
				c.aim.y = g.level.ground_below(c.aim.x, c.aim.z, 60.0)
				c._set_flight()
				check(c.ft < far_t and c.ft >= 1.3, "a near shot is shorter (%.1f s)" % c.ft)
				# the stick moves the aim, never farther than the reach
				g.move_vec = Vector2(1, 0)
				for i in 2000:
					c.step(1.0 / 60)
				g.move_vec = Vector2.ZERO
				var off: Vector3 = c.aim - c.center
				off.y = 0
				check(off.length() <= CoursePlay.HOME_REACH + 0.1 and off.length() > 20.0, "the stick aims far, up to the reach (%.0f)" % off.length())
				check(c.dots[0].visible, "the dotted line shows the way")
				# fire at a spot on the plot
				var target: Vector3 = Vector3(Level.HOME_OX + 10.5, 0, Level.HOME_OZ + 6.5)
				target.y = g.level.ground_below(target.x, target.z, 60.0)
				c.aim = target
				c._set_flight()
				g.jump_pressed = true
				c.step(1.0 / 60)
				g.jump_pressed = false
				check(not c.inside and c.fly_t >= 0 and L.visible, "JUMP fires you out")
				var top: float = L.position.y
				var n := 0
				while c.fly_t >= 0 and n < 400:
					c.step(1.0 / 60)
					top = maxf(top, L.position.y)
					n += 1
				check(top > c.spot.y + 3.0, "you fly in a high arc (%.1f up)" % (top - c.spot.y))
				check(Vector2(L.position.x - target.x, L.position.z - target.z).length() < 1.5, "and come down where you aimed (%.1f away)" % Vector2(L.position.x - target.x, L.position.z - target.z).length())
				check(c.cool > 0, "no popping straight back in")
				step = 9
		9:
			print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
			quit(1 if failed != "" else 0)
			return true
	return false
