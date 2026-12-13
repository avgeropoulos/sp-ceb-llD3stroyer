class_name SnowCannons
extends Node3D
## SNOWBALL CANNONS (SNOWBALL FORT): a wooden snowball cannon on a little cart with red wheels, on a round wooden turntable. It never moves away.
##   * you:      touch it: SPLAT-SPLAT! The cannon swings round and a big ring of snowballs flies out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the snowballs reach takes DMG and gets SNOWY (a little pile of snow on its head, shivering)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * SNOWBALL KRAG (his snow fort has 4): snowballs that reach him (foes.gd `splat_hit`) are the only
##     way to hurt him.
##   * at home (`home_fun`): the SNOWBALL CANNON (with a little red sled and a pile of snowballs):
##     HOME_PAY coins a shot, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in SNOWBALL KRAG's snow fort
const SPEED := 16.0            # how fast the ring spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var snowblasts := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var snowcapped: Array = []        # {foe, t, node}: snowy bad guys with a little pile of snow on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.splat_spots:
		add(p, RING)


## The SNOWBALL CANNON at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-16, 22), Vector2i(16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(30, 42), Vector2i(-30, 42), Vector2i(50, 22), Vector2i(-50, 22), Vector2i(52, -8), Vector2i(-52, -8), Vector2i(42, 34), Vector2i(-42, 34), Vector2i(0, 48), Vector2i(12, 50), Vector2i(-12, 50), Vector2i(-26, -14), Vector2i(30, -16)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var p := _home_ok(lv, x, z, s.y, avoid, false)
		if p.y > -50:
			return [p]
	# the yard is full: look round in rings further out, under open sky, away from the castle, the mine
	# and the buildings
	for r in range(20, 92, 2):
		for k in 64:
			var a := k * TAU / 64.0
			var p := _home_ok(lv, int(s.x + cos(a) * r), int(s.z + sin(a) * r), s.y, avoid, true)
			if p.y > -50:
				return [p]
	return []


## A free flat spot at (x, z) for it at home, or y = -99. `open` also wants open sky over it and keeps
## clear of the castle, the mine and the buildings round the yard.
static func _home_ok(lv: Level, x: int, z: int, gy: float, avoid: Array, open: bool) -> Vector3:
	var no := Vector3(0, -99, 0)
	if open:
		for rc: Rect2i in [Level.CASTLE, Level.ARCADE_SPOT, Level.WORKSHOP_SPOT, Level.GARDEN_SPOT, Level.BOSS_SPOT, Level.TROPHY_SPOT]:
			if rc.grow(4).has_point(Vector2i(x, z)):
				return no
		if Vector2(x - Level.MINE.x, z - Level.MINE.z).length() < 12.0:
			return no
	var g := lv.ground_below(x + 0.5, z + 0.5, gy + 3.0)
	var p := Vector3(x + 0.5, g, z + 0.5)
	if g < -50 or absf(g - gy) > 2.5:
		return no
	for a: Vector3 in avoid:
		if p.distance_to(a) < 8.0:
			return no
	for dx in range(-2, 3):
		for dz in range(-2, 3):
			var q := p + Vector3(dx, 0, dz)
			if not Bunny._free(lv, q):
				return no
			for up in (range(2, 9) if open else [2, 3]):
				if lv.get_cell(floori(q.x), floori(q.y + 0.1) + up, floori(q.z)) != Level.AIR:
					return no
	return p


