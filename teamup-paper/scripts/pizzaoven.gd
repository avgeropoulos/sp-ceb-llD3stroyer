class_name PizzaOvens
extends Node3D
## PIZZA OVENS (PIZZA PLAZA): a little brick pizza oven with a pizza spinning on top. It never moves away.
##   * you:      touch it: DING! The pizza spins up and a ring of hot cheesy smell spreads out RING blocks
##               all round. It never hurts you. Then it needs COOL s to heat up again (red light).
##   * bad guys: every one the ring reaches takes DMG and gets PIZZA'D: a giant pizza lands SPLAT on it and
##               squashes it flat for STUN s (it can't hurt you meanwhile), then it pops back up, and pays PAY coin.
##   * PIZZA KRAG (his kitchen has 4): a ring that reaches him (foes.gd `oven_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the PIZZA OVEN (a pizza oven by a little table):
##     HOME_PAY coins a pizza, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in PIZZA KRAG's kitchen
const SPEED := 16.0            # how fast the ring spreads (blocks a second)
const STUN := 3.0
const FLAT := 0.35              # how flat a squashed bad guy gets
const COOL := 4.0
const DMG := 3
const PAY := 1
const HOME_PAY := 3
const HOME_MAX := 5

var game
var level: Level
var list: Array = []           # {pos, ring, node, disc, wave, green, red, state ("ready" / "ring" / "cool"), t, rad, hit, boss, echo}
var bakes := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var reheats := 0
var home_fun := false
var home_paid := 0
var squashed: Array = []        # {foe, t, s, node}: bad guys squashed flat under a pizza right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.oven_spots:
		add(p, RING)


## The PIZZA OVEN at home: a flat free spot near the house. [where it stands] or [].
static func home_spot(lv: Level, avoid: Array) -> Array:
	var s := Vector3(Level.HOME_OX + 10, Level.HOME_GY, Level.HOME_OZ + 6.8)
	for off: Vector2i in [Vector2i(-23, 12), Vector2i(24, -8), Vector2i(-21, -8), Vector2i(26, 10), Vector2i(-16, 22), Vector2i(16, 22), Vector2i(4, 23), Vector2i(-28, 0), Vector2i(30, 0), Vector2i(-6, -19), Vector2i(-32, 16), Vector2i(34, 14), Vector2i(12, -22), Vector2i(-18, -22), Vector2i(38, -6), Vector2i(-36, -6), Vector2i(0, 30), Vector2i(-10, 30), Vector2i(10, 30), Vector2i(20, 30), Vector2i(-20, 30), Vector2i(40, 6), Vector2i(-40, 6), Vector2i(28, 22), Vector2i(-28, 24), Vector2i(0, 36), Vector2i(14, 36), Vector2i(-14, 36), Vector2i(44, -2), Vector2i(-44, -2), Vector2i(24, 36), Vector2i(-24, 36), Vector2i(34, 30), Vector2i(-34, 30), Vector2i(48, 10), Vector2i(-48, 10), Vector2i(6, 42), Vector2i(-6, 42), Vector2i(18, 44), Vector2i(-18, 44), Vector2i(30, 42), Vector2i(-30, 42), Vector2i(50, 22), Vector2i(-50, 22), Vector2i(52, -8), Vector2i(-52, -8), Vector2i(42, 34), Vector2i(-42, 34), Vector2i(0, 48), Vector2i(12, 50), Vector2i(-12, 50), Vector2i(-26, -14), Vector2i(30, -16)]:
		var x := int(s.x) + off.x
		var z := int(s.z) + off.y
		var g := lv.ground_below(x + 0.5, z + 0.5, s.y + 3.0)
		var p := Vector3(x + 0.5, g, z + 0.5)
		if g < -50 or absf(g - s.y) > 2.5:
			continue
		var ok := true
		for a: Vector3 in avoid:
			if p.distance_to(a) < 8.0:
				ok = false
		for dx in range(-2, 3):
			for dz in range(-2, 3):
				var q := p + Vector3(dx, 0, dz)
				if ok and (not Bunny._free(lv, q) or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 2, floori(q.z)) != Level.AIR or lv.get_cell(floori(q.x), floori(q.y + 0.1) + 3, floori(q.z)) != Level.AIR):
					ok = false
		if ok:
			return [p]
	return []


