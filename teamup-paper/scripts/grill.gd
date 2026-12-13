class_name Grills
extends Node3D
## BURGER GRILLS (BURGER DINER): a shiny red diner grill with three little burgers on it, on a black and white checker mat. It never moves away.
##   * you:      touch it: SIZZLE-SIZZLE! The burgers hop and twirl and a big ring of yummy smoke spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the smoke reaches takes DMG and gets SAUCY (a ketchup and mustard splat on its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * BURGER KRAG (his diner has 4): a sizzle that reaches him (foes.gd `sizzle_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the BURGER GRILL (with a box of fries and a pink milkshake):
##     HOME_PAY coins a sizzle, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in BURGER KRAG's diner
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
var sizzlecooks := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var saucy: Array = []        # {foe, t, node}: saucy bad guys with a ketchup and mustard splat on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.sizzle_spots:
		add(p, RING)


## The BURGER GRILL at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a shiny red diner grill on legs with a chrome band, a black grate, an open lid and a ketchup and mustard bottle on its side shelves
	node.add_child(body)
	P.part(body, P.box(Vector3(0.94, 0.1, 0.9)), Vector3(0, 0.05, 0), Color("5a5f6a"))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			P.part(body, P.cyl(0.035, 0.035, 0.5, 8), Vector3(sx * 0.3, 0.35, sz * 0.2), Color("3a3f4a"))
	P.part(body, P.box(Vector3(0.64, 0.03, 0.44)), Vector3(0, 0.3, 0), Color("aab4c4"))
	P.part(body, P.box(Vector3(0.78, 0.28, 0.56)), Vector3(0, 0.73, 0), Color("e8413b"))
	P.part(body, P.box(Vector3(0.79, 0.045, 0.57)), Vector3(0, 0.62, 0), Color("dce4ee"))
	P.part(body, P.box(Vector3(0.72, 0.02, 0.5)), Vector3(0, 0.875, 0), Color("2a2a34"), Vector3.ONE, Vector3.ZERO, false)
	for k in 6:
		P.part(body, P.box(Vector3(0.7, 0.015, 0.02)), Vector3(0, 0.888, -0.2 + k * 0.08), Color("c8ccd4"), Vector3.ONE, Vector3.ZERO, false)
	for k in 3:
		P.part(body, P.sph(0.04), Vector3(-0.2 + k * 0.2, 0.73, 0.285), Color("23233a"), Vector3(1, 1, 0.6))
	P.part(body, P.box(Vector3(0.78, 0.04, 0.42)), Vector3(0, 1.08, -0.32), Color("e8413b"), Vector3.ONE, Vector3(-1.2, 0, 0))
	P.part(body, P.box(Vector3(0.3, 0.035, 0.035)), Vector3(0, 1.27, -0.28), Color("dce4ee"))
	for sx in [-1.0, 1.0]:
		P.part(body, P.box(Vector3(0.22, 0.03, 0.4)), Vector3(sx * 0.5, 0.86, 0), Color("c98a4a"))
	P.part(body, P.cyl(0.05, 0.055, 0.2, 12), Vector3(-0.5, 0.975, 0.04), Color("e8413b"))
	P.part(body, P.cyl(0.012, 0.045, 0.07, 10), Vector3(-0.5, 1.11, 0.04), Color("fdfdf4"))
	P.part(body, P.cyl(0.05, 0.055, 0.2, 12), Vector3(0.5, 0.975, 0.04), Color("ffd23a"))
	P.part(body, P.cyl(0.012, 0.045, 0.07, 10), Vector3(0.5, 1.11, 0.04), Color("e8413b"))
	P.bake(body)
	var disc := Node3D.new()   # three little burgers and a puff of yummy smoke on the grate: they hop and twirl when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 0.86, 0)
	var bp := [[-0.19, 0.08], [0.19, 0.08], [0.0, -0.13]]
	for q in bp:
		P.part(disc, P.cyl(0.095, 0.09, 0.04, 14), Vector3(q[0], 0.05, q[1]), Color("e8a850"))
		P.part(disc, P.cyl(0.1, 0.1, 0.035, 14), Vector3(q[0], 0.085, q[1]), Color("7a4426"))
		P.part(disc, P.box(Vector3(0.15, 0.012, 0.15)), Vector3(q[0], 0.106, q[1]), Color("ffc82a"), Vector3.ONE, Vector3(0, 0.785, 0), false)
		P.part(disc, P.hemi(0.095), Vector3(q[0], 0.11, q[1]), Color("f0b058"), Vector3(1, 0.9, 1))
		for s in 3:
			P.part(disc, P.sph(0.014), Vector3(q[0] - 0.03 + s * 0.03, 0.19 - (s % 2) * 0.012, q[1] + 0.02 - (s % 2) * 0.04), Color("fffbe8"), Vector3(1, 0.6, 1), Vector3.ZERO, false)
	var sm := [[-0.09, 0.38, -0.05, 0.11], [0.07, 0.47, 0.0, 0.1], [-0.02, 0.58, -0.04, 0.085], [0.1, 0.33, -0.12, 0.075]]
	for s in sm:
		P.part(disc, P.sph(s[3]), Vector3(s[0], s[1], s[2]), Color("f4efe8"), Vector3.ONE, Vector3.ZERO, false, 0.3)
	P.bake(disc)
	if home_fun:   # the BURGER GRILL at home: a red box of golden fries and a pink milkshake with a cherry and a straw
		var hf := Node3D.new()
		node.add_child(hf)
		P.part(hf, P.box(Vector3(0.28, 0.3, 0.2)), Vector3(1.45, 0.15, 0.25), Color("e8413b"))
		P.part(hf, P.box(Vector3(0.14, 0.1, 0.01)), Vector3(1.45, 0.17, 0.355), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
		for k in 6:
			P.part(hf, P.box(Vector3(0.035, 0.22, 0.035)), Vector3(1.35 + k * 0.04, 0.35 + (k % 3) * 0.025, 0.22 + (k % 2) * 0.06), Color("ffc83a"), Vector3.ONE, Vector3(0, 0, -0.2 + (k % 3) * 0.2))
		P.part(hf, P.cyl(0.13, 0.08, 0.36, 14), Vector3(1.45, 0.18, -0.3), Color("ffb0d0"))
		P.part(hf, P.sph(0.13), Vector3(1.45, 0.38, -0.3), Color("fdfdf4"), Vector3(1, 0.7, 1))
		P.part(hf, P.sph(0.045), Vector3(1.45, 0.48, -0.3), Color("e8413b"))
		P.part(hf, P.cyl(0.018, 0.018, 0.3, 8), Vector3(1.5, 0.52, -0.33), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.35))
		P.bake(hf)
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
	mat.albedo_color = Color("ffb84a")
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