func add(p: Vector3, ring: float) -> Dictionary:
	var P := Toys
	var b := {"pos": p, "ring": ring, "state": "ready", "t": 0.0, "rad": 0.0, "hit": [], "boss": false, "echo": 0}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	var body := Node3D.new()   # a round wooden turntable with a dark wooden post in the middle (the cannon on its little cart sits on top)
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.64, 0.12, 24), Vector3(0, 0.06, 0), Color("b07a44"))
	P.part(body, P.cyl(0.615, 0.615, 0.03, 24), Vector3(0, 0.095, 0), Color("8a5a2a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.15, 0.19, 0.28, 14), Vector3(0, 0.26, 0), Color("6a4a2a"))
	P.bake(body)
	var disc := Node3D.new()   # the wooden snowball cannon on a little cart with red wheels, a snowball in its mouth and more in its box: it swings round firing when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 0.4, 0)
	disc.scale = Vector3(1.7, 1.7, 1.7)
	P.part(disc, P.box(Vector3(0.42, 0.2, 0.46)), Vector3(0, 0.1, -0.04), Color("c8884a"))
	P.part(disc, P.box(Vector3(0.44, 0.04, 0.48)), Vector3(0, 0.2, -0.04), Color("8a5a2a"))
	for sx in [-1.0, 1.0]:
		P.part(disc, P.cyl(0.14, 0.14, 0.06, 16), Vector3(sx * 0.24, 0.0, 0.02), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
		P.part(disc, P.cyl(0.05, 0.05, 0.08, 10), Vector3(sx * 0.25, 0.0, 0.02), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2), false)
	P.part(disc, P.cyl(0.13, 0.16, 0.6, 16), Vector3(0, 0.382, 0.202), Color("a86a34"), Vector3.ONE, Vector3(1.0, 0, 0))
	P.part(disc, P.cyl(0.165, 0.165, 0.05, 16), Vector3(0, 0.274, 0.034), Color("6a7080"), Vector3.ONE, Vector3(1.0, 0, 0), false)
	P.part(disc, P.cyl(0.143, 0.143, 0.05, 16), Vector3(0, 0.49, 0.37), Color("6a7080"), Vector3.ONE, Vector3(1.0, 0, 0), false)
	P.part(disc, P.cyl(0.15, 0.15, 0.05, 16), Vector3(0, 0.535, 0.44), Color("6a4a2a"), Vector3.ONE, Vector3(1.0, 0, 0))
	P.part(disc, P.sph(0.11), Vector3(0, 0.56, 0.475), Color("fdfdff"))
	var sbx := [[-0.12, 0.25, -0.18], [0.12, 0.25, -0.18], [0.0, 0.26, -0.2], [-0.06, 0.32, -0.2], [0.07, 0.32, -0.19]]
	for s in sbx:
		P.part(disc, P.sph(0.07), Vector3(s[0], s[1], s[2]), Color("fdfdff"))
	P.part(disc, P.cyl(0.012, 0.012, 0.42, 6), Vector3(0.19, 0.4, -0.24), Color("6a4a2a"))
	P.part(disc, P.box(Vector3(0.02, 0.12, 0.17)), Vector3(0.19, 0.55, -0.16), Color("e8413b"))
	P.bake(disc)
	if home_fun:   # the SNOWBALL CANNON at home: a little red sled with two snowballs on it and a pile of snowballs
		var bk := Node3D.new()
		node.add_child(bk)
		P.part(bk, P.box(Vector3(0.3, 0.05, 0.56)), Vector3(1.45, 0.15, 0.3), Color("e8413b"))
		P.part(bk, P.cyl(0.06, 0.06, 0.3, 12), Vector3(1.45, 0.2, 0.6), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
		for sx in [-1.0, 1.0]:
			P.part(bk, P.box(Vector3(0.03, 0.03, 0.66)), Vector3(1.45 + sx * 0.12, 0.015, 0.33), Color("8a94a4"))
			for sz in [-1.0, 1.0]:
				P.part(bk, P.box(Vector3(0.03, 0.12, 0.03)), Vector3(1.45 + sx * 0.12, 0.08, 0.3 + sz * 0.18), Color("8a94a4"))
		P.part(bk, P.sph(0.09), Vector3(1.45, 0.26, 0.2), Color("fdfdff"))
		P.part(bk, P.sph(0.08), Vector3(1.45, 0.25, 0.4), Color("fdfdff"))
		var hp := [[1.38, 0.09, -0.3, 0.09], [1.54, 0.09, -0.3, 0.09], [1.46, 0.09, -0.44, 0.09], [1.46, 0.22, -0.35, 0.085]]
		for s in hp:
			P.part(bk, P.sph(s[3]), Vector3(s[0], s[1], s[2]), Color("fdfdff"))
		P.bake(bk)
	var wave := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.93
	tm.outer_radius = 1.0
	tm.rings = 40
	tm.ring_segments = 6
	wave.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color("bfe8ff")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var green := Node3D.new()
	node.add_child(green)
	P.part(green, P.sph(0.1), Vector3(-0.42, 0.14, 0.42), Color("5ef08a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(green)
	var red := Node3D.new()
	node.add_child(red)
	P.part(red, P.sph(0.1), Vector3(-0.42, 0.14, 0.42), Color("ff4a4a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(red)
	red.visible = false
	b["node"] = node
	b["disc"] = disc
	b["wave"] = wave
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this snowball cannon's snowballs fly.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.splat_far(game)


## Fire it: SPLAT-SPLAT! The tests call it too.
func snowblast(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	snowblasts += 1
	b.echo = Workshop.splat_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.flurry_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.flurry_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SNOW DAY! +%d" % win, Color("e8413b"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("bfe8ff"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLAT-SPLAT!", Color("e8413b"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("stomp", -6)
		game.sfx("coin", -10)
	for c: String in ["fdfdf4", "3a8ae8", "fdfdf4", "e8413b", "fdfdf4"]:
		game.fx.burst((b.pos as Vector3) + Vector3(0, 1.6, 0), Color(c), 6, 5, 5)


func _reach_foes(b: Dictionary) -> void:
	var p0: Vector3 = b.pos
	for f in game.foes:
		if not is_instance_valid(f) or f.dying >= 0 or not f.alive:
			continue
		if absf(f.position.y - p0.y) > 3.0 + (f.height if f.is_boss else 0.0):
			continue
		if Vector2(f.position.x - p0.x, f.position.z - p0.z).length() > float(b.rad) + f.hw:
			continue
		if f.is_boss:
			if f.kind == "snowballkrag" and not b.boss and f.splat_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.splat_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.splat_stun(game))
			_snowcappedup(f, STUN + Workshop.splat_stun(game))
		var pay: int = PAY + Workshop.splat_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SNOWY!", Color("e8413b"), 48, 0.8)


## SNOW a bad guy for `t` s: a little pile of snow sits on its head and it shivers, then the snow melts away.
func _snowcappedup(f, t: float) -> void:
	for d: Dictionary in snowcapped:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a little pile of snow on its head (a white heap, two snowballs on top and a blue sparkle), sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.16), Vector3(0, f.height + 0.04, 0), Color("fdfdff"), Vector3(1.25, 0.5, 1.25))
	P.part(n, P.sph(0.1), Vector3(-0.04, f.height + 0.12, 0.02), Color("f2f6ff"))
	P.part(n, P.sph(0.07), Vector3(0.05, f.height + 0.21, -0.02), Color("fdfdff"))
	P.part(n, P.sph(0.03), Vector3(0.15, f.height + 0.2, 0.05), Color("8ad0ff"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.025), Vector3(-0.15, f.height + 0.17, -0.04), Color("8ad0ff"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(n)
	snowcapped.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _snowcapped_step(dt: float) -> void:
	for i in range(snowcapped.size() - 1, -1, -1):
		var d: Dictionary = snowcapped[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			snowcapped.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not snowcapped.is_empty():
		_snowcapped_step(dt)
	if list.is_empty():
		return
	var l = game.leader()
	for b: Dictionary in list:
		match b.state:
			"ready":
				var p0: Vector3 = b.pos
				if absf(l.position.y - p0.y) > 1.6:
					continue
				if Vector2(l.position.x - p0.x, l.position.z - p0.z).length() < R + l.hw:
					snowblast(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 12.0   # the cannon swings round and round, firing snowballs everywhere
				(b.disc as Node3D).position.y = 0.4 + 0.07 * absf(sin(float(b.t) * 30.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SPLAT: it fires again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.4
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.splat_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
