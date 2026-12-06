extends SceneTree
## CrashGuard: a run that ends without saying goodbye counts as a crash; the next start shows
## OOPS on the title (where + last error), two crashes in a row switch on SAFE GRAPHICS, a clean
## goodbye sets the count back, and the GFX button switches by hand.
## Run: godot --headless --fixed-fps 60 --path . --script res://tests/crash_check.gd

const DIR := "user://test_crash/"

var a
var f := 0
var failed := ""


func check(ok: bool, why: String) -> void:
	if not ok and failed == "":
		failed = why


func _restart() -> void:
	# What a new run of the app looks like to CrashGuard.
	CrashGuard.started = false
	CrashGuard.crashed_last = false
	CrashGuard.safe_now = false
	CrashGuard.dismissed = false
	CrashGuard.last_where = ""
	CrashGuard.last_errors = []
	CrashGuard.start()


func _initialize() -> void:
	Look.loaded = true
	Cutscene.enabled = false
	Saves.prefix = "user://test_crash_save"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	for n in ["running.json", "crash.json", "errors.log", "graphics.cfg"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(DIR + n))
	CrashGuard.enabled = true
	CrashGuard.dir = DIR

	# 1. A first, clean start: nothing to say.
	_restart()
	check(not CrashGuard.crashed_last, "a first start isn't a crash")
	check(FileAccess.file_exists(DIR + "running.json"), "running.json is written while playing")
	CrashGuard.alive("play lava / SUPER HYDRO WAVE")
	push_error("pretend something broke")
	CrashGuard.alive("play lava / SUPER HYDRO WAVE")
	check(FileAccess.get_file_as_string(DIR + "errors.log").contains("pretend something broke"), "errors are kept in errors.log")

	# 2. The app is killed (no goodbye): the next start knows.
	_restart()
	check(CrashGuard.crashed_last, "a run without goodbye is a crash")
	check(CrashGuard.crash_count == 1, "one crash counted (%d)" % CrashGuard.crash_count)
	check(CrashGuard.last_where.contains("lava"), "remembers where: " + CrashGuard.last_where)
	check(CrashGuard.last_errors.size() > 0 and String(CrashGuard.last_errors[-1]).contains("pretend"), "remembers the last error")
	check(not CrashGuard.is_safe(), "one crash doesn't switch graphics yet")

	# 3. Again: two in a row switch on SAFE GRAPHICS.
	_restart()
	check(CrashGuard.crash_count == 2, "two crashes in a row (%d)" % CrashGuard.crash_count)
	check(CrashGuard.is_safe() and CrashGuard.safe_now, "SAFE GRAPHICS after two crashes")
	var cfg := ConfigFile.new()
	check(cfg.load(DIR + "graphics.cfg") == OK and cfg.get_value("rendering", "renderer/rendering_method.mobile", "") == "gl_compatibility", "graphics.cfg picks OpenGL")
	check(String(ProjectSettings.get_setting("application/config/project_settings_override", "")) == "user://graphics.cfg", "project.godot reads user://graphics.cfg")

	# 4. A clean goodbye (going to the background) sets the count back.
	CrashGuard.goodbye()
	check(not FileAccess.file_exists(DIR + "running.json"), "goodbye removes running.json")
	_restart()
	check(not CrashGuard.crashed_last and CrashGuard.crash_count == 0, "after a goodbye no OOPS")
	check(CrashGuard.is_safe(), "SAFE GRAPHICS stays on")
	CrashGuard.set_safe(false)
	check(not CrashGuard.is_safe(), "GFX: FAST again")

	# 5. The title shows OOPS after a crash; a tap hides it; the GFX button switches.
	_restart()   # running.json was left by the start above: a crash
	check(CrashGuard.crashed_last, "crash again for the title")
	a = load("res://main.tscn").instantiate()
	root.add_child(a)


func _process(_delta: float) -> bool:
	f += 1
	var g = Boot.current
	if f == 150:
		check(g.state == "title", "title (got %s)" % g.state)
		check(g.hud.oops_showing(), "OOPS shows on the title")
		g.hud.queue_redraw()
	if f == 152:
		_tap(g, g.hud.oops_rect().get_center())
		check(not g.hud.oops_showing(), "a tap hides OOPS")
		check(g.state == "title", "hiding OOPS doesn't start the game")
		_tap(g, g.hud.gfx_rect().get_center())
		check(CrashGuard.is_safe(), "GFX button switches to SAFE")
		_tap(g, g.hud.gfx_rect().get_center())
		check(not CrashGuard.is_safe(), "and back to FAST")
	if f == 160 or failed != "":
		CrashGuard.goodbye()
		CrashGuard.set_safe(false)
		print("TEST FAILED: " + failed if failed != "" else "TEST PASSED")
		return true
	return false


func _tap(g, p: Vector2) -> void:
	var e := InputEventScreenTouch.new()
	e.pressed = true
	e.position = p
	g.hud._input(e)
