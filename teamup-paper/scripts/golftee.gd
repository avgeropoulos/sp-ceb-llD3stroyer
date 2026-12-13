class_name GolfTees
extends Node3D
## GIANT GOLF BALLS (MINI GOLF): a giant white golf ball on a red tee, with a big putter beside it, on a green tee mat. It never moves away.
##   * you:      touch it: FORE! The ball spins and bounces on its tee and a big ring of golf balls zips out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the golf balls reach takes DMG and gets PUTTED (a little golf ball on a bump on its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * GOLFER KRAG (his mini golf course has 4): golf balls that reach him (foes.gd `fore_hit`) are the only
##     way to hurt him.
##   * at home (`home_fun`): the GIANT GOLF BALL (with a red golf bag and a little practice hole):
##     HOME_PAY coins a tap, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in GOLFER KRAG's mini golf course
const BALLS := 12             # how many little golf balls zip out in the ring
const SPEED := 16.0            # how fast the ring spreads (blocks a second)
const STUN := 3.0
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, balls, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var teeoffs := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var putted: Array = []        # {foe, t, node}: putted bad guys with a little golf ball bump on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.fore_spots:
		add(p, RING)


## The GIANT GOLF BALL at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a round green tee mat with a red golf tee in the middle, a big putter leaning beside it and a little yellow flag
	node.add_child(body)
	P.part(body, P.cyl(0.7, 0.74, 0.08, 24), Vector3(0, 0.04, 0), Color("3fb84a"))
	P.part(body, P.cyl(0.56, 0.56, 0.012, 24), Vector3(0, 0.086, 0), Color("6ad85a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.06, 0.03, 0.46, 10), Vector3(0, 0.33, 0), Color("e8413b"))
	P.part(body, P.cyl(0.17, 0.07, 0.1, 14), Vector3(0, 0.58, 0), Color("e8413b"))
	P.part(body, P.cyl(0.036, 0.036, 1.5, 8), Vector3(0.92, 0.85, 0.15), Color("c8d0dc"), Vector3.ONE, Vector3(0, 0, 0.12))
	P.part(body, P.cyl(0.058, 0.058, 0.36, 10), Vector3(0.851, 1.426, 0.15), Color("23233a"), Vector3.ONE, Vector3(0, 0, 0.12))
	P.part(body, P.sph(0.07), Vector3(0.83, 1.61, 0.15), Color("e8413b"))
	P.part(body, P.box(Vector3(0.38, 0.14, 0.16)), Vector3(1.04, 0.13, 0.15), Color("9aa3b0"))
	P.part(body, P.box(Vector3(0.39, 0.035, 0.165)), Vector3(1.04, 0.17, 0.15), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.08, 0.08, 0.012, 14), Vector3(-0.5, 0.088, -0.45), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.02, 0.02, 1.5, 6), Vector3(-0.5, 0.84, -0.45), Color("fdfdf4"))
	P.part(body, P.box(Vector3(0.34, 0.2, 0.025)), Vector3(-0.67, 1.49, -0.45), Color("ffd23a"))
	P.bake(body)
	var disc := Node3D.new()   # the giant white golf ball with dimples and a red stripe: it spins and bounces on its tee when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 1.15, 0)
	P.part(disc, P.sph(0.55), Vector3.ZERO, Color("ffffff"))
	for la: float in [-1.05, -0.6, -0.2, 0.2, 0.6, 1.05]:
		var nd := 6 if absf(la) > 1.0 else 11
		for k in nd:
			var lo := k * TAU / nd + la * 0.7
			P.part(disc, P.sph(0.055), Vector3(cos(la) * cos(lo), sin(la), cos(la) * sin(lo)) * 0.515, Color("dfe3ea"), Vector3.ONE, Vector3.ZERO, false)
	P.part(disc, P.cyl(0.555, 0.555, 0.09, 28), Vector3.ZERO, Color("e8413b"), Vector3.ONE, Vector3(0.45, 0, 0.25), false)
	P.bake(disc)
	if home_fun:   # the GIANT GOLF BALL at home: a red golf bag full of clubs and a little practice hole with a flag
		var bk := Node3D.new()
		node.add_child(bk)
		P.part(bk, P.cyl(0.15, 0.16, 0.6, 14), Vector3(1.6, 0.3, 0.42), Color("e8413b"))
		P.part(bk, P.cyl(0.165, 0.165, 0.06, 14), Vector3(1.6, 0.58, 0.42), Color("fdfdf4"))
		P.part(bk, P.cyl(0.165, 0.165, 0.05, 14), Vector3(1.6, 0.1, 0.42), Color("fdfdf4"))
		P.part(bk, P.box(Vector3(0.05, 0.4, 0.04)), Vector3(1.6, 0.32, 0.58), Color("ffd23a"))
		for k in 3:
			P.part(bk, P.cyl(0.018, 0.018, 0.3, 6), Vector3(1.55 + k * 0.05, 0.72, 0.4 + (k % 2) * 0.05), Color("c8d0dc"))
			P.part(bk, P.sph(0.05), Vector3(1.55 + k * 0.05, 0.88, 0.4 + (k % 2) * 0.05), Color(["3a6ae8", "ffd23a", "5ec04a"][k]))
		P.part(bk, P.cyl(0.26, 0.26, 0.02, 18), Vector3(1.5, 0.01, -0.42), Color("6ad85a"))
		P.part(bk, P.cyl(0.07, 0.07, 0.01, 12), Vector3(1.5, 0.025, -0.42), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(bk, P.cyl(0.015, 0.015, 0.6, 6), Vector3(1.5, 0.32, -0.42), Color("fdfdf4"))
		P.part(bk, P.box(Vector3(0.2, 0.12, 0.02)), Vector3(1.6, 0.56, -0.42), Color("e8413b"))
		P.part(bk, P.sph(0.05), Vector3(1.66, 0.06, -0.28), Color("ffffff"))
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
	mat.albedo_color = Color("fdfdf4")
	wave.material_override = mat
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wave.position = Vector3(0, 0.25, 0)
	wave.visible = false
	node.add_child(wave)
	var balls := Node3D.new()   # the ring of real little golf balls that zips out (BALLS of them, round, never stretched)
	node.add_child(balls)
	for k in BALLS:
		var gb := Node3D.new()
		balls.add_child(gb)
		P.part(gb, P.sph(0.12), Vector3.ZERO, Color("fdfdf4"))
		P.bake(gb)
	balls.visible = false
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
	b["balls"] = balls
	b["green"] = green
	b["red"] = red
	list.append(b)
	return b


## How far this giant golf ball's golf balls go.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.fore_far(game)


## Tap it: FORE! The tests call it too.
func teeoff(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	teeoffs += 1
	b.echo = Workshop.fore_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.putt_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.putt_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "HOLE IN ONE! +%d" % win, Color("e8413b"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("fff2a0"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "FORE!", Color("e8413b"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	(b.balls as Node3D).visible = true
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
			if f.kind == "golferkrag" and not b.boss and f.fore_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.fore_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.fore_stun(game))
			_puttedup(f, STUN + Workshop.fore_stun(game))
		var pay: int = PAY + Workshop.fore_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "PUTTED!", Color("e8413b"), 48, 0.8)


## PUTT a bad guy for `t` s: a little golf ball sits on a pink bump on its head, then it rolls away.
func _puttedup(f, t: float) -> void:
	for d: Dictionary in putted:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a little white golf ball sitting on a pink bump on its head, with two yellow stars, sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.09), Vector3(0, f.height + 0.03, 0), Color("ff8ab0"), Vector3(1, 0.55, 1))
	P.part(n, P.sph(0.11), Vector3(0, f.height + 0.16, 0), Color("fdfdfa"))
	for k in 6:
		var da := k * TAU / 6.0
		P.part(n, P.sph(0.022), Vector3(cos(da) * 0.085, f.height + 0.19, sin(da) * 0.085), Color("c4cad6"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.022), Vector3(0, f.height + 0.27, 0), Color("c4cad6"), Vector3.ONE, Vector3.ZERO, false)
	for s in [-1.0, 1.0]:
		P.part(n, P.sph(0.04), Vector3(s * 0.22, f.height + 0.24, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(n)
	putted.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _putted_step(dt: float) -> void:
	for i in range(putted.size() - 1, -1, -1):
		var d: Dictionary = putted[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			putted.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not putted.is_empty():
		_putted_step(dt)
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
					teeoff(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				var bs := b.balls as Node3D
				for k in bs.get_child_count():
					var a := k * TAU / bs.get_child_count()
					(bs.get_child(k) as Node3D).position = Vector3(cos(a) * float(b.rad), 0.3 + absf(sin(float(b.t) * 12.0 + k)) * 0.15, sin(a) * float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 16.0   # the giant golf ball spins on its tee
				(b.disc as Node3D).position.y = 1.15 + absf(sin(float(b.t) * 14.0)) * 0.16
				if float(b.rad) >= reach(b):
					w.visible = false
					(b.balls as Node3D).visible = false
					if int(b.echo) > 0:   # DOUBLE FORE: it goes off again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.15
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.fore_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
