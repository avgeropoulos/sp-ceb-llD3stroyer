class_name SkyTrain
extends Node3D
## The SKY TRAIN at home: a toy train parked at a little station near your house. Walk into
## it and it carries you up and round a big loop of track in the sky over your home, then
## back down to the station (LAP s). Press JUMP to hop off any time. A whole lap pays
## LAP_COINS. It only moves while somebody rides it (or while it rolls home empty).

const R := 34.0                # the loop's radius
const HIGH := 15.0             # how high over the station the top of the loop is
const LAP := 34.0              # seconds for a lap with a rider
const RAMP := 0.09             # this much of the lap is the climb (and the same again coming down)
const N := 240                 # points along the track
const LAP_COINS := 10
const SEAT := Vector3(0, 2.05, -0.8)

var game
var level: Level
var spot := Vector3.ZERO       # the station (where the train waits)
var center := Vector3.ZERO
var out := Vector3.ZERO        # from the middle of the loop to the station
var ys: PackedFloat32Array = []
var train: Node3D
var tip: Label3D
var u := 0.0                   # 0..1 round the loop
var riding := false
var rolling := false           # going home empty
var cool := 0.0
var ride_t := 0.0
var laps := 0                  # (for the test)
var hops := 0


## Where the station stands: an open flat spot near the plot, away from the HOME CANNON.
static func home_spot(lv: Level, cannon_at: Vector3) -> Vector3:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var zip := Race.start_spot(lv)
	for off: Vector2i in [Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-23, 12), Vector2i(4, 23), Vector2i(-6, -19), Vector2i(16, 22), Vector2i(-16, 22), Vector2i(30, 0), Vector2i(-28, 0)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5 or p.distance_to(Bunny.spot(lv)) < 6.0 or p.distance_to(zip) < 7.0 or p.distance_to(cannon_at) < 8.0:
			continue
		var open := true
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				if not Bunny._free(lv, p + Vector3(dx, 0, dz)):
					open = false
		if open:
			return p
	return s + Vector3(-8, 0, -12)


