class_name Smooth
## AUTO SMOOTH: watches how fast the game really runs while you play. If it's slow (under
## SLOW_FPS on average over WINDOW seconds), it draws the 3D picture a little smaller and
## stretches it (the buttons and words stay sharp), so slow phones run smoothly:
##
##   step 1   3D picture at 85%
##   step 2   75%, no edge smoothing
##   step 3   62%, shadows only close by
##
## The step is remembered for next time (smooth.json next to the saves). Changing GFX on the
## title screen sets it back to 0. Only on a real phone (`enabled`); tests switch it on.

const SLOW_FPS := 42.0
const WINDOW := 4.0            # seconds of play measured before deciding
const SETTLE := 6.0            # after a step (or a new place), wait this long first
const MAX_STEP := 3
const SCALE := [1.0, 0.85, 0.75, 0.62]
const SHADOW_FAR := [30.0, 30.0, 30.0, 18.0]
const STATES := ["play", "home"]

static var enabled := OS.get_name() == "Android"
static var dir := "user://"
static var step := 0
static var loaded := false
static var frames := 0
static var time := 0.0
static var wait := SETTLE
static var last_state := ""
static var told := false


static func path() -> String:
	return dir.path_join("smooth.json")


static func load_step() -> void:
	loaded = true
	step = 0
	if FileAccess.file_exists(path()):
		var v = JSON.parse_string(FileAccess.get_file_as_string(path()))
		if v is Dictionary:
			step = clampi(int(v.get("step", 0)), 0, MAX_STEP)


static func save_step() -> void:
	var f := FileAccess.open(path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"step": step}))
		f.close()


## Back to the sharpest picture (GFX was changed, or the test starts over).
static func reset() -> void:
	step = 0
	frames = 0
	time = 0.0
	wait = SETTLE
	told = false
	if FileAccess.file_exists(path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path()))


## Puts the current step on the screen.
static func apply(game) -> void:
	var vp: Viewport = game.get_viewport()
	if vp:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = SCALE[step]
		vp.msaa_3d = Viewport.MSAA_DISABLED if step >= 2 else Viewport.MSAA_2X
	if game.sun_light and is_instance_valid(game.sun_light):
		game.sun_light.directional_shadow_max_distance = SHADOW_FAR[step]


## Called every drawn frame with the real time it took.
static func watch(game, delta: float) -> void:
	if not enabled or step >= MAX_STEP:
		return
	if not loaded:
		load_step()
		apply(game)
	if game.state != last_state:   # a new place: loading hitches don't count
		last_state = game.state
		wait = maxf(wait, 2.0)
		frames = 0
		time = 0.0
	if not game.state in STATES or delta > 0.25:
		return
	if wait > 0:
		wait -= delta
		return
	frames += 1
	time += delta
	if time < WINDOW:
		return
	var fps := frames / time
	frames = 0
	time = 0.0
	if fps < SLOW_FPS:
		step += 1
		wait = SETTLE
		save_step()
		apply(game)
		if not told:
			told = true
			game.hud.say("SMOOTH MODE", "The game was running slow, so it draws a bit simpler now.", 2.6)
