class_name CoconutPalms
extends Node3D
## COCONUT PALMS (TIKI ISLAND): a short coconut palm full of coconuts on a sandy pad with a flower garland edge. It never moves away.
##   * you:      touch it: BONK-BONK! The palm top shakes and a big ring of coconuts rolls out RING blocks all round.
##               It never hurts you. Then it needs COOL s to grow new coconuts (red light).
##   * bad guys: every one the coconuts reach takes DMG and gets BONKED (a little coconut bump on its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * TIKI KRAG (his tiki beach has 4): a shake that reaches him (foes.gd `coconut_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the COCONUT PALM (with a basket of coconuts and a little smiling tiki stump):
##     HOME_PAY coins a shake, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in TIKI KRAG's tiki beach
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
var palmshakes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var nutbonked: Array = []        # {foe, t, node}: bonked bad guys with a little coconut bump on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.coconut_spots:
		add(p, RING)


## The COCONUT PALM at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a short coconut palm: a little sand hill with flowers and two coconuts, and a bendy ringed trunk
	node.add_child(body)
	P.part(body, P.cyl(0.46, 0.5, 0.08, 20), Vector3(0, 0.04, 0), Color("f2d38a"))
	P.part(body, P.sph(0.38), Vector3(0, 0.07, 0), Color("f6dc98"), Vector3(1, 0.32, 1))
	var fl := [[0.3, 0.12, "ff5a8a"], [-0.28, 0.2, "ffd23a"], [0.1, -0.33, "ff5a8a"], [-0.18, -0.26, "ffffff"]]
	for f in fl:
		for k in 5:
			var fa := k * TAU / 5.0
			P.part(body, P.sph(0.035), Vector3(f[0] + cos(fa) * 0.035, 0.13, f[1] + sin(fa) * 0.035), Color(f[2]), Vector3(1, 0.5, 1), Vector3.ZERO, false)
		P.part(body, P.sph(0.025), Vector3(f[0], 0.14, f[1]), Color("ffb02e"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.sph(0.1), Vector3(0.24, 0.17, 0.26), Color("7a4a26"))
	P.part(body, P.sph(0.09), Vector3(-0.3, 0.16, 0.0), Color("6a3e1e"))
	for k in 6:
		var tc := "a8743e" if k % 2 == 0 else "93602e"
		P.part(body, P.cyl(0.125 - k * 0.008, 0.135 - k * 0.008, 0.25, 12), Vector3(0.007 * k * k, 0.2 + k * 0.235, 0), Color(tc), Vector3.ONE, Vector3(0, 0, -0.04 * k))
		P.part(body, P.cyl(0.14 - k * 0.008, 0.14 - k * 0.008, 0.035, 12), Vector3(0.007 * k * k, 0.32 + k * 0.235, 0), Color("c8955a"), Vector3.ONE, Vector3(0, 0, -0.04 * k), false)
	P.bake(body)
	var disc := Node3D.new()   # the leafy palm top with a bunch of coconuts: it shakes when you touch it
	node.add_child(disc)
	disc.position = Vector3(0.18, 1.5, 0)
	P.part(disc, P.sph(0.18), Vector3(0, 0.02, 0), Color("3a9a3a"), Vector3(1, 0.7, 1))
	for k in 7:
		var a := k * TAU / 7.0 + 0.3
		var c1 := Color("4ec04a") if k % 2 == 0 else Color("36a03c")
		var d1 := Vector3(sin(1.75) * cos(a), cos(1.75), -sin(1.75) * sin(a))
		var d2 := Vector3(sin(2.4) * cos(a), cos(2.4), -sin(2.4) * sin(a))
		P.part(disc, P.cap(0.12, 0.72), d1 * 0.34, c1, Vector3(0.3, 1, 1), Vector3(0, a, -1.75))
		P.part(disc, P.cap(0.1, 0.56), d1 * 0.66 + d2 * 0.24, c1, Vector3(0.3, 1, 1), Vector3(0, a, -2.4))
	for k in 4:
		var ca := k * TAU / 4.0 + 0.4
		P.part(disc, P.sph(0.115), Vector3(cos(ca) * 0.14, -0.15, sin(ca) * 0.14), Color("7a4a26"))
		P.part(disc, P.sph(0.024), Vector3(cos(ca) * 0.245, -0.12, sin(ca) * 0.245), Color("3a2414"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the COCONUT PALM at home: a woven basket full of coconuts and a little smiling tiki stump
		var bk := Node3D.new()
		node.add_child(bk)
		P.part(bk, P.cyl(0.28, 0.23, 0.26, 14), Vector3(1.45, 0.13, 0.25), Color("d8a860"))
		P.part(bk, P.cyl(0.3, 0.3, 0.05, 14), Vector3(1.45, 0.27, 0.25), Color("b8884a"))
		for k in 3:
			P.part(bk, P.sph(0.1), Vector3(1.38 + k * 0.08, 0.32 + (k % 2) * 0.05, 0.2 + (k % 2) * 0.1), Color("7a4a26"))
		P.part(bk, P.cyl(0.17, 0.19, 0.42, 12), Vector3(1.45, 0.21, -0.4), Color("b8783a"))
		for sx in [-1.0, 1.0]:
			P.part(bk, P.sph(0.04), Vector3(1.45 + sx * 0.07, 0.3, -0.23), Color("fdfdf4"), Vector3(1, 1, 0.5), Vector3.ZERO, false)
			P.part(bk, P.sph(0.02), Vector3(1.45 + sx * 0.07, 0.3, -0.21), Color("2b2233"), Vector3.ONE, Vector3.ZERO, false)
		P.part(bk, P.sph(0.06), Vector3(1.45, 0.18, -0.23), Color("5a2a18"), Vector3(1.5, 0.5, 0.4), Vector3.ZERO, false)
		for k in 3:
			P.part(bk, P.cap(0.04, 0.22), Vector3(1.45 + (k - 1) * 0.08, 0.5, -0.4), Color("4ec04a"), Vector3(1, 1, 0.4), Vector3(0, 0, (k - 1) * 0.5))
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
	mat.albedo_color = Color("ffd86a")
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


## How far this coconut palm's coconuts roll.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.coconut_far(game)


## Shake it: BONK-BONK! The tests call it too.
func palmshake(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	palmshakes += 1
	b.echo = Workshop.coconut_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.luau_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.luau_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "ALOHA COINS! +%d" % win, Color("ff8a1e"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd86a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BONK-BONK!", Color("ff8a1e"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("bonk", -4)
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
			if f.kind == "tikikrag" and not b.boss and f.coconut_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.coconut_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.coconut_stun(game))
			_nutbonkedup(f, STUN + Workshop.coconut_stun(game))
		var pay: int = PAY + Workshop.coconut_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "BONKED!", Color("ff8a1e"), 48, 0.8)


## BONK a bad guy for `t` s: a little coconut bump sits on its head with stars going round, then it rolls away.
func _nutbonkedup(f, t: float) -> void:
	for d: Dictionary in nutbonked:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a little brown coconut bump on its head with three yellow stars going round, sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.11), Vector3(0, f.height + 0.1, 0), Color("7a4a26"))
	for k in 3:
		var ca := k * TAU / 3.0
		P.part(n, P.sph(0.022), Vector3(cos(ca) * 0.045, f.height + 0.19, sin(ca) * 0.045), Color("3a2414"), Vector3.ONE, Vector3.ZERO, false)
		P.part(n, P.sph(0.045), Vector3(cos(ca + 0.5) * 0.24, f.height + 0.2, sin(ca + 0.5) * 0.24), Color("ffe04a"), Vector3(1, 0.6, 1), Vector3.ZERO, false, 0.6)
	P.bake(n)
	nutbonked.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _nutbonked_step(dt: float) -> void:
	for i in range(nutbonked.size() - 1, -1, -1):
		var d: Dictionary = nutbonked[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			nutbonked.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not nutbonked.is_empty():
		_nutbonked_step(dt)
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
					palmshake(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.z = 0.3 * sin(float(b.t) * 36.0) * maxf(0.0, 1.0 - float(b.t))   # the palm top shakes and shakes
				(b.disc as Node3D).position.y = 1.5 + 0.03 * sin(float(b.t) * 50.0)
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BONK: it shakes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.5
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.coconut_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
