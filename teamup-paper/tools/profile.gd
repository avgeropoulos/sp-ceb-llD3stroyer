extends SceneTree
## Where does the script time go? Runs a world for a while and times each part of a play frame.
## Run: godot --headless --fixed-fps 60 --path . --script res://tools/profile.gd -- [toy] <world>
var g
var f := 0
var acc := {}
var worst := {}
var n := 0
const PARTS := ["identity", "team_power", "leader", "grab", "follower", "ground", "foes", "shots", "coins", "powers", "progress", "camera", "sky"]

func _initialize() -> void:
	Look.loaded = true
	OpenPlay.select_enabled = false
	Cutscene.enabled = false
	Look.toy = OS.get_cmdline_user_args().has("toy")
	Saves.prefix = "user://profile"
	Boot.place = "level"
	Boot.level = OS.get_cmdline_user_args()[-1]
	root.add_child(load("res://main.tscn").instantiate())

func _t(name: String, c: Callable) -> void:
	var t0 := Time.get_ticks_usec()
	c.call()
	var d := Time.get_ticks_usec() - t0
	acc[name] = acc.get(name, 0) + d
	worst[name] = maxi(worst.get(name, 0), d)

func _process(_d: float) -> bool:
	f += 1
	g = Boot.current
	if not is_instance_valid(g) or g.state != "play":
		return false
	if f < 120:
		return false
	g.process_mode = Node.PROCESS_MODE_DISABLED
	g.invincible = true
	var dt := 1.0 / 60
	# walk in a big circle so things wake up
	g.move_vec = Vector2(cos(f * 0.01), sin(f * 0.01))
	g.jump_pressed = f % 50 == 0
	g.action_pressed = f % 35 == 0
	_t("identity", func(): g.identity.step(dt))
	_t("team_power", func():
		if g.team_power: g.team_power.step(dt)
		g.mega.step(dt))
	_t("leader", func(): g._update_leader(g.leader(), dt))
	_t("grab", func():
		if g.grab: g.grab.step(dt))
	_t("follower", func(): g._update_follower(g.follower(), dt))
	_t("ground", func(): g._ground_effects(dt))
	_t("foes", func(): g._update_foes(dt))
	_t("shots", func(): g._update_shots(dt))
	_t("coins", func(): g._update_coins(dt))
	_t("powers", func():
		if g.powers: g.powers.step(dt))
	_t("progress", func(): g._update_progress(dt))
	_t("camera", func(): g._update_camera(dt))
	_t("sky", func(): g._step_sky(dt))
	n += 1
	if n >= 900:
		var total := 0.0
		var out := ""
		for p in PARTS:
			total += acc.get(p, 0)
		for p in PARTS:
			out += "%s %.2f (max %.1f)  " % [p, acc.get(p, 0) / 1000.0 / n, worst.get(p, 0) / 1000.0]
		print("PROFILE %s %s: %.2f ms/frame  foes=%d coins=%d | %s" % [Boot.level, "toy" if Look.toy else "paper", total / 1000.0 / n, g.foes.size(), g.coins_left() if g.has_method("coins_left") else -1, out])
		return true
	return false