func setup(g, lv: Level, at: Vector3) -> void:
	game = g
	level = lv
	spot = at
	var mid := Vector3(lv.sx * 0.5, at.y, lv.sz * 0.5)
	out = at - mid
	out.y = 0
	out = out.normalized() if out.length() > 0.5 else Vector3(0, 0, 1)
	center = at - out * R
	# the track's height: up the ramp, level round the top, down the ramp; never through a hill
	ys.resize(N)
	for i in N:
		var k := float(i) / N
		var ramp := smoothstep(0.0, RAMP, k) * (1.0 - smoothstep(1.0 - RAMP, 1.0, k))
		var p := _flat(k)
		ys[i] = maxf(at.y + HIGH * ramp, lv.ground_below(p.x, p.z, lv.sy - 1.0) + (2.5 if i > 2 and i < N - 2 else 0.0))
	for pass_i in 6:   # smooth the bumps (never lower than it was, and the station stays on the ground)
		var prev := ys.duplicate()
		for i in range(3, N - 3):
			ys[i] = maxf(prev[i], (prev[i - 1] + prev[i] + prev[i + 1]) / 3.0)
	ys[0] = at.y
	# the track: sleepers, baked into one mesh
	var P := Toys
	var track := Node3D.new()
	add_child(track)
	for i in N:
		var k := float(i) / N
		var a := at_u(k)
		var b := at_u(k + 1.0 / N)
		var piece := Node3D.new()
		track.add_child(piece)
		piece.position = a
		if a.distance_to(b) > 0.01:
			piece.look_at_from_position(a, b, Vector3.UP)
		var len := a.distance_to(b)
		P.part(piece, P.box(Vector3(1.5, 0.08, 0.3)), Vector3(0, -0.06, -len * 0.5), Color("7a5230"), Vector3.ONE, Vector3.ZERO, false)
		for s in [-1.0, 1.0]:
			P.part(piece, P.box(Vector3(0.1, 0.1, len + 0.05)), Vector3(s * 0.55, 0.02, -len * 0.5), Color("c4cede"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(track)
	# the train
	train = Node3D.new()
	add_child(train)
	Trains.build_train(train)
	# the station: a plank platform beside the track and a sign
	var st := Node3D.new()
	add_child(st)
	st.position = at
	var side := Vector3(out.z, 0, -out.x)
	P.part(st, P.box(Vector3(3.0, 0.16, 3.0)), out * 2.6 + Vector3(0, 0.08, 0), Color("b88a55"))
	for s in [-1.0, 1.0]:
		P.part(st, P.box(Vector3(0.16, 2.6, 0.16)), out * 3.6 + side * s * 1.3 + Vector3(0, 1.3, 0), Color("7a5230"))
	P.part(st, P.box(Vector3(3.2, 0.2, 1.4)), out * 3.4 + Vector3(0, 2.7, 0), Color("e8413b"))
	P.bake(st)
	tip = Label3D.new()
	tip.text = "SKY TRAIN\nwalk in!"
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("ffd23a")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	tip.position = at + Vector3(0, 3.6, 0)
	add_child(tip)
	_place()


## Where the track is (on the ground plane), k = 0..1 round the loop.
func _flat(k: float) -> Vector3:
	var d := out.rotated(Vector3.UP, TAU * k)
	return center + d * R


## A point on the track.
func at_u(k: float) -> Vector3:
	k = fposmod(k, 1.0)
	var f := k * N
	var i := int(f) % N
	var j := (i + 1) % N
	var p := _flat(k)
	p.y = lerpf(ys[i], ys[j], f - floorf(f))
	return p


func _place() -> void:
	var a := at_u(u)
	var b := at_u(u + 0.004)
	train.position = a
	if a.distance_to(b) > 0.001:
		train.look_at_from_position(a, a - (b - a), Vector3.UP)   # (the train's front is its +z)


func seat() -> Vector3:
	return train.to_global(SEAT) if train.is_inside_tree() else train.position + SEAT


func board() -> void:
	riding = true
	rolling = false
	ride_t = 0.0
	u = 0.0
	game.sfx("alert", -2)
	game.hud.say("SKY TRAIN!", "All aboard! Press JUMP to hop off.", 2.6)


## Hop off right here (JUMP while riding).
func hop_off() -> void:
	var l: Hero = game.leader()
	riding = false
	rolling = true
	hops += 1
	cool = 2.0
	l.vel = Vector3(0, 9.0, 0)
	l.on_floor = false
	game.sfx("jump", -2)


func step(dt: float) -> void:
	var l: Hero = game.leader()
	cool = maxf(0.0, cool - dt)
	tip.visible = not riding and not rolling
	if riding:
		ride_t += dt
		u += dt / (LAP * Workshop.sky_lap(game))
		if u >= 1.0:   # back at the station: a whole lap
			u = 0.0
			riding = false
			laps += 1
			cool = 2.0
			_place()
			l.position = spot + out * 2.4 + Vector3(0, 0.3, 0)
			l.vel = Vector3.ZERO
			var pay: int = LAP_COINS + Workshop.sky_coins(game)
			game.coins += pay
			game.sfx("item")
			game.fx.text(l.position + Vector3(0, 2.2, 0), "+%d" % pay, Color("ffd23a"), 60, 1.2)
			game.hud.say("WHAT A RIDE!", "A whole lap on the SKY TRAIN: +%d coins!" % pay, 2.4)
			return
		_place()
		l.position = seat()
		l.vel = Vector3.ZERO
		l.on_floor = true
		if fmod(ride_t, 0.2) < dt:
			game.fx.burst(train.position + Vector3(0, 2.5, 0), Color("e8eef4"), 2, 1.2, -3, 0.8)
		if ride_t > 0.6 and game.jump_pressed:
			hop_off()
		return
	if rolling:   # home again, quickly, by the shorter way
		var dir := 1.0 if u >= 0.5 else -1.0
		u += dir * dt / LAP * 5.0
		if u >= 1.0 or u <= 0.0:
			u = 0.0
			rolling = false
		_place()
		return
	if cool > 0 or game.flying or game.home == null or game.home.mode != "" or game.state != "home":
		return
	var d := Vector2(l.position.x - spot.x, l.position.z - spot.z).length()
	if d < 1.3 and absf(l.position.y - spot.y) < 2.6:
		board()
