class_name MiniGames
extends Node3D
## The ARCADE's mini games, played against bad guys for fun (and coins):
##   KRAG BOWL      bowling vs a Grumbler: aim, power, roll; 3 frames, most pins wins
##   COIN SCRAMBLE  grab the most coins in 30 s vs 3 Grumblers (stomp one to steal a coin)
##   PENGUIN RACE   race 3 penguins down an icy track, JUMP the hurdles
##   STAR CATCH     catch falling stars vs a Hopper in 30 s, dodge the spiky balls
##   BUMPER BASH    party game: bump 3 Grumblers off a floating platform (JUMP = dash)
##   CRUSH DODGE    party game: squares flash red, crushers slam down; last one standing
##   HOT BOMB       party game: tag-pass the lit bomb; whoever holds it at BOOM is out
## Each game is built far away from the home world (ORIGIN) with its own little floor
## and its own simple movement, so it never touches the home's blocks or saves.
## The game (main.gd) calls step() every frame while state == "minigame" and the HUD
## calls draw(). When it's over, game.minigame_done(prize) takes you back home.

const GAMES := [
	{"id": "bowling", "name": "KRAG BOWL", "vs": "vs a GRUMBLER", "about": "Tap to aim, tap for power. 3 frames: most pins wins!", "color": Color("e8413b")},
	{"id": "coins", "name": "COIN SCRAMBLE", "vs": "vs 3 GRUMBLERS", "about": "Grab the most coins in 30 seconds! Stomp a Grumbler to steal one.", "color": Color("e0a800")},
	{"id": "race", "name": "PENGUIN RACE", "vs": "vs 3 PENGUINS", "about": "Race down the ice! JUMP over the hurdles.", "color": Color("2c9ad8")},
	{"id": "stars", "name": "STAR CATCH", "vs": "vs a HOPPER", "about": "Catch the falling stars! Dodge the spiky balls. Most stars in 30 seconds wins!", "color": Color("8a5bc4")},
	{"id": "bash", "name": "BUMPER BASH", "vs": "vs 3 GRUMBLERS", "about": "Push the Grumblers off the platform! JUMP to dash into them. Don't fall off!", "color": Color("ff8a1a")},
	{"id": "crush", "name": "CRUSH DODGE", "vs": "vs 3 GRUMBLERS", "about": "Red squares get CRUSHED! Run to a safe square. Last one standing wins!", "color": Color("5a6b8a")},
	{"id": "bomb", "name": "HOT BOMB", "vs": "vs 3 GRUMBLERS", "about": "Touch someone to pass the bomb! Don't hold it when it goes BOOM!", "color": Color("d83a3a")},
	{"id": "kart", "name": "RAINBOW ROAD", "vs": "vs 5 KARTS", "about": "A kart race in space! Steer, drift with JUMP, ACTION for items.", "color": Color("ff4fa8")},
]
const PRIZE_WIN := 20
const PRIZE_TRY := 5
const ORIGIN := Vector3(-400, 0, -400)   # far away from everything else

var game
var level: Level
var id := ""
var t := 0.0
var phase := "intro"         # intro -> play (per game) -> result
var result_text := ""
var result_sub := ""
var prize := 0
var won := false
var arena: Node3D
var player: Hero
var rivals: Array = []       # Foe nodes driven by this script (not the world's bad guys)
var pvel := Vector3.ZERO     # the player's own simple movement
var p_floor := 0.0
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var autopilot := false       # the test robot plays (also when game.bot)

# ------------------------------------------------ bowling
const FRAMES := 3
const LANE_W := 1.1
const HEAD_Z := -16.0
const BALL_R := 0.22
const PIN_R := 0.12
var turn := "you"            # "you" or "cpu"
var frame := 0
var ball_n := 0              # 0 = first ball of the frame, 1 = second
var aim := 0.0               # -1..1 (the arrow)
var aim_dir := 1.0
var power := 0.0
var power_dir := 1.0
var bphase := "aim"          # aim, power, roll, settle, show
var bphase_t := 0.0
var ball: Node3D
var ball_v := Vector3.ZERO
var pins: Array = []         # {node, pos, vel, down, gone, tip}
var first_hit := true
var pocket := false
var scores := {"you": [], "cpu": []}   # per frame: [ball1, ball2]
var frame_pins := []         # pins knocked this frame so far (by ball)
var note := ""
var note_t := 0.0
var arrow: MeshInstance3D
var cpu_aim := 0.0
var cpu_power := 0.0

# ------------------------------------------------ coin scramble
const SCRAMBLE_TIME := 30.0
const ARENA_R := 9.0
var coins_nodes: Array = []  # {node, pos}
var counts := {}             # "you" / 0 / 1 / 2 -> coins
var stun := {}               # rival index -> seconds stunned
var time_left := 0.0

# ------------------------------------------------ penguin race
const TRACK_LEN := 70.0
const HURDLE_EVERY := 9.0
var hurdles: Array = []      # z positions
var finish_order: Array = [] # "you" / 0 / 1 / 2
var r_speed: Array = []      # rival top speeds
var r_vel: Array = []        # rival current forward speed
var r_y: Array = []          # rival heights (jumping)
var r_vy: Array = []
var trip_t := {}             # who -> seconds slowed
var race_t := 0.0

# ------------------------------------------------ star catch
const CATCH_TIME := 30.0
const CATCH_R := 8.0
const DROP_EVERY := 0.5
var drops: Array = []        # {node, pos, kind: "star" / "spike", vy}
var drop_t := 0.0
var bonk_t := {}             # "you" / 0 -> seconds dizzy after a spiky ball
var hop_t := 0.0             # the Hopper's hop


func start(g, which: String) -> void:
	game = g
	level = g.level
	id = which
	player = g.leader()
	arena = Node3D.new()
	add_child(arena)
	position = Vector3.ZERO
	t = 0.0
	phase = "intro"
	match id:
		"bowling":
			_bowling_build()
		"coins":
			_coins_build()
		"race":
			_race_build()
		"stars":
			_stars_build()
		"bash":
			_bash_build()
		"crush":
			_crush_build()
		"bomb":
			_bomb_build()
	game.play_music("silly")
	_place_camera(1.0)


static func info(which: String) -> Dictionary:
	for gm in GAMES:
		if gm.id == which:
			return gm
	return {}


func title() -> String:
	return info(id).name


## The JUMP button's label while playing.
func button_label() -> String:
	if phase == "result":
		return "OK"
	if id == "bowling":
		if turn != "you":
			return "WAIT"
		return {"aim": "AIM!", "power": "ROLL!"}.get(bphase, "...")
	if id == "bash":
		return "DASH"
	return "JUMP"


func uses_stick() -> bool:
	return id != "bowling"


