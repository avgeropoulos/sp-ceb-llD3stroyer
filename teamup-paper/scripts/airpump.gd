class_name AirPumps
extends Node3D
## AIR PUMPS (BOUNCY CASTLE): a chunky yellow air pump with a hose and a beach ball, on a round red bounce mat. It never moves away.
##   * you:      touch it: PSSHHH-BOING! The handle pumps up and down and a big ring of air puffs spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the air puffs reach takes DMG and gets PUFFED UP (a stripy swim ring and a little balloon)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * BOUNCE KRAG (his bouncy castle has 4): a puff that reaches him (foes.gd `boingo_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the AIR PUMP (with a swim ring and a pink balloon):
##     HOME_PAY coins a puff, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in BOUNCE KRAG's bouncy castle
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
var airpuffs := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var puffedup: Array = []        # {foe, t, node}: puffed up bad guys with a stripy swim ring round their middle and a little balloon on their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.boingo_spots:
		add(p, RING)


## The AIR PUMP at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a chunky yellow air pump: a fat barrel with red bands on a black foot plate, a happy air gauge, and a blue hose blowing up a beach ball
	node.add_child(body)
	P.part(body, P.box(Vector3(0.7, 0.08, 0.42)), Vector3(0, 0.04, 0), Color("3a3f4a"))
	for sx in [-1.0, 1.0]:
		P.part(body, P.box(Vector3(0.18, 0.05, 0.36)), Vector3(sx * 0.27, 0.105, 0), Color("23233a"))
	P.part(body, P.cyl(0.22, 0.24, 0.08, 20), Vector3(0, 0.12, 0), Color("e8413b"))
	P.part(body, P.cyl(0.2, 0.2, 0.68, 20), Vector3(0, 0.5, 0), Color("ffd23a"))
	P.part(body, P.cyl(0.205, 0.205, 0.05, 20), Vector3(0, 0.3, 0), Color("e8413b"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.23, 0.21, 0.08, 20), Vector3(0, 0.86, 0), Color("e8413b"))
	P.part(body, P.sph(0.05), Vector3(-0.09, 0.72, 0.17), Color("fffbe0"), Vector3(0.6, 2.2, 0.4), Vector3.ZERO, false)
	P.part(body, P.cyl(0.11, 0.11, 0.04, 20), Vector3(0, 0.58, 0.2), Color("3a3f4a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(body, P.cyl(0.09, 0.09, 0.03, 20), Vector3(0, 0.58, 0.215), Color("fdfdf4"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
	P.part(body, P.box(Vector3(0.018, 0.08, 0.015)), Vector3(0.02, 0.6, 0.235), Color("e8413b"), Vector3.ONE, Vector3(0, 0, -0.6), false)
	P.part(body, P.sph(0.016), Vector3(0, 0.58, 0.235), Color("23233a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.05, 0.05, 0.06, 10), Vector3(0.2, 0.2, 0.0), Color("2a4ab8"), Vector3.ONE, Vector3(0, 0, PI / 2))
	for k in 10:
		var ht := float(k) / 9.0
		P.part(body, P.sph(0.045), Vector3(0.24 + 0.32 * ht, 0.2 - 0.12 * sin(ht * PI * 0.5) + 0.04 * sin(ht * PI), 0.03 + 0.2 * sin(ht * PI)), Color("2a4ab8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.sph(0.17), Vector3(0.66, 0.19, 0.12), Color("fdfdf4"))
	var bcs := [Color("e8413b"), Color("3a8ae8"), Color("ffd23a")]
	for k in 3:
		P.part(body, P.sph(0.173), Vector3(0.66, 0.19, 0.12), bcs[k], Vector3(0.36, 1.0, 1.0), Vector3(0, k * PI / 3.0, 0), false)
	P.part(body, P.sph(0.05), Vector3(0.66, 0.355, 0.12), Color("fdfdf4"), Vector3(1, 0.35, 1), Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the pump handle: a silver rod and a big red T-handle with black grips: it pumps up and down when you touch it, with little air puffs
	node.add_child(disc)
	disc.position = Vector3(0, 0.9, 0)
	P.part(disc, P.cyl(0.035, 0.035, 0.36, 10), Vector3(0, 0.18, 0), Color("c8ccd4"))
	P.part(disc, P.cyl(0.055, 0.055, 0.56, 14), Vector3(0, 0.39, 0), Color("e8413b"), Vector3.ONE, Vector3(0, 0, PI / 2))
	for sx in [-1.0, 1.0]:
		P.part(disc, P.cyl(0.065, 0.065, 0.14, 14), Vector3(sx * 0.3, 0.39, 0), Color("23233a"), Vector3.ONE, Vector3(0, 0, PI / 2))
	P.part(disc, P.sph(0.075), Vector3(0, 0.39, 0), Color("ffd23a"))
	var pf := [[0.36, 0.05, 0.1, 0.08], [0.46, 0.12, 0.02, 0.06], [-0.4, 0.08, 0.06, 0.07]]
	for q in pf:
		P.part(disc, P.sph(q[3]), Vector3(q[0], q[1], q[2]), Color("e6f6ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
	P.bake(disc)
	if home_fun:   # the AIR PUMP at home: a stripy red and white swim ring and a pink balloon on a string
		var hf := Node3D.new()
		node.add_child(hf)
		for k in 12:
			var sra := k * TAU / 12.0
			P.part(hf, P.sph(0.08), Vector3(1.45 + cos(sra) * 0.17, 0.07, 0.3 + sin(sra) * 0.17), Color("e8413b") if k % 2 == 0 else Color("fdfdf4"), Vector3(1.3, 0.85, 1.3), Vector3(0, -sra, 0))
		P.part(hf, P.box(Vector3(0.012, 0.5, 0.012)), Vector3(1.45, 0.25, -0.3), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(hf, P.box(Vector3(0.12, 0.03, 0.12)), Vector3(1.45, 0.015, -0.3), Color("3a3f4a"))
		P.part(hf, P.sph(0.16), Vector3(1.45, 0.66, -0.3), Color("ff6aa8"), Vector3(1, 1.2, 1))
		P.part(hf, P.cyl(0.04, 0.0, 0.06, 8), Vector3(1.45, 0.48, -0.3), Color("ff6aa8"), Vector3.ONE, Vector3.ZERO, false)
		P.part(hf, P.sph(0.04), Vector3(1.4, 0.74, -0.17), Color("ffffff"), Vector3(1, 1.4, 0.6), Vector3.ZERO, false)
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
	mat.albedo_color = Color("9ee0ff")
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


## How far this air pump's air puffs go.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.boingo_far(game)


## Puff it: PSSHHH-BOING! The tests call it too.
func airpuff(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	airpuffs += 1
	b.echo = Workshop.boingo_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.inflate_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.inflate_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BOING BOING! +%d" % win, Color("ff4f9a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("9ee0ff"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "PSSHHH-BOING!", Color("ff4f9a"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("jump2", -3)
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
			if f.kind == "bouncekrag" and not b.boss and f.boingo_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.boingo_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.boingo_stun(game))
			_puffedupup(f, STUN + Workshop.boingo_stun(game))
		var pay: int = PAY + Workshop.boingo_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "PUFFED UP!", Color("ff4f9a"), 48, 0.8)


## PUFF UP a bad guy for `t` s: a stripy swim ring sits round its middle and a little balloon bobs on its head, then they go pop.
func _puffedupup(f, t: float) -> void:
	for d: Dictionary in puffedup:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # a stripy red and white swim ring round its middle, a little pink balloon on its head and two air puffs, sized to it
	add_child(n)
	var P := Toys
	var rr: float = 0.26 + float(f.height) * 0.12
	for k in 12:
		var ra := k * TAU / 12.0
		P.part(n, P.sph(0.085), Vector3(cos(ra) * rr, f.height * 0.45, sin(ra) * rr), Color("e8413b") if k % 2 == 0 else Color("fdfdf4"), Vector3(1.3, 0.85, 1.3), Vector3(0, -ra, 0), false)
	P.part(n, P.sph(0.12), Vector3(0, f.height + 0.22, 0), Color("ff7ab8"), Vector3(1, 1.15, 1))
	P.part(n, P.cyl(0.035, 0.0, 0.06, 8), Vector3(0, f.height + 0.07, 0), Color("ff7ab8"), Vector3.ONE, Vector3.ZERO, false)
	P.part(n, P.sph(0.03), Vector3(-0.04, f.height + 0.28, 0.08), Color("ffffff"), Vector3(1, 1.4, 0.6), Vector3.ZERO, false)
	for k in 2:
		P.part(n, P.sph(0.06 - k * 0.015), Vector3(0.2 - k * 0.38, f.height + 0.12 + k * 0.08, 0.05), Color("dff4ff"), Vector3.ONE, Vector3.ZERO, false, 0.3)
	P.bake(n)
	puffedup.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _puffedup_step(dt: float) -> void:
	for i in range(puffedup.size() - 1, -1, -1):
		var d: Dictionary = puffedup[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			puffedup.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not puffedup.is_empty():
		_puffedup_step(dt)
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
					airpuff(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = sin(float(b.t) * 7.0) * 0.35   # the handle wiggles while it pumps
				(b.disc as Node3D).position.y = 0.9 + 0.16 * absf(sin(float(b.t) * 14.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BOING: it puffs again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 0.9
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.boingo_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
