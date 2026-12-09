extends SceneTree
## AUTO SMOOTH (smooth.gd): when the game really runs slow while you play, the 3D picture is
## drawn smaller, one step at a time; fast frames, menus and loading hitches change nothing;
## the step is remembered; GFX sets it back.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/smooth_check.gd [-- toy]

var f := 0
var failed := ""
var g


func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Smooth.dir = "user://test_smooth"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(Smooth.dir))
	Smooth.reset()
	Boot.place = "level"
	Boot.level = "meadow"
	root.add_child(load("res://main.tscn").instantiate())


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why
		print("FAIL: " + why)


func feed(secs: float, frame: float) -> void:
	var t := 0.0
	while t < secs:
		Smooth.watch(g, frame)
		t += frame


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
	var vp: Viewport = g.get_viewport()
	check(not Smooth.enabled, "(it's off away from a phone, so tests and PCs keep the sharp picture)")
	check(vp.scaling_3d_scale == 1.0 and Smooth.step == 0, "it starts sharp")
	feed(20.0, 1.0 / 20)
	check(Smooth.step == 0, "switched off, slow frames change nothing")
	Smooth.enabled = true
	Smooth.loaded = false
	# fast frames: nothing changes
	feed(30.0, 1.0 / 60)
	check(Smooth.step == 0 and vp.scaling_3d_scale == 1.0, "running fast: still sharp")
	feed(30.0, 1.0 / 45)
	check(Smooth.step == 0, "45 pictures a second is fine too")
	# a menu, or one long loading hitch: nothing changes
	g.state = "paused"
	feed(20.0, 1.0 / 20)
	check(Smooth.step == 0, "slow frames in a menu don't count")
	g.state = "play"
	feed(1.0, 1.0 / 60)
	for i in 10:
		Smooth.watch(g, 0.6)
	check(Smooth.step == 0, "loading hitches don't count")
	# really slow while playing: one step down, then it waits and measures again
	feed(2.1 + Smooth.WINDOW + 0.3, 1.0 / 25)
	check(Smooth.step == 1, "slow play: one step down (%d)" % Smooth.step)
	check(absf(vp.scaling_3d_scale - 0.85) < 0.001, "the 3D picture is drawn at 85%% (%.2f)" % vp.scaling_3d_scale)
	feed(Smooth.SETTLE - 0.5, 1.0 / 25)
	check(Smooth.step == 1, "it waits a moment before measuring again")
	feed(30.0, 1.0 / 60)
	check(Smooth.step == 1, "fast now: it stays there")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(Smooth.path()))
	check(saved is Dictionary and int(saved.step) == 1, "the step is remembered")
	# still slow: down to the last step, never further
	feed(120.0, 1.0 / 20)
	check(Smooth.step == Smooth.MAX_STEP, "still slow: down to step %d (%d)" % [Smooth.MAX_STEP, Smooth.step])
	check(absf(vp.scaling_3d_scale - Smooth.SCALE[Smooth.MAX_STEP]) < 0.001 and vp.msaa_3d == Viewport.MSAA_DISABLED, "smallest picture, no edge smoothing")
	check(g.sun_light.directional_shadow_max_distance == Smooth.SHADOW_FAR[Smooth.MAX_STEP], "shadows only close by")
	# next start: it comes back at that step
	Smooth.step = 0
	Smooth.load_step()
	check(Smooth.step == Smooth.MAX_STEP, "next time it starts at the remembered step")
	# GFX changed: sharp again
	Smooth.reset()
	Smooth.apply(g)
	check(Smooth.step == 0 and vp.scaling_3d_scale == 1.0 and not FileAccess.file_exists(Smooth.path()), "changing GFX makes it sharp again")
	Smooth.enabled = false
	print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
	quit(1 if failed != "" else 0)
	return true