# ------------------------------------------------------------------ shared bits
func _mat_tex(tex: String, scale: float, tint := Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://art/t_%s.png" % tex)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(scale, scale, scale)
	m.albedo_color = tint
	m.roughness = 0.9
	return m


func _box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	arena.add_child(mi)
	return mi


func _label(text: String, pos: Vector3, col: Color, size := 64) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 14
	l.pixel_size = 0.012
	l.modulate = col
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.position = pos
	arena.add_child(l)
	return l


func _rival(kind: String, pos: Vector3) -> Foe:
	var f := Foe.new()
	level.add_child(f)
	f.init(level, kind, pos)
	f.alert.visible = false
	rivals.append(f)
	return f


## The robot's stick (x, y) and jump (z > 0) for COIN SCRAMBLE / PENGUIN RACE.
func _auto_input() -> Vector3:
	var p := player.position
	if id == "coins":
		var best := p
		var bd := 999.0
		for c in coins_nodes:
			var d: float = Vector2(c.pos.x - p.x, c.pos.z - p.z).length()
			if d < bd:
				bd = d
				best = c.pos
		var to := Vector2(best.x - p.x, best.z - p.z)
		return Vector3(to.normalized().x, to.normalized().y, 0) if to.length() > 0.2 else Vector3.ZERO
	if id == "stars":   # run to the lowest star, away from spiky balls
		var best := p
		var bd := 999.0
		for d in drops:   # the first star we can get under before it lands
			var flat: float = Vector2(d.pos.x - p.x, d.pos.z - p.z).length()
			var land: float = d.pos.y / maxf(0.1, -d.vy)
			if d.kind == "star" and flat / 6.0 < land + 0.1 and land < bd:
				bd = land
				best = d.pos
		var to := Vector2(best.x - p.x, best.z - p.z)
		for d in drops:
			var away := Vector2(p.x - d.pos.x, p.z - d.pos.z)
			if d.kind == "spike" and away.length() < 1.6 and d.pos.y < 4.0:
				to += away.normalized() * 3.0
		return Vector3(to.normalized().x, to.normalized().y, 0) if to.length() > 0.3 else Vector3.ZERO
	if id == "bash":   # stay near the middle, dash into a Grumbler that's nearer the edge
		var o := ORIGIN + Vector3(240, 0, 0)
		var me := Vector2(p.x - o.x, p.z - o.z)
		var to := -me
		var dash := 0.0
		var bd := 999.0
		for who in _alive_list():
			if who is String:
				continue
			var q: Vector3 = rivals[who].position
			var d := Vector2(q.x - p.x, q.z - p.z)
			if d.length() < bd and d.length() < 4.0:
				bd = d.length()
				to = d
				if d.length() < 2.4 and Vector2(player.facing.x, player.facing.z).dot(d.normalized()) > 0.8:
					dash = 1.0
		if me.length() > BASH_R - 2.0:
			to = -me
			dash = 0.0
		return Vector3(to.normalized().x, to.normalized().y, dash) if to.length() > 0.2 else Vector3.ZERO
	if id == "crush":   # to the nearest square no crusher is coming for
		var here := _cell_of(p)
		var best := here
		var bd := 999
		for x in CRUSH_N:
			for z in CRUSH_N:
				var c := Vector2i(x, z)
				var d: int = absi(c.x - here.x) + absi(c.y - here.y)
				if _crush_safe(c) and d < bd:
					bd = d
					best = c
		var tp := _cell_pos(best)
		var to := Vector2(tp.x - p.x, tp.z - p.z)
		return Vector3(to.normalized().x, to.normalized().y, 0) if to.length() > 0.15 else Vector3.ZERO
	if id == "bomb":
		var o := ORIGIN + Vector3(360, 0, 0)
		if bomb_holder is String:   # chase the nearest Grumbler
			var to := Vector2.ZERO
			var bd := 999.0
			for who in _alive_list():
				if who is String:
					continue
				var q: Vector3 = rivals[who].position
				var d := Vector2(q.x - p.x, q.z - p.z)
				if d.length() < bd:
					bd = d.length()
					to = d
			return Vector3(to.normalized().x, to.normalized().y, 0)
		var hp := _who_node(bomb_holder).position
		var away := Vector2(p.x - hp.x, p.z - hp.z).normalized()
		var spot := Vector2(p.x - o.x, p.z - o.z) + away * 3.0
		if spot.length() > BOMB_R - 1.2:   # run round the wall, not into it
			var side := Vector2(-away.y, away.x)
			if side.dot(-Vector2(p.x - o.x, p.z - o.z)) < 0:
				side = -side
			away = (side + away * 0.3 - Vector2(p.x - o.x, p.z - o.z).normalized() * 0.4).normalized()
		return Vector3(away.x, away.y, 0)
	if id == "race":
		var o := ORIGIN + Vector3(120, 0, 0)
		var jump := 0.0
		for hz in hurdles:
			var ahead: float = (p.z - o.z) - hz
			if ahead > 0.6 and ahead < 1.6:
				jump = 1.0
		return Vector3(0, -1, jump)
	return Vector3.ZERO


## The player's own simple movement on a flat floor (the arenas aren't made of blocks).
func _move_player(dt: float, speed: float, accel: float) -> void:
	var dir := Vector3(game.move_vec.x, 0, game.move_vec.y)
	var jump_now: bool = game.jump_pressed
	if autopilot or game.bot:
		var ap := _auto_input()
		dir = Vector3(ap.x, 0, ap.y)
		jump_now = ap.z > 0
	var want := dir * speed
	pvel.x = move_toward(pvel.x, want.x, accel * dt)
	pvel.z = move_toward(pvel.z, want.z, accel * dt)
	var on_floor := player.position.y <= p_floor + 0.001
	if on_floor and jump_now:
		pvel.y = 11.5
		game.sfx("jump")
		player.squash = Vector2(0.85, 1.18)
	pvel.y -= Actor.GRAVITY * dt
	player.position += pvel * dt
	if player.position.y <= p_floor:
		if pvel.y < -4:
			player.squash = Vector2(1.2, 0.82)
		player.position.y = p_floor
		pvel.y = 0
	if dir.length() > 0.15:
		player.facing = dir.normalized()
	if player.position.y > p_floor + 0.01:
		player.play("jump" if pvel.y > 0 else "fall")
	elif Vector2(pvel.x, pvel.z).length() > 0.5:
		player.play("run")
	else:
		player.play("idle")
	player.squash = Vector2.ONE.lerp(player.squash, exp(-dt * 12))
	player.animate(dt)


func _place_camera(k: float) -> void:
	game.cam.position = game.cam.position.lerp(cam_pos, k)
	game.cam.look_at(cam_look, Vector3.UP)


func step(dt: float) -> void:
	t += dt
	note_t = maxf(0, note_t - dt)
	if phase == "result":
		player.play("win" if won else "idle")
		player.animate(dt)
		for f in rivals:
			if is_instance_valid(f):
				f.animate(dt)
		if t > 1.2 and (game.jump_pressed or game.action_pressed):
			game.minigame_done(prize)
		_place_camera(1 - exp(-dt * 4))
		return
	match id:
		"bowling":
			_bowling_step(dt)
		"coins":
			_coins_step(dt)
		"race":
			_race_step(dt)
		"stars":
			_stars_step(dt)
		"bash":
			_bash_step(dt)
		"crush":
			_crush_step(dt)
		"bomb":
			_bomb_step(dt)
	_place_camera(1 - exp(-dt * 5))


## Ends the game: place 1 = you won.
func _finish(place: int, text: String, sub: String) -> void:
	phase = "result"
	t = 0.0
	won = place == 1
	prize = PRIZE_WIN if won else PRIZE_TRY
	result_text = text
	result_sub = sub + "   +%d coins" % prize
	game.sfx("clear" if won else "heart")
	game.play_music("fanfare", false)
	if won:
		game.speak("Wahoo! We won!", "rocco")
		for i in 6:
			game.fx.burst(player.position + Vector3(randf_range(-2, 2), 2 + randf(), randf_range(-2, 2)), Color.from_hsv(randf(), 0.6, 1), 14, 5, 6)


func cleanup() -> void:
	for f in rivals:
		if is_instance_valid(f):
			f.remove()
	rivals.clear()
	queue_free()


# ================================================================== KRAG BOWL
func _bowling_build() -> void:
	var o := ORIGIN
	var wood := _mat_tex("planks", 1.6)
	_box(Vector3(LANE_W * 2, 0.2, 22), o + Vector3(0, -0.1, -9), wood)
	var gut := Toys.mat(Color("3a3f4e"), false)
	for s in [-1, 1]:
		_box(Vector3(0.36, 0.1, 22), o + Vector3(s * (LANE_W + 0.18), -0.16, -9), gut)
		_box(Vector3(0.4, 0.5, 22), o + Vector3(s * (LANE_W + 0.56), 0.05, -9), Toys.mat(Color("8a5bc4"), false))
	_box(Vector3(6, 3, 0.4), o + Vector3(0, 1.2, HEAD_Z - 3.2), Toys.mat(Color("2b2140"), false))
	_box(Vector3(14, 0.2, 8), o + Vector3(0, -0.15, 4), _mat_tex("wool_red", 0.5))
	# the floor around the lane, and coloured lights
	_box(Vector3(30, 0.1, 40), o + Vector3(0, -0.4, -8), Toys.mat(Color("1d1830"), false))
	for i in 6:
		var light := _box(Vector3(0.5, 0.5, 0.5), o + Vector3(-2.6 if i % 2 == 0 else 2.6, 2.6, -2 - i * 3.0), Toys.mat(Color.from_hsv(i / 6.0, 0.7, 1), false, 2.0))
		light.rotation.y = i
	_label("KRAG BOWL", o + Vector3(0, 3.6, HEAD_Z - 3.0), Color("ffd23a"), 96)
	# the ball and the aiming arrow
	ball = Node3D.new()
	var bm := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 24
	sm.rings = 12
	sm.radius = BALL_R
	sm.height = BALL_R * 2
	bm.mesh = sm
	bm.material_override = Toys.mat(Color("3a5bd9"), true, 0.15)
	ball.add_child(bm)
	for k in 3:   # finger holes
		var h := MeshInstance3D.new()
		var hs := SphereMesh.new()
		hs.radial_segments = 24
		hs.rings = 12
		hs.radius = 0.035
		hs.height = 0.07
		h.mesh = hs
		h.material_override = Toys.mat(Color("101018"), false)
		h.position = Vector3(-0.06 + k * 0.06, 0.15 + (0.03 if k == 1 else 0.0), 0.14)
		ball.add_child(h)
	arena.add_child(ball)
	arrow = MeshInstance3D.new()
	var am := PrismMesh.new()
	am.size = Vector3(0.3, 1.4, 0.05)
	arrow.mesh = am
	arrow.material_override = Toys.mat(Color("ffd23a"), false, 1.2)
	arena.add_child(arrow)
	_rival("grumbler", o + Vector3(2.2, 0, 1.5))
	scores = {"you": [], "cpu": []}
	frame = 0
	turn = "you"
	_new_frame()
	player.facing = Vector3(0, 0, -1)
	p_floor = 0.0
	cam_pos = o + Vector3(0.3, 2.1, 4.2)
	cam_look = o + Vector3(0, 0.1, -10)
	phase = "play"
	note = "YOUR TURN!"
	note_t = 1.6


func _new_frame() -> void:
	for p in pins:
		p.node.queue_free()
	pins.clear()
	var o := ORIGIN
	for r in 4:
		for i in r + 1:
			var x := (i - r * 0.5) * 0.5
			_add_pin(o + Vector3(x, 0, HEAD_Z - r * 0.43))
	ball_n = 0
	frame_pins = []
	scores[turn].append([])
	_ready_ball()


func _add_pin(p: Vector3) -> void:
	var n := Node3D.new()
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.radial_segments = 20
	cm.rings = 1
	cm.top_radius = 0.07
	cm.bottom_radius = PIN_R
	cm.height = 0.46
	body.mesh = cm
	body.material_override = Toys.mat(Color("f6f6f2"))
	body.position.y = 0.23
	n.add_child(body)
	var head := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radial_segments = 24
	hs.rings = 12
	hs.radius = 0.085
	hs.height = 0.17
	head.mesh = hs
	head.material_override = Toys.mat(Color("f6f6f2"))
	head.position.y = 0.5
	n.add_child(head)
	var stripe := MeshInstance3D.new()
	var st := CylinderMesh.new()
	st.radial_segments = 20
	st.rings = 1
	st.top_radius = 0.075
	st.bottom_radius = 0.08
	st.height = 0.05
	stripe.mesh = st
	stripe.material_override = Toys.mat(Color("e8413b"), false)
	stripe.position.y = 0.4
	n.add_child(stripe)
	n.position = p
	arena.add_child(n)
	pins.append({"node": n, "pos": p, "vel": Vector3.ZERO, "down": false, "gone": false, "tip": Vector3.ZERO})


func _ready_ball() -> void:
	var o := ORIGIN
	ball.position = o + Vector3(0, BALL_R, 0.6)
	ball.visible = true
	ball_v = Vector3.ZERO
	bphase = "aim"
	bphase_t = 0.0
	aim = 0.0
	power = 0.0
	first_hit = true
	pocket = false
	arrow.visible = true
	var bowler: Node3D = player if turn == "you" else rivals[0]
	var waiter: Node3D = rivals[0] if turn == "you" else player
	bowler.position = o + Vector3(-0.75, 0, 1.0)   # beside the ball, so you can see it
	waiter.position = o + Vector3(3.4, 0, -1.5)
	bowler.facing = Vector3(0, 0, -1)
	if turn == "cpu":
		cpu_aim = clampf(randfn(0.0, 0.32), -1, 1)
		cpu_power = randf_range(0.7, 1.0)


func standing() -> int:
	var n := 0
	for p in pins:
		if not p.down and not p.gone:
			n += 1
	return n


## Rolls the ball: aim -1..1 (0 = straight down the middle), power 0..1.
func bowl(a: float, pw: float) -> void:
	aim = clampf(a, -1, 1)
	power = clampf(pw, 0, 1)
	var ang := aim * 0.10
	var speed := 7.0 + 11.0 * power
	ball_v = Vector3(sin(ang), 0, -cos(ang)) * speed
	bphase = "roll"
	bphase_t = 0.0
	arrow.visible = false
	game.sfx("slam", -4)
	var bowler: Hero = player
	if turn == "you":
		bowler.squash = Vector2(1.15, 0.85)


func _bowling_step(dt: float) -> void:
	bphase_t += dt
	var o := ORIGIN
	var you := turn == "you"
	var tap: bool = game.jump_pressed or game.action_pressed
	# the bowler and the one waiting just stand and watch (and bounce a bit)
	player.play("idle" if bphase != "roll" or not you else "win")
	player.animate(dt)
	for f in rivals:
		f.facing = Vector3(0, 0, -1)
		f.play("walk")
		f.animate(dt)
	match bphase:
		"aim":
			if you:
				aim += aim_dir * dt * 0.9
				if absf(aim) > 1:
					aim = clampf(aim, -1, 1)
					aim_dir = -aim_dir
				if tap:
					bphase = "power"
					bphase_t = 0
					game.sfx("swap", -8)
			else:
				aim = lerpf(aim, cpu_aim, 1 - exp(-dt * 3))
				if bphase_t > 1.0:
					bphase = "power"
					bphase_t = 0
			arrow.position = ball.position + Vector3(sin(aim * 0.10) * 1.2, 0.02, -1.2)
			arrow.rotation = Vector3(-PI / 2, -aim * 0.10, 0)
		"power":
			if you:
				power += power_dir * dt * 1.25
				if power > 1 or power < 0:
					power = clampf(power, 0, 1)
					power_dir = -power_dir
				if tap:
					bowl(aim, power)
			else:
				power = minf(power + dt * 1.2, cpu_power)
				if bphase_t > 1.0:
					bowl(aim, cpu_power)
		"roll":
			_roll_ball(dt)
			var done := ball.position.z < o.z + HEAD_Z - 2.5 or ball_v.length() < 0.3
			if done:
				ball.visible = false
				bphase = "settle"
				bphase_t = 0
		"settle":
			_move_pins(dt)
			if bphase_t > 1.3:
				_count_ball()
		"show":
			_move_pins(dt)
			if bphase_t > 1.2:
				_next_ball()
	if bphase == "roll":
		_move_pins(dt)
		cam_pos = ball.position + Vector3(0, 1.5, 3.2)
		cam_look = ball.position + Vector3(0, 0, -4)
	elif bphase in ["settle", "show"]:
		cam_pos = o + Vector3(0, 2.6, HEAD_Z + 5.0)
		cam_look = o + Vector3(0, 0, HEAD_Z - 0.6)
	else:
		cam_pos = o + Vector3(0.3, 2.1, 4.2)
		cam_look = o + Vector3(0, 0.1, -10)


func _roll_ball(dt: float) -> void:
	var o := ORIGIN
	ball.position += ball_v * dt
	ball.rotation.x -= ball_v.length() * dt / BALL_R
	var x := ball.position.x - o.x
	if absf(x) > LANE_W - BALL_R * 0.4 and ball.position.y > -0.1:   # into the gutter
		ball.position.x = o.x + signf(x) * (LANE_W + 0.18)
		ball.position.y = BALL_R - 0.12
		ball_v.x = 0
		if first_hit:
			first_hit = false
			note = "GUTTER BALL!"
			note_t = 1.4
			game.sfx("bonk", -4)
	if ball.position.y < BALL_R - 0.05:
		return   # in the gutter: misses every pin
	for p in pins:
		if p.down or p.gone:
			continue
		var d := Vector2(p.pos.x - ball.position.x, p.pos.z - ball.position.z)
		if d.length() < BALL_R + PIN_R:
			if first_hit:
				first_hit = false
				# the "pocket": right on the head pin, hard enough = a STRIKE, like real bowling
				var head_pin: bool = absf(p.pos.z - (o.z + HEAD_Z)) < 0.05
				if head_pin and ball_n == 0 and absf(ball.position.x - p.pos.x) < 0.22 and power > 0.8:
					pocket = true
			_knock(p, ball.position, ball_v)
			ball_v = ball_v * 0.93 + Vector3(-d.normalized().x, 0, 0) * 0.6
	if pocket:   # everything goes flying
		for p in pins:
			if not p.down and not p.gone:
				_knock(p, ball.position + Vector3(randf_range(-0.3, 0.3), 0, 0.4), ball_v * randf_range(0.6, 1.0))


func _knock(p: Dictionary, from: Vector3, v: Vector3) -> void:
	p.down = true
	var away := Vector3(p.pos.x - from.x, 0, p.pos.z - from.z)
	if away.length() < 0.01:
		away = Vector3(randf_range(-1, 1), 0, -1)
	p.vel = away.normalized() * maxf(2.5, v.length() * 0.55) + Vector3(v.x, 0, v.z) * 0.35
	p.tip = Vector3(p.vel.z, 0, -p.vel.x).normalized()
	game.sfx("break", -10)


func _move_pins(dt: float) -> void:
	for p in pins:
		if not p.down or p.gone:
			continue
		var v: Vector3 = p.vel
		p.pos += v * dt
		p.vel = v.move_toward(Vector3.ZERO, 6.0 * dt)
		var n: Node3D = p.node
		n.position = p.pos
		var tip: Vector3 = p.tip
		if tip.length() > 0.1 and n.rotation.length() < PI / 2:
			n.rotate(tip, dt * 9.0)
		# a flying pin knocks the ones it bumps into
		if v.length() > 1.2:
			for q in pins:
				if q.down or q.gone:
					continue
				if Vector2(q.pos.x - p.pos.x, q.pos.z - p.pos.z).length() < PIN_R * 2 + 0.06:
					_knock(q, p.pos, v * 0.8)


func _count_ball() -> void:
	var knocked := 0
	for p in pins:
		if p.down and not p.gone:
			knocked += 1
			p.gone = true
			p.node.visible = false
	var fr: Array = scores[turn][frame]
	fr.append(knocked)
	if ball_n == 0 and knocked == 10:
		note = "STRIKE!"
		game.sfx("clear")
		game.fx.burst(ORIGIN + Vector3(0, 1, HEAD_Z), Color("ffd23a"), 24, 6, 8)
	elif ball_n == 1 and fr[0] + knocked == 10:
		note = "SPARE!"
		game.sfx("item")
	else:
		note = "%d PIN%s" % [knocked, "" if knocked == 1 else "S"]
	note_t = 1.3
	bphase = "show"
	bphase_t = 0


func _next_ball() -> void:
	var fr: Array = scores[turn][frame]
	if ball_n == 0 and fr[0] < 10:
		ball_n = 1
		_ready_ball()
		return
	# this bowler's frame is done
	if turn == "you":
		turn = "cpu"
		note = "GRUMBLER'S TURN"
		note_t = 1.2
		_new_frame()
		return
	turn = "you"
	frame += 1
	if frame >= FRAMES:
		var a := total("you")
		var b := total("cpu")
		if a > b:
			_finish(1, "YOU WIN!", "%d to %d" % [a, b])
		elif a == b:
			_finish(1, "A TIE! YOU BOTH WIN!", "%d to %d" % [a, b])
		else:
			_finish(2, "THE GRUMBLER WINS!", "%d to %d - so close!" % [a, b])
		return
	note = "FRAME %d - YOUR TURN!" % (frame + 1)
	note_t = 1.4
	_new_frame()


## A frame's score: the pins, +10 for a STRIKE, +5 for a SPARE (simple kid rules).
static func frame_score(fr: Array) -> int:
	var s := 0
	for k in fr:
		s += int(k)
	if fr.size() >= 1 and int(fr[0]) == 10:
		s += 10
	elif fr.size() >= 2 and int(fr[0]) + int(fr[1]) == 10:
		s += 5
	return s


func total(who: String) -> int:
	var s := 0
	for fr in scores[who]:
		s += frame_score(fr)
	return s


# ================================================================== COIN SCRAMBLE
func _coins_build() -> void:
	var o := ORIGIN + Vector3(60, 0, 0)
	var fl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.rings = 1
	cm.top_radius = ARENA_R + 0.6
	cm.bottom_radius = ARENA_R + 1.2
	cm.height = 2.0
	cm.radial_segments = 32
	fl.mesh = cm
	fl.material_override = _mat_tex("grass_top", 0.5)
	fl.position = o + Vector3(0, -1.0, 0)
	arena.add_child(fl)
	for i in 16:   # a ring of colourful posts
		var a := TAU * i / 16.0
		_box(Vector3(0.5, 1.0, 0.5), o + Vector3(cos(a) * (ARENA_R + 0.3), 0.5, sin(a) * (ARENA_R + 0.3)),
			Toys.mat(Color.from_hsv(i / 16.0, 0.6, 1.0)))
	_label("COIN SCRAMBLE", o + Vector3(0, 4.5, -ARENA_R - 1), Color("ffd23a"), 96)
	counts = {"you": 0}
	stun = {}
	for i in 3:
		var a := TAU * (i + 1) / 4.0 + PI / 2
		_rival("grumbler", o + Vector3(cos(a) * 5, 0, sin(a) * 5))
		counts[i] = 0
		stun[i] = 0.0
	for i in 8:
		_spawn_coin()
	player.position = o + Vector3(0, 0, 5)
	player.facing = Vector3(0, 0, -1)
	pvel = Vector3.ZERO
	p_floor = 0.0
	time_left = SCRAMBLE_TIME
	cam_pos = o + Vector3(0, 11, 10)
	cam_look = o + Vector3(0, 0, 0.8)
	phase = "count"
	note = "READY..."
	note_t = 2.0


func _spawn_coin() -> void:
	var o := ORIGIN + Vector3(60, 0, 0)
	var a := randf() * TAU
	var r := sqrt(randf()) * (ARENA_R - 1.0)
	var p := o + Vector3(cos(a) * r, 0.4, sin(a) * r)
	var c := level.prop("coin", p - Vector3(0, 0.4, 0), 0.9)
	coins_nodes.append({"node": c, "pos": p})


func _coins_step(dt: float) -> void:
	var o := ORIGIN + Vector3(60, 0, 0)
	for i in coins_nodes.size():
		var c: Node3D = coins_nodes[i].node
		if c is Sprite3D:
			c.scale.x = cos(t * 3.5 + i)
		else:
			c.rotation.y = t * 3 + i
	if phase == "count":
		player.play("idle")
		player.animate(dt)
		for f in rivals:
			f.play("walk")
			f.animate(dt)
		if t > 2.0:
			phase = "play"
			note = "GO!"
			note_t = 0.8
			game.sfx("item")
		return
	time_left -= dt
	_move_player(dt, 6.0, 40.0)
	_keep_in_ring(player, o)
	_grab_coins("you", player.position)
	for i in rivals.size():
		var f: Foe = rivals[i]
		stun[i] = maxf(0, stun[i] - dt)
		if stun[i] > 0:
			f.play("flat" if f.frames.has("flat") or f.model else "walk")
			f.squash = Vector2(1.5, 0.3)
			f.animate(dt)
			continue
		f.squash = Vector2(1.0 + sin(t * 10 + i) * 0.05, 1.0 - sin(t * 10 + i) * 0.05)
		# head for the nearest coin (each one a little slower / dizzier)
		var best: Vector3 = f.position
		var bd := 999.0
		for c in coins_nodes:
			var d: float = Vector2(c.pos.x - f.position.x, c.pos.z - f.position.z).length() + i * 0.7 * randf()
			if d < bd:
				bd = d
				best = c.pos
		var to := Vector3(best.x - f.position.x, 0, best.z - f.position.z)
		var sp := [3.5, 3.1, 2.8][i] as float
		if to.length() > 0.1:
			f.facing = to.normalized()
			f.position += to.normalized() * minf(sp * dt, to.length())
		f.play("walk")
		f.animate(dt)
		_keep_in_ring(f, o)
		_grab_coins(i, f.position)
		# stomp! landing on a Grumbler steals a coin from it
		var d := Vector2(f.position.x - player.position.x, f.position.z - player.position.z).length()
		if d < 0.9 and pvel.y < -1 and player.position.y > 0.3 and player.position.y < 1.4:
			stun[i] = 1.6
			pvel.y = 9
			game.sfx("stomp")
			if counts[i] > 0:
				counts[i] -= 1
				counts["you"] += 1
				game.fx.text(f.position + Vector3(0, 1.4, 0), "STOLE 1!", Color("ffd23a"), 48)
	if time_left <= 0:
		_coins_end()


func _keep_in_ring(a: Node3D, o: Vector3) -> void:
	var d := Vector2(a.position.x - o.x, a.position.z - o.z)
	if d.length() > ARENA_R - 0.4:
		d = d.normalized() * (ARENA_R - 0.4)
		a.position.x = o.x + d.x
		a.position.z = o.z + d.y


func _grab_coins(who, at: Vector3) -> void:
	for i in range(coins_nodes.size() - 1, -1, -1):
		var c: Dictionary = coins_nodes[i]
		if Vector2(c.pos.x - at.x, c.pos.z - at.z).length() < 0.8 and absf(c.pos.y - at.y) < 1.4:
			counts[who] += 1
			c.node.queue_free()
			coins_nodes.remove_at(i)
			if who is String:
				game.sfx("coin", -3)
				game.fx.burst(c.pos, Color("ffd23a"), 5, 2.5, 6)
			_spawn_coin()


func _coins_end() -> void:
	var mine: int = counts["you"]
	var place := 1
	var best_rival := 0
	for i in 3:
		best_rival = maxi(best_rival, counts[i])
		if counts[i] > mine:
			place += 1
	if place == 1 and best_rival == mine:   # a tie counts as a win (it's for fun!)
		_finish(1, "A TIE! YOU BOTH WIN!", "You %d - Grumbler %d" % [mine, best_rival])
	elif place == 1:
		_finish(1, "YOU WIN!", "You got %d coins!" % mine)
	else:
		_finish(place, "%s PLACE" % ["", "1ST", "2ND", "3RD", "4TH"][place], "You %d - best Grumbler %d" % [mine, best_rival])


# ================================================================== PENGUIN RACE
func _race_build() -> void:
	var o := ORIGIN + Vector3(120, 0, 0)
	_box(Vector3(9, 1, TRACK_LEN + 16), o + Vector3(0, -0.5, -TRACK_LEN * 0.5 + 2), _mat_tex("ice", 0.6))
	for s in [-1, 1]:
		_box(Vector3(0.6, 1.0, TRACK_LEN + 16), o + Vector3(s * 4.8, 0.5, -TRACK_LEN * 0.5 + 2), _mat_tex("snow_top", 0.6))
	_box(Vector3(9, 0.04, 0.6), o + Vector3(0, 0.02, -TRACK_LEN), Toys.mat(Color("f2f2f2"), false))
	for k in 9:   # checkered finish line
		_box(Vector3(1.0, 0.05, 0.6), o + Vector3(-4 + k, 0.03, -TRACK_LEN), Toys.mat(Color("1e1e28") if k % 2 == 0 else Color.WHITE, false))
	_label("FINISH", o + Vector3(0, 3.2, -TRACK_LEN), Color("ffd23a"), 96)
	for s in [-1, 1]:
		_box(Vector3(0.3, 3.0, 0.3), o + Vector3(s * 4.6, 1.5, -TRACK_LEN), Toys.mat(Color("e8413b")))
	hurdles = []
	var z := -HURDLE_EVERY
	while z > -TRACK_LEN + 4:
		hurdles.append(z)
		_box(Vector3(8.6, 0.12, 0.18), o + Vector3(0, 0.45, z), Toys.mat(Color("ff8a1f")))
		for s in [-1, 0, 1]:
			_box(Vector3(0.12, 0.45, 0.12), o + Vector3(s * 4.0, 0.22, z), Toys.mat(Color("f2f2f2")))
		z -= HURDLE_EVERY
	for i in 3:
		_rival("penguin", o + Vector3(-1.0 + i * 1.8, 0, 0))
	r_speed = [6.4, 6.9, 7.3]
	r_speed.shuffle()
	r_vel = [0.0, 0.0, 0.0]
	r_y = [0.0, 0.0, 0.0]
	r_vy = [0.0, 0.0, 0.0]
	trip_t = {"you": 0.0, 0: 0.0, 1: 0.0, 2: 0.0}
	finish_order = []
	player.position = o + Vector3(-3.0, 0, 0)
	player.facing = Vector3(0, 0, -1)
	pvel = Vector3.ZERO
	p_floor = 0.0
	race_t = 0.0
	cam_pos = o + Vector3(0, 4.5, 7)
	cam_look = o + Vector3(0, 0, -6)
	phase = "count"
	note = "3"
	note_t = 1.0


func _race_step(dt: float) -> void:
	var o := ORIGIN + Vector3(120, 0, 0)
	if phase == "count":
		var left := 3 - int(t)
		if left != int(note) and left > 0:
			note = str(left)
			note_t = 1.0
			game.sfx("swap", -6)
		player.play("idle")
		player.animate(dt)
		for f in rivals:
			f.play("walk")
			f.animate(dt)
		if t >= 3.0:
			phase = "play"
			note = "GO!"
			note_t = 0.8
			game.sfx("item")
		cam_pos = player.position + Vector3(1.5, 4.0, 7.5)
		cam_look = player.position + Vector3(1.5, 0, -6)
		return
	race_t += dt
	# you: slippery ice, push UP to go; trip over a hurdle if you don't jump
	for k in trip_t:
		trip_t[k] = maxf(0, trip_t[k] - dt)
	var top := 7.6 if trip_t["you"] <= 0 else 2.0
	var before_z := player.position.z
	_move_player(dt, top, 9.0)
	player.position.x = clampf(player.position.x, o.x - 4.1, o.x + 4.1)
	player.position.z = minf(player.position.z, o.z + 1.0)
	if _crossed_hurdle(before_z - o.z, player.position.z - o.z) and player.position.y < 0.5 and trip_t["you"] <= 0:
		trip_t["you"] = 1.0
		pvel.z *= 0.2
		player.squash = Vector2(1.3, 0.7)
		game.sfx("bonk")
		game.fx.text(player.position + Vector3(0, 2, 0), "OOPS!", Color("ffb0a8"), 48)
	if player.position.z <= o.z - TRACK_LEN and not "you" in finish_order:
		finish_order.append("you")
		game.sfx("clear")
	# the penguins: belly-slide, jump most hurdles
	for i in rivals.size():
		var f: Foe = rivals[i]
		if i in finish_order:
			f.play("walk")
			f.animate(dt)
			continue
		var top_r: float = r_speed[i] if trip_t[i] <= 0 else 2.0
		r_vel[i] = move_toward(r_vel[i], top_r, 6.0 * dt)
		var bz: float = f.position.z - o.z
		var nz: float = bz - r_vel[i] * dt
		for hz in hurdles:   # get ready to jump just before each hurdle (85% of the time)
			if bz > hz + 1.2 and nz <= hz + 1.2 and r_y[i] <= 0.0 and randf() < 0.85:
				r_vy[i] = 9.0
		r_vy[i] -= Actor.GRAVITY * dt
		r_y[i] = maxf(0.0, r_y[i] + r_vy[i] * dt)
		if r_y[i] <= 0.0:
			r_vy[i] = 0.0
		f.position = Vector3(f.position.x, r_y[i], o.z + nz)
		if _crossed_hurdle(bz, nz) and r_y[i] < 0.5 and trip_t[i] <= 0:
			trip_t[i] = 1.0
			r_vel[i] *= 0.2
			game.fx.text(f.position + Vector3(0, 1.6, 0), "OOPS!", Color("cfe8ff"), 40)
		f.facing = Vector3(0, 0, -1)
		f.play("slide" if r_vel[i] > 4 else "walk")
		f.animate(dt)
		if f.position.z <= o.z - TRACK_LEN:
			finish_order.append(i)
	cam_pos = player.position + Vector3(1.5, 4.0, 7.5)
	cam_look = player.position + Vector3(1.5, 0, -6)
	if "you" in finish_order or race_t > 40.0:
		var place: int = finish_order.find("you") + 1
		if place == 0:
			place = 4
		if place == 1:
			_finish(1, "YOU WIN!", "First over the line in %.1f s!" % race_t)
		else:
			_finish(place, "%s PLACE" % ["", "1ST", "2ND", "3RD", "4TH"][place], "The penguins are fast!")


func _crossed_hurdle(z0: float, z1: float) -> bool:
	for hz in hurdles:
		if z0 > hz and z1 <= hz:
			return true
	return false


# ================================================================== HUD
func draw(h) -> void:
	var s: Vector2 = h.size
	h.draw_rect(Rect2(0, 0, s.x, 60), Color(0.05, 0.05, 0.12, 0.55))
	h.txt(title(), Vector2(20, 44), 36, Color("ffd23a"), HORIZONTAL_ALIGNMENT_LEFT, -1, 8)
	match id:
		"bowling":
			_draw_bowling(h)
		"coins":
			var line := "YOU %d" % counts["you"]
			for i in 3:
				line += "     GRUMBLER %d: %d" % [i + 1, counts[i]]
			h.txt(line, Vector2(0, 96), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)
			h.txt("%d" % ceili(maxf(0, time_left)), Vector2(s.x - 160, 46), 40, Color("ffd23a") if time_left > 5 else Color("ff6b5a"), HORIZONTAL_ALIGNMENT_CENTER, 100, 8)
		"stars":
			h.txt("YOU %d     HOPPER %d" % [counts["you"], counts[0]], Vector2(0, 96), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)
			h.txt("%d" % ceili(maxf(0, time_left)), Vector2(s.x - 160, 46), 40, Color("ffd23a") if time_left > 5 else Color("ff6b5a"), HORIZONTAL_ALIGNMENT_CENTER, 100, 8)
		"bash", "crush", "bomb":
			var line := ""
			for who in ["you", 0, 1, 2]:
				var nm := "YOU" if who is String else "GRUMBLER %d" % (who + 1)
				line += ("      " if line != "" else "") + nm + (" OUT" if out.get(who, false) else (" (BOMB!)" if id == "bomb" and str(bomb_holder) == str(who) else ""))
			h.txt(line, Vector2(0, 96), 26, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)
			if id == "bomb":
				h.txt("ROUND %d" % round_n, Vector2(s.x - 360, 46), 34, Color("ff6b5a"), HORIZONTAL_ALIGNMENT_CENTER, 180, 8)
			else:
				h.txt("%d" % ceili(maxf(0, time_left)), Vector2(s.x - 160, 46), 40, Color("ffd23a") if time_left > 5 else Color("ff6b5a"), HORIZONTAL_ALIGNMENT_CENTER, 100, 8)
		"race":
			var o := ORIGIN + Vector3(120, 0, 0)
			var prog := clampf(-(player.position.z - o.z) / TRACK_LEN, 0, 1)
			var bw := minf(500.0, s.x * 0.4)
			var bx := (s.x - bw) * 0.5
			h.draw_rect(Rect2(bx, 24, bw, 16), Color(0.1, 0.1, 0.2))
			for f in rivals:
				var rp := clampf(-(f.position.z - o.z) / TRACK_LEN, 0, 1)
				h.draw_circle(Vector2(bx + bw * rp, 32), 9, Color("cfe8ff"))
			h.draw_circle(Vector2(bx + bw * prog, 32), 11, Color("e8413b"))
			h.txt("%.1f s" % race_t, Vector2(s.x - 170, 46), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 110, 6)
	if note_t > 0 and phase != "result":
		var a := clampf(note_t * 3, 0, 1)
		h.txt(note, Vector2(0, s.y * 0.34), 64, Color(1, 0.86, 0.3, a), HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
	if phase == "result":
		h.draw_rect(Rect2(0, s.y * 0.26, s.x, 190), Color(0.05, 0.05, 0.15, 0.7))
		h.txt(result_text, Vector2(0, s.y * 0.26 + 82), 76, Color("ffd23a"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 14)
		h.txt(result_sub, Vector2(0, s.y * 0.26 + 136), 30, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, s.x, 8)
		if t > 1.2:
			h.txt("Tap OK to go home", Vector2(0, s.y * 0.26 + 176), 24, Color(1, 1, 1, 0.8), HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)
	elif id != "bowling" and phase == "play" and t < 4:
		h.txt({"coins": "Stick to move, JUMP to jump - stomp to steal!", "stars": "Stick to move, JUMP to jump - catch the stars!",
			"race": "Stick to move, JUMP to jump the hurdles!", "bash": "Stick to move, DASH to bump them off!",
			"crush": "Stick to move - get off the RED squares!", "bomb": "Stick to move - touch someone to pass the bomb!"}.get(id, ""), Vector2(0, 100), 24, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, s.x, 6)


func _draw_bowling(h) -> void:
	var s: Vector2 = h.size
	# the scoreboard
	var x0 := s.x * 0.5 - 250
	for row in 2:
		var who: String = ["you", "cpu"][row]
		var y := 72.0 + row * 40
		h.draw_rect(Rect2(x0, y, 520, 36), Color(0.95, 0.93, 0.85, 0.92) if turn != who or phase == "result" else Color(1, 0.93, 0.55, 0.95))
		h.txt("YOU" if row == 0 else "GRUMBLER", Vector2(x0 + 8, y + 27), 22, Color(0.15, 0.1, 0.2), HORIZONTAL_ALIGNMENT_LEFT, -1, 0)
		for k in FRAMES:
			var cx := x0 + 150 + k * 100
			h.draw_rect(Rect2(cx, y + 3, 92, 30), Color(1, 1, 1))
			if k < scores[who].size():
				var fr: Array = scores[who][k]
				var marks := ""
				if fr.size() >= 1:
					marks = "X" if int(fr[0]) == 10 else str(fr[0])
				if fr.size() >= 2:
					marks += "  " + ("/" if int(fr[0]) + int(fr[1]) == 10 else str(fr[1]))
				h.txt(marks, Vector2(cx, y + 27), 22, Color(0.15, 0.1, 0.2), HORIZONTAL_ALIGNMENT_CENTER, 92, 0)
		h.txt(str(total(who)), Vector2(x0 + 452, y + 27), 24, Color(0.6, 0.1, 0.1), HORIZONTAL_ALIGNMENT_CENTER, 64, 0)
	if phase == "result":
		return
	# power bar
	if bphase in ["aim", "power"]:
		var bx := s.x - 120.0
		var bh := 260.0
		var by := s.y * 0.5 - bh * 0.5 - 60
		h.draw_rect(Rect2(bx, by, 44, bh), Color(0.1, 0.1, 0.2, 0.8))
		var p := power if bphase == "power" else 0.0
		h.draw_rect(Rect2(bx + 4, by + bh - 4 - (bh - 8) * p, 36, (bh - 8) * p), Color.from_hsv(0.33 * p, 0.85, 1.0))
		h.draw_rect(Rect2(bx, by, 44, bh), Color.WHITE, false, 3.0)
		h.txt("POWER", Vector2(bx - 20, by - 10), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 84, 6)
		if turn == "you":
			var tip := "Tap AIM! when the arrow points at the middle pin" if bphase == "aim" else "Tap ROLL! when the bar is full!"
			h.txt(tip, Vector2(0, s.y - 24), 28, Color("fff2a8"), HORIZONTAL_ALIGNMENT_CENTER, s.x, 8)
		else:
			h.txt("The Grumbler is aiming...", Vector2(0, s.y - 24), 28, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER, s.x, 8)
	h.txt("FRAME %d / %d   BALL %d" % [mini(frame + 1, FRAMES), FRAMES, ball_n + 1], Vector2(20, 100), 22, Color.WHITE, HORIZONTAL_ALIGNMENT_LEFT, -1, 6)


# ================================================================== STAR CATCH
func _stars_build() -> void:
	var o := ORIGIN + Vector3(180, 0, 0)
	var fl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.rings = 1
	cm.top_radius = CATCH_R + 0.6
	cm.bottom_radius = CATCH_R + 1.2
	cm.height = 2.0
	cm.radial_segments = 32
	fl.mesh = cm
	fl.material_override = _mat_tex("cloud", 0.5, Color("e8dcff"))
	fl.position = o + Vector3(0, -1.0, 0)
	arena.add_child(fl)
	for i in 12:   # glowing posts round the edge
		var a := TAU * i / 12.0
		var post := _box(Vector3(0.4, 1.4, 0.4), o + Vector3(cos(a) * (CATCH_R + 0.3), 0.7, sin(a) * (CATCH_R + 0.3)),
			Toys.mat(Color.from_hsv(0.7 + i / 36.0, 0.5, 1.0), true, 0.4))
		post.rotation.y = a
	_label("STAR CATCH", o + Vector3(0, 5.0, -CATCH_R - 1), Color("ffd23a"), 96)
	counts = {"you": 0, 0: 0}
	bonk_t = {"you": 0.0, 0: 0.0}
	drops = []
	drop_t = 0.0
	_rival("hopper", o + Vector3(-3, 0, 0))
	player.position = o + Vector3(2, 0, 3)
	player.facing = Vector3(0, 0, -1)
	pvel = Vector3.ZERO
	p_floor = 0.0
	time_left = CATCH_TIME
	cam_pos = o + Vector3(0, 12, 11)
	cam_look = o + Vector3(0, 1.0, 0.8)
	phase = "count"
	note = "READY..."
	note_t = 2.0


func _drop(kind: String) -> void:
	var o := ORIGIN + Vector3(180, 0, 0)
	var a := randf() * TAU
	var r := sqrt(randf()) * (CATCH_R - 1.0)
	var p := o + Vector3(cos(a) * r, 12.0, sin(a) * r)
	var n := level.prop("star" if kind == "star" else "spikeball", p, 1.0 if kind == "star" else 0.9)
	drops.append({"node": n, "pos": p, "kind": kind, "vy": -randf_range(3.5, 5.0)})


func _stars_step(dt: float) -> void:
	var o := ORIGIN + Vector3(180, 0, 0)
	var hop: Foe = rivals[0]
	if phase == "count":
		player.play("idle")
		player.animate(dt)
		hop.animate(dt)
		if t > 2.0:
			phase = "play"
			note = "GO!"
			note_t = 0.8
			game.sfx("item")
		return
	time_left -= dt
	# new things fall from the sky: mostly stars, sometimes a spiky ball (more near the end)
	drop_t -= dt
	if drop_t <= 0:
		drop_t = DROP_EVERY
		_drop("spike" if randf() < (0.22 if time_left > 12 else 0.32) else "star")
	# you (dizzy for a moment after a spiky ball)
	bonk_t["you"] = maxf(0, bonk_t["you"] - dt)
	if bonk_t["you"] > 0:
		pvel = Vector3(0, minf(pvel.y, 0), 0)
		player.play("hurt")
		player.animate(dt)
	else:
		_move_player(dt, 6.5, 45.0)
	_keep_in_ring(player, o)
	# the Hopper hops to the lowest star near it
	bonk_t[0] = maxf(0, bonk_t[0] - dt)
	if bonk_t[0] <= 0:
		var best := hop.position
		var bd := 999.0
		for d in drops:
			var flat: float = Vector2(d.pos.x - hop.position.x, d.pos.z - hop.position.z).length()
			if d.kind == "star" and d.pos.y + flat * 0.8 < bd:
				bd = d.pos.y + flat * 0.8
				best = d.pos
		var to := Vector3(best.x - hop.position.x, 0, best.z - hop.position.z)
		if to.length() > 0.2:
			hop.facing = to.normalized()
			hop.position += to.normalized() * minf(3.2 * dt, to.length())   # slower than you: you can win!
		hop_t += dt
		hop.position.y = absf(sin(hop_t * 6.0)) * 0.6
		hop.play("walk")
	else:
		hop.squash = Vector2(1.4, 0.5)
	hop.animate(dt)
	_keep_in_ring(hop, o)
	# falling things
	for i in range(drops.size() - 1, -1, -1):
		var d: Dictionary = drops[i]
		d.pos.y += d.vy * dt
		var n: Node3D = d.node
		n.position = d.pos if not (n is Sprite3D) else d.pos + Vector3(0, 0.5, 0)
		n.rotation.y = t * 3.0 + i
		var caught = null
		for who in ["you", 0]:
			var a: Node3D = player if who is String else hop
			if Vector2(d.pos.x - a.position.x, d.pos.z - a.position.z).length() < (1.15 if who is String else 0.8) and d.pos.y < a.position.y + 1.8 and d.pos.y > a.position.y - 0.2:
				caught = who
				break
		if caught != null:
			if d.kind == "star":
				counts[caught] += 1
				if caught is String:
					game.sfx("coin", -3)
					game.fx.burst(d.pos, Color("ffd23a"), 8, 3, 6)
			elif bonk_t[caught] <= 0:
				bonk_t[caught] = 1.0
				if counts[caught] > 0:
					counts[caught] -= 1
				if caught is String:
					game.sfx("hurt", -4)
					game.fx.text(player.position + Vector3(0, 2.0, 0), "OUCH! -1", Color("ff6b5a"), 48)
			n.queue_free()
			drops.remove_at(i)
		elif d.pos.y < -0.3:
			n.queue_free()
			drops.remove_at(i)
	if time_left <= 0:
		for d in drops:
			d.node.queue_free()
		drops.clear()
		var mine: int = counts["you"]
		var his: int = counts[0]
		if mine >= his:
			_finish(1, "YOU WIN!" if mine > his else "A TIE! YOU BOTH WIN!", "You %d stars - Hopper %d" % [mine, his])
		else:
			_finish(2, "THE HOPPER WINS!", "You %d stars - Hopper %d. Try again!" % [mine, his])


# ================================================================== PARTY GAMES (shared bits)
## Everyone in a party game: "you" or a rival index. Out players drop away.
const BASH_R := 7.0
const BASH_TIME := 40.0
const CRUSH_N := 5
const CRUSH_CELL := 2.4
const CRUSH_TIME := 35.0
const BOMB_R := 7.5
var out := {}                # who -> true when knocked out
var out_order: Array = []    # who got out first ... last
var vel := {}                # who -> Vector3 (rivals' own movement; yours is pvel)
var dash_t := {}             # who -> dash time left
var dash_cool := {}          # who -> seconds until the next dash
var think_t := {}            # who -> the rival's next decision time
var goal := {}               # who -> where the rival wants to go
var crushers: Array = []     # {cells: [Vector2i], t, node, warn: [MeshInstance3D]}
var crush_t := 0.0
var crush_wave := 0
var bomb_holder = "you"
var bomb_node: Node3D
var fuse := 0.0
var pass_cool := 0.0
var round_n := 0


func _who_node(who) -> Node3D:
	return player if who is String else rivals[who]


func _alive_list() -> Array:
	var l := []
	for who in ["you", 0, 1, 2]:
		if not out.get(who, false):
			l.append(who)
	return l


func _party_reset(o: Vector3, r: float) -> void:
	out = {}
	out_order = []
	vel = {}
	dash_t = {}
	dash_cool = {}
	think_t = {}
	goal = {}
	for i in 3:
		var a := TAU * (i + 1) / 4.0 + PI * 0.5
		_rival("grumbler", o + Vector3(cos(a) * r * 0.55, 0, sin(a) * r * 0.55))
	for who in [0, 1, 2]:
		vel[who] = Vector3.ZERO
		dash_t[who] = 0.0
		dash_cool[who] = randf_range(0.5, 1.5)
		think_t[who] = 0.0
		goal[who] = rivals[who].position
	dash_t["you"] = 0.0
	dash_cool["you"] = 0.0
	player.position = o + Vector3(0, 0, r * 0.55)
	player.facing = Vector3(0, 0, -1)
	pvel = Vector3.ZERO
	p_floor = 0.0
	phase = "count"
	note = "READY..."
	note_t = 2.0


func _party_count(dt: float) -> bool:
	if phase != "count":
		return false
	player.play("idle")
	player.animate(dt)
	for f in rivals:
		f.animate(dt)
	if t > 2.0:
		phase = "play"
		note = "GO!"
		note_t = 0.8
		game.sfx("item")
	return true


func _knock_out(who, why: String) -> void:
	if out.get(who, false):
		return
	out[who] = true
	out_order.append(who)
	var n := _who_node(who)
	game.fx.burst(n.position + Vector3(0, 1, 0), Color("ffd23a") if who is String else Color("c8a070"), 16, 5, 8)
	if who is String:
		game.sfx("hurt")
		note = why
		note_t = 1.4
	else:
		game.sfx("stomp", -4)
		game.fx.text(n.position + Vector3(0, 2.2, 0), "OUT!", Color("ff6b5a"), 56)


## The rivals' simple movement towards goal[who] (on a flat floor).
func _rival_move(who: int, dt: float, speed: float) -> void:
	var f: Foe = rivals[who]
	var to := Vector3(goal[who].x - f.position.x, 0, goal[who].z - f.position.z)
	var want := to.normalized() * speed if to.length() > 0.25 else Vector3.ZERO
	if dash_t[who] > 0:
		want = f.facing * 13.0
	var v: Vector3 = vel[who]
	v.x = move_toward(v.x, want.x, 30.0 * dt)
	v.z = move_toward(v.z, want.z, 30.0 * dt)
	vel[who] = v
	f.position += Vector3(v.x, 0, v.z) * dt
	if Vector2(v.x, v.z).length() > 0.4:
		f.facing = Vector3(v.x, 0, v.z).normalized()
		f.play("walk")
	else:
		f.play("idle")
	f.animate(dt)


## The game's end once only one is left (or the time ran out with several).
func _party_result(game_name: String) -> void:
	var left := _alive_list()
	var you_in: bool = not out.get("you", false)
	if you_in:
		if left.size() == 1:
			_finish(1, "YOU WIN!", "Last one standing in %s!" % game_name)
		else:
			_finish(1, "YOU MADE IT!", "You lasted to the end of %s!" % game_name)
	else:
		var place := 4 - out_order.find("you")
		_finish(place, "OUT! %s PLACE" % ["", "1ST", "2ND", "3RD", "4TH"][clampi(place, 1, 4)], "So close! Try again!" if place == 2 else "The Grumblers win this time. Try again!")


# ================================================================== BUMPER BASH
## A round floating platform: bump the 3 Grumblers off! JUMP = a dash.
func _bash_build() -> void:
	var o := ORIGIN + Vector3(240, 0, 0)
	var fl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.rings = 1
	cm.top_radius = BASH_R
	cm.bottom_radius = BASH_R - 1.5
	cm.height = 1.6
	cm.radial_segments = 40
	fl.mesh = cm
	fl.material_override = _mat_tex("wool_red", 0.6, Color("ffb070"))
	fl.position = o + Vector3(0, -0.8, 0)
	arena.add_child(fl)
	for i in 16:   # bumpers round the edge (just for looks: the edge is open)
		var a := TAU * i / 16.0
		var b := _box(Vector3(0.5, 0.25, 0.5), o + Vector3(cos(a) * (BASH_R - 0.25), 0.12, sin(a) * (BASH_R - 0.25)),
			Toys.mat(Color("ff4fa8") if i % 2 == 0 else Color("ffd23a"), true, 0.3))
		b.rotation.y = -a
	for i in 6:   # little clouds far below
		var a := TAU * i / 6.0 + 0.3
		_box(Vector3(3.0, 0.8, 2.0), o + Vector3(cos(a) * (BASH_R + 4), -5.0, sin(a) * (BASH_R + 4)), Toys.mat(Color(1, 1, 1), true))
	_label("BUMPER BASH", o + Vector3(0, 5.5, -BASH_R - 1), Color("ffd23a"), 96)
	_party_reset(o, BASH_R)
	time_left = BASH_TIME
	cam_pos = o + Vector3(0, 13, 12)
	cam_look = o + Vector3(0, 0.5, 0.5)


func _bash_step(dt: float) -> void:
	var o := ORIGIN + Vector3(240, 0, 0)
	if _party_count(dt):
		return
	time_left -= dt
	# you: walk, JUMP = dash
	if not out.get("you", false):
		dash_cool["you"] = maxf(0, dash_cool["you"] - dt)
		dash_t["you"] = maxf(0, dash_t["you"] - dt)
		var dir := Vector3(game.move_vec.x, 0, game.move_vec.y)
		var dash_now: bool = game.jump_pressed or game.action_pressed
		if autopilot or game.bot:
			var ap := _auto_input()
			dir = Vector3(ap.x, 0, ap.y)
			dash_now = ap.z > 0
		if dash_now and dash_cool["you"] <= 0:
			dash_t["you"] = 0.25
			dash_cool["you"] = 0.9
			game.sfx("jump", -4)
			player.squash = Vector2(1.25, 0.8)
		var want := dir * 6.0
		if dash_t["you"] > 0:
			want = player.facing * 14.0
		pvel.x = move_toward(pvel.x, want.x, 32.0 * dt)
		pvel.z = move_toward(pvel.z, want.z, 32.0 * dt)
		if dir.length() > 0.15 and dash_t["you"] <= 0:
			player.facing = dir.normalized()
		player.position += Vector3(pvel.x, 0, pvel.z) * dt
		player.play("run" if Vector2(pvel.x, pvel.z).length() > 0.5 else "idle")
		player.squash = Vector2.ONE.lerp(player.squash, exp(-dt * 10))
		player.animate(dt)
	# rivals: go for the nearest one (often you), dash when close, keep away from the edge
	for who in [0, 1, 2]:
		if out.get(who, false):
			continue
		var f: Foe = rivals[who]
		dash_cool[who] = maxf(0, dash_cool[who] - dt)
		dash_t[who] = maxf(0, dash_t[who] - dt)
		think_t[who] -= dt
		if think_t[who] <= 0:
			think_t[who] = randf_range(0.3, 0.7)
			var tgt = null
			var bd := 999.0
			for other in _alive_list():
				if str(other) == str(who):
					continue
				var d: float = _who_node(other).position.distance_to(f.position) * (0.8 if other is String else 1.0)
				if d < bd:
					bd = d
					tgt = other
			if tgt != null:
				goal[who] = _who_node(tgt).position
				if bd < 2.6 and dash_cool[who] <= 0 and randf() < 0.6:
					f.facing = Vector3(goal[who].x - f.position.x, 0, goal[who].z - f.position.z).normalized()
					dash_t[who] = 0.22
					dash_cool[who] = randf_range(1.2, 2.0)
		var from_c := Vector2(f.position.x - o.x, f.position.z - o.z)
		if from_c.length() > BASH_R - 1.6 and dash_t[who] <= 0:   # too near the edge: back to the middle
			goal[who] = o
		_rival_move(who, dt, 4.2)
	# bumps: anyone touching pushes apart; a dasher pushes hard
	var live := _alive_list()
	for i in live.size():
		for j in range(i + 1, live.size()):
			var a = live[i]
			var b = live[j]
			var na := _who_node(a)
			var nb := _who_node(b)
			var d := Vector2(nb.position.x - na.position.x, nb.position.z - na.position.z)
			if d.length() < 1.1 and d.length() > 0.001:
				var n := d.normalized()
				var push := 5.0 + (9.0 if dash_t[a] > 0 else 0.0)
				var push_b := 5.0 + (9.0 if dash_t[b] > 0 else 0.0)
				_shove(b, Vector3(n.x, 0, n.y) * push)
				_shove(a, Vector3(-n.x, 0, -n.y) * push_b)
				var sep := (1.1 - d.length()) * 0.5
				nb.position += Vector3(n.x, 0, n.y) * sep
				na.position -= Vector3(n.x, 0, n.y) * sep
				if dash_t[a] > 0 or dash_t[b] > 0:
					game.sfx("bonk", -6)
					game.fx.burst((na.position + nb.position) * 0.5 + Vector3(0, 1, 0), Color.WHITE, 6, 4, 6)
				dash_t[a] = 0.0
				dash_t[b] = 0.0
	# off the edge = falling = out
	for who in ["you", 0, 1, 2]:
		var n := _who_node(who)
		if Vector2(n.position.x - o.x, n.position.z - o.z).length() > BASH_R:
			if not out.get(who, false):
				_knock_out(who, "YOU FELL OFF!")
				if who is String:
					pvel.y = 0
				else:
					vel[who] = Vector3(vel[who].x, 0, vel[who].z)
			if n.position.y > -5:
				var v: Vector3 = pvel if who is String else vel[who]
				v.y -= Actor.GRAVITY * dt
				n.position += Vector3(v.x * 0.5, v.y, v.z * 0.5) * dt
				if who is String:
					pvel = v
					player.play("fall")
					player.animate(dt)
				else:
					vel[who] = v
			else:
				n.visible = false
	if out.get("you", false) or _alive_list().size() <= 1 or time_left <= 0:
		if out.get("you", false) and player.position.y > -4.5:
			return   # watch yourself fall first
		_party_result("BUMPER BASH")


func _shove(who, v: Vector3) -> void:
	if who is String:
		pvel += v
	else:
		vel[who] += v


# ================================================================== CRUSH DODGE
## A 5x5 floor; squares flash red, then a big crusher slams down. Don't get squashed!
func _crush_o() -> Vector3:
	return ORIGIN + Vector3(300, 0, 0)


func _cell_pos(c: Vector2i) -> Vector3:
	var h := (CRUSH_N - 1) * 0.5
	return _crush_o() + Vector3((c.x - h) * CRUSH_CELL, 0, (c.y - h) * CRUSH_CELL)


func _cell_of(p: Vector3) -> Vector2i:
	var h := (CRUSH_N - 1) * 0.5
	var o := _crush_o()
	return Vector2i(clampi(roundi((p.x - o.x) / CRUSH_CELL + h), 0, CRUSH_N - 1), clampi(roundi((p.z - o.z) / CRUSH_CELL + h), 0, CRUSH_N - 1))


func _crush_build() -> void:
	var o := _crush_o()
	for x in CRUSH_N:
		for z in CRUSH_N:
			var c := Vector2i(x, z)
			_box(Vector3(CRUSH_CELL - 0.12, 0.4, CRUSH_CELL - 0.12), _cell_pos(c) + Vector3(0, -0.2, 0),
				Toys.mat(Color("8fd16a") if (x + z) % 2 == 0 else Color("6fbf4a"), true))
	var w := CRUSH_N * CRUSH_CELL
	_box(Vector3(w + 1, 1.5, w + 1), o + Vector3(0, -1.2, 0), _mat_tex("stone", 0.8))
	_label("CRUSH DODGE", o + Vector3(0, 7.5, -w * 0.5 - 1), Color("ffd23a"), 96)
	_party_reset(o, w * 0.5)
	crushers = []
	crush_t = 1.0
	crush_wave = 0
	time_left = CRUSH_TIME
	cam_pos = o + Vector3(0, 17, 10)
	cam_look = o + Vector3(0, 0, 0.6)


func _crush_safe(c: Vector2i) -> bool:
	for cr in crushers:
		if c in cr.cells:
			return false
	return true


## A new wave: more squares as the game goes on (always leaving safe ones).
func _crush_wave() -> void:
	crush_wave += 1
	var n := mini(4 + crush_wave * 2, CRUSH_N * CRUSH_N - 5)
	var cells := []
	var all := []
	for x in CRUSH_N:
		for z in CRUSH_N:
			all.append(Vector2i(x, z))
	all.shuffle()
	# sometimes a whole row or column, so you have to run
	if crush_wave % 3 == 0:
		var k := randi() % CRUSH_N
		for i in CRUSH_N:
			cells.append(Vector2i(k, i) if randf() < 0.5 else Vector2i(i, k))
	for c in all:
		if cells.size() >= n:
			break
		if not (c in cells):
			cells.append(c)
	var warns := []
	for c in cells:
		var m := _box(Vector3(CRUSH_CELL - 0.2, 0.05, CRUSH_CELL - 0.2), _cell_pos(c) + Vector3(0, 0.03, 0), Toys.mat(Color("ff3b30"), false, 0.8))
		warns.append(m)
	var node := Node3D.new()
	for c in cells:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(CRUSH_CELL - 0.15, 1.6, CRUSH_CELL - 0.15)
		b.mesh = bm
		b.material_override = _mat_tex("stone", 0.6, Color("9aa3b8"))
		b.position = _cell_pos(c) - _crush_o()
		node.add_child(b)
		var face := Label3D.new()   # an angry face on each crusher
		face.text = "> <"
		face.font_size = 96
		face.outline_size = 12
		face.pixel_size = 0.01
		face.modulate = Color(0.15, 0.1, 0.2)
		face.position = b.position + Vector3(0, 0, CRUSH_CELL * 0.5 - 0.05)
		node.add_child(face)
	node.position = _crush_o() + Vector3(0, 7, 0)
	node.visible = false
	arena.add_child(node)
	crushers.append({"cells": cells, "t": 0.0, "node": node, "warn": warns, "hit": false})
	game.sfx("alert", -6)


func _crush_step(dt: float) -> void:
	if _party_count(dt):
		return
	time_left -= dt
	crush_t -= dt
	if crush_t <= 0 and crushers.is_empty():
		_crush_wave()
		crush_t = maxf(1.6, 3.0 - crush_wave * 0.12)
	# crushers: warn 1.3 s, slam, wait, lift
	var warn_time := maxf(0.9, 1.4 - crush_wave * 0.04)
	for i in range(crushers.size() - 1, -1, -1):
		var cr: Dictionary = crushers[i]
		cr.t += dt
		var node: Node3D = cr.node
		for m in cr.warn:
			m.visible = cr.t < warn_time and int(cr.t * 8) % 2 == 0 or cr.t >= warn_time
		node.visible = cr.t > warn_time - 0.35   # it drops in at the last moment (so it never hides the floor)
		if cr.t < warn_time:
			node.position.y = lerpf(0.8, 7.0, (warn_time - cr.t) / 0.35)
		else:
			node.position.y = 0.8 if cr.t < warn_time + 0.9 else 0.8 + (cr.t - warn_time - 0.9) * 14.0
			node.visible = node.position.y < 5.0
			if not cr.hit:
				cr.hit = true
				game.sfx("slam", -2)
				game.fx.shake = 0.25
				for c in cr.cells:
					game.fx.burst(_cell_pos(c) + Vector3(0, 0.3, 0), Color(0.75, 0.72, 0.65), 5, 3, 8)
				for who in _alive_list():
					if _who_node(who).position.y < 1.4 and _cell_of(_who_node(who).position) in cr.cells:
						_knock_out(who, "SQUASHED!")
						var n := _who_node(who)
						n.scale = Vector3(1.3, 0.25, 1.3)
		if cr.t > warn_time + 1.6:
			for m in cr.warn:
				m.queue_free()
			node.queue_free()
			crushers.remove_at(i)
	# you
	if not out.get("you", false):
		_move_player(dt, 6.5, 45.0)
		_keep_in_square(player)
	# rivals: run to a safe square (they notice a bit late, and sometimes pick badly)
	for who in [0, 1, 2]:
		if out.get(who, false):
			rivals[who].animate(dt)
			continue
		var f: Foe = rivals[who]
		think_t[who] -= dt
		if think_t[who] <= 0:
			think_t[who] = randf_range(0.45, 0.9)
			var here := _cell_of(f.position)
			if _crush_safe(here) and randf() < 0.7:
				goal[who] = _cell_pos(here) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
			else:
				var best := here
				var bd := 999.0
				for x in CRUSH_N:
					for z in CRUSH_N:
						var c := Vector2i(x, z)
						var d := float(absi(c.x - here.x) + absi(c.y - here.y)) + randf() * 2.5
						if (_crush_safe(c) or randf() < 0.12) and d < bd:
							bd = d
							best = c
				goal[who] = _cell_pos(best)
		_rival_move(who, dt, 4.6)
		_keep_in_square(f)
	if out.get("you", false) or _alive_list().size() <= 1 or time_left <= 0:
		for cr in crushers:
			for m in cr.warn:
				m.queue_free()
			cr.node.queue_free()
		crushers.clear()
		_party_result("CRUSH DODGE")


func _keep_in_square(a: Node3D) -> void:
	var o := _crush_o()
	var h := CRUSH_N * CRUSH_CELL * 0.5 - 0.35
	a.position.x = clampf(a.position.x, o.x - h, o.x + h)
	a.position.z = clampf(a.position.z, o.z - h, o.z + h)


# ================================================================== HOT BOMB
## Pass the lit bomb by touching someone! Whoever holds it when it goes BOOM is out.
func _bomb_build() -> void:
	var o := ORIGIN + Vector3(360, 0, 0)
	var fl := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.rings = 1
	cm.top_radius = BOMB_R + 0.4
	cm.bottom_radius = BOMB_R + 0.9
	cm.height = 1.0
	cm.radial_segments = 36
	fl.mesh = cm
	fl.material_override = _mat_tex("sand", 0.6, Color("ffe9b8"))
	fl.position = o + Vector3(0, -0.5, 0)
	arena.add_child(fl)
	for i in 10:
		var a := TAU * i / 10.0
		_box(Vector3(0.5, 1.2, 0.5), o + Vector3(cos(a) * (BOMB_R + 0.4), 0.6, sin(a) * (BOMB_R + 0.4)), Toys.mat(Color("e8413b") if i % 2 == 0 else Color.WHITE, true))
	_label("HOT BOMB", o + Vector3(0, 5.5, -BOMB_R - 1), Color("ff6b5a"), 96)
	bomb_node = Node3D.new()
	var ball := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radial_segments = 24
	sm.rings = 12
	sm.radius = 0.38
	sm.height = 0.76
	ball.mesh = sm
	ball.material_override = Toys.mat(Color(0.12, 0.12, 0.16), true)
	bomb_node.add_child(ball)
	var cap := _box(Vector3(0.18, 0.18, 0.18), Vector3.ZERO, Toys.mat(Color("8a8a96"), true))
	cap.reparent(bomb_node, false)
	cap.position = Vector3(0, 0.4, 0)
	var spark := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radial_segments = 24
	sp.rings = 12
	sp.radius = 0.1
	sp.height = 0.2
	spark.mesh = sp
	spark.material_override = Toys.mat(Color("ffd23a"), false, 3.0)
	spark.position = Vector3(0, 0.56, 0)
	spark.name = "spark"
	bomb_node.add_child(spark)
	arena.add_child(bomb_node)
	_party_reset(o, BOMB_R)
	round_n = 0
	_bomb_round()
	cam_pos = o + Vector3(0, 13, 12)
	cam_look = o + Vector3(0, 0.5, 0.5)


func _bomb_round() -> void:
	round_n += 1
	var live := _alive_list()
	bomb_holder = live[randi() % live.size()] if round_n > 1 else 0
	fuse = randf_range(9.0, 13.0)
	pass_cool = 1.0


func _bomb_step(dt: float) -> void:
	var o := ORIGIN + Vector3(360, 0, 0)
	var holder := _who_node(bomb_holder)
	bomb_node.position = holder.position + Vector3(0, 2.3 + sin(t * 10) * 0.08, 0)
	var spark: Node3D = bomb_node.get_node("spark")
	spark.scale = Vector3.ONE * (0.7 + randf() * 0.8)
	if _party_count(dt):
		return
	fuse -= dt
	pass_cool = maxf(0, pass_cool - dt)
	bomb_node.scale = Vector3.ONE * (1.0 + (0.25 * absf(sin(t * 14)) if fuse < 3 else 0.0))
	# you
	if not out.get("you", false):
		_move_player(dt, 6.8 if bomb_holder is String else 6.2, 45.0)
		_keep_in_ring_r(player, o, BOMB_R)
	# rivals: the holder chases the nearest one, the others run away from the bomb
	for who in [0, 1, 2]:
		if out.get(who, false):
			continue
		var f: Foe = rivals[who]
		think_t[who] -= dt
		if think_t[who] <= 0:
			think_t[who] = randf_range(0.2, 0.5)
			if str(bomb_holder) == str(who):
				var bd := 999.0
				for other in _alive_list():
					if str(other) == str(who):
						continue
					var d := _who_node(other).position.distance_to(f.position)
					if d < bd:
						bd = d
						goal[who] = _who_node(other).position
			else:
				var away := f.position - holder.position
				away.y = 0
				var spot := f.position + away.normalized() * 4.0
				var from_c := Vector3(spot.x - o.x, 0, spot.z - o.z)
				if from_c.length() > BOMB_R - 1.0:   # don't get stuck on the wall: run round it
					var side := Vector3(-away.z, 0, away.x).normalized()
					spot = f.position + side * 4.0 - from_c.normalized() * 1.5
				goal[who] = spot
		_rival_move(who, dt, 5.6 if str(bomb_holder) == str(who) else 4.6)
		_keep_in_ring_r(f, o, BOMB_R)
	# passing the bomb by touching
	if pass_cool <= 0:
		for who in _alive_list():
			if str(who) == str(bomb_holder):
				continue
			var n := _who_node(who)
			if Vector2(n.position.x - holder.position.x, n.position.z - holder.position.z).length() < 1.0:
				bomb_holder = who
				pass_cool = 0.8
				game.sfx("swap", -4)
				game.fx.text(n.position + Vector3(0, 2.8, 0), "YOU HAVE IT!" if who is String else "PASSED!", Color("ff6b5a"), 48)
				break
	if fuse <= 0:
		game.sfx("boss_down")
		game.fx.burst(bomb_node.position, Color("ff8a1a"), 40, 9, 6, 1.6)
		game.fx.burst(bomb_node.position, Color(0.25, 0.25, 0.28), 20, 5, 4, 1.4)
		_knock_out(bomb_holder, "BOOM! YOU'RE OUT!")
		_who_node(bomb_holder).visible = false
		if out.get("you", false) or _alive_list().size() <= 1:
			bomb_node.visible = false
			_party_result("HOT BOMB")
			return
		note = "ROUND %d!" % (round_n + 1)
		note_t = 1.2
		_bomb_round()


func _keep_in_ring_r(a: Node3D, o: Vector3, r: float) -> void:
	var d := Vector2(a.position.x - o.x, a.position.z - o.z)
	if d.length() > r - 0.4:
		d = d.normalized() * (r - 0.4)
		a.position.x = o.x + d.x
		a.position.z = o.z + d.y
