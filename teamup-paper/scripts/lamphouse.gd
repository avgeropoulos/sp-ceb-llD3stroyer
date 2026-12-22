class_name Lighthouses
extends Node3D
## LIGHTHOUSES (LIGHTHOUSE COVE): a little red and white striped lighthouse with a glowing lamp, on a red and white target mat. It never moves away.
##   * you:      touch it: WHOOOM! The lamp beams sweep round and a big ring of bright light spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the light reaches takes DMG and gets DAZZLED (little spinning stars and a shine over its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * FOGHORN KRAG (his cove has 4): a beam that reaches him (foes.gd `lumo_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the LIGHTHOUSE (with a coil of rope and a striped float):
##     HOME_PAY coins a flash, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in FOGHORN KRAG's rocky cove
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
var beamsweeps := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var glinty: Array = []        # {foe, t, node}: dazzled bad guys with little spinning stars and a shine over their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.lumo_spots:
		add(p, RING)


## The LIGHTHOUSE at home: a flat free spot near the house. [where it stands] or [].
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
	var rr := 4 if open else 2   # under open sky, keep trees and terrace walls back a bit too
	for dx in range(-rr, rr + 1):
		for dz in range(-rr, rr + 1):
			var q := p + Vector3(dx, 0, dz)
			if absi(dx) <= 2 and absi(dz) <= 2 and not Bunny._free(lv, q):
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
	var body := Node3D.new()   # a little red and white striped lighthouse on a rocky base, with a blue door, a black gallery round the lamp and a red roof
	node.add_child(body)
	P.part(body, P.cyl(0.4, 0.46, 0.14, 20), Vector3(0, 0.07, 0), Color("8a8e96"))
	for k in 5:
		var ra := k * TAU / 5.0 + 0.3
		P.part(body, P.sph(0.09 + (k % 2) * 0.03), Vector3(cos(ra) * 0.36, 0.15, sin(ra) * 0.36), Color("9aa0a8" if k % 2 == 0 else "7a8088"), Vector3(1.2, 0.8, 1))
	for k in 4:
		P.part(body, P.cyl(0.3 - (k + 1) * 0.025, 0.3 - k * 0.025, 0.25, 18), Vector3(0, 0.265 + k * 0.25, 0), Color("e8413b" if k % 2 == 0 else "fdfdf4"))
	P.part(body, P.box(Vector3(0.14, 0.2, 0.04)), Vector3(0, 0.24, 0.28), Color("3a6ae8"))
	P.part(body, P.sph(0.016), Vector3(0.04, 0.24, 0.305), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.045, 0.045, 0.03, 12), Vector3(0, 0.66, 0.24), Color("fff07a"), Vector3.ONE, Vector3(PI / 2, 0, 0), true, 0.6)
	P.part(body, P.cyl(0.04, 0.04, 0.03, 12), Vector3(0, 0.9, 0.215), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0))
	P.part(body, P.cyl(0.27, 0.27, 0.05, 20), Vector3(0, 1.165, 0), Color("2a2f3a"))
	for k in 10:
		var pa := k * TAU / 10.0
		P.part(body, P.cyl(0.012, 0.012, 0.12, 6), Vector3(cos(pa) * 0.25, 1.245, sin(pa) * 0.25), Color("2a2f3a"), Vector3.ONE, Vector3.ZERO, false)
	P.part(body, P.cyl(0.255, 0.255, 0.02, 20), Vector3(0, 1.305, 0), Color("2a2f3a"), Vector3.ONE, Vector3.ZERO, false)
	for k in 4:
		var wa := k * TAU / 4.0 + PI / 4.0
		P.part(body, P.cyl(0.014, 0.014, 0.26, 6), Vector3(cos(wa) * 0.15, 1.32, sin(wa) * 0.15), Color("2a2f3a"))
	P.part(body, P.cyl(0.02, 0.2, 0.2, 18), Vector3(0, 1.55, 0), Color("e8413b"))
	P.part(body, P.sph(0.045), Vector3(0, 1.66, 0), Color("ffd23a"))
	P.bake(body)
	var disc := Node3D.new()   # the glowing lamp and two big pale yellow light beams: they sweep round and round when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 1.2, 0)
	P.part(disc, P.sph(0.11), Vector3(0, 0.12, 0), Color("fff07a"), Vector3.ONE, Vector3.ZERO, true, 1.4)
	P.part(disc, P.cyl(0.13, 0.13, 0.03, 16), Vector3(0, 0.25, 0), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false, 0.6)
	P.part(disc, P.cyl(0.05, 0.2, 0.85, 14), Vector3(0.53, 0.12, 0), Color("ffe98a"), Vector3.ONE, Vector3(0, 0, PI / 2), false, 0.9)
	P.part(disc, P.cyl(0.05, 0.2, 0.85, 14), Vector3(-0.53, 0.12, 0), Color("ffe98a"), Vector3.ONE, Vector3(0, 0, -PI / 2), false, 0.9)
	P.bake(disc)
	if home_fun:   # the LIGHTHOUSE at home: a coil of rope and a little red and white striped float
		var hf := Node3D.new()
		node.add_child(hf)
		for k in 4:
			P.part(hf, P.cyl(0.2 - k * 0.012, 0.2 - k * 0.012, 0.045, 18), Vector3(1.45, 0.025 + k * 0.045, 0.25), Color("d8b070" if k % 2 == 0 else "c49a58"))
		P.part(hf, P.cyl(0.08, 0.08, 0.19, 12), Vector3(1.45, 0.1, 0.25), Color("6a4a2a"), Vector3.ONE, Vector3.ZERO, false)
		P.part(hf, P.cap(0.025, 0.3), Vector3(1.6, 0.2, 0.36), Color("d8b070"), Vector3.ONE, Vector3(0.9, 0, -0.6))
		P.part(hf, P.sph(0.15), Vector3(1.45, 0.15, -0.3), Color("e8413b"))
		P.part(hf, P.cyl(0.152, 0.152, 0.08, 16), Vector3(1.45, 0.15, -0.3), Color("fdfdf4"), Vector3.ONE, Vector3.ZERO, false)
		P.part(hf, P.cyl(0.025, 0.025, 0.08, 8), Vector3(1.45, 0.32, -0.3), Color("fdfdf4"))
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
	mat.albedo_color = Color("fff07a")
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