func add(p: Vector3, ring: float) -> Dictionary:
	var P := Toys
	var b := {"pos": p, "ring": ring, "state": "ready", "t": 0.0, "rad": 0.0, "hit": [], "boss": false, "echo": 0}
	var node := Node3D.new()
	add_child(node)
	node.position = p
	var body := Node3D.new()   # the oven: a brick dome on a round base, with a fire inside and a chimney
	node.add_child(body)
	P.part(body, P.cyl(0.66, 0.7, 0.3, 18), Vector3(0, 0.15, 0), Color("b8bcc8"))
	P.part(body, P.sph(0.6), Vector3(0, 0.3, 0), Color("c86a3a"), Vector3(1, 0.95, 1))
	P.part(body, P.sph(0.26), Vector3(0, 0.42, 0.42), Color("2a1a14"), Vector3(1, 0.9, 0.5), Vector3.ZERO, false)
	P.part(body, P.sph(0.12), Vector3(0, 0.38, 0.5), Color("ff8a2a"), Vector3(1.3, 0.8, 0.5), Vector3.ZERO, false, 0.9)
	P.part(body, P.cyl(0.1, 0.1, 0.4, 8), Vector3(0.22, 0.9, -0.2), Color("8a4a2a"))
	P.bake(body)
	var disc := Node3D.new()   # the pizza on top: it spins up when it bakes
	node.add_child(disc)
	disc.position = Vector3(0, 0.95, 0)
	P.part(disc, P.cyl(0.55, 0.55, 0.08, 20), Vector3.ZERO, Color("e8b070"))
	P.part(disc, P.cyl(0.48, 0.48, 0.03, 20), Vector3(0, 0.05, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 7:
		var a := k * TAU / 7.0
		var rr := 0.3 if k % 2 == 0 else 0.18
		P.part(disc, P.cyl(0.08, 0.08, 0.02, 10), Vector3(cos(a) * rr, 0.075, sin(a) * rr), Color("c8302a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(disc, P.cyl(0.08, 0.08, 0.02, 10), Vector3(0, 0.075, 0), Color("c8302a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(disc)
	if home_fun:   # the PIZZA OVEN: a little table with a red and white checked cloth next to it
		var table := Node3D.new()
		node.add_child(table)
		P.part(table, P.cyl(0.05, 0.05, 0.7, 8), Vector3(1.6, 0.35, 0.1), Color("8a5a2a"))
		P.part(table, P.cyl(0.5, 0.5, 0.06, 16), Vector3(1.6, 0.72, 0.1), Color("fdfdf4"))
		for k in 4:
			var a := k * TAU / 4.0 + 0.4
			P.part(table, P.box(Vector3(0.22, 0.02, 0.22)), Vector3(1.6 + cos(a) * 0.25, 0.76, 0.1 + sin(a) * 0.25), Color("e8413b"), Vector3.ONE, Vector3(0, a, 0), false)
		P.bake(table)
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
	mat.albedo_color = Color("ffd23a")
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


## How far this oven's ring goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.oven_far(game)


## Bake it: DING! The tests call it too.
func bake(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	bakes += 1
	b.echo = Workshop.oven_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.pizza_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.pizza_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "MAMMA MIA! +%d" % win, Color("ffd23a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("e8413b"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("ffd23a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "DING!", Color("ffd23a"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("item", -2)
		game.sfx("jump2", -8)
	for c: String in ["ffd23a", "e8413b", "fdfdf4", "5ef08a"]:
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
			if f.kind == "pizzakrag" and not b.boss and f.oven_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.oven_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.oven_stun(game))
			_squash(f, STUN + Workshop.oven_stun(game))
		var pay: int = PAY + Workshop.oven_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "PIZZA'D!", Color("ffd23a"), 48, 0.8)


## A giant pizza lands on a bad guy for `t` s: it's squashed flat, then pops back up.
func _squash(f, t: float) -> void:
	for d: Dictionary in squashed:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the pizza on top of it
	add_child(n)
	var P := Toys
	P.part(n, P.cyl(0.6, 0.6, 0.08, 16), Vector3.ZERO, Color("e8b070"))
	P.part(n, P.cyl(0.52, 0.52, 0.03, 16), Vector3(0, 0.05, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 5:
		var a := k * TAU / 5.0
		P.part(n, P.cyl(0.09, 0.09, 0.02, 8), Vector3(cos(a) * 0.3, 0.075, sin(a) * 0.3), Color("c8302a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(n)
	squashed.append({"foe": f, "t": t, "s": f.scale, "node": n})
	_squash_to(squashed[squashed.size() - 1], 1.0)


func _squash_to(d: Dictionary, k: float) -> void:
	var f = d.foe
	var s: Vector3 = d.s
	f.scale = Vector3(s.x * (1.0 + 0.3 * k), s.y * (1.0 - (1.0 - FLAT) * k), s.z * (1.0 + 0.3 * k))
	(d.node as Node3D).global_position = f.position + Vector3(0, f.height * f.scale.y + 0.05, 0)


func _squashed_step(dt: float) -> void:
	for i in range(squashed.size() - 1, -1, -1):
		var d: Dictionary = squashed[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			if is_instance_valid(f):
				f.scale = d.s
			(d.node as Node3D).queue_free()
			squashed.remove_at(i)
			continue
		_squash_to(d, minf(1.0, float(d.t) / 0.3))   # flat, and it pops back up at the end


func step(dt: float) -> void:
	if not squashed.is_empty():
		_squashed_step(dt)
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
					bake(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y += dt * 14.0   # the pizza spins up in the air
				(b.disc as Node3D).position.y = 0.95 + 0.9 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE BAKE: it bakes again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).rotation.z = 0.0
				if float(b.t) >= COOL - Workshop.oven_cool(game):
					b.state = "ready"
					reheats += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
