class_name CrashGuard
## Notices when the game closed by itself (a crash, or the phone ran out of memory while
## playing) and helps the next time:
##   * While the game is on the screen, `running.json` says what's happening (state, world,
##     what the game was doing). Going to the background or quitting removes it. If it's
##     still there at the next start, the last run ended by itself: that's a crash.
##   * Every error the game reports is kept in `errors.log` (a Godot Logger, newest last).
##   * The title shows OOPS (where it happened + the last error), so a grown-up can send a
##     photo of it.
##   * Two crashes in a row switch on SAFE GRAPHICS: `graphics.cfg` (read by Godot at start,
##     project.godot `application/config/project_settings_override`) picks the simpler OpenGL
##     renderer instead of Vulkan, which some phones' drivers crash with. The title has a
##     GRAPHICS: FAST / SAFE button to switch by hand (it restarts the game).
## Only on by default on Android (tests and the editor never leave a running.json behind).

static var enabled := OS.get_name() == "Android"
static var dir := "user://"
static var started := false
static var crashed_last := false      # the last run ended by itself
static var crash_count := 0           # crashes in a row (a clean exit sets it back to 0)
static var last_where := ""           # what was happening when it crashed
static var last_errors: Array = []    # the last few errors before it crashed
static var safe_now := false          # SAFE GRAPHICS was switched on just now (by the crashes)
static var dismissed := false         # the OOPS card was tapped away
static var logger: ErrorLog
static var _beat_t := 0.0

const MAX_ERRORS := 40
const SAFE_AFTER := 2


class ErrorLog extends Logger:
	var lines: Array = []
	var lock := Mutex.new()
	var dirty := false

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor_notify: bool, error_type: int, script_backtraces: Array[ScriptBacktrace]) -> void:
		var kind: String = ["ERROR", "WARNING", "SCRIPT ERROR", "SHADER ERROR"][clampi(error_type, 0, 3)]
		if kind == "WARNING":
			return
		var msg := "%s: %s (%s:%d %s)" % [kind, rationale if rationale != "" else code, file.get_file(), line, function]
		for bt in script_backtraces:
			if bt.get_frame_count() > 0:
				msg += " <- %s:%d" % [bt.get_frame_file(0).get_file(), bt.get_frame_line(0)]
				break
		lock.lock()
		lines.append(Time.get_time_string_from_system() + " " + msg)
		if lines.size() > MAX_ERRORS:
			lines.pop_front()
		dirty = true
		lock.unlock()

	func _log_message(_message: String, _error: bool) -> void:
		pass

	func take() -> Array:
		lock.lock()
		var out := lines.duplicate()
		dirty = false
		lock.unlock()
		return out


static func path(n: String) -> String:
	return dir + n


## Once per run (main._ready calls it every time the scene restarts).
static func start() -> void:
	if not enabled or started:
		return
	started = true
	var info := _read_json("crash.json")
	crash_count = int(info.get("count", 0))
	if FileAccess.file_exists(path("running.json")):   # the last run never said goodbye
		var r := _read_json("running.json")
		crashed_last = true
		crash_count += 1
		last_where = String(r.get("where", ""))
		last_errors = []
		var f := FileAccess.open(path("errors.log"), FileAccess.READ)
		if f:
			var all := f.get_as_text().strip_edges().split("\n")
			for i in range(maxi(0, all.size() - 4), all.size()):
				if all[i] != "":
					last_errors.append(all[i])
		if crash_count >= SAFE_AFTER and not is_safe():
			set_safe(true)
			safe_now = true
	_write_json("crash.json", {"count": crash_count, "where": last_where if crashed_last else String(info.get("where", "")),
		"errors": last_errors if crashed_last else info.get("errors", [])})
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path("errors.log")))
	logger = ErrorLog.new()
	OS.add_logger(logger)
	alive("starting")


## The game is on the screen: write down what it's doing (every couple of seconds).
static func alive(where: String) -> void:
	if not enabled or not started:
		return
	_write_json("running.json", {"where": where, "t": Time.get_unix_time_from_system()})
	if logger and logger.dirty:
		var f := FileAccess.open(path("errors.log"), FileAccess.WRITE)
		if f:
			f.store_string("\n".join(logger.take()))
			f.close()


## True every couple of seconds (then main calls alive()).
static func due(dt: float) -> bool:
	if not enabled or not started:
		return false
	_beat_t -= dt
	if _beat_t > 0:
		return false
	_beat_t = 2.0
	return true


## Going to the background or quitting: a clean goodbye.
static func goodbye() -> void:
	if not enabled or not started:
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path("running.json")))
	if crash_count != 0:
		crash_count = 0
		var info := _read_json("crash.json")
		info["count"] = 0
		_write_json("crash.json", info)


## Coming back from the background.
static func hello(where: String) -> void:
	_beat_t = 0
	alive(where)


static func is_safe() -> bool:
	return FileAccess.file_exists(path("graphics.cfg"))


## SAFE GRAPHICS on/off: takes effect the next time the game starts.
static func set_safe(on: bool) -> void:
	if on:
		var f := FileAccess.open(path("graphics.cfg"), FileAccess.WRITE)
		if f:
			f.store_string("[rendering]\n\nrenderer/rendering_method=\"gl_compatibility\"\nrenderer/rendering_method.mobile=\"gl_compatibility\"\n")
			f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path("graphics.cfg")))


## What the renderer really is right now ("SAFE" = OpenGL).
static func running_safe() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func _read_json(n: String) -> Dictionary:
	if not FileAccess.file_exists(path(n)):
		return {}
	var v = JSON.parse_string(FileAccess.get_file_as_string(path(n)))
	return v if v is Dictionary else {}


static func _write_json(n: String, d: Dictionary) -> void:
	var f := FileAccess.open(path(n), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