## How far this lighthouse's beam goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.lumo_far(game)


## Light it up: WHOOOM! The tests call it too.
func beamsweep(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	beamsweeps += 1
	b.echo = Workshop.lumo_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.foghorn_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.foghorn_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "BRIGHT LIGHT! +%d" % win, Color("ff9a2a"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("fff07a"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "WHOOOM!", Color("ff9a2a"), 56, 1.0)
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
			if f.kind == "foghornkrag" and not b.boss and f.lumo_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.lumo_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.lumo_stun(game))
			_glintyup(f, STUN + Workshop.lumo_stun(game))
		var pay: int = PAY + Workshop.lumo_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "DAZZLED!", Color("ff9a2a"), 48, 0.8)


## DAZZLE a bad guy for `t` s: little stars spin round over its head with a shine, then they fade away.
func _glintyup(f, t: float) -> void:
	for d: Dictionary in glinty:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # little spinning yellow stars and a soft shine over its head, sized to it
	add_child(n)
	var P := Toys
	P.part(n, P.sph(0.1), Vector3(0, f.height + 0.12, 0), Color("fffbd0"), Vector3(1.4, 0.35, 1.4), Vector3.ZERO, false, 1.0)
	for k in 4:
		var da := k * PI / 2.0
		var sp := Vector3(cos(da) * 0.26, f.height + 0.18 + (k % 2) * 0.06, sin(da) * 0.26)
		P.part(n, P.box(Vector3(0.13, 0.04, 0.04)), sp, Color("ffd23a"), Vector3.ONE, Vector3(0, da, 0.785), false, 0.8)
		P.part(n, P.box(Vector3(0.13, 0.04, 0.04)), sp, Color("ffd23a"), Vector3.ONE, Vector3(0, da, -0.785), false, 0.8)
		P.part(n, P.sph(0.035), sp, Color("fff4a8"), Vector3.ONE, Vector3.ZERO, false, 1.0)
	P.bake(n)
	glinty.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _glinty_step(dt: float) -> void:
	for i in range(glinty.size() - 1, -1, -1):
		var d: Dictionary = glinty[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			glinty.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not glinty.is_empty():
		_glinty_step(dt)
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
					beamsweep(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 9.0   # the lamp beams sweep round and round
				(b.disc as Node3D).position.y = 1.2 + 0.03 * absf(sin(float(b.t) * 12.0))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE WHOOOM: it shines again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.2
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.lumo_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
