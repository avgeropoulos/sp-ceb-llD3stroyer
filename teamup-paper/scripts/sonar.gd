class_name SonarBuoys
extends Node3D
## SONAR BUOYS (SUBMARINE BAY): a red and white buoy with a little sonar dish on top, on a round pad. It never moves away.
##   * you:      touch it: PING! The dish lights up and a ring of sound spreads out RING blocks all round.
##               It never hurts you. Then it needs COOL s to get ready again (red light).
##   * bad guys: every one the sound reaches takes DMG and gets PINGED (little blue rings ringing over its head)
##               for STUN s (it can't hurt you meanwhile), and it pays PAY coin.
##   * SUB KRAG (his submarine bay has 4): a ping that reaches him (foes.gd `sonar_hit`) is the only
##     way to hurt him.
##   * at home (`home_fun`): the SONAR BUOY (a sonar buoy with a toy periscope and a life ring):
##     HOME_PAY coins a ping, HOME_MAX times a visit.

const R := 1.1                 # how close you have to be to ring it
const RING := 7.0              # how far the ring goes
const BOSS_RING := 9.0         # ... the ones in SUB KRAG's submarine bay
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
var pings := 0                 # (for the tests)
var foe_hits := 0
var boss_hits := 0
var paid := 0
var recharges := 0
var home_fun := false
var home_paid := 0
var pinged: Array = []        # {foe, t, node}: pinged bad guys with little blue rings ringing over their heads right now


func setup(g, lv: Level) -> void:
	game = g
	level = lv
	for p: Vector3 in lv.sonar_spots:
		add(p, RING)


## The SONAR BUOY at home: a flat free spot near the house. [where it stands] or [].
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
	var body := Node3D.new()   # a round blue base with a red and white buoy on it
	node.add_child(body)
	P.part(body, P.cyl(0.55, 0.6, 0.14, 18), Vector3(0, 0.07, 0), Color("2a5ab8"))
	P.part(body, P.cyl(0.34, 0.4, 0.3, 16), Vector3(0, 0.29, 0), Color("e8413b"))
	P.part(body, P.cyl(0.3, 0.34, 0.3, 16), Vector3(0, 0.59, 0), Color("fdfdf4"))
	P.part(body, P.cyl(0.24, 0.3, 0.3, 16), Vector3(0, 0.89, 0), Color("e8413b"))
	P.part(body, P.cyl(0.05, 0.05, 0.3, 8), Vector3(0, 1.17, 0), Color("b8bcc8"))
	for k in 6:
		var a := TAU * k / 6.0
		P.part(body, P.sph(0.04), Vector3(cos(a) * 0.37, 0.44, sin(a) * 0.37), Color("ffd23a"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(body)
	var disc := Node3D.new()   # the sonar dish: it turns and listens when you touch it
	node.add_child(disc)
	disc.position = Vector3(0, 1.3, 0)
	P.part(disc, P.cyl(0.24, 0.06, 0.12, 16), Vector3(0, 0.08, 0.05), Color("d8dce8"), Vector3.ONE, Vector3(-0.5, 0, 0))
	P.part(disc, P.cyl(0.02, 0.02, 0.18, 6), Vector3(0, 0.12, 0.12), Color("b8bcc8"), Vector3.ONE, Vector3(-0.5, 0, 0))
	P.part(disc, P.sph(0.05), Vector3(0, 0.2, 0.17), Color("3ab8e8"))
	P.bake(disc)
	if home_fun:   # the SONAR BUOY: a toy periscope and a life ring next to it
		var bk := Node3D.new()
		node.add_child(bk)
		P.part(bk, P.cyl(0.05, 0.05, 0.6, 8), Vector3(1.5, 0.3, 0.3), Color("ffd23a"))
		P.part(bk, P.box(Vector3(0.12, 0.1, 0.2)), Vector3(1.5, 0.62, 0.36), Color("ffd23a"))
		P.part(bk, P.cyl(0.04, 0.04, 0.02, 10), Vector3(1.5, 0.62, 0.47), Color("23233a"), Vector3.ONE, Vector3(PI / 2, 0, 0), false)
		for k in 8:
			var a := TAU * k / 8.0
			P.part(bk, P.sph(0.07), Vector3(1.6 + cos(a) * 0.2, 0.05, -0.3 + sin(a) * 0.2), Color("e8413b" if k % 2 == 0 else "fdfdf4"))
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
	mat.albedo_color = Color("8ad8ff")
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


## How far this sonar buoy's ping goes.
func reach(b: Dictionary) -> float:
	return float(b.ring) + Workshop.sonar_far(game)


## Ping it: PING! The tests call it too.
func ping(b: Dictionary) -> bool:
	if b.state != "ready":
		return false
	pings += 1
	b.echo = Workshop.sonar_echo(game)
	_start(b)
	(b.green as Node3D).visible = false
	(b.red as Node3D).visible = true
	if home_fun:
		if home_paid < HOME_MAX + Workshop.bay_more(game):
			home_paid += 1
			var win: int = HOME_PAY + Workshop.bay_coins(game)
			game.coins += win
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "FOUND TREASURE! +%d" % win, Color("3ab8e8"), 64, 1.2)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.4, 0), Color("ffd23a"), 10, 4, 6)
			game.fx.burst((b.pos as Vector3) + Vector3(0, 1.8, 0), Color("8ad8ff"), 10, 5, 6)
			game.sfx("coin")
		else:
			game.fx.text((b.pos as Vector3) + Vector3(0, 2.6, 0), "PING!", Color("3ab8e8"), 56, 1.0)
	return true


