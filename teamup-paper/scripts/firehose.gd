class_name FireHoses
extends Node3D
## FIRE HOSES (FIRE STATION): a big red hydrant with a brass nozzle on top. It never moves away.
##   * you:      touch it: SPLOOSH! The nozzle shakes and a ring of water spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to fill up again (red light).
##   * bad guys: every one the water reaches takes DMG and gets SOAKED (a little rain cloud over its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * SMOKY KRAG (his fire yard has 4): water that reaches him (foes.gd `hose_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the FIRE HOSE (a hydrant by a little toy fire truck):
##     HOME_PAY coins a sploosh, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in SMOKY KRAG's fire yard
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
var splooshes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var soaked: Array = []        # {foe, t, node}: soaked bad guys with a little rain cloud over their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.hose_spots:
		add(p, RING)


## The FIRE HOSE at home: a flat free spot near the house. [where it stands] or [].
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
	for r in range(20, 62, 4):
		for k in 32:
			var a := k * TAU / 32.0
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
	var body := Node3D.new()   # a round base and a big red hydrant with a coiled hose
	node.add_child(body)
	P.part(body, P.cyl(0.6, 0.66, 0.16, 18), Vector3(0, 0.08, 0), Color("3a3f4f"))
	P.part(body, P.cyl(0.3, 0.34, 1.0, 16), Vector3(0, 0.65, 0), Color("e8413b"))
	P.part(body, P.sph(0.32), Vector3(0, 1.15, 0), Color("e8413b"), Vector3(1, 0.6, 1))
	for sx in [-1.0, 1.0]:
		P.part(body, P.cyl(0.11, 0.11, 0.2, 10), Vector3(sx * 0.36, 0.8, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(body, P.cyl(0.36, 0.36, 0.12, 16), Vector3(0, 0.3, 0), Color("fdfdf4"))
	P.part(body, P.cyl(0.4, 0.4, 0.08, 16), Vector3(0, 0.45, 0), Color("ffd23a"))
	P.bake(body)
	var disc := Node3D.new()   # the brass nozzle on top: it shakes when it splooshes
	node.add_child(disc)
	disc.position = Vector3(0, 1.4, 0)
	P.part(disc, P.cyl(0.12, 0.08, 0.4, 12), Vector3(0, 0.1, 0), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, true, 0.7)
	P.part(disc, P.cyl(0.05, 0.05, 0.1, 8), Vector3(0, 0.34, 0), Color("6ad8ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	P.part(disc, P.sph(0.1), Vector3(0, 0.46, 0), Color("bfe6ff"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	P.bake(disc)
	if home_fun:   # the FIRE HOSE: a little toy fire truck next to it
		var truck := Node3D.new()
		node.add_child(truck)
		P.part(truck, P.box(Vector3(0.45, 0.3, 0.9)), Vector3(1.6, 0.35, 0.1), Color("e8413b"))
		P.part(truck, P.box(Vector3(0.4, 0.2, 0.3)), Vector3(1.6, 0.58, 0.4), Color("bfe6ff"))
		P.part(truck, P.box(Vector3(0.1, 0.06, 0.8)), Vector3(1.6, 0.56, -0.05), Color("d8dde8"), Vector3.ONE, Vector3(0.15, 0, 0))
		for sz in [-1.0, 1.0]:
			for sx in [-1.0, 1.0]:
				P.part(truck, P.cyl(0.12, 0.12, 0.1, 12), Vector3(1.6 + sx * 0.24, 0.12, 0.1 + sz * 0.3), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
		P.bake(truck)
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
	mat.albedo_color = Color("6ad8ff")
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


## How far this hose's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.hose_far(game)


## Sploosh it: SPLOOSH! The tests call it too.
func sploosh(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	splooshes += 1
	b.echo = Workshop.hose_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.station_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.station_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "HERO! +%d" % win, Color("6ad8ff"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("6ad8ff"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("e8413b"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SPLOOSH!", Color("6ad8ff"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("slam", -4)
		game.sfx("jump2", -8)
	for c: String in ["6ad8ff", "bfe6ff", "fdfdf4", "3a8ae8"]:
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
			if f.kind == "smokykrag" and not b.boss and f.hose_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.hose_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.hose_stun(game))
			_soak(f, STUN + Workshop.hose_stun(game))
		var pay: int = PAY + Workshop.hose_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SOAKED!", Color("6ad8ff"), 48, 0.8)


## SOAK a bad guy for `t` s: a little grey rain cloud sits over its head with drips falling, then it fades away.
func _soak(f, t: float) -> void:
	for d: Dictionary in soaked:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the rain cloud over its head, sized to it
	add_child(n)
	var P := Toys
	var r: float = maxf(0.3, f.hw * 0.9)
	var hh: float = maxf(0.5, f.height)
	for k in 3:   # a puffy grey cloud
		P.part(n, P.sph(r * 0.45), Vector3((k - 1) * r * 0.5, hh + 0.45 + 0.08 * (k % 2), 0), Color("b8c4d4"))
	for k in 3:   # blue drips under it
		P.part(n, P.sph(0.05), Vector3((k - 1) * r * 0.45, hh + 0.12 - 0.08 * (k % 2), 0.05), Color("6ad8ff"), Vector3(1, 1.6, 1), Vector3.ZERO, false, 0.6)
	P.bake(n)
	soaked.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _soaked_step(dt: float) -> void:
	for i in range(soaked.size() - 1, -1, -1):
		var d: Dictionary = soaked[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			soaked.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 0.8   # (drifting round)


func step(dt: float) -> void:
	if not soaked.is_empty():
		_soaked_step(dt)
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
					sploosh(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.z = 0.3 * sin(float(b.t) * 25.0)   # the nozzle shakes as it splooshes
				(b.disc as Node3D).position.y = 1.4 + 0.1 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE HOSE: it splooshes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.hose_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
