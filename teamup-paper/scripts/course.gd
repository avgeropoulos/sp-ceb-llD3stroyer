class_name CoursePlay
extends Node3D
## The moving parts of a Mario 64-style course (the shapes are built by level.gd
## `_course_heights` / `_course_build`):
## * the CANNON: walk into it, aim with the stick (the dotted line shows where you'll land),
##   JUMP or ACTION fires you in an arc, by default onto the floating island;
## * the SLIDE (Frosty Peaks): the ice lane of the mountain path whooshes you downhill;
## * QUICKSAND / mud: slows you down.

const FLIGHT_T := 1.7         # seconds in the air when fired
const AIM_SPEED := 9.0        # how fast the stick moves the landing spot
const AIM_MAX := 14.0         # how far from the island you can aim
const SLIDE_SPEED := 13.0

var game
var level: Level
var cannon: Node3D
var barrel: Node3D
var dots: Array[MeshInstance3D] = []
var inside := false           # the hero is in the cannon, aiming
var aim := Vector3.ZERO       # where the shot lands
var fly_t := -1.0             # >= 0 while flying out of the cannon
var fly_from := Vector3.ZERO
var fly_v := Vector3.ZERO
var cool := 0.0               # can't get straight back in after landing
var sliding := false
var spot := Vector3.ZERO      # where the cannon stands
var center := Vector3.ZERO    # the middle of where you can aim (the floating island)
var ft := FLIGHT_T            # seconds in the air for this shot
var aim_max := AIM_MAX
var home_tip: Label3D
var aim0 := Vector3.ZERO      # home: where it aims when you climb in (the summit)
var home_mode := false        # the HOME CANNON: aim anywhere at home, far shots fly longer


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	if not home_mode:
		spot = level.cannon_spot
		center = level.island_spot
	if spot == Vector3.ZERO:
		return
	cannon = Node3D.new()
	cannon.position = spot
	add_child(cannon)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.radial_segments = 20
	bm.rings = 1
	bm.top_radius = 0.75
	bm.bottom_radius = 0.85
	bm.height = 0.35
	base.mesh = bm
	base.material_override = Toys.mat(Color("2f5fae"))   # blue cannons
	base.position.y = 0.17
	cannon.add_child(base)
	barrel = Node3D.new()
	barrel.position.y = 0.45
	cannon.add_child(barrel)
	var tube := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.radial_segments = 20
	tm.rings = 1
	tm.top_radius = 0.42
	tm.bottom_radius = 0.5
	tm.height = 1.5
	tube.mesh = tm
	tube.material_override = Toys.mat(Color("2e7bff"))
	tube.position.y = 0.6
	barrel.add_child(tube)
	var lip := MeshInstance3D.new()
	var lm := TorusMesh.new()
	lm.rings = 32
	lm.ring_segments = 10
	lm.inner_radius = 0.36
	lm.outer_radius = 0.52
	lip.mesh = lm
	lip.material_override = Toys.mat(Color("ffd23a"), false, 0.3)
	lip.position.y = 1.35
	barrel.add_child(lip)
	var dm := SphereMesh.new()
	dm.radial_segments = 24
	dm.rings = 12
	dm.radius = 0.13
	dm.height = 0.26
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffe14a")
	mat.no_depth_test = true
	for i in 16:
		var d := MeshInstance3D.new()
		d.mesh = dm
		d.material_override = mat
		d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		d.visible = false
		add_child(d)
		dots.append(d)
	aim = aim0 if home_mode else center
	_point_barrel()


const HOME_REACH := 85.0