## How far this burger grill's smoke goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.sizzle_far(game)


## Sizzle it: SIZZLE-SIZZLE! The tests call it too.
func sizzlecook(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	sizzlecooks += 1
	b.echo = Workshop.sizzle_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.ketchup_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.ketchup_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "YUMMY BURGERS! +%d" % win, Color("e8413b"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffb84a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "SIZZLE-SIZZLE!", Color("e8413b"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("zap", -6)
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
			if f.kind == "burgerkrag" and not b.boss and f.sizzle_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.sizzle_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.sizzle_stun(game))
			_saucyup(f, STUN + Workshop.sizzle_stun(game))
		var pay: int = PAY + Workshop.sizzle_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "SAUCY!", Color("e8413b"), 48, 0.8)


## SAUCE a bad guy for `t` s: a ketchup and mustard splat sits on its head, then it drips away.
func _saucyup(f, t: float) -> void:
	for d: Dictionary in saucy:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a ketchup and mustard splat on its head (a red blob with drips and a yellow zig-zag on top), sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.15), Vector3(0, f.height + 0.05, 0), Color("e8413b"), Vector3(1, 0.32, 1))
	for k in 4:
		var da := k * PI / 2.0 + 0.4
		P.part(n, P.sph(0.045), Vector3(cos(da) * 0.13, f.height - 0.0, sin(da) * 0.13), Color("e8413b"), Vector3(1, 1.5, 1))
	for k in 3:
		P.part(n, P.cap(0.025, 0.12), Vector3(-0.07 + k * 0.07, f.height + 0.1, 0), Color("ffd23a"), Vector3.ONE, Vector3(0, 0, 0.7 if k % 2 == 0 else -0.7), false)
	P.bake(n)
	saucy.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _saucy_step(dt: float) -> void:
	for i in range(saucy.size() - 1, -1, -1):
		var d: Dictionary = saucy[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			saucy.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not saucy.is_empty():
		_saucy_step(dt)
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
					sizzlecook(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 10.0   # the burgers twirl round on the grill
				(b.disc as Node3D).position.y = 0.86 + 0.07 * absf(sin(float(b.t) * 18.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SIZZLE: it sizzles again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.86
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.sizzle_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