func _start(b: Dictionary) -> void:
	b.state = "ring"
	b.t = 0.0
	b.rad = 0.0
	b.hit = []
	b.boss = false
	(b.wave as MeshInstance3D).visible = true
	if (b.pos as Vector3).distance_to(game.leader().position) < 40.0:
		game.sfx("alert", -6)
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
			if f.kind == "subkrag" and not b.boss and f.sonar_hit(game):
				b.boss = true
				boss_hits += 1
			continue
		if (b.hit as Array).has(f.get_instance_id()):
			continue
		(b.hit as Array).append(f.get_instance_id())
		f.safe_t = 0
		f.hurt(DMG + Workshop.sonar_dmg(game), game)
		foe_hits += 1
		if f.dying < 0:
			f.stuck_t = maxf(f.stuck_t, STUN + Workshop.sonar_stun(game))
			_pingup(f, STUN + Workshop.sonar_stun(game))
		var pay: int = PAY + Workshop.sonar_coins(game)
		paid += pay
		game.coins += pay
		game.fx.text(f.position + Vector3(0, f.height + 0.8, 0), "PINGED!", Color("3ab8e8"), 48, 0.8)


## PING a bad guy for `t` s: little blue rings ring over its head, then they go away.
func _pingup(f, t: float) -> void:
	for d: Dictionary in pinged:
		if d.foe == f:
			d.t = maxf(float(d.t), t)
			return
	var n := Node3D.new()   # the little rings over its head, sized to it
	add_child(n)
	var P := Toys
	for k in 3:
		P.part(n, P.cyl(0.12 + k * 0.07, 0.12 + k * 0.07, 0.03, 16), Vector3(0, f.height + 0.2 + k * 0.12, 0), Color("3ab8e8" if k % 2 == 0 else "8ad8ff"), Vector3.ONE, Vector3.ZERO, false)
	P.bake(n)
	pinged.append({"foe": f, "t": t, "node": n})
	n.global_position = f.position


func _pinged_step(dt: float) -> void:
	for i in range(pinged.size() - 1, -1, -1):
		var d: Dictionary = pinged[i]
		var f = d.foe
		d.t = float(d.t) - dt
		if not is_instance_valid(f) or f.dying >= 0 or float(d.t) <= 0.0:
			(d.node as Node3D).queue_free()
			pinged.remove_at(i)
			continue
		var n := d.node as Node3D
		n.global_position = f.position
		n.scale = Vector3.ONE * minf(1.0, float(d.t) / 0.3)   # and they fade away at the end
		n.rotation.y += dt * 4.0   # (circling round)


func step(dt: float) -> void:
	if not pinged.is_empty():
		_pinged_step(dt)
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
					ping(b)
			"ring":
				b.t = float(b.t) + dt
				b.rad = minf(float(b.rad) + SPEED * dt, reach(b))
				_reach_foes(b)
				var w: MeshInstance3D = b.wave
				w.scale = Vector3(float(b.rad), 1.0, float(b.rad))
				(w.material_override as StandardMaterial3D).albedo_color.a = clampf(1.15 - float(b.rad) / reach(b), 0.0, 1.0)
				(b.disc as Node3D).rotation.y = float(b.t) * 8.0   # the sonar dish turns and listens
				(b.disc as Node3D).position.y = 1.3 + 0.15 * sin(minf(float(b.t) * 4.0, PI))
				if float(b.rad) >= reach(b):
					w.visible = false
					if int(b.echo) > 0:   # DOUBLE SONAR: it pings again
						b.echo = int(b.echo) - 1
						_start(b)
					else:
						b.state = "cool"
						b.t = 0.0
			"cool":
				b.t = float(b.t) + dt
				(b.disc as Node3D).position.y = 1.3
				(b.disc as Node3D).rotation.y = 0.0
				if float(b.t) >= COOL - Workshop.sonar_cool(game):
					b.state = "ready"
					recharges += 1
					(b.green as Node3D).visible = true
					(b.red as Node3D).visible = false