## Where the HOME CANNON stands: an open spot near the plot, away from ZIPPY and NIBBLES.
static func home_spot(lv: Level) -> Vector3:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	var zip := Race.start_spot(lv)
	for off: Vector2i in [Vector2i(-12, -14), Vector2i(14, -14), Vector2i(0, -17), Vector2i(-19, 3), Vector2i(22, 3), Vector2i(-10, 21), Vector2i(12, 21), Vector2i(-22, -12)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5 or p.distance_to(Bunny.spot(lv)) < 5.0 or p.distance_to(zip) < 6.0:
			continue
		var open := true
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				if not Bunny._free(lv, p + Vector3(dx, 0, dz)):
					open = false
		if open:
			return p
	return s + Vector3(6, 0, -10)


func gravity() -> float:
	return Actor.GRAVITY * float(game.grav)


## The starting speed that lands on `to` after ft seconds.
func launch_velocity(from: Vector3, to: Vector3) -> Vector3:
	var v := (to - from) / ft
	v.y += 0.5 * gravity() * ft
	return v


func _muzzle() -> Vector3:
	return spot + Vector3(0, 1.6, 0)


func _point_barrel() -> void:
	if barrel == null:
		return
	var v := launch_velocity(_muzzle(), aim + Vector3(0, 0.3, 0))
	var flat := Vector2(v.x, v.z)
	barrel.rotation = Vector3.ZERO
	barrel.rotate_y(atan2(v.x, v.z))
	barrel.rotate_object_local(Vector3.RIGHT, atan2(flat.length(), v.y))


func enter() -> void:
	var l: Hero = game.leader()
	inside = true
	aim = aim0 if home_mode else center
	l.visible = false
	l.vel = Vector3.ZERO
	game.sfx("item")
	game.hud.say("CANNON!", "Push the stick to aim, JUMP to fire!", 2.4)
	_point_barrel()
	_set_flight()


func fire() -> void:
	var l: Hero = game.leader()
	inside = false
	for d in dots:
		d.visible = false
	fly_from = _muzzle()
	fly_v = launch_velocity(fly_from, aim + Vector3(0, 0.3, 0))
	fly_t = 0.0
	l.visible = true
	l.position = fly_from
	if "trick" in l:
		l.trick = ""
	l.slam = ""
	l.long_t = 0.0
	l.spin()
	game.sfx("boss_hit")
	game.fx.burst(fly_from, Color(0.9, 0.9, 0.9), 16, 5, 6)
	game.fx.shake = 0.4


func step(dt: float) -> void:
	var l: Hero = game.leader()
	cool = maxf(0, cool - dt)
	if cannon:
		_step_cannon(l, dt)
	if not home_mode:
		_step_ground(dt)


## The HOME CANNON (main.gd `enter_home`): stands at `at`, aims at `to` to begin with and
## can reach `reach` blocks round it.
func setup_home(g, lv: Level, at: Vector3, to: Vector3, reach: float) -> void:
	home_mode = true
	spot = at
	aim0 = to
	center = Vector3(lv.sx * 0.5, to.y, lv.sz * 0.5)   # anywhere at home
	aim_max = reach
	setup(g, lv)
	_set_flight()
	var tip := Label3D.new()
	tip.text = "CANNON\nwalk in!"
	tip.font_size = 44
	tip.outline_size = 14
	tip.pixel_size = 0.008
	tip.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tip.modulate = Color("9fd0ff")
	tip.outline_modulate = Color(0.1, 0.08, 0.2)
	tip.position.y = 3.0
	cannon.add_child(tip)
	home_tip = tip


## Far shots stay in the air longer (home), so the flight never looks like a teleport.
func _set_flight() -> void:
	if home_mode:
		ft = clampf(Vector2(aim.x - spot.x, aim.z - spot.z).length() / 20.0, 1.3, 3.6)
		_point_barrel()


func _step_cannon(l: Hero, dt: float) -> void:
	if home_tip:
		home_tip.visible = not inside
	if fly_t >= 0:   # flying in an arc (the flight is worked out, so it always lands on target)
		fly_t += dt
		var t := minf(fly_t, ft)
		var p := fly_from + fly_v * t + Vector3(0, -0.5 * gravity() * t * t, 0)
		var v := fly_v + Vector3(0, -gravity() * t, 0)
		if t > 0.25 and level.box_hit(p, l.hw, l.height) != null:   # bumped into something: drop
			fly_t = -1.0
			l.vel = v * 0.2
			cool = 1.0
			return
		l.position = p
		l.vel = v
		l.on_floor = false
		if fly_t >= ft:
			fly_t = -1.0
			cool = 1.0
		return
	if not inside:
		var d := Vector2(l.position.x - spot.x, l.position.z - spot.z).length()
		if d < 0.9 and l.on_floor and cool <= 0 and absf(l.position.y - spot.y) < 1.2 and not game.flying \
				and (not home_mode or game.home.mode == ""):
			enter()
		return
	# aiming: the stick moves the landing spot (in the camera's directions)
	l.position = spot + Vector3(0, 0.3, 0)
	l.vel = Vector3.ZERO
	l.visible = false
	var mv: Vector2 = game.move_vec
	if mv.length() > 0.1:
		var dir := Vector3(mv.x, 0, mv.y).rotated(Vector3.UP, game.cam_yaw)
		aim += dir * AIM_SPEED * dt
		var off := aim - center
		off.y = 0
		if off.length() > aim_max:
			off = off.normalized() * aim_max
		aim = center + off
		aim.y = maxf(level.ground_below(aim.x, aim.z, 60.0 if home_mode else 40.0), 1.0)
		_point_barrel()
		_set_flight()
	# the dotted line to where you'll land
	var from := _muzzle()
	var v0 := launch_velocity(from, aim + Vector3(0, 0.3, 0))
	for i in dots.size():
		var t := ft * float(i + 1) / dots.size()
		dots[i].position = from + v0 * t + Vector3(0, -0.5 * gravity() * t * t, 0)
		dots[i].visible = true
	dots[-1].scale = Vector3.ONE * (3.0 if home_mode else 1.0)   # (home: a big dot where you'll land)
	if game.jump_pressed or game.action_pressed:
		fire()


## The ground under the team: the ice slide pushes you downhill, mud slows you down.
func _step_ground(dt: float) -> void:
	sliding = false
	for h in [game.leader(), game.follower()]:
		if not h.visible:
			continue
		var cx := floori(h.position.x)
		var cz := floori(h.position.z)
		var cell := Vector2i(cx, cz)
		if level.slide and level.ramp_s.has(cell):
			var gy := level.ground_at(cx, cz)
			if level.get_cell(cx, gy - 1, cz) == Level.ICE and h.position.y - gy < 1.6 and h.vel.y < 4.0:
				var down: Vector3 = level.ramp_down(level.ramp_s[cell])
				var going_down: bool = Vector2(h.vel.x, h.vel.z).dot(Vector2(down.x, down.z)) > 1.0
				var no_stick: bool = h != game.leader() or game.move_vec.length() < 0.2
				if going_down or no_stick:   # WHOOSH down the slide (walk up on the snowy outside lane)
					# keep to the middle of the lane round the bends (or you'd fly into the wall)
					var sv: float = level.ramp_s[cell]
					var mid: Vector3 = level.ramp_point(sv)
					var to_mid := Vector3(mid.x - h.position.x, 0, mid.z - h.position.z)
					var want := down * SLIDE_SPEED + to_mid * 6.0
					var k := 1.0 - exp(-dt * 12.0)
					h.vel.x = lerpf(h.vel.x, want.x, k)
					h.vel.z = lerpf(h.vel.z, want.z, k)
					if h == game.leader():
						sliding = true
				continue
		if not h.on_floor:
			continue
		var below: int = level.get_cell(cx, floori(h.position.y - 0.1), cz)
		if below == Level.MUD:   # quicksand / mud: about half speed
			var flat := Vector2(h.vel.x, h.vel.z)
			if flat.length() > h.speed * 0.5:
				flat = flat.normalized() * h.speed * 0.5
				h.vel.x = flat.x
				h.vel.z = flat.y
